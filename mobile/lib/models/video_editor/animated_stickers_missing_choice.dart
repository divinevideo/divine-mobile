// ABOUTME: Export options when an animated sticker cannot be loaded.

/// What to do when the animation for a sticker is unavailable.
enum AnimatedStickersMissingChoice {
  /// Try downloading the animation again.
  retry,

  /// Render this export with the still image.
  useStill,
}
