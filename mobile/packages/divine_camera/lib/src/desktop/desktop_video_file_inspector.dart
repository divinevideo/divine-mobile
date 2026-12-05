import 'dart:async';
import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart'
    show CameraException;
import 'package:media_kit/media_kit.dart';
import 'package:unified_logger/unified_logger.dart';

/// Media information read from the completed file, rather than its preview.
class DesktopVideoMetadata {
  /// Creates metadata from the media runtime's demuxed tracks.
  const DesktopVideoMetadata({
    required this.duration,
    required this.width,
    required this.height,
    required this.hasAudio,
  });

  /// Duration of the media file.
  final Duration duration;

  /// Display width after applying its rotation metadata.
  final int width;

  /// Display height after applying its rotation metadata.
  final int height;

  /// Whether the file contains a real audio track.
  final bool hasAudio;
}

/// Owns short-lived, muted media readers for desktop capture validation.
class DesktopVideoFileInspector {
  /// Creates an inspector with injectable native runtime dependencies.
  DesktopVideoFileInspector({
    Player Function()? playerFactory,
    void Function()? runtimeInitializer,
    Timer Function(Duration, void Function())? timerFactory,
  }) : createPlayer = playerFactory ?? Player.new,
       initializeRuntime = runtimeInitializer ?? MediaKit.ensureInitialized,
       _createTimer = timerFactory ?? Timer.new;

  /// Factory for each independently owned metadata reader.
  final Player Function() createPlayer;

  /// Initializes the platform media runtime before constructing a reader.
  final void Function() initializeRuntime;
  final Timer Function(Duration, void Function()) _createTimer;

  final _pending = <Future<void>, void Function()>{};

  /// Cancels unfinished reads and waits for their native readers to close.
  Future<void> cancelPending() async {
    final pending = Map<Future<void>, void Function()>.of(_pending);
    for (final cancel in pending.values) {
      cancel();
    }
    await Future.wait(pending.keys);
  }

  /// Reads only a local capture file and releases the reader before returning.
  Future<DesktopVideoMetadata> inspect(String path) async {
    final file = File(path).absolute;
    if (!file.existsSync() || file.lengthSync() == 0) {
      throw const FormatException('The recording file is empty or missing.');
    }
    initializeRuntime();
    final player = createPlayer();
    final result = Completer<DesktopVideoMetadata>();
    var duration = Duration.zero;
    var tracks = const Tracks();
    var closed = false;
    void collect() {
      if (closed || result.isCompleted || duration <= Duration.zero) return;
      for (final video in tracks.video) {
        if (video.id == 'auto' || video.id == 'no' || video.albumart == true) {
          continue;
        }
        final width = video.w;
        final height = video.h;
        if (width == null || width <= 0 || height == null || height <= 0) {
          continue;
        }
        final rotated = (video.rotate ?? 0) % 180 != 0;
        result.complete(
          DesktopVideoMetadata(
            duration: duration,
            width: rotated ? height : width,
            height: rotated ? width : height,
            hasAudio: tracks.audio.any(
              (track) => track.id != 'auto' && track.id != 'no',
            ),
          ),
        );
        return;
      }
    }

    void fail(Object error, StackTrace stackTrace) {
      if (!closed && !result.isCompleted) {
        result.completeError(error, stackTrace);
      }
    }

    final released = Completer<void>();
    _pending[released.future] = () => fail(
      CameraException(
        'inspection_cancelled',
        'Recording inspection was cancelled.',
      ),
      StackTrace.current,
    );

    final durationEvents = player.stream.duration.listen((value) {
      duration = value;
      collect();
    }, onError: fail);
    final trackEvents = player.stream.tracks.listen((value) {
      tracks = value;
      collect();
    }, onError: fail);
    final errors = player.stream.error.listen(
      (message) {
        final sanitized = _sanitizeErrorMessage(
          message,
          file: file,
          rawPath: path,
        );
        Log.warning(
          sanitized.isEmpty
              ? 'Desktop video inspection decoder error.'
              : 'Desktop video inspection decoder error: $sanitized',
          name: 'divine_camera',
          category: LogCategory.video,
        );
        fail(
          CameraException(
            'inspection_failed',
            'The recording could not be decoded.',
          ),
          StackTrace.current,
        );
      },
      onError: fail,
    );
    final timer = _createTimer(const Duration(seconds: 10), () {
      fail(
        const FormatException('The recording has no readable video metadata.'),
        StackTrace.current,
      );
    });
    try {
      unawaited(
        Future<void>.sync(() async {
          await player.setAudioTrack(AudioTrack.no());
          await player.open(Media(file.uri.toString()), play: false);
          if (closed) return;
          duration = player.state.duration;
          tracks = player.state.tracks;
          collect();
        }).then<void>((_) {}, onError: fail),
      );
      return await result.future;
    } finally {
      closed = true;
      timer.cancel();
      try {
        await Future.wait([
          durationEvents.cancel(),
          trackEvents.cancel(),
          errors.cancel(),
        ]);
      } finally {
        try {
          await player.dispose();
        } finally {
          _pending.remove(released.future);
          released.complete();
        }
      }
    }
  }

  static final _fileUriPattern = RegExp(r'''file://[^\s'"`<>]+''');
  static final _windowsPathPattern = RegExp(
    r'''(?:[A-Za-z]:[\\/]|\\\\)[^\s'"`<>:;,)\]]+''',
  );
  static final _unixPathPattern = RegExp(
    r'''/(?:[^\s'"`<>:;,)\]]+/)+[^\s'"`<>:;,)\]]*''',
  );

  static String _sanitizeErrorMessage(
    String message, {
    required File file,
    required String rawPath,
  }) {
    final candidates = <String>{
      file.uri.toString(),
      Uri.decodeFull(file.uri.toString()),
      file.path,
      file.path.replaceAll(r'\', '/'),
      file.parent.path,
      file.parent.path.replaceAll(r'\', '/'),
      rawPath,
      rawPath.replaceAll(r'\', '/'),
    };
    try {
      final resolved = file.resolveSymbolicLinksSync();
      candidates
        ..add(resolved)
        ..add(resolved.replaceAll(r'\', '/'))
        ..add(File(resolved).uri.toString())
        ..add(Uri.decodeFull(File(resolved).uri.toString()));
    } on FileSystemException {
      // Fall back to the unresolved paths above.
    }
    final ordered = candidates.where((value) => value.isNotEmpty).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    var sanitized = message;
    for (final candidate in ordered) {
      sanitized = sanitized.replaceAll(candidate, '<path>');
    }
    return sanitized
        .replaceAll(_fileUriPattern, '<path>')
        .replaceAll(_windowsPathPattern, '<path>')
        .replaceAll(_unixPathPattern, '<path>')
        .trim();
  }
}
