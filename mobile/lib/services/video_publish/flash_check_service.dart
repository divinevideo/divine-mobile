// ABOUTME: Measures whether an exported video flashes beyond WCAG 2.3.1, from
// ABOUTME: its decoded frames, in a worker isolate so the preview stays smooth.

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flash_detector/flash_detector.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

/// Decodes the frames of a video as small RGB images, in order.
typedef ColorFrameReader = Stream<ColorFrame> Function(ColorFrameConfigs);

/// Downloads or retrieves from cache a published video file for [url].
typedef PublishedVideoDownloader = Future<File?> Function({
  required String url,
  required String cacheKey,
});

/// Resolves a published video URL (for example HLS to MP4) before decoding.
typedef PublishedVideoUrlResolver = Future<String?> Function(String? videoUrl);

/// Measures whether a video flashes beyond the WCAG 2.3.1 general flash or
/// red flash threshold, so it gets a flashing lights warning before it is
/// posted, whatever made it flash: an editor effect, a strobe light that was
/// filmed, or a clip from the library.
///
/// Every frame is decoded down to [analysisSize] and checked by a
/// [FlashDetector] in a worker isolate, across the point where the video loops
/// too. Brightness alone also crosses the thresholds for stop-motion, fast
/// edits, a camera swinging past a window or a hand's shadow on paper, so a
/// [TrainedFlashClassifier] judges seconds that cross them, at the moments
/// [FlashDetector] describes, and only flashing light flags the video. Reading
/// stops once the worker reports a frame that exceeds a threshold.
class FlashCheckService {
  /// Creates a [FlashCheckService]; [readFrames] defaults to the platform's
  /// color frame stream.
  FlashCheckService({
    ColorFrameReader? readFrames,
    PublishedVideoDownloader? downloadVideo,
    PublishedVideoUrlResolver? resolveVideoUrl,
  }) : _readFrames = readFrames ?? ProVideoEditor.instance.getColorFrameStream,
       _downloadVideo = downloadVideo,
       _resolveVideoUrl = resolveVideoUrl;

  /// The box frames are scaled into: 128 pixels across for any video up to
  /// twice as tall as wide. The detector's spots are a share of this width,
  /// so a small frame keeps the check cheap: finer detail is averaged into
  /// the spots either way.
  static const analysisSize = Size(128, 256);

  final ColorFrameReader _readFrames;
  final PublishedVideoDownloader? _downloadVideo;
  final PublishedVideoUrlResolver? _resolveVideoUrl;

  /// Measures a published video at [videoUrl] (cached under [cacheKey] when a
  /// downloader is provided).
  ///
  /// Returns null when [isCancelled] turns true while it runs.
  ///
  /// Throws a [StateError] when [videoUrl] cannot be resolved to a playable
  /// HTTP video file or downloaded, or whatever [check] throws when decoding
  /// fails.
  Future<ClipFlashCheck?> checkPublishedVideo({
    required String videoUrl,
    String? cacheKey,
    bool Function()? isCancelled,
  }) async {
    if (isCancelled?.call() ?? false) return null;
    final resolvedUrl = _resolveVideoUrl == null
        ? videoUrl
        : await _resolveVideoUrl(videoUrl);
    if (isCancelled?.call() ?? false) return null;
    if (resolvedUrl == null ||
        (!resolvedUrl.startsWith('http://') &&
            !resolvedUrl.startsWith('https://')) ||
        _isHlsManifestUrl(resolvedUrl)) {
      throw StateError(
        'Published video has no decodable HTTP URL for flash check',
      );
    }

    final EditorVideo video;
    final downloader = _downloadVideo;
    if (downloader != null && cacheKey != null && cacheKey.isNotEmpty) {
      final file = await downloader(url: resolvedUrl, cacheKey: cacheKey);
      if (isCancelled?.call() ?? false) return null;
      if (file == null || !file.existsSync()) {
        throw StateError('Published video could not be downloaded');
      }
      video = EditorVideo.file(file);
    } else {
      video = EditorVideo.network(resolvedUrl);
    }
    return check(video, isCancelled: isCancelled);
  }

  static bool _isHlsManifestUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.m3u8') || lower.contains('/hls/');
  }

  /// Returns [draft] with its final render measured, for a draft the editor
  /// has not measured yet, such as one posted from the library or retried at
  /// startup.
  ///
  /// Returns [draft] unchanged when it has no rendered video file or its
  /// render already carries a check from the current version. A failed
  /// measurement is logged and [draft] comes back as it is: missing a warning
  /// the creator could still add is better than a post that never goes out.
  Future<DivineVideoDraft> measureDraft(DivineVideoDraft draft) async {
    final render = draft.finalRenderedClip;
    final video = render?.video;
    if (render == null || video == null) return draft;
    if (render.flashCheck?.isCurrent ?? false) return draft;
    try {
      final result = await check(video);
      return draft.copyWith(
        finalRenderedClip: render.copyWith(flashCheck: result),
      );
    } catch (error, stackTrace) {
      Log.warning(
        '⚡ Flash check failed for draft ${draft.id}; posting without it',
        name: 'FlashCheckService',
        category: .video,
        error: error,
        stackTrace: stackTrace,
      );
      return draft;
    }
  }

  /// Measures the [video].
  ///
  /// Returns null when [isCancelled] turned true while it ran; the decoding
  /// stops then too.
  ///
  /// Throws:
  ///
  /// * whatever the decoding throws, such as a `PlatformException` for a
  ///   video that cannot be read.
  /// * a [StateError] when no frame could be read or the worker isolate
  ///   fails.
  Future<ClipFlashCheck?> check(
    EditorVideo video, {
    bool Function()? isCancelled,
  }) async {
    final watch = Stopwatch()..start();
    // Started with the first frame, so a video that cannot be read costs no
    // isolate.
    _FlashWorker? worker;
    try {
      await for (final frame in _readFrames(
        ColorFrameConfigs(
          video: video,
          outputSize: analysisSize,
          // The post screen's preview keeps playing on its own decoder.
          maxParallelDecoders: 1,
        ),
      )) {
        if (isCancelled?.call() ?? false) return null;
        final running = worker ??= await _FlashWorker.spawn();
        running.add(frame);
        if (running.flagged) break;
      }
      if (isCancelled?.call() ?? false) return null;
      if (worker == null) throw StateError('No frame could be read');
      final result = await worker.finish();
      Log.info(
        '⚡ Flash check: ${result.kind?.name ?? 'within limits'} after '
        '${result.frameCount} frames in ${watch.elapsedMilliseconds} ms, '
        '${result.dismissedCount} changing pictures passed over'
        '${result.flaggedAt == null ? '' : ', flagged at ${result.flaggedAt}'}',
        name: 'FlashCheckService',
        category: .video,
      );
      return ClipFlashCheck(
        kind: result.kind,
        passedOver: result.dismissedCount > 0,
      );
    } finally {
      worker?.dispose();
    }
  }
}

/// A [FlashDetector] running in its own isolate, fed frame by frame.
class _FlashWorker {
  _FlashWorker._(this._messages) {
    // The worker can fail before [finish] listens, which then throws it.
    _done.future.ignore();
  }

  final ReceivePort _messages;
  final _toWorker = Completer<SendPort>();
  final _done = Completer<FlashDetectionResult>();
  late final Isolate _isolate;
  late final SendPort _port;
  var _flagged = false;

  /// Starts the worker and waits until it takes frames.
  static Future<_FlashWorker> spawn() async {
    final messages = ReceivePort();
    final worker = _FlashWorker._(messages);
    messages.listen(worker._onMessage);
    worker._isolate = await Isolate.spawn(
      _runFlashWorker,
      messages.sendPort,
      onError: messages.sendPort,
      debugName: 'FlashCheck',
    );
    worker._port = await worker._toWorker.future;
    return worker;
  }

  /// Whether a frame sent so far exceeds a threshold, as far as the worker
  /// has reported back.
  bool get flagged => _flagged;

  void _onMessage(Object? message) {
    switch (message) {
      case final SendPort port:
        _toWorker.complete(port);
      case _Flagged():
        _flagged = true;
      case final FlashDetectionResult result:
        if (!_done.isCompleted) _done.complete(result);
      // The isolate's onError sends the error and stack trace as strings.
      case [final Object? error, final Object? stack]:
        final failure = StateError('Flash check failed: $error');
        final trace = StackTrace.fromString('$stack');
        if (!_toWorker.isCompleted) _toWorker.completeError(failure, trace);
        if (!_done.isCompleted) _done.completeError(failure, trace);
    }
  }

  /// Sends [frame] to be checked.
  void add(ColorFrame frame) {
    _port.send(
      _FrameMessage(
        frame.bytes,
        frame.width,
        frame.height,
        frame.time.inMicroseconds,
      ),
    );
  }

  /// Waits for the worker to check every frame sent and returns what it
  /// found.
  Future<FlashDetectionResult> finish() {
    _port.send(null);
    return _done.future;
  }

  void dispose() {
    _messages.close();
    _isolate.kill(priority: Isolate.immediate);
  }
}

class _FrameMessage {
  const _FrameMessage(this.rgb, this.width, this.height, this.micros);

  final Uint8List rgb;
  final int width;
  final int height;
  final int micros;
}

/// Sent once when a frame first exceeds a threshold.
class _Flagged {
  const _Flagged();
}

void _runFlashWorker(SendPort out) {
  final inbox = ReceivePort();
  out.send(inbox.sendPort);
  final detector = FlashDetector(classifier: TrainedFlashClassifier());
  var reported = false;
  inbox.listen((message) {
    if (message case final _FrameMessage frame) {
      detector.addFrame(
        rgb: frame.rgb,
        width: frame.width,
        height: frame.height,
        time: Duration(microseconds: frame.micros),
      );
      if (!reported && detector.result.exceedsThreshold) {
        reported = true;
        out.send(const _Flagged());
      }
    } else {
      // Posts play in a loop.
      detector.closeLoop();
      out.send(detector.result);
      inbox.close();
    }
  });
}
