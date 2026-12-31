// ABOUTME: Why the editor's Align loop has nothing to offer for a video.

/// Why Align loop cannot do anything for the video as it is now.
enum LoopUnavailableReason {
  /// The video ends the way it starts already.
  alreadySmooth,

  /// The end cannot be lined up with the start.
  noMatch,

  /// The edit uses something a repair declines, see `LoopRepairInputMapper`.
  unsupported,

  /// The video is longer than one post.
  tooLong,

  /// Another edit of a clip is still running.
  busy,
}
