// ABOUTME: Assembles frames-only stop-motion clips into temporary videos the
// ABOUTME: editor's native player plays, so it can draw Divine's own effects

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/services/video_editor/stop_motion_render_service.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_editor/video_render_watchdog.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show EditorVideo, RenderCanceledException;
import 'package:unified_logger/unified_logger.dart';

/// Assembles [frames] under [taskId] into a video file, returning its path or
/// `null` when the assembly failed.
typedef StopMotionPreviewAssembler = Future<String?> Function({
  required List<StopMotionClipFrame> frames,
  required model.AspectRatio aspectRatio,
  required String taskId,
});

/// Renders the videos the editor's native player plays in place of
/// frames-only stop-motion clips.
///
/// Divine's own effects and the Adjust editor's highlights, shadows, vibrance
/// and sharpening are drawn by the native player, which needs a video file.
/// A frames-only stop-motion clip has none until the export assembles one,
/// so without a stand-in the preview never showed them. Each stand-in plays
/// the clip's stills once, held as long as the timeline holds them.
///
/// One stand-in is kept per clip, for the stills and aspect ratio it was
/// assembled from; any change to them asks for a new one, and the old file is
/// deleted once that lands. Assemblies run in the background, and a failed
/// one is not retried until the stills change.
class StopMotionPreviewRenderService {
  StopMotionPreviewRenderService({
    required void Function({required bool rendered}) onSettled,
    StopMotionPreviewAssembler? assemble,
    Future<void> Function(String taskId)? cancelTask,
  }) : _onSettled = onSettled,
       _assemble = assemble ?? StopMotionRenderService.assemblePreview,
       _cancelNative = cancelTask ?? VideoEditorRenderService.cancelTask;

  static const _logName = 'StopMotionPreviewRenderService';

  /// Told when an assembly ends, whether a stand-in [rendered] or not. One
  /// this service cancelled or superseded is not reported.
  final void Function({required bool rendered}) _onSettled;
  final StopMotionPreviewAssembler _assemble;
  final Future<void> Function(String taskId) _cancelNative;

  /// The native task of every assembly. A cancelled one reports back while its
  /// encoder is still unwinding, and the plugin only makes the next one wait
  /// for that under the same id. One that timed out may never unwind, so the
  /// next one gets a new id instead of waiting for it.
  String get _taskId => '${_taskPrefix}_$_timeouts';
  final _taskPrefix =
      'stop_motion_preview_${DateTime.now().microsecondsSinceEpoch}';
  var _timeouts = 0;

  /// Whether the last assembly under [_taskId] was cancelled, so its encoder
  /// can still hold back the next one.
  var _followsCancelled = false;

  /// The cancel on its way to the native side, which must not reach the
  /// assembly after the one it is meant for.
  Future<void>? _cancelling;

  /// Ends the queue's wait for [_cancelling].
  Completer<void>? _cancelWait;

  /// The finished stand-in of each clip, by clip id.
  final _standIns = <String, _StandIn>{};

  /// Pending work by clip, in request order. A cancelled encoder can still
  /// be settling after its clip has been removed from this map.
  final _pending = <String, _Assembly>{};
  _Assembly? _running;

  /// The stills an assembly failed for, by clip id, so the same stills are not
  /// assembled again on every effect change.
  final _failedKeys = <String, String>{};

  final _pendingRenders = ValueNotifier<int>(0);
  var _suspended = false;
  var _detached = false;
  var _disposed = false;

  /// How many stand-ins are queued or being assembled.
  ValueListenable<int> get pendingRenders => _pendingRenders;

  /// What a stand-in is assembled from: the aspect ratio and each still with
  /// its hold. `null` for a clip that needs no stand-in.
  static String? keyOf(DivineVideoClip clip) {
    final frames = clip.stopMotionFrames;
    if (!clip.isStopMotion || frames == null) return null;
    return [
      clip.targetAspectRatio.name,
      for (final frame in frames)
        '${frame.path}@${frame.duration.inMicroseconds}',
    ].join('|');
  }

  /// [clip] as the native player plays it: for a frames-only stop-motion clip
  /// with a finished stand-in, a plain video clip of the stand-in's file,
  /// framed like it; otherwise `null`.
  DivineVideoClip? standInFor(DivineVideoClip clip) {
    final key = keyOf(clip);
    final standIn = _standIns[clip.id];
    if (key == null || standIn == null || standIn.key != key) return null;
    return clip.copyWith(
      video: EditorVideo.file(standIn.path),
      // The stills are cropped to the target shape when assembled.
      videoAspectRatio: clip.targetAspectRatio.value,
      clearStopMotionFrames: true,
    );
  }

  /// Whether every frames-only stop-motion clip in [clips] has a finished
  /// stand-in, so the native player can play all of them.
  bool hasStandIns(List<DivineVideoClip> clips) => clips.every(
    (clip) => keyOf(clip) == null || standInFor(clip) != null,
  );

  /// Whether the assembly failed for the current stills of one of [clips], so
  /// waiting for the others does not get them all on the native player.
  bool hasFailed(List<DivineVideoClip> clips) => clips.any((clip) {
    final key = keyOf(clip);
    return key != null && _failedKeys[clip.id] == key;
  });

  /// Starts assembling the stand-ins [clips] lack. Idempotent: a clip whose
  /// stand-in is finished, being assembled or failed for its current stills
  /// is skipped, so it is safe to call on every change. An older assembly of
  /// a clip whose stills changed is cancelled, as is one running for a clip
  /// that is back on the stills of its finished stand-in.
  void ensureRendered(List<DivineVideoClip> clips) {
    if (_disposed || _suspended || _detached) return;
    cancelOutdated(clips);
    for (final clip in clips) {
      final key = keyOf(clip);
      if (key == null ||
          _standIns[clip.id]?.key == key ||
          _pending[clip.id]?.key == key ||
          _failedKeys[clip.id] == key) {
        continue;
      }
      _pending[clip.id] = _Assembly(clip: clip, key: key);
    }
    _updatePending();
    if (_running == null && _pending.isNotEmpty) {
      runDetached(
        _drain(),
        'assemble stop-motion previews',
        logName: _logName,
        category: LogCategory.video,
      );
    }
  }

  /// Cancels the assemblies of stills that [clips] no longer have, or have a
  /// finished stand-in of, and starts none.
  void cancelOutdated(List<DivineVideoClip> clips) {
    final wanted = <String, String>{};
    for (final clip in clips) {
      final key = keyOf(clip);
      // Back on stills it has a video of (an undo, say): an assembly of the
      // stills it left would replace, and delete, that video.
      if (key == null || _standIns[clip.id]?.key == key) continue;
      wanted[clip.id] = key;
    }
    [
      for (final MapEntry(key: id, value: assembly) in _pending.entries)
        if (wanted[id] != assembly.key) id,
    ].forEach(_cancel);
  }

  // Each native writer owns a decoder and a pixel-buffer pool, so only one
  // runs at a time. The watchdog bounds the wait for each.
  Future<void> _drain() async {
    while (_pending.isNotEmpty) {
      final assembly = _running = _pending.values.first;
      try {
        await _render(assembly);
        await _cancelSettled();
      } finally {
        _cancelling = null;
        _running = null;
      }
    }
  }

  /// Waits for [_cancelling], but not past the decoder release timeout or
  /// [dispose]: a cancel that never returns must not hold back the queue.
  Future<void> _cancelSettled() async {
    final cancelling = _cancelling;
    if (cancelling == null || _disposed) return;
    final wait = _cancelWait = Completer<void>();
    void endWait() {
      if (!wait.isCompleted) wait.complete();
    }

    final timer = Timer(VideoEditorConstants.decoderReleaseTimeout, endWait);
    unawaited(cancelling.whenComplete(endWait));
    await wait.future;
    timer.cancel();
    _cancelWait = null;
  }

  Future<void> _render(_Assembly assembly) async {
    final _Assembly(:clip, :key) = assembly;
    String? outputPath;
    var canceled = false;
    var timedOut = false;
    final followsCancelled = _followsCancelled;
    try {
      // Bounded: an assembly that never settles would keep the preview
      // waiting for a stand-in that cannot come.
      outputPath = await VideoRenderWatchdog.run(
        render: _assemble(
          frames: clip.stopMotionFrames!,
          aspectRatio: clip.targetAspectRatio,
          taskId: _taskId,
        ),
        taskId: _taskId,
        cancelTask: _cancelTask,
        timeout: VideoEditorConstants.previewRenderWatchdogTimeout,
        reason: 'stop-motion preview assembly timed out',
      );
    } on RenderCanceledException {
      canceled = true;
    } catch (e) {
      timedOut = e is VideoRenderFailedException && e.reason == .timedOut;
      if (timedOut) _timeouts++;
      Log.warning(
        '⚠️ Stop-motion preview assembly failed: $e',
        name: _logName,
        category: LogCategory.video,
      );
      outputPath = null;
    }

    // Cancelled, superseded by newer stills, suspended or disposed meanwhile.
    final isLeft = !identical(_pending[clip.id], assembly);
    _followsCancelled = !timedOut && (canceled || isLeft);
    if (isLeft) {
      if (outputPath != null) _deleteQuietly(outputPath);
      return;
    }
    // It may only have waited for the cancelled encoder before it, so it stays
    // queued for one try under the new task id.
    if (timedOut && followsCancelled) return;
    _pending.remove(clip.id);
    // A cancellation this service did not ask for (the app is closing, say)
    // ends all native work, so the queue must not start more. It is no reason
    // to give up on these stills: the next request assembles them again.
    if (canceled) _pending.clear();
    _updatePending();

    if (outputPath == null) {
      if (!canceled) _failedKeys[clip.id] = key;
      _onSettled(rendered: false);
      return;
    }
    final previous = _standIns[clip.id];
    _standIns[clip.id] = _StandIn(key: key, path: outputPath);
    _failedKeys.remove(clip.id);
    if (previous != null) _deleteQuietly(previous.path);
    _onSettled(rendered: true);
  }

  void _cancel(String clipId) {
    final assembly = _pending.remove(clipId);
    if (assembly == null) return;
    _updatePending();
    if (identical(_running, assembly)) {
      runDetached(
        _cancelTask(_taskId),
        'cancel stop-motion preview',
        logName: _logName,
        category: LogCategory.video,
      );
    }
  }

  Future<void> _cancelTask(String taskId) {
    final cancel = _cancelNative(taskId);
    // The queue only waits for the cancel to end; [cancel] carries its error.
    _cancelling = cancel.then<void>((_) {}, onError: (_) {});
    return cancel;
  }

  /// Cancels the running assemblies and starts no new ones until
  /// [resumeRenders]; finished stand-ins stay.
  ///
  /// The export needs the encoder to itself, as in
  /// `PreviewComposition.suspendRenders`.
  void suspendRenders() {
    if (_disposed) return;
    _suspended = true;
    _cancelAll();
  }

  /// Lets [ensureRendered] start assemblies again.
  void resumeRenders() => _suspended = false;

  /// Tells whether the app is [detached]. It cancels its native renders then, so
  /// this ends every assembly and starts none until the app is back, whether an
  /// export has suspended them or not.
  void setDetached({required bool detached}) {
    if (_disposed) return;
    _detached = detached;
    if (detached) _cancelAll();
  }

  void _cancelAll() => [..._pending.keys].forEach(_cancel);

  /// Cancels the running assemblies and deletes every stand-in.
  void dispose() {
    if (_disposed) return;
    _cancelAll();
    _disposed = true;
    final wait = _cancelWait;
    if (wait != null && !wait.isCompleted) wait.complete();
    for (final standIn in _standIns.values) {
      _deleteQuietly(standIn.path);
    }
    _standIns.clear();
    _pendingRenders.dispose();
  }

  void _updatePending() {
    if (_disposed) return;
    _pendingRenders.value = _pending.length;
  }

  /// Deletes [path] before returning, so a replaced or discarded stand-in is
  /// gone when the caller moves on; it is one short video in the temporary
  /// directory.
  void _deleteQuietly(String path) {
    try {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    } catch (e) {
      // Best-effort: the file sits in the temporary directory, which the
      // system clears in time.
      Log.debug(
        '⚠️ Failed to delete stop-motion preview $path: $e',
        name: _logName,
        category: LogCategory.video,
      );
    }
  }
}

class _StandIn {
  const _StandIn({required this.key, required this.path});

  final String key;
  final String path;
}

class _Assembly {
  const _Assembly({required this.clip, required this.key});

  final DivineVideoClip clip;

  final String key;
}
