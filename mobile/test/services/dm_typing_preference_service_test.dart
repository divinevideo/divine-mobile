// ABOUTME: Verifies the per-account "share typing indicators" choice: off by
// ABOUTME: default, kept per account, case-insensitive and restored on failure.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/dm_typing_preference_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../helpers/test_pubkeys.dart';

class _MockPreferences extends Mock implements SharedPreferences {}

/// A platform store that turns every write down, as a full disk does.
class _RefusingStore extends InMemorySharedPreferencesStore {
  _RefusingStore() : super.empty();

  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

void main() {
  group(DmTypingPreferenceService, () {
    final first = testPubkeyFromSeed(1);
    final second = testPubkeyFromSeed(2);

    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    group('sharesTyping', () {
      test('is off for an account that never chose', () {
        expect(
          DmTypingPreferenceService(prefs, account: first).sharesTyping,
          isFalse,
        );
      });

      test('restores each account independently after recreation', () async {
        await DmTypingPreferenceService(
          prefs,
          account: first,
        ).setSharesTyping(true);

        expect(
          DmTypingPreferenceService(prefs, account: first).sharesTyping,
          isTrue,
        );
        expect(
          DmTypingPreferenceService(prefs, account: second).sharesTyping,
          isFalse,
        );
      });

      test('is one choice however the pubkey is cased', () async {
        await DmTypingPreferenceService(
          prefs,
          account: first.toUpperCase(),
        ).setSharesTyping(true);

        expect(
          DmTypingPreferenceService(prefs, account: first).sharesTyping,
          isTrue,
        );
        expect(
          prefs.containsKey('dm_share_typing_${first.toLowerCase()}'),
          isTrue,
        );
      });
    });

    group('isShared', () {
      test('answers synchronously from the cache once the choice is made', () {
        expect(DmTypingPreferenceService.isShared(prefs, first), isFalse);

        final service = DmTypingPreferenceService(prefs, account: first);
        final saved = service.setSharesTyping(true);

        expect(DmTypingPreferenceService.isShared(prefs, first), isTrue);
        expect(DmTypingPreferenceService.isShared(prefs, second), isFalse);
        return saved;
      });
    });

    group('setSharesTyping', () {
      test('notifies listeners only when the choice changes', () async {
        final service = DmTypingPreferenceService(prefs, account: first);
        var notifications = 0;
        service.addListener(() => notifications++);

        await service.setSharesTyping(true);
        await service.setSharesTyping(true);

        expect(service.sharesTyping, isTrue);
        expect(notifications, equals(1));
      });

      test('keeps the latest of two quick choices', () async {
        final service = DmTypingPreferenceService(prefs, account: first);

        // The second choice differs from the first, so a service that kept
        // the first of two quick choices fails here.
        await Future.wait([
          service.setSharesTyping(true),
          service.setSharesTyping(false),
        ]);

        expect(service.sharesTyping, isFalse);
        // Stored rather than never written, which would also read as off.
        expect(
          prefs.getBool(DmTypingPreferenceService.storageKey(first)),
          isFalse,
        );
      });

      test('reports a refused save and keeps the old choice', () async {
        final refusing = _MockPreferences();
        when(() => refusing.getBool(any())).thenReturn(null);
        when(() => refusing.setBool(any(), any())).thenAnswer((_) async {
          return false;
        });
        final service = DmTypingPreferenceService(refusing, account: first);
        addTearDown(service.dispose);

        await expectLater(
          service.setSharesTyping(true),
          throwsA(isA<DmTypingPreferenceSaveException>()),
        );

        expect(service.sharesTyping, isFalse);
      });

      test(
        'restores an earlier saved choice when a later save throws',
        () async {
          final refusing = _MockPreferences();
          when(() => refusing.getBool(any())).thenReturn(null);
          when(() => refusing.setBool(any(), true))
              .thenAnswer((_) async => true);
          when(
            () => refusing.setBool(any(), false),
          ).thenThrow(PlatformException(code: 'write_failed'));
          final service = DmTypingPreferenceService(refusing, account: first);
          addTearDown(service.dispose);
          await service.setSharesTyping(true);

          await expectLater(
            service.setSharesTyping(false),
            throwsA(isA<PlatformException>()),
          );

          expect(service.sharesTyping, isTrue);
        },
      );

      // SharedPreferences writes its cache before the platform answers, so a
      // refused save leaves the cache on the refused value until it is put
      // back. The typing policy reads that cache.
      test('leaves the preferences cache on the stored choice after a '
          'refused save', () async {
        final original = SharedPreferencesStorePlatform.instance;
        SharedPreferences.resetStatic();
        SharedPreferencesStorePlatform.instance = _RefusingStore();
        addTearDown(() {
          SharedPreferences.resetStatic();
          SharedPreferencesStorePlatform.instance = original;
        });
        final refusing = await SharedPreferences.getInstance();
        final service = DmTypingPreferenceService(refusing, account: first);
        addTearDown(service.dispose);

        await expectLater(
          service.setSharesTyping(true),
          throwsA(isA<DmTypingPreferenceSaveException>()),
        );

        expect(DmTypingPreferenceService.isShared(refusing, first), isFalse);
      });

      test('keeps a newer pending choice when an older save is '
          'refused', () async {
        final pending = _MockPreferences();
        final saves = <Completer<bool>>[];
        when(() => pending.getBool(any())).thenReturn(null);
        when(() => pending.setBool(any(), any())).thenAnswer((_) {
          // The three choices below stay pending; any later write succeeds.
          if (saves.length == 3) return Future.value(true);
          final save = Completer<bool>();
          saves.add(save);
          return save.future;
        });
        final service = DmTypingPreferenceService(pending, account: first);
        addTearDown(service.dispose);

        final oldest = service.setSharesTyping(true);
        final middle = service.setSharesTyping(false);
        final newest = service.setSharesTyping(true);
        saves[0].complete(false);
        await expectLater(
          oldest,
          throwsA(isA<DmTypingPreferenceSaveException>()),
        );

        expect(service.sharesTyping, isTrue);

        saves[1].complete(true);
        saves[2].complete(true);
        await Future.wait([middle, newest]);
        expect(service.sharesTyping, isTrue);
      });
    });
  });
}
