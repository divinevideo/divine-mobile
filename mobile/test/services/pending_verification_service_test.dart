// ABOUTME: Tests for PendingVerification expiry window
// ABOUTME: Verifies the 24h verify window so the PIN path works on late return

import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/pending_verification_service.dart';

class _MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  group(PendingVerification, () {
    PendingVerification pendingCreatedAgo(Duration age) {
      return PendingVerification(
        deviceCode: 'device123',
        verifier: 'verifier456',
        email: 'test@example.com',
        createdAt: DateTime.now().subtract(age),
      );
    }

    test('expiration window is 24 hours', () {
      expect(PendingVerification.expirationDuration, const Duration(hours: 24));
    });

    test('is not expired well within the 24h verify window', () {
      expect(pendingCreatedAgo(const Duration(hours: 23)).isExpired, isFalse);
    });

    test('is not expired just before 24h', () {
      expect(
        pendingCreatedAgo(const Duration(hours: 23, minutes: 59)).isExpired,
        isFalse,
      );
    });

    test('is expired after the 24h verify window', () {
      expect(pendingCreatedAgo(const Duration(hours: 25)).isExpired, isTrue);
    });

    test('data older than the previous 30-minute window is still valid', () {
      // Regression guard for the late-return PIN path: a user who returns an
      // hour later must still have the deviceCode + verifier to exchange.
      expect(pendingCreatedAgo(const Duration(hours: 1)).isExpired, isFalse);
    });
  });

  group(PendingVerificationService, () {
    late _MockFlutterSecureStorage storage;
    late Map<String, String> storedValues;
    late PendingVerificationService service;

    setUp(() {
      storage = _MockFlutterSecureStorage();
      storedValues = <String, String>{};
      service = PendingVerificationService(storage);

      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((invocation) async {
        final key = invocation.namedArguments[#key]! as String;
        final value = invocation.namedArguments[#value] as String?;
        if (value == null) {
          storedValues.remove(key);
        } else {
          storedValues[key] = value;
        }
      });
      when(() => storage.read(key: any(named: 'key'))).thenAnswer(
        (invocation) async =>
            storedValues[invocation.namedArguments[#key]! as String],
      );
      when(() => storage.delete(key: any(named: 'key'))).thenAnswer((
        invocation,
      ) async {
        storedValues.remove(invocation.namedArguments[#key]! as String);
      });
    });

    test('discards a save retired during a native write', () async {
      final started = Completer<void>();
      final release = Completer<void>();
      var current = true;
      when(
        () => storage.write(
          key: 'pending_verification_device_code',
          value: 'retired-device',
        ),
      ).thenAnswer((_) async {
        started.complete();
        await release.future;
        storedValues['pending_verification_device_code'] = 'retired-device';
      });
      final save = service.save(
        deviceCode: 'retired-device',
        verifier: 'retired-verifier',
        email: 'old@example.com',
        isCurrentActivation: () => current,
      );
      await started.future;
      expect(storedValues, contains('pending_verification_verifier'));
      current = false;
      release.complete();
      await save;

      expect(await service.load(), isNull);
      expect(storedValues, isEmpty);
    });

    test('retired save cannot clobber a queued successor container', () async {
      final queue = PendingVerificationStorageQueue();
      final outgoing = PendingVerificationService(storage, storageQueue: queue);
      final incoming = PendingVerificationService(storage, storageQueue: queue);
      final started = Completer<void>();
      final release = Completer<void>();
      var current = true;
      when(
        () => storage.write(
          key: 'pending_verification_device_code',
          value: 'old-device',
        ),
      ).thenAnswer((_) async {
        started.complete();
        await release.future;
        storedValues['pending_verification_device_code'] = 'old-device';
      });
      final oldSave = outgoing.save(
        deviceCode: 'old-device',
        verifier: 'old-verifier',
        email: 'old@example.com',
        isCurrentActivation: () => current,
      );
      await started.future;
      current = false;
      final newSave = incoming.save(
        deviceCode: 'new-device',
        verifier: 'new-verifier',
        email: 'new@example.com',
      );
      release.complete();
      await Future.wait([oldSave, newSave]);

      final pending = await incoming.load();
      expect(pending, isNotNull);
      expect(pending!.deviceCode, 'new-device');
      expect(pending.verifier, 'new-verifier');
      expect(pending.email, 'new@example.com');
    });

    test(
      'a completed current save remains restorable by a new service',
      () async {
        const owner =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        var current = true;
        await service.save(
          deviceCode: 'device123',
          verifier: 'verifier456',
          email: 'test@example.com',
          ownerPublicKeyHex: owner,
          isCurrentActivation: () => current,
        );
        current = false;
        final restored = await PendingVerificationService(storage).load();
        expect(restored, isNotNull);
        expect(restored!.deviceCode, 'device123');
        expect(restored.ownerPublicKeyHex, owner);
      },
    );

    test(
      'an already retired save leaves a successor record untouched',
      () async {
        await service.save(
          deviceCode: 'current-device',
          verifier: 'current-verifier',
          email: 'current@example.com',
        );
        await service.save(
          deviceCode: 'retired-device',
          verifier: 'retired-verifier',
          email: 'old@example.com',
          isCurrentActivation: () => false,
        );
        final pending = await service.load();
        expect(pending, isNotNull);
        expect(pending!.deviceCode, 'current-device');
      },
    );

    test('a failed storage operation does not poison the queue', () async {
      when(
        () => storage.write(
          key: 'pending_verification_device_code',
          value: 'failing-device',
        ),
      ).thenThrow(StateError('synthetic storage failure'));
      await expectLater(
        service.save(
          deviceCode: 'failing-device',
          verifier: 'failing-verifier',
          email: 'failed@example.com',
        ),
        throwsStateError,
      );
      await service.save(
        deviceCode: 'healthy-device',
        verifier: 'healthy-verifier',
        email: 'healthy@example.com',
      );
      expect((await service.load())?.deviceCode, 'healthy-device');
    });

    test('retired-save cleanup failure is not reported as success', () async {
      var current = true;
      when(
        () => storage.write(
          key: 'pending_verification_device_code',
          value: 'retiring-device',
        ),
      ).thenAnswer((_) async {
        storedValues['pending_verification_device_code'] = 'retiring-device';
        current = false;
      });
      when(
        () => storage.delete(key: 'pending_verification_verifier'),
      ).thenThrow(StateError('synthetic cleanup failure'));
      await expectLater(
        service.save(
          deviceCode: 'retiring-device',
          verifier: 'retiring-verifier',
          email: 'old@example.com',
          isCurrentActivation: () => current,
        ),
        throwsStateError,
      );
    });

    test('expired load clears within the same storage operation', () async {
      storedValues.addAll({
        'pending_verification_device_code': 'expired-device',
        'pending_verification_verifier': 'expired-verifier',
        'pending_verification_email': 'old@example.com',
        'pending_verification_created_at': DateTime.now()
            .subtract(const Duration(hours: 25))
            .toIso8601String(),
      });
      expect(storedValues, contains('pending_verification_device_code'));
      expect(await service.load(), isNull);
      expect(storedValues, isEmpty);
    });

    test('round-trips the full owner public-key hex', () async {
      const ownerPublicKeyHex =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

      await service.save(
        deviceCode: 'device123',
        verifier: 'verifier456',
        email: 'test@example.com',
        ownerPublicKeyHex: ownerPublicKeyHex,
      );

      final pending = await service.load();
      expect(pending, isNotNull);
      expect(pending!.ownerPublicKeyHex, ownerPublicKeyHex);
    });

    test('loads a legacy ownerless record as ownerless', () async {
      await service.save(
        deviceCode: 'device123',
        verifier: 'verifier456',
        email: 'test@example.com',
      );

      final pending = await service.load();
      expect(pending, isNotNull);
      expect(pending!.ownerPublicKeyHex, isNull);
    });

    test('save removes retired invite-code data', () async {
      storedValues['pending_verification_invite_code'] = 'ABCD-EFGH';

      await service.save(
        deviceCode: 'device123',
        verifier: 'verifier456',
        email: 'test@example.com',
      );

      expect(storedValues, isNot(contains('pending_verification_invite_code')));
    });

    test(
      'load removes retired invite-code data during startup restore',
      () async {
        storedValues['pending_verification_invite_code'] = 'ABCD-EFGH';

        await service.load();

        expect(
          storedValues,
          isNot(contains('pending_verification_invite_code')),
        );
      },
    );

    test('load continues when retired invite-code deletion fails', () async {
      storedValues
        ..['pending_verification_device_code'] = 'device123'
        ..['pending_verification_verifier'] = 'verifier456'
        ..['pending_verification_email'] = 'test@example.com'
        ..['pending_verification_created_at'] = DateTime.now()
            .toIso8601String();
      when(
        () => storage.delete(key: 'pending_verification_invite_code'),
      ).thenThrow(Exception('delete failed'));

      final pending = await service.load();

      expect(pending, isNotNull);
      expect(pending!.deviceCode, 'device123');
    });

    test('clear removes retired invite-code data', () async {
      storedValues['pending_verification_invite_code'] = 'ABCD-EFGH';

      await service.clear();

      expect(storedValues, isNot(contains('pending_verification_invite_code')));
    });
  });
}
