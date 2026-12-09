// ABOUTME: Which frame the recorder lays faintly over the live preview
// ABOUTME: Off, the end of the last take, or the first frame of the video

/// Which frame the recorder's ghost lays over the live preview, so the next
/// shot can be lined up against it.
enum GhostFrameMode {
  /// No ghost.
  off,

  /// The last frame of the previous take, or the last still in stop motion,
  /// so the next take picks up where the last one ended.
  lastTake,

  /// The first frame of the video as it plays, or the first still in stop
  /// motion, so the last take can end where the loop begins.
  loopStart;

  /// Whether a ghost is drawn at all.
  bool get isOn => this != off;
}
