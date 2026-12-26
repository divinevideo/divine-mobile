import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/post_live_activity_settings_store.dart';
import 'package:post_live_activity_repository/post_live_activity_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group(SharedPreferencesPostLiveActivitySettingsStore, () {
    late SharedPreferences preferences;
    late SharedPreferencesPostLiveActivitySettingsStore store;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        PostLiveActivityPrefsKeys.enabled: false,
      });
      preferences = await SharedPreferences.getInstance();
      store = SharedPreferencesPostLiveActivitySettingsStore(preferences);
    });

    test('getBool reads the stored value, and null when none is stored', () {
      expect(store.getBool(PostLiveActivityPrefsKeys.enabled), isFalse);
      expect(
        store.getBool(PostLiveActivityPrefsKeys.firstRunNoteShown),
        isNull,
      );
    });

    test('setBool writes under the same key', () async {
      await store.setBool(PostLiveActivityPrefsKeys.firstRunNoteShown, true);

      expect(
        preferences.getBool(PostLiveActivityPrefsKeys.firstRunNoteShown),
        isTrue,
      );
    });
  });
}
