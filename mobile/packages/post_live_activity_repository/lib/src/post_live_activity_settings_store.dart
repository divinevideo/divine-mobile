/// Stores this device's post Live Activity settings.
///
/// A port: the app implements it over its preferences, so this package does
/// not depend on a Flutter plugin.
abstract interface class PostLiveActivitySettingsStore {
  /// The value stored under [key], or null when none is.
  bool? getBool(String key);

  /// Stores [value] under [key].
  Future<void> setBool(String key, bool value);
}
