// ABOUTME: How the Divine watermark is laid out, shared by the image drawn
// ABOUTME: onto a saved video and the layer the editor shows.

/// The look of the Divine watermark: the wordmark over the creator's name,
/// both flush right in the bottom right corner of the video.
abstract final class WatermarkConstants {
  /// White raster derivative of `assets/icon/logo.svg`, the brand source.
  static const wordmarkAssetPath = 'assets/icon/divine_wordmark.png';

  /// The shape of the picture at [wordmarkAssetPath], width by height.
  static const double wordmarkAspectRatio = 800 / 211;

  /// How see-through the watermark is.
  static const opacity = 0.6;

  /// The space between the watermark and the video's edges, in pixels.
  static const margin = 16.0;

  /// The wordmark's width, as a share of the video's.
  static const wordmarkWidthFraction = 0.15;

  /// The text's font size, as a share of the wordmark's width.
  static const fontSizeFraction = 0.14;

  /// The space between wordmark and text, as a share of the font size.
  static const gapFraction = 0.3;
}
