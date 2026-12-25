// ABOUTME: A detached clip's companion player and its playhead coupling,
// ABOUTME: owned outside the widget so a layer remount cannot restart it

import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart';
import 'package:openvine/extensions/equalizer_settings_mapping.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:unified_logger/unified_logger.dart';

const _logName = 'DetachedClipPlayer';

/// Renders the speed body of a detached clip under a speed ramp: the clip
/// trimmed and at its speeds in a plain file, the one the timeline plays.
///
/// Handed down by the editor canvas, which owns the renderer, so a ramped
/// detached clip shares the timeline's render slots and cache.
class DetachedClipSpeedBodies {
  const DetachedClipSpeedBodies(this._render);

  final Future<String?> Function(DivineVideoClip clip) _render;

  /// The path of [clip]'s rendered speed body, or `null` when it could not
  /// be rendered.
  Future<String?> bodyPathOf(DivineVideoClip clip) => _render(clip);
}

/// Plays one detached clip alongside the timeline player and keeps it in step
/// with the editor playhead.
///
/// Deliberately not owned by a `State`: the editor's layer stack re-parents a
/// layer while it is dragged, which unmounts and remounts the widget about once
/// a second. A player tied to that lifetime is torn down and rebuilt just as
/// often — the layer blanks during each swap and the clip restarts from its
/// first frame.
class DetachedClipPlayer {
  DetachedClipPlayer._(this._controller, this._clip) : _volume = _clip.volume;

  /// A player around an already loaded [controller], for tests that drive the
  /// playhead coupling without a native player.
  @visibleForTesting
  DetachedClipPlayer.withController(
    DivineVideoPlayerController controller,
    DivineVideoClip clip,
  ) : this._(controller, clip);

  /// Opens a player for [clip], or returns `null` when its file is unusable.
  ///
  /// A clip under a speed ramp plays its body from [speedBodies], the same
  /// file the timeline plays and the same render the export composites.
  /// The player retimes a clip at one speed only, and playing the ramp at its
  /// average speed put the layer up to 0.6 s away from the export on the
  /// Hero curve. If the body cannot be rendered, the clip falls back to that
  /// average speed.
  static Future<DetachedClipPlayer?> open(
    DivineVideoClip clip, {
    DetachedClipSpeedBodies? speedBodies,
  }) async {
    final video = clip.video;
    if (video == null) return null;

    final path = await video.safeFilePath();
    if (!File(path).existsSync()) {
      Log.warning(
        'Detached clip ${clip.id} file is gone ($path); showing its thumbnail',
        name: _logName,
        category: LogCategory.video,
      );
      return null;
    }

    final bodyPath = clip.speedRamp == null
        ? null
        : await speedBodies?.bodyPathOf(clip);

    final controller = DivineVideoPlayerController(
      allowAutomaticPlayback: true,
      useTexture: true,
      // Legacy surface, unlike the canvas player. Texture-backed players on
      // the SurfaceProducer share an ImageReader pool, which is how this
      // player's frames once reached the canvas player's area; with this one
      // on the legacy SurfaceTexture, the canvas player has the pool to
      // itself. A single clip never switches decoders at a cut, which is
      // where the legacy surface goes black. The legacy surface also shows
      // frames later; the plugin releases them early to keep the layer level
      // with the timeline.
      useLegacySurface: true,
      // A layer of the composition, not a video of its own: it has to run
      // alongside the timeline player instead of stopping it.
      exclusivePlayback: false,
      debugLabel: 'editor_detached_clip',
    );

    try {
      await controller.initialize();
      await controller.setSource(
        detachedClipPlayerSource(clip, path: path, bodyPath: bodyPath),
      );
      return DetachedClipPlayer._(controller, clip);
    } catch (error, stackTrace) {
      Log.error(
        'Detached clip ${clip.id} failed to load; showing its thumbnail',
        name: _logName,
        error: error,
        stackTrace: stackTrace,
        category: LogCategory.video,
      );
      await controller.dispose();
      return null;
    }
  }

  /// A playhead tick further than this from the last one is a jump — a scrub,
  /// or the composition looping — rather than playback advancing.
  static const Duration _continuityWindow = Duration(milliseconds: 400);

  /// How close the companion has to already be for a seek to be skipped.
  ///
  /// Above the 200ms cadence the players report their position at, so an
  /// unavoidably stale sample does not read as a miss.
  static const Duration _seekTolerance = Duration(milliseconds: 150);

  /// How far the companion may slip during ordinary playback before it is put
  /// back.
  ///
  /// Deliberately loose. Ordinary playback is otherwise left alone — a seek
  /// stalls the decoder, and that stall is drift the next seek would react to —
  /// so this is the backstop for slip the companion cannot recover from on its
  /// own: the watchdog pausing it through a jank, a dropped seek, the clip
  /// sitting ended while the composition loops around again.
  static const Duration _driftTolerance = Duration(milliseconds: 500);

  /// How far a companion that is not playing may sit from the playhead: less
  /// than half a frame, so it shows the playhead's own frame.
  ///
  /// Paused, nothing hides a frame of difference — the camera swap of a dual
  /// take shows the same camera twice — and a seek costs nothing visible.
  static const Duration _pausedTolerance = Duration(milliseconds: 10);

  /// Minimum gap between two seeks.
  ///
  /// A seek shows up in the reported position a frame or two later, so without
  /// this the next tick measures the pre-seek position and asks again.
  static const Duration _seekThrottle = Duration(milliseconds: 250);

  final DivineVideoPlayerController _controller;
  final DivineVideoClip _clip;

  ValueNotifier<Duration>? _playhead;
  ValueNotifier<bool>? _advancing;
  Duration _sourceOffset = Duration.zero;
  Duration _windowStart = Duration.zero;
  Duration? _windowEnd;
  Duration? _lastPlayTime;
  DateTime? _lastSeekAt;

  /// Checks a just-paused companion against the playhead once the timeline
  /// player has reported where it paused, in case that left the playhead in
  /// place and no tick follows.
  Timer? _pausedSyncTimer;

  /// Where the last seek made while not playing landed, until the companion
  /// plays again. Exact, where the reported position trails a seek.
  Duration? _pausedAt;

  /// Whether a seek made while not playing is still running.
  bool _pausedSeekRunning = false;

  /// The newest paused target that arrived while a seek was running.
  Duration? _pausedSeekNext;
  bool _isPlaying = false;
  bool _muted = false;

  /// The clip volume the player plays at, which starts as the clip's own.
  double _volume;
  bool _disposed = false;

  /// The controller to hand to a `DivineVideoPlayer`.
  DivineVideoPlayerController get controller => _controller;

  /// The clip being played.
  DivineVideoClip get clip => _clip;

  /// Follows [playhead] across the layer's own [windowStart]/[windowEnd].
  ///
  /// [advancing] says whether the editor is playing, rather than leaving the
  /// companion to infer it from the gaps between ticks. A scrub moves the
  /// playhead with it `false`, and the companion follows the finger without
  /// running on past the release.
  ///
  /// The clip plays once through its window and is parked outside it: the
  /// composition is usually longer than the clip, and without a window the
  /// companion spent that surplus sitting at `state=ended` while playback was
  /// still being requested.
  ///
  /// Idempotent for an unchanged window: a remount re-following the same
  /// notifiers changes nothing and the clip keeps playing.
  void follow({
    required ValueNotifier<Duration>? playhead,
    ValueNotifier<bool>? advancing,
    Duration windowStart = Duration.zero,
    Duration? windowEnd,
    Duration sourceOffset = Duration.zero,
  }) {
    final sameWindow =
        windowStart == _windowStart &&
        windowEnd == _windowEnd &&
        sourceOffset == _sourceOffset;
    if (identical(playhead, _playhead) &&
        identical(advancing, _advancing) &&
        sameWindow) {
      return;
    }

    _windowStart = windowStart;
    _windowEnd = windowEnd;
    _sourceOffset = sourceOffset;

    if (!identical(playhead, _playhead)) {
      _playhead?.removeListener(_onTick);
      _playhead = playhead;
      playhead?.addListener(_onTick);
    }
    if (!identical(advancing, _advancing)) {
      _advancing?.removeListener(_onAdvancingChanged);
      _advancing = advancing;
      advancing?.addListener(_onAdvancingChanged);
    }

    if (playhead == null) {
      // Nothing to follow — loop on its own so the canvas still shows motion.
      unawaited(_controller.setLooping(looping: true));
      unawaited(_play());
      return;
    }

    unawaited(_controller.setLooping(looping: false));
    // The window moved under a live follow, so the anchor is stale.
    if (!sameWindow) _lastPlayTime = null;
    _onTick();
  }

  /// Whether the playhead is inside the layer's window: from its start up to,
  /// but not at, its end, the half-open rule the editor's layers and the
  /// export share (#9786).
  ///
  /// The canvas asks before rendering the texture: outside the window the
  /// editor hides a layer with an opacity-0 compositing layer, which a platform
  /// texture is not reliably bound by, so the video has to be taken out of the
  /// tree rather than merely faded.
  bool isWithinWindow(Duration playTime) {
    if (playTime < _windowStart) return false;
    final end = _windowEnd;
    return end == null || playTime < end;
  }

  /// Silences the clip, or lets it play at its own volume again.
  ///
  /// The voice-over recorder plays the composition beneath its controls, and
  /// a detached clip's audio would otherwise reach the microphone. Applied on
  /// the player rather than the clip, so the clip's own volume survives.
  Future<void> setMuted({required bool muted}) {
    if (muted == _muted) return Future<void>.value();
    _muted = muted;
    return _controller.setVolume(muted ? 0 : 1);
  }

  /// Plays the clip at [volume] from now on, from 0 to 300 %, without
  /// reloading it.
  ///
  /// This is the clip's own volume, the one the export plays it at, so a
  /// change to it lands on the running player instead of opening a new one.
  /// Independent of [setMuted], which silences the player on top of it.
  Future<void> setVolume(double volume) {
    if (volume == _volume) return Future<void>.value();
    _volume = volume;
    return _controller.setClipVolumes([volume]);
  }

  /// Stops following the playhead. The player itself stays open.
  void detach() {
    _pausedSyncTimer?.cancel();
    _pausedSyncTimer = null;
    _playhead?.removeListener(_onTick);
    _playhead = null;
    _advancing?.removeListener(_onAdvancingChanged);
    _advancing = null;
  }

  Future<void> dispose() async {
    _disposed = true;
    detach();
    await _controller.dispose();
  }

  void _onTick() {
    final now = _playhead?.value;
    if (now == null) return;

    final previous = _lastPlayTime;
    _lastPlayTime = now;

    // Outside its window the clip has nothing to show. Parking it exactly on
    // its first frame means the next entry starts clean: parked two frames in,
    // the next dual-camera take opened that far ahead of the timeline.
    if (!isWithinWindow(now)) {
      _setPlaying(playing: false);
      if (now < _windowStart) _syncPaused(now);
      return;
    }

    // Paused or scrubbing: the companion shows the playhead's own frame.
    if (!_isAdvancing) {
      _setPlaying(playing: false);
      _syncPaused(now);
      return;
    }

    if (previous == null) {
      _syncTo(now, tolerance: _seekTolerance);
      return;
    }

    final delta = now - previous;
    // The notifier also fires without the value moving. Reading that as
    // "paused" and the next frame as "playing" is what made the companion
    // oscillate play/pause several times a second, each pause landing mid-seek.
    // A repeated value carries no news, so it changes nothing.
    if (delta == Duration.zero) return;

    // Backwards (the composition looped) or a long jump (a scrub) means the
    // companion is in the wrong place. Ordinary playback advances a frame at a
    // time and is left alone: re-seeking then stalls the decoder, and that
    // stall is what creates the drift triggering the next seek.
    if (delta.isNegative || delta > _continuityWindow) {
      _syncTo(now, tolerance: _seekTolerance);
      return;
    }

    _setPlaying(playing: true);
    _syncTo(now, tolerance: _driftTolerance);
  }

  /// Whether the editor is playing. Without an [_advancing] notifier to say,
  /// ticks arriving are taken to mean it is.
  bool get _isAdvancing => _advancing?.value ?? true;

  /// Puts a companion that is not playing on the playhead's frame.
  ///
  /// One seek at a time, then on to the newest target, as the timeline player
  /// scrubs. A clock-based throttle let a slow scrub leave the companion a
  /// quarter of a second behind the picture.
  void _syncPaused(Duration now) {
    final target = detachedClipPlayerPosition(
      now,
      _clip,
      layerStart: _windowStart,
      sourceOffset: _sourceOffset,
    );
    if (_pausedSeekRunning) {
      _pausedSeekNext = target;
      return;
    }
    // Only a seek that landed says which frame shows. A paused player whose
    // reported position is a few ms off the target can still show the next
    // frame: AVPlayer did, one pause in three on the simulator.
    final at = _pausedAt;
    if (at != null && _absDiff(at, target) < _pausedTolerance) return;
    unawaited(_runPausedSeeks(target));
  }

  Future<void> _runPausedSeeks(Duration target) async {
    _pausedSeekRunning = true;
    var next = target;
    try {
      while (true) {
        _lastSeekAt = clock.now();
        await _controller.seekTo(next);
        if (_disposed || _isPlaying) return;
        _pausedAt = next;
        final pending = _pausedSeekNext;
        _pausedSeekNext = null;
        if (pending == null || _absDiff(pending, next) < _pausedTolerance) {
          return;
        }
        next = pending;
      }
    } finally {
      _pausedSeekRunning = false;
    }
  }

  /// Mirrors the editor's play/pause onto the companion.
  ///
  /// Resuming re-anchors first: the playhead may have been scrubbed while the
  /// editor was paused, and the companion followed those jumps under the tight
  /// tolerance — but a seek that lands within it leaves the two a frame or two
  /// apart, which playback would then keep.
  void _onAdvancingChanged() {
    final advancing = _advancing?.value ?? false;
    final now = _playhead?.value;
    final inWindow = now != null && isWithinWindow(now);
    if (advancing) {
      _pausedSyncTimer?.cancel();
      _pausedSyncTimer = null;
      if (inWindow) _syncTo(now, tolerance: _seekTolerance);
    }
    _setPlaying(playing: advancing && inWindow);
    // Paused where it stopped, the companion is usually a frame or two off
    // the timeline's picture, and would resume from there. The playhead lands
    // on the timeline player's paused position with its next report, which
    // syncs at once; this catches a report that leaves the playhead in place.
    if (!advancing && inWindow) _retryPausedSync(after: _seekThrottle);
  }

  /// Points the companion at the frame [now] calls for, unless it is close
  /// enough already.
  ///
  /// [tolerance] is how far off is worth a seek: tight for a jump the user just
  /// made, loose while playing, where correcting costs a decoder stall.
  ///
  /// Playing state is deliberately untouched: whether the editor is playing is
  /// decided by ticks arriving, not by where they land.
  void _syncTo(Duration now, {required Duration tolerance}) {
    final since = _lastSeekAt;
    if (since != null && clock.now().difference(since) < _seekThrottle) {
      return;
    }

    final target = detachedClipPlayerPosition(
      now,
      _clip,
      layerStart: _windowStart,
      sourceOffset: _sourceOffset,
    );
    // Compared against where the player actually is, not against the last
    // position asked for. The two part company whenever a seek is dropped or
    // the clip runs to its end — and comparing requests to requests meant a
    // companion sitting on its last frame was judged already in place, so the
    // composition's next pass showed a frozen still instead of the clip.
    if (_absDiff(_controller.state.position, target) < tolerance) return;

    _lastSeekAt = clock.now();
    unawaited(
      _seekTo(target, restart: _controller.state.status.isCompleted),
    );
  }

  void _retryPausedSync({required Duration after}) {
    _pausedSyncTimer?.cancel();
    _pausedSyncTimer = Timer(after, () {
      _pausedSyncTimer = null;
      final now = _playhead?.value;
      if (_disposed || _isAdvancing || now == null || !isWithinWindow(now)) {
        return;
      }
      _syncPaused(now);
    });
  }

  /// Seeks the companion, and plays it again if it was sitting finished.
  ///
  /// A player that ran to its end does not resume from a seek on every
  /// platform: Android keeps playing, iOS stayed paused there. Without asking
  /// again, a clip that once reached its end froze on each later pass of the
  /// composition, since playback is only requested when it changes.
  Future<void> _seekTo(Duration target, {required bool restart}) async {
    _pausedAt = null;
    await _controller.seekTo(target);
    if (restart && _isPlaying && !_disposed) await _controller.play();
  }

  static Duration _absDiff(Duration a, Duration b) => a > b ? a - b : b - a;

  void _setPlaying({required bool playing}) {
    if (playing == _isPlaying) return;
    _isPlaying = playing;
    unawaited(playing ? _play() : _controller.pause());
  }

  Future<void> _play() async {
    _isPlaying = true;
    _pausedAt = null;
    _pausedSeekNext = null;
    await _controller.play();
  }
}

/// What the companion player loads for [clip], whose file is at [path].
///
/// [bodyPath] is the clip's rendered speed body: already trimmed and at the
/// clip's speeds, so it plays from its own start at 1× and its time is the
/// clip's playback time, as [detachedClipPlayerPosition] counts it. Without
/// one the player trims the file itself and retimes it at the clip's average
/// speed, the only speed it can play.
VideoClip detachedClipPlayerSource(
  DivineVideoClip clip, {
  required String path,
  String? bodyPath,
}) {
  final equalizer = clip.equalizer.toPlayerEqualizer();
  if (bodyPath != null) {
    return VideoClip.file(
      bodyPath,
      volume: clip.volume,
      equalizer: equalizer,
    );
  }
  return VideoClip.file(
    path,
    start: clip.trimStart,
    end: clip.trimStart + clip.trimmedDuration,
    volume: clip.volume,
    equalizer: equalizer,
    playbackSpeed: clip.averagePlaybackSpeed,
  );
}

/// Where the companion player should be at editor-timeline position
/// [playTime], for a layer that starts at [layerStart].
///
/// In the player's own coordinates, which are neither the clip's source
/// timecodes nor the editor's: the companion is loaded as a single clip
/// trimmed to `[trimStart, trimStart + trimmedDuration]` and running at the
/// clip's speed, and both `seekTo` and the reported position count playback
/// time from that clip's own start. So the trim offset is already folded in
/// and the speed is applied on the far side — which makes this simply how long
/// the layer has been on screen.
///
/// [sourceOffset] is where this layer starts inside the clip — zero for a whole
/// detached clip, the cut point for the tail half of a split.
///
/// Clamped to the clip's playback span at both ends: outside its window the
/// editor hides the layer anyway, and a companion parked on the last frame is
/// the right thing to reveal if it does not.
Duration detachedClipPlayerPosition(
  Duration playTime,
  DivineVideoClip clip, {
  Duration layerStart = Duration.zero,
  Duration sourceOffset = Duration.zero,
}) {
  final elapsed = playTime - layerStart;
  final at = (elapsed.isNegative ? Duration.zero : elapsed) + sourceOffset;
  final end = clip.playbackDuration;
  return at > end ? end : at;
}
