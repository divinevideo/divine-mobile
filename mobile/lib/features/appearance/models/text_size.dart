/// How large the app draws its text.
///
/// [system] follows the text size set on the device. Every other value
/// replaces it, as iOS's per-app text size does, so a chosen size looks the
/// same whatever the device is set to.
enum TextSize {
  system(null),
  small(0.85),
  medium(1),
  large(1.25),
  extraLarge(1.5);

  const TextSize(this.scaleFactor);

  /// Factor applied to every font size, or `null` to follow the device.
  final double? scaleFactor;
}
