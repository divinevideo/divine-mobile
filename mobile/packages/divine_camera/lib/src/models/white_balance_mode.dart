// ABOUTME: Enum for the camera's white balance modes
// ABOUTME: Auto plus the fixed presets both iOS and Android can apply

/// White balance modes the camera can apply.
///
/// Android maps the presets onto `CONTROL_AWB_MODE`; iOS locks the white
/// balance at gains computed from a fixed color temperature for each preset.
/// macOS and Linux only ever report [auto].
enum DivineWhiteBalanceMode {
  /// The camera picks the white balance continuously.
  auto,

  /// Direct sunlight, about 5500 K.
  daylight,

  /// Overcast daylight, about 6500 K.
  cloudy,

  /// Incandescent (tungsten) light bulbs, about 3200 K.
  incandescent,

  /// Fluorescent tubes, about 4000 K.
  fluorescent;

  /// Converts the mode to a string for platform communication.
  String toNativeString() => name;

  /// Creates a white balance mode from a native string. Falls back to [auto]
  /// for unknown values.
  static DivineWhiteBalanceMode fromNativeString(String value) {
    for (final mode in values) {
      if (mode.name == value) return mode;
    }
    return DivineWhiteBalanceMode.auto;
  }

  /// Maps a list of native strings to white balance modes, preserving order
  /// and dropping duplicates. Always starts with [auto].
  static List<DivineWhiteBalanceMode> fromNativeStringList(
    List<dynamic> values,
  ) {
    final modes = <DivineWhiteBalanceMode>[DivineWhiteBalanceMode.auto];
    for (final value in values) {
      final mode = fromNativeString(value as String);
      if (!modes.contains(mode)) modes.add(mode);
    }
    return modes;
  }
}
