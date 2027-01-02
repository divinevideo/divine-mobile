// ABOUTME: Device-local Explore choice for one account, separate from Home.
// ABOUTME: Only explicit selections should replace the initial warmup default.

import 'package:openvine/services/classics_warmup.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExploreTabPreference {
  const ExploreTabPreference(this._prefs, this._owner);

  final SharedPreferences _prefs;
  final String _owner;

  static const storagePrefix = 'explore_tab:';
  static String storageKey(String owner) => '$storagePrefix$owner';

  String? get selected => _prefs.getString(storageKey(_owner));

  bool get warmingUp => ClassicsWarmup.startsInClassics(_prefs, _owner);

  Future<void> select(String name) async {
    if (selected == name) return;
    await _prefs.setString(storageKey(_owner), name);
  }
}
