// ABOUTME: Pre-renders a clip's trimmed body at its speed or speed ramp into a
// ABOUTME: plain normal-rate file so the preview plays it at 1× instead of retiming live.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/video_editor/render_slot_pool.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_editor/video_render_watchdog.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show
        EditorVideo,
        ProVideoEditor,
        RenderCanceledException,
        VideoRenderData,
        VideoSegment,
        VideoSpeedRamp;
import 'package:unified_logger/unified_logger.dart';

/// A clip body rendered to a plain, normal-rate file with its
/// [DivineVideoClip.playbackSpeed] or [DivineVideoClip.speedRamp] baked in, so
/// the preview plays it at 1× (no live retiming — smoother on both Android and
/// iOS). A speed ramp can only reach the preview this way: the player retimes
/// a clip at one speed only.
class RenderedSpeedClip {
  const RenderedSpeedClip({required this.path, required this.duration});

  /// Path to the rendered normal-rate video.
  final String path;

  /// Playback duration of the rendered file (≈ the clip's `playbackDuration`).
  final Duration duration;
}

/// Renders and caches per-clip speed bodies. Cache keys include the clip's
/// file, trims and speed, so a trim/speed change naturally misses the cache and
/// re-renders; the preview keeps playing the live-retimed clip until the new
/// file lands.
///
/// Mirrors [TransitionSeamRenderService]: the preview plays the live-retimed
/// clip instantly (no wait), this renders the smooth normal-rate file in the
/// background, and the canvas swaps it in when ready. Volume is **not** baked in
/// (the player applies it per clip), so a mute toggle never re-renders.
class ClipSpeedRenderService {
  /// [renderSlots] caps concurrent native renders; pass a pool shared with the
  /// seam renderer so the two together stay under the encoder's ceiling.
  ClipSpeedRenderService({RenderSlotPool? renderSlots})
    : _renderSlots = renderSlots ?? RenderSlotPool();

  /// The canvas asks for a render per non-1× clip on every timeline change, so
  /// a 28-clip draft would otherwise open 28 export sessions at once — see
  /// [RenderSlotPool] for why that stalls the encoder.
  final RenderSlotPool _renderSlots;

  final _cache = <String, RenderedSpeedClip>{};
  final _inFlight = <String, Future<RenderedSpeedClip?>>{};

  /// Bumped by [clear] and [cancelRenders]; a render started under an older
  /// generation discards its result.
  int _generation = 0;

  /// Native task ids of the renders encoding right now, so [cancelRenders]
  /// can stop them.
  final _runningTaskIds = <String>{};

  /// Process-wide count of native speed renders started, so every attempt
  /// gets a task id of its own — see [_nativeTaskId].
  static int _renderAttempts = 0;

  /// True while a speed body for this clip is being rendered.
  bool isRendering(DivineVideoClip clip) => _inFlight.containsKey(_key(clip));

  /// The already-rendered speed body for [clip], or `null` if it is not rendered
  /// yet or the clip plays at 1×. Never triggers a render.
  RenderedSpeedClip? cached(DivineVideoClip clip) {
    if (!_needsRender(clip)) return null;
    return _cachedLive(_key(clip));
  }

  /// Returns the cached body for [key], promoting it to most-recently-used so
  /// the bounded LRU eviction ([_evictOverflow]) never drops a body that is
  /// still in use.
  RenderedSpeedClip? _cachedLive(String key) {
    final entry = _cache.remove(key);
    if (entry == null) return null;
    _cache[key] = entry;
    return entry;
  }

  /// Renders (or returns the cached / in-flight) normal-rate body for [clip].
  /// Returns `null` when the clip plays at 1× (nothing to render) or on failure.
  /// [bakeKeyframes] makes a separate body for transition seams: their two
  /// pictures must move independently before blending. Normal preview bodies
  /// stay unmoved so live gestures can place them without another encode.
  Future<RenderedSpeedClip?> render(
    DivineVideoClip clip, {
    bool bakeKeyframes = false,
  }) {
    if (!_needsRender(clip)) return Future<RenderedSpeedClip?>.value();
    final key =
        _key(clip) +
        (bakeKeyframes && clip.keyframes.isNotEmpty
            ? ':motion:${jsonEncode(clip.keyframes.map((k) => k.toMap()).toList())}'
            : '');
    final cached = _cachedLive(key);
    if (cached != null) return Future<RenderedSpeedClip?>.value(cached);
    final inFlight = _inFlight[key];
    if (inFlight != null) return inFlight;
    late final Future<RenderedSpeedClip?> render;
    render = _renderAndClear(
      clip,
      key,
      () => render,
      bakeKeyframes: bakeKeyframes,
    );
    _inFlight[key] = render;
    return render;
  }

  Future<RenderedSpeedClip?> _renderAndClear(
    DivineVideoClip clip,
    String key,
    Future<RenderedSpeedClip?> Function() currentRender, {
    required bool bakeKeyframes,
  }) async {
    try {
      return await _render(clip, key, bakeKeyframes: bakeKeyframes);
    } finally {
      if (identical(_inFlight[key], currentRender())) {
        final _ = _inFlight.remove(key);
      }
    }
  }

  bool _needsRender(DivineVideoClip clip) {
    final speed = clip.playbackSpeed ?? 1.0;
    return (clip.speedRamp != null || (speed > 0 && speed != 1.0)) &&
        clip.video?.file != null;
  }

  Future<RenderedSpeedClip?> _render(
    DivineVideoClip clip,
    String key, {
    required bool bakeKeyframes,
  }) async {
    // Reachable only via [render], which gates on [_needsRender] (video
    // non-null). Re-checked here so the type is provably non-null below.
    final video = clip.video;
    if (video == null) return null;
    final renderGeneration = _generation;
    String? tempOutput;
    String? tempPath;
    String? cachePath;
    try {
      // Wait for a still-processing recording to finish before rendering.
      await clip.processingCompleter?.future;

      final hash = sha256.convert(utf8.encode(key)).toString();
      cachePath = await _cachePath(hash);
      if (_isStale(renderGeneration)) return null;

      // Reuse a file rendered earlier in this temp-cache lifetime; a truncated
      // file left by a kill mid-write is detected and dropped so it re-renders.
      if (File(cachePath).existsSync()) {
        final existing = await _fromPersistedFile(cachePath);
        if (existing != null) {
          if (_isStale(renderGeneration)) {
            await _deleteQuietly(existing.path);
            return null;
          }
          _store(key, existing);
          return existing;
        }
      }

      final tempDir = await getTemporaryDirectory();
      tempOutput =
          '${tempDir.path}/speed_${DateTime.now().microsecondsSinceEpoch}.mp4';

      // Render only the trimmed body at the target speed, with no crop/transform
      // — the preview player crops the texture itself, exactly as it does for
      // the raw live-retimed clip, so nothing is double-cropped.
      await _renderSlots.acquire();
      String? taskId;
      try {
        // The editor may have closed, or this clip may have been edited again,
        // while the request waited for a slot. Bailing here keeps a queued
        // backlog from encoding bodies nobody will play — the case that kept
        // the encoder busy for ~20s after the editor was torn down.
        if (_isStale(renderGeneration)) return null;
        // Bounded while it holds the slot: a render that stalls inside
        // `pro_video_editor`'s setup stage never settles on its own
        // (hm21/pro_video_editor#201), and an unbounded await here kept one of
        // the shared render slots for the rest of the session
        // (#9347). The timeout throws through `finally`, which hands the slot
        // on, and the outer catch drops the key so the clip is retried on the
        // next timeline change.
        taskId = _nativeTaskId(hash);
        _runningTaskIds.add(taskId);
        await VideoRenderWatchdog.run(
          render: VideoEditorRenderService.renderNativeVideoToFile(
            tempOutput,
            VideoRenderData(
              id: taskId,
              videoSegments: [
                VideoSegment(
                  video: video,
                  startTime: clip.trimStart == Duration.zero
                      ? null
                      : clip.trimStart,
                  endTime: clip.trimStart + clip.trimmedDuration,
                  playbackSpeed: clip.playbackSpeed,
                  speedRamp: clip.speedRamp,
                  frameBlending: clip.blendsFrames,
                  keyframes: bakeKeyframes ? clip.keyframes : const [],
                ),
              ],
              shouldOptimizeForNetworkUse: true,
            ),
            purpose: .speedPreview,
          ),
          taskId: taskId,
          cancelTask: VideoEditorRenderService.cancelTask,
          timeout: VideoEditorConstants.previewRenderWatchdogTimeout,
          reason: 'clip speed render timed out',
        );
      } finally {
        if (taskId != null) _runningTaskIds.remove(taskId);
        _renderSlots.release();
      }
      if (_isStale(renderGeneration)) {
        await _deleteQuietly(tempOutput);
        return null;
      }

      // Publish atomically within the temp cache (temp→copy→rename) so a
      // crash mid-copy can only leave a stray `.tmp`, never a truncated keyed
      // file that would resolve to a corrupt render forever.
      tempPath = '$cachePath.tmp';
      File(cachePath).parent.createSync(recursive: true);
      await File(tempOutput).copy(tempPath);
      await File(tempPath).rename(cachePath);
      await _deleteQuietly(tempOutput);
      if (_isStale(renderGeneration)) {
        await _deleteQuietly(cachePath);
        await _deleteEmptyParent(cachePath);
        return null;
      }

      final rendered = await _fromPersistedFile(cachePath);
      if (rendered == null) return null;
      if (_isStale(renderGeneration)) {
        await _deleteQuietly(rendered.path);
        await _deleteEmptyParent(rendered.path);
        return null;
      }
      _store(key, rendered);
      Log.info(
        '🎬 Speed body rendered: ${clip.id} '
        '@${clip.speedRamp ?? '${clip.playbackSpeed}×'} '
        '→ ${rendered.duration.inMilliseconds}ms',
        name: 'ClipSpeedRenderService',
        category: LogCategory.video,
      );
      return rendered;
    } on RenderCanceledException {
      // The native task was cancelled, e.g. by [cancelRenders]; nothing failed.
      return null;
    } catch (e, stackTrace) {
      Log.error(
        'Clip speed render failed',
        name: 'ClipSpeedRenderService',
        error: e,
        stackTrace: stackTrace,
        category: LogCategory.video,
      );
      return null;
    } finally {
      // tempOutput and tempPath are always intermediate scratch files: on the
      // success path they've already been consumed (deleted / renamed away), so
      // deleting them again is a no-op — but if the native render or the publish
      // threw while not stale, this is what stops the scratch file leaking.
      if (tempOutput != null) await _deleteQuietly(tempOutput);
      if (tempPath != null) await _deleteQuietly(tempPath);
      if (_isStale(renderGeneration) && cachePath != null) {
        await _deleteEmptyParent(cachePath);
      }
    }
  }

  bool _isStale(int renderGeneration) => renderGeneration != _generation;

  /// Loads a previously-rendered file from [path], or `null` (deleting it) when
  /// it can't be read or has no duration — e.g. a truncated file from a kill
  /// mid-write. Deleting lets the caller re-render instead of resolving to the
  /// same corrupt file forever.
  Future<RenderedSpeedClip?> _fromPersistedFile(String path) async {
    try {
      final metadata = await ProVideoEditor.instance.getMetadata(
        EditorVideo.file(path),
      );
      if (metadata.duration <= Duration.zero) {
        await _deleteQuietly(path);
        return null;
      }
      return RenderedSpeedClip(path: path, duration: metadata.duration);
    } catch (e, stackTrace) {
      Log.warning(
        'Dropping unreadable rendered speed clip at $path',
        name: 'ClipSpeedRenderService',
        category: LogCategory.video,
      );
      Log.debug(
        'Rendered speed clip read failed: $e\n$stackTrace',
        name: 'ClipSpeedRenderService',
        category: LogCategory.video,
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

  Future<void> _deleteEmptyParent(String path) async {
    try {
      final parent = File(path).parent;
      if (parent.existsSync() && parent.listSync().isEmpty) {
        await parent.delete();
      }
    } catch (_) {
      // Best-effort cleanup; temp cache can be reaped by the OS later.
    }
  }

  void _deleteCachedFilesSync(Iterable<RenderedSpeedClip> clips) {
    final parents = <String>{};
    for (final clip in clips) {
      parents.add(File(clip.path).parent.path);
      try {
        final file = File(clip.path);
        if (file.existsSync()) file.deleteSync();
      } catch (_) {
        // Best-effort cleanup; temp cache can be reaped by the OS later.
      }
      try {
        final tempFile = File('${clip.path}.tmp');
        if (tempFile.existsSync()) tempFile.deleteSync();
      } catch (_) {
        // Best-effort cleanup; temp cache can be reaped by the OS later.
      }
    }
    for (final parent in parents) {
      try {
        final dir = Directory(parent);
        if (dir.existsSync() && dir.listSync().isEmpty) {
          dir.deleteSync();
        }
      } catch (_) {
        // Best-effort cleanup; temp cache can be reaped by the OS later.
      }
    }
  }

  static const _maxCachedFiles = 32;

  /// Publishes [rendered] for [key] as the most-recently-used entry and evicts
  /// the least-recently-used bodies once the cache exceeds [_maxCachedFiles].
  /// Eviction removes the map entry **and** its file together, so the in-memory
  /// cache and the on-disk files stay in lockstep and a later lookup can never
  /// resolve to an evicted file.
  void _store(String key, RenderedSpeedClip rendered) {
    _cache.remove(key);
    _cache[key] = rendered;
    _evictOverflow();
  }

  void _evictOverflow() {
    while (_cache.length > _maxCachedFiles) {
      final oldestKey = _cache.keys.first;
      final evicted = _cache.remove(oldestKey);
      if (evicted != null) _deleteCachedFilesSync([evicted]);
    }
  }

  /// Bumped whenever the render inputs baked into the file change shape, or a
  /// `pro_video_editor` upgrade changes what a body looks like, so files
  /// rendered by an older algorithm are re-rendered after an app upgrade
  /// instead of replayed stale if the OS keeps temp cache files around.
  ///
  /// v2: pro_video_editor 2.13.2 stops concurrent renders on iOS/macOS sharing
  /// one compositor config (#9338), so a body that 2.13.1 rendered next to
  /// another render can carry that render's crop, filters or overlays.
  /// v3: pro_video_editor 2.14.1 fixes an HDR color cast on iOS/macOS, so a
  /// body rendered from an HDR clip by an earlier build carries it.
  static const _cacheVersion = 3;

  /// Keyed by what the render actually bakes in — source file, trims, speed
  /// or speed ramp, and whether it blends frames — and deliberately **not** by
  /// [DivineVideoClip.id]. Duplicating a clip, splitting one and undoing the
  /// split, or reopening a draft all mint fresh ids for byte-identical bodies;
  /// keying on the id re-encoded every one of them. Two clips that agree on
  /// all of these produce the same file, so they can share a single render.
  String _key(DivineVideoClip clip) =>
      'v$_cacheVersion|${clip.video?.file?.path}:'
      '${clip.duration.inMicroseconds}:${clip.trimStart.inMicroseconds}:'
      '${clip.trimEnd.inMicroseconds}:${clip.playbackSpeed ?? 1.0}'
      '${_rampKey(clip.speedRamp)}'
      // Only a blended body adds it, so every other key stays as it was.
      '${clip.blendsFrames ? ':blend' : ''}';

  /// The ramp as it serializes, empty without one, so every key of a clip at
  /// a constant speed stays as it was. Its points alone are not enough: a
  /// cropped ramp also carries the stretch of its original ramp it plays.
  static String _rampKey(VideoSpeedRamp? ramp) =>
      ramp == null ? '' : ':${jsonEncode(ramp.toMap())}';

  /// The native task id for one render attempt of the body hashed as [hash].
  ///
  /// Distinct per attempt on purpose. A retry that restarts a cancelled id
  /// waits in `pro_video_editor`'s job registry until the cancelled pipeline
  /// reports back — and the stalled setup stage the watchdog cancels never
  /// does, so a retry under the same id would hang behind it for good. The
  /// hash stays in the id so a log line still names the body it was
  /// rendering.
  String _nativeTaskId(String hash) => 'speed_${hash}_${++_renderAttempts}';

  /// Deterministic on-disk path for a rendered body, keyed by [hash] so the same
  /// clip + trims + speed can reuse a temp-cache file while it remains valid.
  Future<String> _cachePath(String hash) async {
    final dir = await getTemporaryDirectory();
    final speedDir = Directory('${dir.path}/speed_clips');
    if (!speedDir.existsSync()) speedDir.createSync(recursive: true);
    return '${speedDir.path}/$hash.mp4';
  }

  /// Drops the in-memory cache (e.g. when the editor closes) and deletes the
  /// derived speed files it owns. In-flight renders are generation-invalidated
  /// so a late native completion cleans itself up instead of repopulating disk.
  void clear() {
    _generation++;
    final cachedClips = _cache.values.toList();
    _cache.clear();
    _inFlight.clear();
    _deleteCachedFilesSync(cachedClips);
  }

  /// Stops every render that has not landed yet and keeps the bodies already
  /// rendered.
  ///
  /// A queued render bails once it gets a slot, a running one has its native
  /// task cancelled, and asking for the clip again starts a fresh attempt.
  void cancelRenders() {
    _generation++;
    _inFlight.clear();
    for (final taskId in _runningTaskIds) {
      unawaited(VideoEditorRenderService.cancelTask(taskId));
    }
  }

  /// Seeds the cache directly so [buildSeamAwarePlayerClips] can be exercised
  /// without running the native render pipeline.
  @visibleForTesting
  void cacheForTest(DivineVideoClip clip, RenderedSpeedClip rendered) {
    _store(_key(clip), rendered);
  }
}
