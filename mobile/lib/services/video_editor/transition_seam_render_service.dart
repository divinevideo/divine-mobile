// ABOUTME: Renders the short transition "seam" between two adjacent clips so
// ABOUTME: the preview can play it as a plain clip instead of compositing live.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:divine_video_player/divine_video_player.dart' as player;
import 'package:flutter/foundation.dart';
import 'package:openvine/constants/storage_cache_constants.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/divine_video_clip_player_mapping.dart';
import 'package:openvine/extensions/equalizer_settings_mapping.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/services/video_editor/clip_speed_render_service.dart';
import 'package:openvine/services/video_editor/render_slot_pool.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_editor/video_render_watchdog.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ClipTransition, EditorVideo, ProVideoEditor;
import 'package:unified_logger/unified_logger.dart';

/// A rendered transition seam — a small clip that already contains the blended
/// transition between [DivineVideoClip] A's tail and clip B's head.
///
/// The preview plays clip A (trimmed by [tailConsumed]), then this seam, then
/// clip B (trimmed by [headConsumed]) as three plain clips with hard cuts; the
/// seam supplies the smooth transition so the user sees a continuous blend.
class TransitionSeam {
  const TransitionSeam({
    required this.path,
    required this.duration,
    required this.tailConsumed,
    required this.headConsumed,
  });

  /// Path to the rendered seam video.
  final String path;

  /// Playback duration of the rendered seam.
  final Duration duration;

  /// How much of clip A's visible tail was rendered into the seam (and must be
  /// trimmed off clip A's end in the preview).
  final Duration tailConsumed;

  /// How much of clip B's visible head was rendered into the seam (and must be
  /// trimmed off clip B's start in the preview).
  final Duration headConsumed;
}

/// Renders and caches transition seams. Cache keys include the clip pair,
/// their trims/speed and the transition, so a trim change (or reorder, which
/// changes adjacency) naturally misses the cache and re-renders.
///
/// The transition passed in is the **clamped** transition (see
/// [clampTransitions]) — the render-time duration that
/// guarantees no clip is consumed by transitions on both sides at once, so the
/// preview matches the export and a middle clip is never replayed.
class TransitionSeamRenderService {
  /// [documentsDirectoryProvider] and [maxSeamCacheBytes] are injectable for
  /// tests; in production the directory resolves to the app documents folder
  /// that holds persisted seams and the budget defaults to 200 MB.
  TransitionSeamRenderService({
    @visibleForTesting Future<Directory> Function()? documentsDirectoryProvider,
    @visibleForTesting int maxSeamCacheBytes = kSeamCacheLimitBytes,
    RenderSlotPool? renderSlots,
  }) : _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
       _maxSeamCacheBytes = maxSeamCacheBytes,
       _renderSlots = renderSlots ?? RenderSlotPool();

  final Future<Directory> Function() _documentsDirectoryProvider;

  /// Upper bound on the total size of the persisted
  /// `transition_seams/` directory. Seam files are individually small, but
  /// every distinct trim/transition tweak mints a new one, so without a cap
  /// the directory grows without limit across editor sessions.
  final int _maxSeamCacheBytes;

  /// Caps concurrent native renders. Seams take priority slots, so a seam
  /// never waits behind a backlog of speed bodies sharing the same pool.
  final RenderSlotPool _renderSlots;

  final _cache = <String, TransitionSeam>{};
  final _inFlight = <String, Future<TransitionSeam?>>{};

  /// The attempt behind each [_inFlight] entry, so [cancelRendersExcept] can
  /// stop it.
  final _attempts = <String, _SeamRenderAttempt>{};

  /// Process-wide count of native seam renders started, so every attempt
  /// gets a task id of its own — see [_nativeTaskId].
  static int _renderAttempts = 0;

  /// Monotonic counter bumped on every cache mutation. Lets consumers (e.g. the
  /// editor canvas) cheaply detect when a [SeamTimeline] needs rebuilding
  /// without diffing the cache contents.
  int _version = 0;
  int get version => _version;

  /// True while a seam for this transition is being rendered (cache miss with a
  /// render in flight). Used to avoid double-counting concurrent render
  /// requests for the same boundary.
  bool isRendering(
    DivineVideoClip clipA,
    DivineVideoClip clipB,
    ClipTransition transition,
  ) => _inFlight.containsKey(_key(clipA, clipB, transition));

  /// Identifies the seam for this transition — the key [cached],
  /// [isRendering] and [cancelRendersExcept] agree on.
  String seamKey(
    DivineVideoClip clipA,
    DivineVideoClip clipB,
    ClipTransition transition,
  ) => _key(clipA, clipB, transition);

  /// Stops every in-flight render whose [seamKey] is not in [keep].
  ///
  /// Each committed edit next to a transition mints a new key, so without this
  /// every intermediate trim kept encoding a seam the timeline no longer
  /// contains while holding a render slot. A queued render bails once it gets
  /// a slot; a running one has its native task cancelled. The key is released
  /// immediately, so asking for it again starts a fresh attempt.
  void cancelRendersExcept(Set<String> keep) {
    for (final key in _inFlight.keys.toList()) {
      if (keep.contains(key)) continue;
      final _ = _inFlight.remove(key);
      final attempt = _attempts.remove(key);
      if (attempt == null) continue;
      attempt.cancelled = true;
      final taskId = attempt.taskId;
      if (taskId != null) {
        unawaited(VideoEditorRenderService.cancelTask(taskId));
      }
    }
  }

  /// Returns the already-rendered seam for this transition, or `null` if it is
  /// not rendered yet. Pure cache lookup — never triggers a render.
  TransitionSeam? cached(
    DivineVideoClip clipA,
    DivineVideoClip clipB,
    ClipTransition transition,
  ) => _cache[_key(clipA, clipB, transition)];

  /// Renders (or returns the cached / in-flight) seam for the transition out of
  /// [clipA] into [clipB]. Returns `null` on failure or when either clip is too
  /// short to contribute.
  ///
  /// A side under a speed ramp is cut from its body rendered by
  /// [speedRenders], so the seam plays the frames the export plays there.
  Future<TransitionSeam?> render({
    required DivineVideoClip clipA,
    required DivineVideoClip clipB,
    required ClipTransition transition,
    ClipSpeedRenderService? speedRenders,
  }) {
    final key = _key(clipA, clipB, transition);
    final cached = _cache[key];
    if (cached != null) return Future.value(cached);
    final inFlight = _inFlight[key];
    if (inFlight != null) return inFlight;
    final attempt = _SeamRenderAttempt();
    late final Future<TransitionSeam?> render;
    render =
        _render(
          clipA,
          clipB,
          transition,
          key,
          attempt,
          speedRenders,
        ).whenComplete(() {
          // A cancelled attempt already gave up its key, and a newer attempt may
          // hold it by now; only the owner releases it.
          if (identical(_inFlight[key], render)) {
            final _ = _inFlight.remove(key);
            final _ = _attempts.remove(key);
          }
        });
    _inFlight[key] = render;
    _attempts[key] = attempt;
    return render;
  }

  Future<TransitionSeam?> _render(
    DivineVideoClip clipA,
    DivineVideoClip clipB,
    ClipTransition transition,
    String key,
    _SeamRenderAttempt attempt,
    ClipSpeedRenderService? speedRenders,
  ) async {
    try {
      final (:consumed, :blend, :seamTransition) = computeSeamSpans(
        clipA,
        clipB,
        transition,
      );
      if (consumed <= Duration.zero) return null;

      // `consumed` is wall-clock (playback) time; convert it into each clip's
      // own source media time for trimming, honouring per-clip playbackSpeed
      // (clip A and clip B may run at different speeds). Under a speed ramp
      // that depends on the edge, so A's tail and B's head are each measured
      // where they sit.
      final tailConsumed = clipA.tailSourceSpan(consumed);
      final headConsumed = clipB.headSourceSpan(consumed);

      // Persisted seam from a previous session — reuse it without re-rendering.
      // A file truncated by a kill mid-write (see the temp-then-rename publish
      // below) is detected and deleted here so the boundary re-renders instead
      // of resolving to the same corrupt file — a stuck hard cut — forever.
      final hash = _hash(key);
      final persistentPath = await _persistentSeamPath(hash);
      if (File(persistentPath).existsSync()) {
        final seam = await _seamFromPersistedFile(
          persistentPath,
          tailConsumed: tailConsumed,
          headConsumed: headConsumed,
        );
        if (seam != null) {
          _cache[key] = seam;
          _version++;
          return seam;
        }
      }

      // Before taking a render slot: a body render needs one of its own.
      final bodyA = clipA.speedRamp == null
          ? null
          : await speedRenders?.render(clipA, bakeKeyframes: true);
      final bodyB = clipB.speedRamp == null
          ? null
          : await speedRenders?.render(clipB, bakeKeyframes: true);
      if (attempt.cancelled) return null;

      final tailClip = _tailClip(
        clipA,
        tailConsumed,
        seamTransition,
        playbackLen: consumed,
        body: bodyA,
      );
      final headClip = _headClip(
        clipB,
        headConsumed,
        playbackLen: consumed,
        body: bodyB,
      );

      // The default 6.3s export cap never truncates a blend: an overlap takes
      // at most 4s from each clip (twice the longest transition) and plays for
      // consumed×1.5, so at most 6s, and a dip is shorter. Only a hard-cut
      // fallback (consumed×2) can run past the cap and lose its end, and only
      // where both clips are longer than half of it.
      //
      // Bounded because a render that stalls inside `pro_video_editor`'s
      // setup stage never settles on its own (hm21/pro_video_editor#201):
      // without the watchdog this key stayed in `_inFlight` for the session,
      // the "rendering transition" overlay never cleared, and the boundary
      // was never retried (#9347). On timeout the failure lands in the catch
      // below like any other, the key is freed, and the next timeline change
      // re-renders it.
      await _renderSlots.acquire(priority: true);
      final String? outputPath;
      try {
        // The timeline may have moved on while this waited for a slot.
        if (attempt.cancelled) return null;
        final taskId = _nativeTaskId(hash);
        attempt.taskId = taskId;
        outputPath = await VideoRenderWatchdog.run(
          render: VideoEditorRenderService.renderVideo(
            clips: [tailClip, headClip],
            aspectRatio: clipA.targetAspectRatio,
            taskId: taskId,
            purpose: .transitionPreview,
          ),
          taskId: taskId,
          cancelTask: VideoEditorRenderService.cancelTask,
          timeout: VideoEditorConstants.previewRenderWatchdogTimeout,
          reason: 'transition seam render timed out',
        );
      } finally {
        _renderSlots.release();
      }
      if (outputPath == null) return null;
      try {
        // Cancelled after the encode finished: nobody plays this seam, and a
        // fresh attempt for the same key may be publishing to the same path.
        if (attempt.cancelled) return null;
        // Publish atomically: outputPath is on the temp filesystem, so it
        // can't be renamed straight to the documents dir (cross-device rename
        // fails). Copy it next to the target, then rename within the
        // documents dir — a same-filesystem rename is atomic, so a crash
        // mid-copy can't leave a truncated file at the deterministic path
        // (only a stray `.tmp`).
        final tempPath = '$persistentPath.tmp';
        await File(outputPath).copy(tempPath);
        await File(tempPath).rename(persistentPath);

        final metadata = await ProVideoEditor.instance.getMetadata(
          EditorVideo.file(persistentPath),
        );
        if (metadata.duration <= Duration.zero) {
          await _deleteQuietly(persistentPath);
          return null;
        }
        // A blended overlap seam is shorter than a hard-cut concatenation
        // (consumed×2). If output ≈ consumed×2 the overlap fell back to a cut.
        Log.info(
          '🎬 Seam rendered: ${transition.type.name} '
          'overlap=${transition.type.isOverlap} '
          'consumed=${consumed.inMilliseconds}ms '
          'blend=${blend.inMilliseconds}ms '
          '→ output=${metadata.duration.inMilliseconds}ms '
          '(hard-cut would be ${(consumed * 2).inMilliseconds}ms)',
          name: 'TransitionSeamRenderService',
          category: .video,
        );
        final seam = TransitionSeam(
          path: persistentPath,
          duration: metadata.duration,
          tailConsumed: tailConsumed,
          headConsumed: headConsumed,
        );
        _cache[key] = seam;
        _version++;
        return seam;
      } finally {
        // The seam now lives at persistentPath (or was rejected), so the
        // render's cache original is dead weight. Nothing else reaps it:
        // `renderVideo` names it `divine_<µs>.mp4` and TempRenderJanitor has
        // no pattern for that prefix, so each seam would leave ~2 MB behind.
        await _deleteQuietly(outputPath);
      }
    } catch (e, stackTrace) {
      Log.error(
        'Transition seam render failed',
        name: 'TransitionSeamRenderService',
        error: e,
        stackTrace: stackTrace,
        category: .video,
      );
      return null;
    }
  }

  /// Loads a previously-rendered seam from [path], or `null` (deleting the
  /// file) when it can't be read or has no duration — e.g. a truncated file
  /// left by a kill mid-write in a prior session. Deleting lets the caller
  /// re-render instead of resolving to the same corrupt file forever.
  Future<TransitionSeam?> _seamFromPersistedFile(
    String path, {
    required Duration tailConsumed,
    required Duration headConsumed,
  }) async {
    try {
      final metadata = await ProVideoEditor.instance.getMetadata(
        EditorVideo.file(path),
      );
      if (metadata.duration <= Duration.zero) {
        await _deleteQuietly(path);
        return null;
      }
      try {
        // The trim in enforceSeamCacheLimit evicts by mtime; touch the file
        // so a seam being actively reused isn't the first eviction candidate.
        File(path).setLastModifiedSync(DateTime.now());
      } on Object {
        // Best-effort LRU touch; reuse must not fail because of it.
      }
      return TransitionSeam(
        path: path,
        duration: metadata.duration,
        tailConsumed: tailConsumed,
        headConsumed: headConsumed,
      );
    } catch (e, stackTrace) {
      Log.warning(
        'Dropping unreadable persisted seam at $path',
        name: 'TransitionSeamRenderService',
        category: .video,
      );
      Log.debug(
        'Persisted seam read failed: $e\n$stackTrace',
        name: 'TransitionSeamRenderService',
        category: .video,
      );
      await _deleteQuietly(path);
      return null;
    }
  }

  Future<void> _deleteQuietly(String path) async {
    try {
      final file = File(path);
      if (file.existsSync()) await file.delete();
    } catch (_) {
      // Best-effort cleanup; a failed delete just re-renders next time.
    }
  }

  /// The wall-clock (playback) span consumed from each side, the actual blend
  /// (overlap or dip) duration, and the transition to apply when rendering the
  /// seam. Everything here is in playback time so the math lines up with the
  /// picker ceiling and the export-side clamp (all keyed on
  /// [DivineVideoClip.playbackDuration] via [transitionConsumedPerSide]);
  /// `_render` converts `consumed` back into each clip's own source time for
  /// trimming.
  ///
  /// For overlaps the blend is always half the consumed span, guaranteeing a
  /// solo lead-in/out on each side (a segment equal to the blend degenerates
  /// into a hard cut).
  @visibleForTesting
  ({Duration consumed, Duration blend, ClipTransition seamTransition})
  computeSeamSpans(
    DivineVideoClip clipA,
    DivineVideoClip clipB,
    ClipTransition transition,
  ) {
    final consumed = transitionConsumedPerSide(
      clipA.playbackDuration,
      clipB.playbackDuration,
      transition,
    );
    if (transition.type.isOverlap) {
      final blend = _half(consumed);
      return (
        consumed: consumed,
        blend: blend,
        seamTransition: transition.copyWith(duration: blend),
      );
    }
    final dip = _min(transition.duration, consumed * 2);
    return (
      consumed: consumed,
      blend: dip,
      seamTransition: transition.duration == dip
          ? transition
          : transition.copyWith(duration: dip),
    );
  }

  /// Clip A trimmed to play only its last [tailLen] of source, which plays for
  /// [playbackLen], carrying the transition.
  ///
  /// A ramped clip with a rendered [body] plays the body's last [playbackLen]
  /// instead. The body holds the ramp's own frames, as the export renders
  /// them; cropping the ramp to the tail would ease a new curve between the
  /// cut's speeds and play that stretch faster or slower than the export.
  /// Without a body the cropped ramp is the closest the seam can get.
  DivineVideoClip _tailClip(
    DivineVideoClip clip,
    Duration tailLen,
    ClipTransition transition, {
    required Duration playbackLen,
    RenderedSpeedClip? body,
  }) {
    if (body != null) {
      final len = _min(playbackLen, body.duration);
      return _bodyClip(
        clip,
        body,
        trimStart: body.duration - len,
      ).copyWith(transition: transition);
    }
    final visibleEnd = clip.duration - clip.trimEnd;
    return clip.copyWith(
      trimStart: visibleEnd - tailLen,
      speedRamp: clip.speedRampBetween(
        clip.trimmedDuration - tailLen,
        clip.trimmedDuration,
      ),
      transition: transition,
      // The canvas draws timeline masks over playback, including seams.
      // Baking a cover here applies it twice and persists a mask that the
      // seam cache deliberately does not track when the mask changes.
      clearMask: true,
    );
  }

  /// Clip B trimmed to play only its first [headLen] of source, which plays
  /// for [playbackLen], with no transition. A ramped clip with a rendered
  /// [body] plays the body's first [playbackLen], see [_tailClip].
  DivineVideoClip _headClip(
    DivineVideoClip clip,
    Duration headLen, {
    required Duration playbackLen,
    RenderedSpeedClip? body,
  }) {
    if (body != null) {
      final len = _min(playbackLen, body.duration);
      return _bodyClip(
        clip,
        body,
        trimStart: Duration.zero,
        trimEnd: body.duration - len,
      ).copyWith(clearTransition: true);
    }
    return clip.copyWith(
      trimEnd: clip.duration - (clip.trimStart + headLen),
      speedRamp: clip.speedRampBetween(Duration.zero, headLen),
      clearTransition: true,
      clearMask: true,
    );
  }

  /// [clip] played from its rendered speed [body]: already trimmed and at the
  /// clip's speeds, so it is trimmed again in playback time and plays at 1×.
  DivineVideoClip _bodyClip(
    DivineVideoClip clip,
    RenderedSpeedClip body, {
    required Duration trimStart,
    Duration trimEnd = Duration.zero,
  }) {
    return clip.copyWith(
      video: EditorVideo.file(body.path),
      duration: body.duration,
      trimStart: trimStart,
      trimEnd: trimEnd,
      sourceStartOffset: Duration.zero,
      minTrimStart: Duration.zero,
      clearPlaybackSpeed: true,
      clearSpeedRamp: true,
      clearMask: true,
      // The seam's ramp body was rendered with motion at source timestamps.
      // Its new playback-time file already carries it.
      keyframes: const [],
    );
  }

  /// Bumped whenever the seam-composition math ([computeSeamSpans] /
  /// [_tailClip] / [_headClip]), the transition that reaches the seam, or the
  /// renderer that turns them into pixels changes — a `pro_video_editor`
  /// upgrade that changes what a seam looks like counts.
  /// It prefixes [_key], so persisted seams rendered by an older algorithm under
  /// `transition_seams/` are no longer key-matched and get re-rendered after an
  /// app upgrade instead of replayed stale (the keyed files live in the
  /// documents dir and survive upgrades).
  ///
  /// v4: seams now render the no-overlap-clamped transition, not the raw one.
  /// v5: pro_video_editor 2.13.1 blends an overlap transition across a
  /// rotation flag that 2.13.0 hard-cut (#9321), so every seam persisted by
  /// 2.13.0 at a mixed-orientation boundary is a stale hard cut.
  /// v6: pro_video_editor 2.13.2 stops concurrent renders on iOS/macOS sharing
  /// one compositor config (#9338), so a seam that 2.13.1 rendered next to
  /// another render can carry that render's crop, filters or overlays.
  /// v7: pro_video_editor 2.14.1–2.15.0 fix an HDR color cast on iOS/macOS and
  /// a dip transition under a letterbox, so an earlier seam can carry either.
  /// v8: pro_video_editor 2.32.0 plays each clip's volume and equalizer in
  /// an overlap blend, where earlier seams played both clips as recorded.
  /// v9: pro_video_editor 2.38.0 keeps the outgoing clip through an overlap
  /// blend on iOS/macOS when its file runs past its last video frame, where
  /// an earlier seam lost it partway through.
  /// v10: seams carry per-source clip motion; the preview no longer moves
  /// their blended texture again, and ramp bodies bake it before retiming.
  /// v11: pro_video_editor 2.67.1 scales and centers both clips of an overlap
  /// blend on iOS/macOS, where an earlier seam drew an incoming clip of
  /// another size unscaled in the top left corner or stretched.
  /// v12: pro_video_editor 2.67.5 fixes an overlap blend on iOS/macOS next to a
  /// clip whose file stores its picture turned: an earlier seam can have lost
  /// that clip, or run a wipe to it in the wrong direction.
  static const _seamCacheVersion = 12;

  String _key(
    DivineVideoClip clipA,
    DivineVideoClip clipB,
    ClipTransition transition,
  ) {
    // The played file path is part of the key: reversing a clip swaps `video`
    // to the physically-reversed file (and any crop/transform re-render swaps
    // it too), so this invalidates the seam even when the trims are symmetric
    // (e.g. an untrimmed clip, where reverse leaves trimStart == trimEnd).
    // `volume`, `equalizer` and `targetAspectRatio` are baked into the
    // rendered seam (audio gain, tone and crop), so changing any of them after
    // caching must re-render — without them a mute/crop change would keep
    // playing the stale seam. `duration` is
    // included because `_tailClip`/`_headClip` read it and it can be trimmed
    // independently of the file (clip_manager caps a clip on add).
    String clipKey(DivineVideoClip c) =>
        '${c.id}:${c.requireVideo.file?.path}:${c.duration.inMicroseconds}:'
        '${c.trimStart.inMicroseconds}:${c.trimEnd.inMicroseconds}:'
        '${c.playbackSpeed ?? 1.0}:${c.volume}:'
        '${c.equalizer.gains.join(',')}:${c.targetAspectRatio.name}'
        // Only a ramped clip adds its points, so every other seam keeps the
        // key it was persisted under.
        '${c.speedRamp == null ? '' : ':${c.speedRamp!.toMap()}'}'
        // Likewise only a clip that blends frames adds it.
        '${c.blendsFrames ? ':blend' : ''}'
        ':motion:${c.keyframes.map((k) => k.toMap()).toList()}';
    // Divine's own transitions all share the type `custom`; their id tells
    // them apart.
    final t =
        '${transition.type.name}${transition.id ?? ''}:'
        '${transition.duration.inMicroseconds}:'
        '${transition.curve.name}:${transition.direction.name}';
    return 'v$_seamCacheVersion|${clipKey(clipA)}|${clipKey(clipB)}|$t';
  }

  Duration _half(Duration d) => Duration(microseconds: d.inMicroseconds ~/ 2);

  Duration _min(Duration a, Duration b) => a < b ? a : b;

  String _hash(String key) => sha256.convert(utf8.encode(key)).toString();

  /// The native task id for one render attempt of the seam hashed as [hash].
  ///
  /// Distinct per attempt on purpose. A retry that restarts a cancelled id
  /// waits in `pro_video_editor`'s job registry until the cancelled pipeline
  /// reports back — and the stalled setup stage the watchdog cancels never
  /// does, so a retry under the same id would hang behind it for good. The
  /// hash stays in the id so a log line still names the seam file it was
  /// rendering.
  String _nativeTaskId(String hash) => 'seam_${hash}_${++_renderAttempts}';

  /// Deterministic on-disk path for a seam, keyed by [hash] (of the cache
  /// key) so the same clip pair + trims + transition reuse the rendered file
  /// across editor sessions (like thumbnails). Files persist for reuse,
  /// bounded on [clear] by [enforceSeamCacheLimit].
  Future<String> _persistentSeamPath(String hash) async {
    final seamDir = await _seamDirectory();
    return '${seamDir.path}/$hash.mp4';
  }

  Future<Directory> _seamDirectory() async {
    final dir = await _documentsDirectoryProvider();
    final seamDir = Directory('${dir.path}/transition_seams');
    if (!seamDir.existsSync()) seamDir.createSync(recursive: true);
    return seamDir;
  }

  /// Drops the in-memory cache (e.g. when the editor closes) and kicks off a
  /// best-effort trim of the persisted seam directory (unawaited so it never
  /// blocks editor teardown). Recent seams survive for cross-session reuse.
  void clear() {
    cancelRendersExcept(const {});
    _cache.clear();
    _version++;
    unawaited(enforceSeamCacheLimit());
  }

  /// Trims the persisted `transition_seams/` directory back under
  /// [_maxSeamCacheBytes], deleting least-recently-modified seams first so the
  /// current project's freshly-rendered seams survive for reuse. Every
  /// distinct trim/transition tweak mints a new seam file, so without this the
  /// directory grows without bound across sessions. Best-effort: never throws.
  ///
  /// I/O is asynchronous — the directory is walked with a `Directory.list()`
  /// stream and files are removed with `File.delete()` so the event loop
  /// yields between entries instead of the whole trim blocking the isolate on
  /// editor teardown. Cheap metadata reads stay synchronous (`statSync`) per
  /// `avoid_slow_async_io`.
  Future<void> enforceSeamCacheLimit() async {
    try {
      final seamDir = await _seamDirectory();
      final entries = <({File file, int size, DateTime modified})>[];
      var total = 0;
      await for (final entity in seamDir.list(followLinks: false)) {
        if (entity is! File) continue;
        final stat = entity.statSync();
        if (stat.type == FileSystemEntityType.notFound) continue;
        total += stat.size;
        entries.add((file: entity, size: stat.size, modified: stat.modified));
      }
      if (total <= _maxSeamCacheBytes) return;

      entries.sort((a, b) => a.modified.compareTo(b.modified));
      for (final entry in entries) {
        if (total <= _maxSeamCacheBytes) break;
        try {
          await entry.file.delete();
          total -= entry.size;
        } on PathNotFoundException {
          // An overlapping trim already removed it; its bytes are off disk
          // either way, so count them to avoid over-evicting newer seams.
          total -= entry.size;
        } on Object {
          // Best-effort; a file we cannot delete is retried on the next close.
        }
      }
    } on Object catch (error) {
      Log.warning(
        'TransitionSeamRenderService: seam cache trim failed: $error',
        name: 'TransitionSeamRenderService',
        category: LogCategory.video,
      );
    }
  }

  /// Seeds the cache directly so [buildSeamAwarePlayerClips] can be exercised
  /// without running the native render pipeline.
  @visibleForTesting
  void cacheSeamForTest(
    DivineVideoClip clipA,
    DivineVideoClip clipB,
    ClipTransition transition,
    TransitionSeam seam,
  ) {
    _cache[_key(clipA, clipB, transition)] = seam;
    _version++;
  }
}

/// Maps positions between the preview player's composite timeline (trimmed clip
/// bodies + spliced seams, shorter than the editor timeline) and the editor
/// timeline (clips at full length). A clip body maps 1:1, or — when a
/// pre-rendered speed body is spliced in — by that file's real duration (which
/// encoder frame-rounding can nudge off `playbackDuration`); each seam maps to
/// the region straddling its clip boundary, compressed only where it blends,
/// so the on-screen transition lines up with the editor playhead and with the
/// export. Identity when neither a seam nor a speed body is spliced.
class SeamTimeline {
  SeamTimeline(
    List<DivineVideoClip> clips,
    TransitionSeamRenderService seams, {
    ClipSpeedRenderService? speedRenders,
  }) {
    final clamped = clampTransitions(clips);
    final n = clips.length;

    // Loop-restart wrap: the wrap-consumed head of the first clip and tail of
    // the last clip live in the blend seam at the loop point, so the display
    // axis (what the timeline draws) excludes them from the clip bodies and
    // appends the seam region at the end — mirroring [buildSeamAwarePlayerClips]
    // and [LoopWrapDisplay] so player, mapping and strips share one axis.
    final wrapTransition = n > 0 ? clamped[clips[n - 1].id] : null;
    final drawnWrap = LoopWrapDisplay.fromClamped(clips, wrapTransition);
    final wrapSeam = wrapTransition != null && drawnWrap.isActive
        ? seams.cached(clips[n - 1], clips[0], wrapTransition)
        : null;
    // While the clips play whole in place of a wrap that takes all of them,
    // they map without it and are then fitted onto the display axis.
    final wrapDeferred = _defersLoopWrap(
      clips,
      clamped,
      seams,
      wrap: drawnWrap,
      wrapSeam: wrapSeam,
      speedRenders: speedRenders,
    );
    final playedWrap = wrapDeferred ? LoopWrapDisplay.none : drawnWrap;
    final wrapHeadPb = !playedWrap.isActive
        ? Duration.zero
        : wrapSeam != null
        ? _minDur(
            clips[0].headPlaybackSpan(wrapSeam.headConsumed),
            playedWrap.headConsumed,
          )
        : playedWrap.headConsumed;
    final wrapTailPb = !playedWrap.isActive
        ? Duration.zero
        : wrapSeam != null
        ? clips[n - 1].tailPlaybackSpan(wrapSeam.tailConsumed)
        : playedWrap.tailConsumed;

    var composite = Duration.zero;
    var editor = Duration.zero; // start of the current clip on the editor line
    // Last editor position handed to a segment. Clamping each segment's editor
    // extent to this cursor keeps the axis non-decreasing; it is a no-op
    // whenever clips aren't over-consumed (which the clamp also prevents).
    var editorCursor = Duration.zero;
    for (var i = 0; i < n; i++) {
      final clip = clips[i];
      // The wrap-consumed head/tail is cut from the clip's display span, not
      // offset within it — the axis itself starts at the shifted content.
      var clipDuration = clip.playbackDuration;
      if (i == 0) clipDuration -= wrapHeadPb;
      if (i == n - 1) clipDuration -= wrapTailPb;
      if (clipDuration.isNegative) clipDuration = Duration.zero;

      var headPb = Duration.zero;
      final prevTransition = i > 0 ? clamped[clips[i - 1].id] : null;
      if (prevTransition != null) {
        final seam = seams.cached(clips[i - 1], clip, prevTransition);
        if (seam != null) {
          headPb = clip.headPlaybackSpan(seam.headConsumed);
        }
      }

      TransitionSeam? outgoing;
      var tailPb = Duration.zero;
      var outgoingBlend = Duration.zero;
      final transition = clamped[clip.id];
      if (i + 1 < n && transition != null) {
        outgoing = seams.cached(clip, clips[i + 1], transition);
        if (outgoing != null) {
          tailPb = clip.tailPlaybackSpan(outgoing.tailConsumed);
          if (transition.type.isOverlap) outgoingBlend = transition.duration;
        }
      }

      final bodyEditorStart = editor + headPb;
      final bodyEditorEnd = editor + clipDuration - tailPb;
      if (bodyEditorEnd > bodyEditorStart) {
        final editorStart = _maxDur(bodyEditorStart, editorCursor);
        final editorEnd = _maxDur(bodyEditorEnd, editorStart);
        // A spliced speed body plays its pre-rendered file, whose real duration
        // can differ from playbackDuration by encoder frame-rounding. Use that
        // real duration as the composite span (as seams use seam.duration) so
        // the player↔editor mapping stays accurate. The gate matches
        // buildSeamAwarePlayerClips: the full rendered file is only used when
        // neither an interior seam nor the loop wrap consumes this clip.
        final wrapConsumed =
            (i == 0 && wrapHeadPb > Duration.zero) ||
            (i == n - 1 && wrapTailPb > Duration.zero);
        final rendered =
            !wrapConsumed && headPb == Duration.zero && tailPb == Duration.zero
            ? speedRenders?.cached(clip)
            : null;
        final bodyComposite =
            rendered?.duration ?? (bodyEditorEnd - bodyEditorStart);
        _segments.add(
          _Segment(
            composite,
            composite + bodyComposite,
            editorStart,
            editorEnd,
          ),
        );
        composite += bodyComposite;
        editorCursor = editorEnd;
      }

      if (outgoing != null) {
        final boundary = editor + clipDuration;
        final nextHeadPb = clips[i + 1].headPlaybackSpan(
          outgoing.headConsumed,
        );
        final editorStart = _maxDur(boundary - tailPb, editorCursor);
        final editorEnd = _maxDur(boundary + nextHeadPb, editorStart);
        _addSeam(
          composite,
          outgoing.duration,
          editorStart,
          editorEnd,
          boundary: boundary,
          blend: outgoingBlend,
        );
        composite += outgoing.duration;
        editorCursor = editorEnd;
      }

      editor += clipDuration;
    }

    // The wrap seam plays last, previewing the restart blend. On the display
    // axis it occupies the seam region the timeline draws after the last clip
    // ([LoopWrapDisplay.seamDuration]); until the seam file lands, playback
    // simply ends at the bodies' end and the region stays unmapped.
    if (wrapSeam != null) {
      final playedSeamDuration = _playedWrapSeamDuration(
        clips[0],
        wrapSeam,
        playedWrap,
      );
      final editorStart = _maxDur(editor, editorCursor);
      _segments.add(
        _Segment(
          composite,
          composite + playedSeamDuration,
          editorStart,
          editorStart + playedWrap.seamDuration,
          isSeam: true,
        ),
      );
    }

    if (wrapDeferred) _fitEditorAxis(drawnWrap.displayTotal(clips));
  }

  final List<_Segment> _segments = [];

  /// Maps a rendered seam that plays [seamDuration] from [composite] in place
  /// of the editor span from [editorStart] to [editorEnd] around [boundary].
  ///
  /// An overlap seam holds an unblended lead-in, the [blend] and an unblended
  /// lead-out. Like the export ([TransitionTimelineMap]), only the blend is
  /// compressed: the editor's `2×blend` around the boundary plays in
  /// `blend`, while the lead-in and lead-out play 1:1. Mapping the whole seam
  /// linearly instead put the preview up to half a blend off the export
  /// around every overlap. A dip (no [blend]), or a seam whose length doesn't
  /// leave room for both leads, maps linearly.
  void _addSeam(
    Duration composite,
    Duration seamDuration,
    Duration editorStart,
    Duration editorEnd, {
    required Duration boundary,
    required Duration blend,
  }) {
    final blendStart = boundary - blend;
    final blendEnd = boundary + blend;
    final leadIn = blendStart - editorStart;
    final leadOut = editorEnd - blendEnd;
    // What the encoder's frame rounding leaves of the seam falls to the blend.
    final playedBlend = seamDuration - leadIn - leadOut;
    if (blend <= Duration.zero ||
        leadIn.isNegative ||
        leadOut.isNegative ||
        playedBlend <= Duration.zero) {
      _segments.add(
        _Segment(
          composite,
          composite + seamDuration,
          editorStart,
          editorEnd,
          isSeam: true,
        ),
      );
      return;
    }
    final blendComposite = composite + leadIn;
    final leadOutComposite = blendComposite + playedBlend;
    _segments.addAll([
      _Segment(
        composite,
        blendComposite,
        editorStart,
        blendStart,
        isSeam: true,
      ),
      _Segment(
        blendComposite,
        leadOutComposite,
        blendStart,
        blendEnd,
        isSeam: true,
      ),
      _Segment(
        leadOutComposite,
        composite + seamDuration,
        blendEnd,
        editorEnd,
        isSeam: true,
      ),
    ]);
  }

  /// Scales the editor side of the segments so they end at [axis].
  ///
  /// The strip keeps drawing a deferred wrap's display axis, which an overlap
  /// transition makes shorter than the whole clips the player plays meanwhile
  /// (a dip leaves it equal). Mapped 1:1, the playhead would run past the
  /// strip's end and the end of the clips could not be scrubbed to.
  void _fitEditorAxis(Duration axis) {
    if (_segments.isEmpty) return;
    final played = _segments.last.editorEnd.inMicroseconds;
    if (played <= 0) return;
    final scale = axis.inMicroseconds / played;
    Duration fit(Duration editor) =>
        Duration(microseconds: (editor.inMicroseconds * scale).round());
    for (var i = 0; i < _segments.length; i++) {
      final segment = _segments[i];
      _segments[i] = _Segment(
        segment.compositeStart,
        segment.compositeEnd,
        fit(segment.editorStart),
        fit(segment.editorEnd),
        isSeam: segment.isSeam,
      );
    }
  }

  /// True when at least one seam compresses the timeline (otherwise both
  /// directions are the identity).
  bool get hasSeams =>
      _segments.any((s) => s.compositeDuration != s.editorDuration);

  /// Composite (player) position → editor timeline position.
  Duration compositeToTimeline(Duration composite) =>
      _map(composite, fromComposite: true);

  /// Editor timeline position → composite (player) position.
  Duration timelineToComposite(Duration timeline) =>
      _map(timeline, fromComposite: false);

  /// Whether the picture at [timeline] is a rendered transition. Its motion
  /// is already baked per source clip, before the pictures are blended.
  bool isSeamAt(Duration timeline) => _segments.any(
    (segment) =>
        segment.isSeam &&
        timeline >= segment.editorStart &&
        timeline < segment.editorEnd,
  );

  /// Where on the editor timeline rendered transitions play, in order; the
  /// lead-in, blend and lead-out of one transition make one window.
  List<({Duration start, Duration end})> get seamWindows {
    final windows = <({Duration start, Duration end})>[];
    for (final segment in _segments) {
      if (!segment.isSeam) continue;
      if (windows.isNotEmpty && windows.last.end == segment.editorStart) {
        final last = windows.removeLast();
        windows.add((start: last.start, end: segment.editorEnd));
      } else {
        windows.add((start: segment.editorStart, end: segment.editorEnd));
      }
    }
    return windows;
  }

  Duration _map(Duration value, {required bool fromComposite}) {
    if (_segments.isEmpty) return value;
    final clamped = value < Duration.zero ? Duration.zero : value;
    for (var i = 0; i < _segments.length; i++) {
      final seg = _segments[i];
      final fromStart = fromComposite ? seg.compositeStart : seg.editorStart;
      final fromEnd = fromComposite ? seg.compositeEnd : seg.editorEnd;
      final toStart = fromComposite ? seg.editorStart : seg.compositeStart;
      final toEnd = fromComposite ? seg.editorEnd : seg.compositeEnd;
      final isLast = i == _segments.length - 1;
      if (clamped < fromEnd || isLast) {
        final span = fromEnd - fromStart;
        if (span <= Duration.zero) return toStart;
        // Clamp to the segment: a query below the first segment's start (the
        // loop wrap consumes the first clip's head, so editor 0 falls before the
        // first body segment) must map to the segment start, never extrapolate
        // to a negative position that would freeze the player on seek.
        final frac =
            ((clamped - fromStart).inMicroseconds / span.inMicroseconds).clamp(
              0.0,
              1.0,
            );
        return toStart +
            Duration(
              microseconds: (frac * (toEnd - toStart).inMicroseconds).round(),
            );
      }
    }
    return _segments.last.editorEnd;
  }
}

class _Segment {
  const _Segment(
    this.compositeStart,
    this.compositeEnd,
    this.editorStart,
    this.editorEnd, {
    this.isSeam = false,
  });

  final Duration compositeStart;
  final Duration compositeEnd;
  final Duration editorStart;
  final Duration editorEnd;
  final bool isSeam;

  Duration get compositeDuration => compositeEnd - compositeStart;
  Duration get editorDuration => editorEnd - editorStart;
}

Duration _maxDur(Duration a, Duration b) => a > b ? a : b;

Duration _minDur(Duration a, Duration b) => a < b ? a : b;

/// Builds the preview player's clip list for [clips], splicing in any
/// already-rendered transition seams. Each clip plays only its body (minus the
/// tail/head consumed by adjacent rendered seams), with the seam clip inserted
/// between neighbours. Transitions whose seam is not rendered yet simply play
/// as a hard cut until the seam arrives.
///
/// Transitions are taken from [clampTransitions] so the
/// preview consumes exactly what the export will, and a clip touched by
/// transitions on both sides is split between them rather than replayed.
///
/// When [speedRenders] is provided, a clip that runs at a non-1× speed and is
/// **not** consumed by an adjacent seam plays its pre-rendered normal-rate file
/// (speed baked in) at 1× instead of retiming live — smoother on both
/// platforms. Until that render lands (or for a seam-consumed clip) it falls
/// back to live per-clip retiming, so playback is never blocked on a render.
///
/// When [owners] is given it receives, per returned clip, the id of the
/// editor clip that clip plays — null for a seam, whose blended sound is
/// rendered in at the volumes of both sides.
///
/// Never empty while a clip has a file to play: a loop-restart wrap that would
/// take every frame before its seam renders is deferred (see
/// [_defersLoopWrap]).
List<player.VideoClip> buildSeamAwarePlayerClips(
  List<DivineVideoClip> clips,
  TransitionSeamRenderService seams, {
  ClipSpeedRenderService? speedRenders,
  List<String?>? owners,
}) {
  final clamped = clampTransitions(clips);
  final n = clips.length;

  // The last clip's transition is the loop-restart wrap: its rendered seam
  // blends the last clip's tail into the first clip's head. That head and tail
  // are consumed *eagerly* — even before the seam file lands — so the display
  // axis (timeline strips shortened by [LoopWrapDisplay]) never shifts under
  // the playhead; the seam is appended once rendered and the loop then restarts
  // seamlessly through the blend, exactly matching the export.
  final wrapTransition = n > 0 ? clamped[clips[n - 1].id] : null;
  final drawnWrap = LoopWrapDisplay.fromClamped(clips, wrapTransition);
  final wrapSeam = wrapTransition != null && drawnWrap.isActive
      ? seams.cached(clips[n - 1], clips[0], wrapTransition)
      : null;
  final wrapDeferred = _defersLoopWrap(
    clips,
    clamped,
    seams,
    wrap: drawnWrap,
    wrapSeam: wrapSeam,
    speedRenders: speedRenders,
  );

  return _seamAwarePlayerClips(
    clips,
    clamped,
    seams,
    playedWrap: wrapDeferred ? LoopWrapDisplay.none : drawnWrap,
    wrapSeam: wrapSeam,
    speedRenders: speedRenders,
    owners: owners,
  );
}

/// Whether the preview plays [clips] whole until the seam of the loop-restart
/// [wrap] renders.
///
/// The wrap takes the first clip's head and the last clip's tail before its
/// seam lands, which keeps the display axis still. But it can take every
/// frame: a 2s fade-to-black dip takes 1s from each end, all of a 2s clip. With no
/// seam to play either, the player would get no clips at all, and
/// `DivineVideoPlayerController.setClips` rejects an empty list. The clips
/// then play whole, with a hard cut at the loop point like an unrendered
/// transition between two clips, until a seam render succeeds; a failed render
/// is retried on the next timeline change.
///
/// [buildSeamAwarePlayerClips] and [SeamTimeline] both ask this, so the player
/// and the position mapping make the same call.
bool _defersLoopWrap(
  List<DivineVideoClip> clips,
  Map<String, ClipTransition?> clamped,
  TransitionSeamRenderService seams, {
  required LoopWrapDisplay wrap,
  required TransitionSeam? wrapSeam,
  ClipSpeedRenderService? speedRenders,
}) =>
    wrap.isActive &&
    wrapSeam == null &&
    _seamAwarePlayerClips(
      clips,
      clamped,
      seams,
      playedWrap: wrap,
      wrapSeam: null,
      speedRenders: speedRenders,
    ).isEmpty;

/// [buildSeamAwarePlayerClips] with the loop-restart wrap already decided.
List<player.VideoClip> _seamAwarePlayerClips(
  List<DivineVideoClip> clips,
  Map<String, ClipTransition?> clamped,
  TransitionSeamRenderService seams, {
  required LoopWrapDisplay playedWrap,
  required TransitionSeam? wrapSeam,
  ClipSpeedRenderService? speedRenders,
  List<String?>? owners,
}) {
  final n = clips.length;
  final result = <player.VideoClip>[];
  for (var i = 0; i < n; i++) {
    final clip = clips[i];

    var headConsumed = Duration.zero;
    final prevTransition = i > 0 ? clamped[clips[i - 1].id] : null;
    if (prevTransition != null) {
      headConsumed =
          seams.cached(clips[i - 1], clip, prevTransition)?.headConsumed ??
          Duration.zero;
    }
    if (i == 0 && playedWrap.isActive) {
      final displayHead = clip.headSourceSpan(playedWrap.headConsumed);
      headConsumed += wrapSeam != null
          ? _minDur(wrapSeam.headConsumed, displayHead)
          : displayHead;
    }

    TransitionSeam? outgoingSeam;
    var tailConsumed = Duration.zero;
    final transition = clamped[clip.id];
    if (i + 1 < n && transition != null) {
      outgoingSeam = seams.cached(clip, clips[i + 1], transition);
      tailConsumed = outgoingSeam?.tailConsumed ?? Duration.zero;
    }
    if (i == n - 1 && playedWrap.isActive) {
      tailConsumed +=
          wrapSeam?.tailConsumed ??
          clip.tailSourceSpan(playedWrap.tailConsumed);
    }

    final bodyStart = clip.trimStart + headConsumed;
    final bodyEnd = clip.duration - clip.trimEnd - tailConsumed;
    if (bodyEnd > bodyStart) {
      // A pre-rendered normal-rate body is only used when no seam consumes part
      // of this clip — the rendered file spans the full trimmed body, so a
      // partial seam trim can't be expressed against it. Seam-consumed clips
      // therefore stay on live retiming. The exception is a speed ramp, which
      // live retiming can only approximate: it plays the stretch of its body
      // the seams leave, measured in the body's own (playback) time.
      final unconsumed =
          headConsumed == Duration.zero && tailConsumed == Duration.zero;
      final rendered = unconsumed || clip.speedRamp != null
          ? speedRenders?.cached(clip)
          : null;
      final body = rendered != null
          ? player.VideoClip.file(
              rendered.path,
              start: unconsumed
                  ? Duration.zero
                  : clip.headPlaybackSpan(headConsumed),
              end: unconsumed
                  ? null
                  : clip.playbackDuration - clip.tailPlaybackSpan(tailConsumed),
              volume: clip.volume,
              equalizer: clip.equalizer.toPlayerEqualizer(),
            )
          : clip.toPlayerVideoClip(start: bodyStart, end: bodyEnd);
      if (body != null) {
        result.add(body);
        owners?.add(clip.id);
      }
    }

    if (outgoingSeam != null) {
      result.add(player.VideoClip.file(outgoingSeam.path));
      owners?.add(null);
    }
  }

  if (wrapSeam != null) {
    final playedEnd = _playedWrapSeamDuration(
      clips[0],
      wrapSeam,
      playedWrap,
    );
    result.add(
      player.VideoClip.file(
        wrapSeam.path,
        end: playedEnd < wrapSeam.duration ? playedEnd : null,
      ),
    );
    owners?.add(null);
  }
  return result;
}

/// How much of [wrapSeam] plays at the loop point.
///
/// Overlap seams are encoded with an unblended lead-out from the first clip's
/// head (`2×blend` consumed vs the `1×blend` the export moves to the loop
/// point). Playing that lead-out at the end shifts every preview frame earlier
/// than the export by one blend, so the preview trims it off the wrap seam and
/// starts the first clip directly at [LoopWrapDisplay.headConsumed] instead.
Duration _playedWrapSeamDuration(
  DivineVideoClip firstClip,
  TransitionSeam wrapSeam,
  LoopWrapDisplay playedWrap,
) {
  final encodedHeadPb = firstClip.headPlaybackSpan(wrapSeam.headConsumed);
  final leadOutPb = encodedHeadPb - playedWrap.headConsumed;
  if (leadOutPb <= Duration.zero || wrapSeam.duration <= leadOutPb) {
    return wrapSeam.duration;
  }
  return wrapSeam.duration - leadOutPb;
}

/// One render attempt of a seam, cancellable by
/// [TransitionSeamRenderService.cancelRendersExcept].
class _SeamRenderAttempt {
  /// Set once the timeline stopped needing this seam.
  bool cancelled = false;

  /// The native task id, once the attempt got a slot and started encoding.
  String? taskId;
}
