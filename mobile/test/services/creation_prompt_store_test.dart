// ABOUTME: Exercises the device-local reminder and sign-out cleanup keys.
// ABOUTME: An old callback must never withdraw another viewer's reminder.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/creation_prompt_store.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('schedule and cancel', () {
    test('one pending reminder, isolated by viewer and draft', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final first = CreationPromptStore(prefs, 'a' * 64);
      final second = CreationPromptStore(prefs, 'b' * 64);
      await first.schedule('one');
      await first.schedule('two');
      expect(await first.cancel('one'), isFalse);
      expect(first.reminder?.id, 'two');
      await second.schedule('one');
      expect(await first.cancel('one'), isFalse);
      expect(first.reminder, isNull);
      expect(second.reminder?.id, 'one');
      expect(
        UserDataCleanupService.userSpecificKeys,
        contains(CreationPromptStore.reminderKey),
      );
    });
  });
}
