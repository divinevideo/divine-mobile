import 'package:openvine/features/appearance/models/text_size.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's text size choice on the current device.
///
/// Unlike the appearance mode it does not follow the account: how large text
/// has to be depends on the screen and on who reads it, so it stays across an
/// account switch and applies to the sign-in screens too.
class TextSizeRepository {
  const TextSizeRepository(this._preferences);

  /// Storage key of the preference.
  static const preferenceKey = 'text_size_preference';

  /// A reading preference of this device, so it survives account switches.
  static const List<String> deviceScopedPrefsKeys = [preferenceKey];

  final SharedPreferences _preferences;

  /// The stored choice, or [TextSize.system] when there is none.
  TextSize load() {
    final storedValue = _preferences.getString(preferenceKey);
    return TextSize.values.firstWhere(
      (size) => size.name == storedValue,
      orElse: () => TextSize.system,
    );
  }

  /// Stores [size].
  ///
  /// Throws [StateError] when the device rejects the write.
  Future<void> save(TextSize size) async {
    final saved = await _preferences.setString(preferenceKey, size.name);
    if (!saved) throw StateError('Unable to persist text size preference');
  }
}
