// ABOUTME: Verifies the per-account "share typing indicators" choice: off by
// ABOUTME: default, kept per account, case-insensitive and restored on failure.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/dm_typing_preference_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

class _MockPreferences extends Mock implements SharedPreferences {}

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

        await Future.wait([
          service.setSharesTyping(true),
          service.setSharesTyping(false),
          service.setSharesTyping(true),
        ]);

        expect(service.sharesTyping, isTrue);
        expect(DmTypingPreferenceService.isShared(prefs, first), isTrue);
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
    });
  });
}
