// ABOUTME: Tests for PlayInAppUpdateService's method-channel mapping: Play's
// ABOUTME: answers, its update outcomes, and the fallbacks when Play is absent.

import 'package:app_update_repository/app_update_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/play_in_app_update_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('divine/play_app_update');

  void answer(String method, Object? Function() reply) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == method) return reply();
          return null;
        });
  }

  group(PlayInAppUpdateService, () {
    const service = PlayInAppUpdateService();

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    group('isUpdateAvailable', () {
      test("returns Play's answer", () async {
        answer('isUpdateAvailable', () => true);
        expect(await service.isUpdateAvailable(), isTrue);

        answer('isUpdateAvailable', () => false);
        expect(await service.isUpdateAvailable(), isFalse);
      });

      test('throws when Play cannot be asked', () async {
        answer(
          'isUpdateAvailable',
          () => throw PlatformException(code: 'unavailable'),
        );

        await expectLater(
          service.isUpdateAvailable(),
          throwsA(isA<InAppUpdaterException>()),
        );
      });

      test('throws when Play gives no answer', () async {
        answer('isUpdateAvailable', () => null);

        await expectLater(
          service.isUpdateAvailable(),
          throwsA(isA<InAppUpdaterException>()),
        );
      });

      test('throws when the native channel is missing', () async {
        await expectLater(
          service.isUpdateAvailable(),
          throwsA(isA<InAppUpdaterException>()),
        );
      });
    });

    group('availableVersionCode', () {
      test("returns Play's answer", () async {
        answer('availableVersionCode', () => 1030);
        expect(await service.availableVersionCode(), equals(1030));

        answer('availableVersionCode', () => null);
        expect(await service.availableVersionCode(), isNull);
      });

      test('throws when Play cannot be asked', () async {
        answer(
          'availableVersionCode',
          () => throw PlatformException(code: 'unavailable'),
        );

        await expectLater(
          service.availableVersionCode(),
          throwsA(isA<InAppUpdaterException>()),
        );
      });

      test('throws when the native channel is missing', () async {
        await expectLater(
          service.availableVersionCode(),
          throwsA(isA<InAppUpdaterException>()),
        );
      });
    });

    group('startImmediateUpdate', () {
      const outcomes = {
        'accepted': InAppUpdateOutcome.accepted,
        'canceled': InAppUpdateOutcome.canceled,
        'failed': InAppUpdateOutcome.failed,
        'unavailable': InAppUpdateOutcome.unavailable,
      };

      for (final MapEntry(key: reply, value: outcome) in outcomes.entries) {
        test('maps "$reply" to ${outcome.name}', () async {
          answer('startImmediateUpdate', () => reply);

          expect(await service.startImmediateUpdate(), equals(outcome));
        });
      }

      test('reports unavailable when the update cannot start', () async {
        answer(
          'startImmediateUpdate',
          () => throw PlatformException(code: 'error'),
        );

        expect(
          await service.startImmediateUpdate(),
          equals(InAppUpdateOutcome.unavailable),
        );
      });

      test('reports unavailable when the native channel is missing', () async {
        expect(
          await service.startImmediateUpdate(),
          equals(InAppUpdateOutcome.unavailable),
        );
      });
    });
  });
}
