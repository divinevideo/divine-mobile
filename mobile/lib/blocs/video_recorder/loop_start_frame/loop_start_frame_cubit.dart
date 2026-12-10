// ABOUTME: Extracts the first visible frame of the video's first clip, which
// ABOUTME: the recorder's loop-start ghost lays over the live preview.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/video_thumbnail_service.dart';

/// Extracts the first frame [clip] shows when the video plays, as JPEG bytes,
/// or returns `null` when there is none to show.
///
/// Injectable so tests can drive [LoopStartFrameCubit] without the thumbnail
/// pipeline.
typedef LoopStartFrameExtractor = Future<Uint8List?> Function(
  DivineVideoClip clip,
);

/// Holds the frame the video loops back to: the first frame of its first
/// clip, after that clip's trim. `null` until the frame is extracted, and
/// for good when it cannot be.
///
/// The frame is held in memory rather than written to disk: it is one small
/// JPEG, only needed while the recorder shows it, and replaced whenever the
/// first clip changes. Create one per clip; the extraction starts at once.
class LoopStartFrameCubit extends Cubit<Uint8List?>
    with CloseGuardedEmit<Uint8List?> {
  LoopStartFrameCubit({
    required DivineVideoClip clip,
    LoopStartFrameExtractor? frameExtractor,
  }) : _frameExtractor = frameExtractor ?? _extractLoopStartFrame,
       super(null) {
    unawaited(_resolve(clip));
  }

  final LoopStartFrameExtractor _frameExtractor;

  Future<void> _resolve(DivineVideoClip clip) async {
    try {
      final frame = await _frameExtractor(clip);
      if (frame != null && frame.isNotEmpty) emitIfOpen(frame);
    } catch (error, stackTrace) {
      // A missing or unreadable file leaves the ghost empty; the recorder
      // keeps working without it.
      if (!isClosed) addError(error, stackTrace);
    }
  }

  /// Extracts the frame at [DivineVideoClip.trimStart], where the clip starts
  /// playing in the video.
  static Future<Uint8List?> _extractLoopStartFrame(
    DivineVideoClip clip,
  ) async {
    final videoPath = await clip.requireVideo.safeFilePath();
    final result = await VideoThumbnailService.extractFrameBytesAt(
      videoPath: videoPath,
      position: clip.trimStart,
    );
    return result?.bytes;
  }
}
