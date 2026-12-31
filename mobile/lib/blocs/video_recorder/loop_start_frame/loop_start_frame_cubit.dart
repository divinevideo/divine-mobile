// ABOUTME: Extracts the first visible frame of the video's first clip, for the
// ABOUTME: recorder's loop-start ghost and the editor's loading picture.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/video_thumbnail_service.dart';

part 'loop_start_frame_state.dart';

/// Extracts the first frame [clip] shows when the video plays, as JPEG bytes,
/// or returns `null` when there is none to show.
///
/// Injectable so tests can drive [LoopStartFrameCubit] without the thumbnail
/// pipeline.
typedef LoopStartFrameExtractor = Future<Uint8List?> Function(
  DivineVideoClip clip,
);

/// Holds the frame the video loops back to: the first frame of its first
/// clip, after that clip's trim.
///
/// The frame is held in memory rather than written to disk: it is one small
/// JPEG, only needed while the recorder or the opening editor shows it. Create
/// one per clip; the extraction starts at once.
class LoopStartFrameCubit extends Cubit<LoopStartFrameState>
    with CloseGuardedEmit<LoopStartFrameState> {
  LoopStartFrameCubit({
    required this.clip,
    LoopStartFrameExtractor? frameExtractor,
  }) : _frameExtractor = frameExtractor ?? extractStartFrame,
       super(const LoopStartFrameExtracting()) {
    unawaited(_resolve(clip));
  }

  /// The clip the frame is taken from.
  final DivineVideoClip clip;

  final LoopStartFrameExtractor _frameExtractor;

  /// Whether [other] starts on the same frame as [clip].
  bool startsLike(DivineVideoClip other) => startAlike(clip, other);

  /// Whether [a] and [b] start on the same frame: the same file, played from
  /// the same position.
  static bool startAlike(DivineVideoClip a, DivineVideoClip b) =>
      a.video == b.video && a.trimStart == b.trimStart;

  Future<void> _resolve(DivineVideoClip clip) async {
    try {
      final frame = await _frameExtractor(clip);
      emitIfOpen(
        frame == null || frame.isEmpty
            ? const LoopStartFrameUnavailable()
            : LoopStartFrameExtracted(frame),
      );
    } catch (error, stackTrace) {
      // A missing or unreadable file only costs the picture; the recorder and
      // the editor keep working without it.
      if (isClosed) return;
      addError(error, stackTrace);
      emit(const LoopStartFrameUnavailable());
    }
  }

  /// Extracts the frame at [DivineVideoClip.trimStart], where the clip starts
  /// playing in the video.
  static Future<Uint8List?> extractStartFrame(DivineVideoClip clip) async {
    final videoPath = await clip.requireVideo.safeFilePath();
    final result = await VideoThumbnailService.extractFrameBytesAt(
      videoPath: videoPath,
      position: clip.trimStart,
    );
    return result?.bytes;
  }
}
