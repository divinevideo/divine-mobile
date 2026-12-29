part of 'loop_start_frame_cubit.dart';

/// Whether the frame of a [LoopStartFrameCubit] is there yet.
sealed class LoopStartFrameState {
  const LoopStartFrameState();
}

/// The frame is still being extracted.
class LoopStartFrameExtracting extends LoopStartFrameState {
  const LoopStartFrameExtracting();
}

/// The frame is there.
class LoopStartFrameExtracted extends LoopStartFrameState {
  const LoopStartFrameExtracted(this.bytes);

  /// The frame as JPEG bytes.
  final Uint8List bytes;
}

/// The frame could not be extracted.
class LoopStartFrameUnavailable extends LoopStartFrameState {
  const LoopStartFrameUnavailable();
}
