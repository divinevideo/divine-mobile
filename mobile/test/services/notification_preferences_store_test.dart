// ABOUTME: Tests how push notification preferences are kept on the device.
// ABOUTME: Verifies dirty retry state survives notification cache cleanup.

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/services/notification_preferences_store.dart';

class _MockHiveBox extends Mock implements Box<dynamic> {}

void main() {
  group('clearPreferences', () {
    test('propagates a failed deletion to account cleanup', () async {
      final box = _MockHiveBox();
      final failure = StateError('preference deletion failed');
      final store = HiveNotificationPreferencesStore(openBox: () async => box);
      when(() => box.delete('push_preferences')).thenThrow(failure);

      await expectLater(store.clearPreferences(), throwsA(same(failure)));
    });
  });

  group('markDirty', () {
    test('dirty preferences survive notification box cleanup', () async {
      const pubkey =
          '1111111111111111111111111111111111111111111111111111111111111111';
      const prefs = NotificationPreferences(commentsEnabled: false);
      final notificationBox = _MockHiveBox();
      final dirtyBox = _MockHiveBox();
      final notificationStorage = <dynamic, dynamic>{};
      final dirtyStorage = <dynamic, dynamic>{};
      final store = HiveNotificationPreferencesStore(
        openBox: () async => notificationBox,
        openDirtyBox: () async => dirtyBox,
      );
      when(() => notificationBox.put(any(), any())).thenAnswer((invocation) {
        notificationStorage[invocation.positionalArguments[0]] =
            invocation.positionalArguments[1];
        return Future<void>.value();
      });
      when(() => dirtyBox.put(any(), any())).thenAnswer((invocation) {
        dirtyStorage[invocation.positionalArguments[0]] =
            invocation.positionalArguments[1];
        return Future<void>.value();
      });
      when(() => dirtyBox.get(any())).thenAnswer(
        (invocation) => dirtyStorage[invocation.positionalArguments[0]],
      );

      await store.markDirty(pubkey, prefs);
      await notificationBox.put('cached_notification', {
        'id': 'cached_notification',
      });

      notificationStorage.clear();

      expect(await store.loadDirty(pubkey), prefs);
      expect(notificationStorage, isEmpty);
    });

    test(
      'persists and reloads last published preferences created_at per pubkey',
      () async {
        const pubkeyA =
            '1111111111111111111111111111111111111111111111111111111111111111';
        const pubkeyB =
            '2222222222222222222222222222222222222222222222222222222222222222';
        final notificationBox = _MockHiveBox();
        final dirtyBox = _MockHiveBox();
        final dirtyStorage = <dynamic, dynamic>{};
        final store = HiveNotificationPreferencesStore(
          openBox: () async => notificationBox,
          openDirtyBox: () async => dirtyBox,
        );
        when(() => dirtyBox.put(any(), any())).thenAnswer((invocation) {
          dirtyStorage[invocation.positionalArguments[0]] =
              invocation.positionalArguments[1];
          return Future<void>.value();
        });
        when(() => dirtyBox.get(any())).thenAnswer(
          (invocation) => dirtyStorage[invocation.positionalArguments[0]],
        );

        expect(await store.loadLastPublishedCreatedAt(pubkeyA), isNull);
        await store.saveLastPublishedCreatedAt(pubkeyA, 1700000100);
        await store.saveLastPublishedCreatedAt(pubkeyB, 1700000200);

        expect(await store.loadLastPublishedCreatedAt(pubkeyA), 1700000100);
        expect(await store.loadLastPublishedCreatedAt(pubkeyB), 1700000200);
      },
    );
  });
}
