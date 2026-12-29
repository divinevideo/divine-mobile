// ABOUTME: Keeps the post Live Activity's device settings in SharedPreferences.

import 'package:post_live_activity_repository/post_live_activity_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the post Live Activity's settings in [SharedPreferences].
class SharedPreferencesPostLiveActivitySettingsStore
    implements PostLiveActivitySettingsStore {
  /// Creates a store over [_preferences].
  const SharedPreferencesPostLiveActivitySettingsStore(this._preferences);

  final SharedPreferences _preferences;

  @override
  bool? getBool(String key) => _preferences.getBool(key);

  @override
  Future<void> setBool(String key, bool value) =>
      _preferences.setBool(key, value);
}
