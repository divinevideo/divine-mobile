// ABOUTME: Export options when the color table of a look cannot be loaded.

/// What to do when a look the video uses did not download.
enum LooksMissingChoice {
  /// Try downloading it again.
  retry,

  /// Render this export without it.
  leaveOut,
}
