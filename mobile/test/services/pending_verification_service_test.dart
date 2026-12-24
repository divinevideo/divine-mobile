// ABOUTME: Tests for PendingVerification expiry window
// ABOUTME: Verifies the 24h verify window so the PIN path works on late return

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

class _PublicationStore extends InMemorySharedPreferencesStore {
  _PublicationStore({this.optimisticOnFailure = false}) : super.empty();

  final bool optimisticOnFailure;
  final durableValues = <String, Object>{};
  bool refuseNext = false;
  bool throwOnRefusal = false;
  bool failReads = false;
  Future<void> Function()? beforeNextRead;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (refuseNext) {
      refuseNext = false;
      if (optimisticOnFailure) await super.setValue(valueType, key, value);
      if (throwOnRefusal) throw StateError('synthetic publication failure');
      return false;
    }
    final result = await super.setValue(valueType, key, value);
    durableValues[key] = value;
    return result;
  }

  @override
  Future<Map<String, Object>> getAll() async {
    if (failReads) throw StateError('synthetic read failure');
    final before = beforeNextRead;
    beforeNextRead = null;
    await before?.call();
    return super.getAll();
  }
}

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
    late SharedPreferences preferences;
    late SharedPreferencesStorePlatform originalStore;
    late PendingVerificationStorageQueue queue;
    late String Function() newRecordKey;

    setUp(() async {
      originalStore = SharedPreferencesStorePlatform.instance;
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      storage = _MockFlutterSecureStorage();
      storedValues = <String, String>{};
      queue = PendingVerificationStorageQueue();
      var recordNumber = 0;
      newRecordKey = () =>
          'pending_verification_record_${String.fromCharCode(97 + recordNumber++)}';
      service = PendingVerificationService(
        storage,
        preferences,
        storageQueue: queue,
        newRecordKey: newRecordKey,
      );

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

    tearDown(() {
      SharedPreferences.resetStatic();
      SharedPreferencesStorePlatform.instance = originalStore;
    });

    for (final boundary in ['queue', 'backend']) {
      test(
        'saved identity rejects same-email successor before $boundary selection',
        () async {
          final platform = _PublicationStore();
          SharedPreferencesStorePlatform.instance = platform;
          final older = (await service.save(
            deviceCode: 'older',
            verifier: 'older-verifier',
            email: 'shared@example.com',
          ))!;
          SharedPreferences.resetStatic();
          final other = PendingVerificationService(
            storage,
            await SharedPreferences.getInstance(),
            storageQueue: PendingVerificationStorageQueue(),
          );
          final entered = Completer<void>();
          final release = Completer<void>();
          Future<void> hold() async {
            entered.complete();
            await release.future;
          }

          Future<void>? blocked;
          if (boundary == 'queue') {
            blocked = queue.run(hold);
          } else {
            platform.beforeNextRead = hold;
          }
          final selecting = service.loadAttempt(older.attemptId!);
          await entered.future;
          final newer = (await other.save(
            deviceCode: 'newer',
            verifier: 'newer-verifier',
            email: 'shared@example.com',
          ))!;
          expect(older.attemptId, isNot(newer.attemptId));
          release.complete();
          await blocked;
          expect(await selecting, isNull);
          expect((await other.load())?.deviceCode, 'newer');
          expect((await other.load())?.email, older.email);
        },
      );
    }

    for (final legacy in [false, true]) {
      test(
        'attempt identity cannot revive consumed payload (legacy $legacy)',
        () async {
          if (legacy) {
            storedValues.addAll({
              'pending_verification_device_code': 'older',
              'pending_verification_verifier': 'older-verifier',
              'pending_verification_email': 'shared@example.com',
              'pending_verification_created_at': DateTime.now()
                  .toIso8601String(),
            });
          } else {
            await service.save(
              deviceCode: 'older',
              verifier: 'older-verifier',
              email: 'shared@example.com',
            );
          }
          final older = (await service.load())!;
          when(() => storage.delete(key: any(named: 'key')))
              .thenThrow(StateError('synthetic delete refusal'));
          await service.clearAttempt(older);
          expect(await service.loadAttempt(older.attemptId!), isNull);
          await service.save(
            deviceCode: 'newer',
            verifier: 'newer-verifier',
            email: 'shared@example.com',
          );
          expect(await service.loadAttempt(older.attemptId!), isNull);
          expect((await service.load())?.deviceCode, 'newer');
        },
      );
    }

    test(
      'attempt cleanup ignores missing or foreign record identity',
      () async {
        await service.save(
          deviceCode: 'current',
          verifier: 'current-verifier',
          email: 'current@example.com',
        );
        await service.clearAttempt(
          PendingVerification(
            deviceCode: 'unowned',
            verifier: 'unowned-verifier',
            email: 'unowned@example.com',
            createdAt: DateTime.now(),
          ),
        );
        storedValues['unrelated_secure_key'] = 'synthetic unrelated value';
        final before = Map<String, String>.of(storedValues);
        await service.clearAttempt(
          PendingVerification(
            attemptId: 'unrelated_secure_key',
            deviceCode: 'unowned',
            verifier: 'unowned-verifier',
            email: 'unowned@example.com',
            createdAt: DateTime.now(),
          ),
        );
        expect(storedValues, before);
        expect((await service.load())?.deviceCode, 'current');
      },
    );

    for (final legacy in [false, true]) {
      for (final writeFails in [false, true]) {
        for (final deleteFails in [false, true]) {
          test(
            'attempt cleanup independent I/O: legacy $legacy, write failure $writeFails, delete failure $deleteFails',
            () async {
              if (legacy) {
                storedValues.addAll({
                  'pending_verification_device_code': 'consumed-device',
                  'pending_verification_verifier': 'consumed-verifier',
                  'pending_verification_email': 'consumed@example.com',
                  'pending_verification_created_at': DateTime.now()
                      .toIso8601String(),
                });
              } else {
                await service.save(
                  deviceCode: 'consumed-device',
                  verifier: 'consumed-verifier',
                  email: 'consumed@example.com',
                );
              }
              final attempt = (await service.load())!;
              final pointer = preferences.getString(
                'pending_verification_committed_slot',
              );
              final writeKey = legacy
                  ? 'pending_verification_created_at'
                  : attempt.attemptId!;
              if (writeFails) {
                when(
                  () => storage.write(
                    key: writeKey,
                    value: any(named: 'value'),
                  ),
                ).thenAnswer(
                  (_) async =>
                      throw StateError('synthetic tombstone write refusal'),
                );
              }
              if (deleteFails) {
                when(() => storage.delete(key: any(named: 'key'))).thenAnswer(
                  (_) async => throw StateError('synthetic deletion refusal'),
                );
              }
              await LogCaptureService().clearAllLogs();
              clearInteractions(storage);
              await service.clearAttempt(attempt);
              verify(
                () => storage.write(
                  key: writeKey,
                  value: any(named: 'value'),
                ),
              ).called(1);
              final deletedKeys = legacy
                  ? [
                      'pending_verification_device_code',
                      'pending_verification_verifier',
                      'pending_verification_email',
                      'pending_verification_created_at',
                      'pending_verification_invite_code',
                      'pending_verification_owner_public_key_hex',
                    ]
                  : [attempt.attemptId!];
              for (final key in deletedKeys) {
                verify(() => storage.delete(key: key)).called(1);
              }
              expect(
                preferences.getString('pending_verification_committed_slot'),
                pointer,
              );
              final warnings = LogCaptureService()
                  .getRecentLogs()
                  .map((entry) => entry.message)
                  .join('\n');
              if (writeFails && deleteFails) {
                expect(warnings, contains('may remain resumable'));
                // With every persistence operation refused, neither this runtime
                // nor a restarted one can honestly claim durable consumption.
                expect((await service.load())?.deviceCode, attempt.deviceCode);
                final cold = PendingVerificationService(
                  storage,
                  preferences,
                  storageQueue: PendingVerificationStorageQueue(),
                );
                expect((await cold.load())?.deviceCode, attempt.deviceCode);
              } else {
                expect(await service.load(), isNull);
              }
              // A fault consuming A must not poison publication or another record.
              await service.save(
                deviceCode: 'successor-device',
                verifier: 'successor-verifier',
                email: attempt.email,
              );
              expect((await service.load())?.deviceCode, 'successor-device');
            },
          );
        }
      }
    }

    test(
      'uncertain publication blocks both attempt cleanup operations',
      () async {
        final platform = _PublicationStore();
        SharedPreferencesStorePlatform.instance = platform;
        final attempt = (await service.save(
          deviceCode: 'original',
          verifier: 'original-verifier',
          email: 'original@example.com',
        ))!;
        platform.refuseNext = true;
        await expectLater(
          service.save(
            deviceCode: 'uncertain',
            verifier: 'uncertain-verifier',
            email: 'uncertain@example.com',
          ),
          throwsStateError,
        );
        final before = Map<String, String>.of(storedValues);
        clearInteractions(storage);
        await service.clearAttempt(attempt);
        verifyNever(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        );
        verifyNever(() => storage.delete(key: any(named: 'key')));
        expect(storedValues, before);
      },
    );

    test('attempt cleanup write failure cannot erase another tab', () async {
      await service.save(
        deviceCode: 'older',
        verifier: 'older-verifier',
        email: 'older@example.com',
      );
      final attempt = (await service.load())!;
      final other = PendingVerificationService(
        storage,
        preferences,
        storageQueue: PendingVerificationStorageQueue(),
      );
      await other.save(
        deviceCode: 'newer',
        verifier: 'newer-verifier',
        email: 'newer@example.com',
      );
      when(
        () => storage.write(key: 'pending_verification_record_a', value: '{}'),
      ).thenThrow(StateError('synthetic consumed-record write failure'));
      await service.clearAttempt(attempt);
      expect((await other.load())?.deviceCode, 'newer');
      expect((await other.load())?.verifier, 'newer-verifier');
    });

    test(
      'attempt cleanup does not change a newer publication during deletion',
      () async {
        await service.save(
          deviceCode: 'older',
          verifier: 'older-verifier',
          email: 'older@example.com',
        );
        final attempt = (await service.load())!;
        final entered = Completer<void>();
        final release = Completer<void>();
        var held = false;
        when(() => storage.delete(key: 'pending_verification_record_a'))
            .thenAnswer((_) async {
              if (!held) {
                held = true;
                entered.complete();
                await release.future;
              }
              storedValues.remove('pending_verification_record_a');
            });
        final clearing = service.clearAttempt(attempt);
        await entered.future;
        SharedPreferences.resetStatic();
        final other = PendingVerificationService(
          storage,
          await SharedPreferences.getInstance(),
          storageQueue: PendingVerificationStorageQueue(),
        );
        await other.save(
          deviceCode: 'newer',
          verifier: 'newer-verifier',
          email: 'newer@example.com',
        );
        release.complete();
        await clearing;
        expect((await other.load())?.deviceCode, 'newer');
        expect((await other.load())?.verifier, 'newer-verifier');
      },
    );

    test(
      'attempt cleanup leaves a legacy successor publication alone',
      () async {
        storedValues.addAll({
          'pending_verification_device_code': 'legacy',
          'pending_verification_verifier': 'legacy-verifier',
          'pending_verification_email': 'legacy@example.com',
          'pending_verification_created_at': DateTime.now().toIso8601String(),
        });
        final legacy = (await service.load())!;
        final other = PendingVerificationService(
          storage,
          preferences,
          storageQueue: PendingVerificationStorageQueue(),
        );
        await other.save(
          deviceCode: 'newer',
          verifier: 'newer-verifier',
          email: 'newer@example.com',
        );
        await service.clearAttempt(legacy);
        expect((await other.load())?.deviceCode, 'newer');
        expect(
          storedValues,
          isNot(contains('pending_verification_device_code')),
        );
      },
    );

    for (final legacy in [false, true]) {
      test(
        'attempt cleanup remains unreadable after failed deletion (legacy $legacy)',
        () async {
          if (legacy) {
            storedValues.addAll({
              'pending_verification_device_code': 'older',
              'pending_verification_verifier': 'older-verifier',
              'pending_verification_email': 'older@example.com',
              'pending_verification_created_at': DateTime.now()
                  .toIso8601String(),
            });
          } else {
            await service.save(
              deviceCode: 'older',
              verifier: 'older-verifier',
              email: 'older@example.com',
            );
          }
          final attempt = (await service.load())!;
          when(() => storage.delete(key: any(named: 'key')))
              .thenThrow(StateError('synthetic delete failure'));
          await service.clearAttempt(attempt);
          expect(await service.load(), isNull);
          final cold = PendingVerificationService(
            storage,
            preferences,
            storageQueue: PendingVerificationStorageQueue(),
          );
          expect(await cold.load(), isNull);
        },
      );
    }

    test(
      'independent runtimes cannot overwrite a published staged record',
      () async {
        await service.save(
          deviceCode: 'original',
          verifier: 'original-verifier',
          email: 'original@example.com',
        );
        final other = PendingVerificationService(
          storage,
          preferences,
          storageQueue: PendingVerificationStorageQueue(),
        );
        final entered = Completer<void>();
        final release = Completer<void>();
        var current = true;
        when(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenAnswer((invocation) async {
          final key = invocation.namedArguments[#key]! as String;
          final value = invocation.namedArguments[#value]! as String;
          if ((jsonDecode(value) as Map<String, dynamic>)['deviceCode'] ==
              'retired') {
            entered.complete();
            await release.future;
          }
          storedValues[key] = value;
        });
        final lateSave = service.save(
          deviceCode: 'retired',
          verifier: 'retired-verifier',
          email: 'retired@example.com',
          isCurrentActivation: () => current,
        );
        await entered.future;
        await other.save(
          deviceCode: 'published',
          verifier: 'published-verifier',
          email: 'published@example.com',
        );
        expect((await other.load())?.deviceCode, 'published');
        current = false;
        release.complete();
        await lateSave;
        expect((await other.load())?.deviceCode, 'published');
      },
    );

    test('expired read cannot clear another runtime publication', () async {
      await service.save(
        deviceCode: 'expired',
        verifier: 'expired-verifier',
        email: 'expired@example.com',
      );
      const oldKey = 'pending_verification_record_a';
      final expiredRecord =
          jsonDecode(storedValues[oldKey]!) as Map<String, dynamic>;
      expiredRecord['createdAt'] = DateTime.now()
          .subtract(const Duration(hours: 25))
          .toIso8601String();
      storedValues[oldKey] = jsonEncode(expiredRecord);
      final entered = Completer<void>();
      final release = Completer<void>();
      when(() => storage.read(key: oldKey)).thenAnswer((_) async {
        final captured = storedValues[oldKey];
        entered.complete();
        await release.future;
        return captured;
      });
      final expiredLoad = service.load();
      await entered.future;
      final other = PendingVerificationService(
        storage,
        preferences,
        storageQueue: PendingVerificationStorageQueue(),
      );
      await other.save(
        deviceCode: 'fresh',
        verifier: 'fresh-verifier',
        email: 'fresh@example.com',
      );
      expect((await other.load())?.deviceCode, 'fresh');
      release.complete();
      expect(await expiredLoad, isNull);
      final cold = PendingVerificationService(
        storage,
        preferences,
        storageQueue: PendingVerificationStorageQueue(),
      );
      expect((await cold.load())?.deviceCode, 'fresh');
    });

    group('failed publication fencing', () {
      for (final throwsError in [false, true]) {
        for (final optimistic in [false, true]) {
          test(
            'failed save publication '
            '(${throwsError ? 'error' : 'false'}, platform cache $optimistic) '
            'fences storage and preserves the durable slot',
            () async {
              final platform = _PublicationStore(
                optimisticOnFailure: optimistic,
              )..throwOnRefusal = throwsError;
              SharedPreferencesStorePlatform.instance = platform;
              final original = (await service.save(
                deviceCode: 'original',
                verifier: 'original-verifier',
                email: 'original@example.com',
              ))!;
              platform.refuseNext = true;
              await expectLater(
                service.save(
                  deviceCode: 'failed',
                  verifier: 'failed-verifier',
                  email: 'failed@example.com',
                ),
                throwsStateError,
              );
              expect(
                platform
                    .durableValues['flutter.pending_verification_committed_slot'],
                'pending_verification_record_a',
              );
              final preserved = Map<String, String>.of(storedValues);
              expect(preserved, contains('pending_verification_record_a'));
              expect(await service.load(), isNull);
              final recreated = PendingVerificationService(
                storage,
                preferences,
                storageQueue: queue,
              );
              await expectLater(
                recreated.save(
                  deviceCode: 'retired',
                  verifier: 'retired-verifier',
                  email: 'retired@example.com',
                  isCurrentActivation: () => false,
                ),
                throwsStateError,
              );
              await recreated.clearAttempt(original);
              expect(storedValues, preserved);
              expect(await recreated.load(), isNull);
              SharedPreferencesStorePlatform.instance =
                  InMemorySharedPreferencesStore.withData(
                    platform.durableValues,
                  );
              SharedPreferences.resetStatic();
              final coldPreferences = await SharedPreferences.getInstance();
              final cold = PendingVerificationService(
                storage,
                coldPreferences,
                storageQueue: PendingVerificationStorageQueue(),
              );
              expect((await cold.load())?.deviceCode, 'original');
            },
          );
        }
      }
    });

    test('failed durable read prevents slot reuse and restoration', () async {
      final platform = _PublicationStore();
      SharedPreferencesStorePlatform.instance = platform;
      await service.save(
        deviceCode: 'original',
        verifier: 'verifier',
        email: 'original@example.com',
      );
      final before = Map<String, String>.of(storedValues);
      expect(before, contains('pending_verification_record_a'));
      platform.failReads = true;
      await expectLater(
        service.save(
          deviceCode: 'unsafe',
          verifier: 'verifier',
          email: 'unsafe@example.com',
        ),
        throwsStateError,
      );
      expect(await service.load(), isNull);
      expect(storedValues, before);
      platform.failReads = false;
      expect((await service.load())?.deviceCode, 'original');
    });

    test('discards a save retired during a native write', () async {
      final started = Completer<void>();
      final release = Completer<void>();
      var current = true;
      when(
        () => storage.write(
          key: 'pending_verification_record_a',
          value: any(named: 'value'),
        ),
      ).thenAnswer((invocation) async {
        started.complete();
        await release.future;
        storedValues['pending_verification_record_a'] =
            invocation.namedArguments[#value]! as String;
      });
      final save = service.save(
        deviceCode: 'retired-device',
        verifier: 'retired-verifier',
        email: 'old@example.com',
        isCurrentActivation: () => current,
      );
      await started.future;
      expect(
        preferences.getString('pending_verification_committed_slot'),
        isNull,
      );
      current = false;
      release.complete();
      await save;

      expect(await service.load(), isNull);
      expect(
        await PendingVerificationService(
          storage,
          preferences,
          storageQueue: queue,
        ).load(),
        isNull,
      );
    });

    test('retired save cannot clobber a queued successor container', () async {
      final queue = PendingVerificationStorageQueue();
      final outgoing = PendingVerificationService(
        storage,
        preferences,
        storageQueue: queue,
        newRecordKey: newRecordKey,
      );
      final incoming = PendingVerificationService(
        storage,
        preferences,
        storageQueue: queue,
        newRecordKey: newRecordKey,
      );
      final started = Completer<void>();
      final release = Completer<void>();
      var current = true;
      when(
        () => storage.write(
          key: 'pending_verification_record_a',
          value: any(named: 'value'),
        ),
      ).thenAnswer((invocation) async {
        final value = invocation.namedArguments[#value]! as String;
        if ((jsonDecode(value) as Map<String, dynamic>)['deviceCode'] ==
            'old-device') {
          started.complete();
          await release.future;
        }
        storedValues['pending_verification_record_a'] = value;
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
        final restored = await PendingVerificationService(
          storage,
          preferences,
          storageQueue: queue,
        ).load();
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
          key: 'pending_verification_record_a',
          value: any(named: 'value'),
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
      when(
        () => storage.write(
          key: 'pending_verification_record_a',
          value: any(named: 'value'),
        ),
      ).thenAnswer((invocation) async {
        storedValues['pending_verification_record_a'] =
            invocation.namedArguments[#value]! as String;
      });
      await service.save(
        deviceCode: 'healthy-device',
        verifier: 'healthy-verifier',
        email: 'healthy@example.com',
      );
      expect((await service.load())?.deviceCode, 'healthy-device');
    });

    test(
      'retired staging remains unreadable even when all deletes fail',
      () async {
        var current = true;
        when(
          () => storage.write(
            key: 'pending_verification_record_a',
            value: any(named: 'value'),
          ),
        ).thenAnswer((invocation) async {
          storedValues['pending_verification_record_a'] =
              invocation.namedArguments[#value]! as String;
          current = false;
        });
        when(
          () => storage.delete(key: any(named: 'key')),
        ).thenAnswer(
          (_) async => throw StateError('synthetic cleanup failure'),
        );
        await service.save(
          deviceCode: 'retiring-device',
          verifier: 'retiring-verifier',
          email: 'old@example.com',
          isCurrentActivation: () => current,
        );
        expect(storedValues, contains('pending_verification_record_a'));
        expect(await service.load(), isNull);
        expect(
          await PendingVerificationService(
            storage,
            preferences,
            storageQueue: queue,
          ).load(),
          isNull,
        );
        expect(await service.hasPending(), isFalse);
      },
    );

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

    test(
      'a retired replacement preserves the committed verification',
      () async {
        await service.save(
          deviceCode: 'original-device',
          verifier: 'original-verifier',
          email: 'original@example.com',
        );
        final started = Completer<void>();
        final release = Completer<void>();
        var current = true;
        when(
          () => storage.write(
            key: 'pending_verification_record_b',
            value: any(named: 'value'),
          ),
        ).thenAnswer((invocation) async {
          started.complete();
          await release.future;
          storedValues['pending_verification_record_b'] =
              invocation.namedArguments[#value]! as String;
        });
        final save = service.save(
          deviceCode: 'retired-device',
          verifier: 'retired-verifier',
          email: 'retired@example.com',
          isCurrentActivation: () => current,
        );
        await started.future;
        expect(
          preferences.getString('pending_verification_committed_slot'),
          'pending_verification_record_a',
        );
        current = false;
        release.complete();
        await save;
        final pending = await PendingVerificationService(
          storage,
          preferences,
          storageQueue: queue,
        ).load();
        expect(pending, isNotNull);
        expect(pending!.deviceCode, 'original-device');
        expect(pending.verifier, 'original-verifier');
        expect(pending.email, 'original@example.com');
      },
    );

    test(
      'consuming the current attempt stays durable when native deletes fail',
      () async {
        final attempt = (await service.save(
          deviceCode: 'device',
          verifier: 'verifier',
          email: 'test@example.com',
        ))!;
        when(
          () => storage.delete(key: any(named: 'key')),
        ).thenAnswer((_) async => throw StateError('synthetic delete failure'));
        await service.clearAttempt(attempt);
        expect(storedValues, contains('pending_verification_record_a'));
        expect(
          await PendingVerificationService(
            storage,
            preferences,
            storageQueue: queue,
          ).load(),
          isNull,
        );
      },
    );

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
      storedValues.addAll({
        'pending_verification_device_code': 'device123',
        'pending_verification_verifier': 'verifier456',
        'pending_verification_email': 'test@example.com',
        'pending_verification_created_at': DateTime.now().toIso8601String(),
      });

      final pending = await service.load();
      expect(pending, isNotNull);
      expect(pending!.ownerPublicKeyHex, isNull);
    });

    test(
      'successful replacements use unique records and clean the old one',
      () async {
        for (final device in ['first', 'second', 'third']) {
          await service.save(
            deviceCode: device,
            verifier: 'verifier',
            email: 'test@example.com',
          );
          expect((await service.load())?.deviceCode, device);
          expect(await service.hasPending(), isTrue);
        }
        expect(
          storedValues.keys,
          unorderedEquals([
            'pending_verification_record_c',
          ]),
        );
      },
    );

    test(
      'retirement after publication preserves the completed record',
      () async {
        var current = true;
        final entered = Completer<void>();
        final release = Completer<void>();
        when(
          () => storage.delete(key: 'pending_verification_invite_code'),
        ).thenAnswer((_) async {
          entered.complete();
          await release.future;
        });
        final save = service.save(
          deviceCode: 'committed-device',
          verifier: 'verifier',
          email: 'test@example.com',
          isCurrentActivation: () => current,
        );
        await entered.future;
        expect(
          preferences.getString('pending_verification_committed_slot'),
          'pending_verification_record_a',
        );
        current = false;
        release.complete();
        await save;
        when(
          () => storage.delete(key: 'pending_verification_invite_code'),
        ).thenAnswer((_) async {});
        expect(
          (await PendingVerificationService(
            storage,
            preferences,
            storageQueue: queue,
          ).load())?.deviceCode,
          'committed-device',
        );
      },
    );

    group('legacy record retirement', () {
      setUp(() {
        storedValues.addAll({
          'pending_verification_device_code': 'old-device',
          'pending_verification_verifier': 'old-verifier',
          'pending_verification_email': 'old@example.com',
          'pending_verification_created_at': DateTime.now().toIso8601String(),
        });
      });

      test(
        'a committed save removes the unreachable legacy credentials',
        () async {
          expect((await service.load())?.deviceCode, 'old-device');

          await service.save(
            deviceCode: 'new-device',
            verifier: 'new-verifier',
            email: 'new@example.com',
          );

          expect((await service.load())?.deviceCode, 'new-device');
          expect(
            storedValues.keys.where(
              (key) => !key.startsWith('pending_verification_record_'),
            ),
            isEmpty,
          );
        },
      );

      test(
        'a committed save also retires legacy data behind an existing pointer',
        () async {
          await preferences.setString(
            'pending_verification_committed_slot',
            'pending_verification_record_previous',
          );
          storedValues['pending_verification_record_previous'] = '{}';

          await service.save(
            deviceCode: 'new-device',
            verifier: 'new-verifier',
            email: 'new@example.com',
          );

          expect((await service.load())?.deviceCode, 'new-device');
          expect(
            storedValues.keys.where(
              (key) => !key.startsWith('pending_verification_record_'),
            ),
            isEmpty,
          );
        },
      );

      test(
        'a staging failure preserves the resumable legacy credentials',
        () async {
          when(
            () => storage.write(
              key: any(named: 'key'),
              value: any(named: 'value'),
            ),
          ).thenThrow(StateError('synthetic staging refusal'));

          await expectLater(
            service.save(
              deviceCode: 'new-device',
              verifier: 'new-verifier',
              email: 'new@example.com',
            ),
            throwsStateError,
          );

          expect((await service.load())?.deviceCode, 'old-device');
          expect((await service.load())?.verifier, 'old-verifier');
        },
      );

      test(
        'legacy deletion refusal does not revoke the committed successor',
        () async {
          when(() => storage.delete(key: 'pending_verification_verifier'))
              .thenThrow(StateError('synthetic deletion refusal'));

          await service.save(
            deviceCode: 'new-device',
            verifier: 'new-verifier',
            email: 'new@example.com',
          );

          expect((await service.load())?.deviceCode, 'new-device');
          expect(storedValues['pending_verification_verifier'], 'old-verifier');
          expect(
            storedValues,
            isNot(contains('pending_verification_device_code')),
          );
        },
      );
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

    test(
      'empty cold reopens skip storage after 24h until a new slot commits',
      () async {
        var clock = DateTime.utc(2026, 12, 24);
        final timed = PendingVerificationService(
          storage,
          preferences,
          storageQueue: PendingVerificationStorageQueue(),
          now: () => clock,
        );

        expect(await timed.load(), isNull);
        verify(
          () => storage.read(key: 'pending_verification_device_code'),
        ).called(1);

        // Within the 24h verification window, cold reopens still retry storage
        // so a silent Android EncryptedSharedPreferences init fallback cannot
        // hide an unexpired legacy record.
        clearInteractions(storage);
        clock = clock.add(const Duration(hours: 23));
        final withinWindow = PendingVerificationService(
          storage,
          preferences,
          storageQueue: PendingVerificationStorageQueue(),
          now: () => clock,
        );
        expect(await withinWindow.load(), isNull);
        verify(
          () => storage.read(key: 'pending_verification_device_code'),
        ).called(1);

        // Once 24h have elapsed since the first empty observation (not reset by
        // the intermediate check), any legacy record is guaranteed expired.
        clearInteractions(storage);
        clock = clock.add(const Duration(hours: 1, minutes: 1));
        final cold = PendingVerificationService(
          storage,
          preferences,
          storageQueue: PendingVerificationStorageQueue(),
          now: () => clock,
        );
        expect(await cold.load(), isNull);
        verifyNever(() => storage.read(key: any(named: 'key')));

        final saved = await timed.save(
          deviceCode: 'fresh',
          verifier: 'proof',
          email: 'synthetic@example.invalid',
        );
        expect((await cold.load())?.attemptId, saved!.attemptId);
        await timed.clearAttempt(saved);
        clearInteractions(storage);
        expect(await cold.load(), isNull);
        verifyNever(() => storage.read(key: any(named: 'key')));
      },
    );

    test(
      'a silent null legacy read still recovers within the 24h window',
      () async {
        var clock = DateTime.utc(2026, 12, 24);
        final first = PendingVerificationService(
          storage,
          preferences,
          storageQueue: PendingVerificationStorageQueue(),
          now: () => clock,
        );
        // Simulate EncryptedSharedPreferences falling back to empty prefs.
        expect(await first.load(), isNull);

        storedValues.addAll({
          'pending_verification_device_code': 'existing',
          'pending_verification_verifier': 'proof',
          'pending_verification_email': 'synthetic@example.invalid',
          'pending_verification_created_at': DateTime.now().toIso8601String(),
        });
        clock = clock.add(const Duration(hours: 1));
        final reopened = PendingVerificationService(
          storage,
          preferences,
          storageQueue: PendingVerificationStorageQueue(),
          now: () => clock,
        );
        expect((await reopened.load())?.deviceCode, 'existing');
      },
    );

    test('iOS and secure publication do not skip storage reads', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
      });

      final saved = await service.save(
        deviceCode: 'ios-device',
        verifier: 'proof',
        email: 'synthetic@example.invalid',
      );
      await service.clearAttempt(saved!);
      clearInteractions(storage);
      expect(await service.load(), isNull);
      verify(() => storage.read(key: saved.attemptId!)).called(1);

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final secure = PendingVerificationService(
        storage,
        preferences,
        storageQueue: PendingVerificationStorageQueue(),
        useSecurePublication: true,
      );
      final secureSaved = await secure.save(
        deviceCode: 'win-device',
        verifier: 'proof',
        email: 'synthetic@example.invalid',
      );
      await secure.clearAttempt(secureSaved!);
      clearInteractions(storage);
      expect(await secure.load(), isNull);
      verify(() => storage.read(key: secureSaved.attemptId!)).called(1);
    });

    test(
      'failed deletion of an expired slot does not cache it as empty',
      () async {
        final saved = await service.save(
          deviceCode: 'old-device',
          verifier: 'proof',
          email: 'synthetic@example.invalid',
        );
        final expiredAt = DateTime.now()
            .subtract(const Duration(hours: 25))
            .toIso8601String();
        storedValues[saved!.attemptId!] = jsonEncode({
          'deviceCode': 'old-device',
          'verifier': 'proof',
          'email': 'synthetic@example.invalid',
          'createdAt': expiredAt,
        });
        when(
          () => storage.delete(key: saved.attemptId!),
        ).thenThrow(Exception('delete failed'));

        expect(await service.load(), isNull);

        var deleted = false;
        when(() => storage.delete(key: saved.attemptId!)).thenAnswer((_) async {
          deleted = true;
          storedValues.remove(saved.attemptId);
        });

        expect(await service.load(), isNull);
        expect(deleted, isTrue);

        clearInteractions(storage);
        expect(await service.load(), isNull);
        verifyNever(() => storage.read(key: any(named: 'key')));
      },
    );

    test('a failed legacy read does not suppress a retry', () async {
      var failed = false;
      when(() => storage.read(key: 'pending_verification_device_code'))
          .thenAnswer((_) async {
            if (!failed) {
              failed = true;
              throw Exception('storage unavailable');
            }
            return 'existing';
          });
      storedValues.addAll({
        'pending_verification_verifier': 'proof',
        'pending_verification_email': 'synthetic@example.invalid',
        'pending_verification_created_at': DateTime.now().toIso8601String(),
      });
      expect(await service.load(), isNull);
      expect((await service.load())?.deviceCode, 'existing');
    });

    test('removes retired invite-code data once per device', () async {
      storedValues['pending_verification_invite_code'] = 'ABCD-EFGH';

      await service.load();
      await service.load();
      await PendingVerificationService(
        storage,
        preferences,
        storageQueue: PendingVerificationStorageQueue(),
      ).load();

      verify(
        () => storage.delete(key: 'pending_verification_invite_code'),
      ).called(1);
    });

    test('retries retired invite-code removal after it failed', () async {
      storedValues['pending_verification_invite_code'] = 'ABCD-EFGH';
      when(
        () => storage.delete(key: 'pending_verification_invite_code'),
      ).thenThrow(Exception('delete failed'));
      await service.load();
      expect(storedValues, contains('pending_verification_invite_code'));

      when(
        () => storage.delete(key: 'pending_verification_invite_code'),
      ).thenAnswer((_) async {
        storedValues.remove('pending_verification_invite_code');
      });
      await service.load();

      expect(
        storedValues,
        isNot(contains('pending_verification_invite_code')),
      );
    });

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

    test(
      'consuming a legacy attempt removes retired invite-code data',
      () async {
        storedValues['pending_verification_invite_code'] = 'ABCD-EFGH';

        await service.clearAttempt(
          PendingVerification(
            attemptId: 'legacy',
            deviceCode: 'legacy-device',
            verifier: 'legacy-verifier',
            email: 'legacy@example.com',
            createdAt: DateTime.now(),
          ),
        );

        expect(
          storedValues,
          isNot(contains('pending_verification_invite_code')),
        );
      },
    );
  });
}
