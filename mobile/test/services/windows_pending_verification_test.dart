// ABOUTME: Models the pinned Windows cached preferences and whole-map secure backend
// ABOUTME: Exercises real pending-verification operations with isolated synthetic data

import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/file_storage_transaction.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/services/windows_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

const _pointer = 'pending_verification_committed_slot';

/// Like shared_preferences_windows 2.4.1, getAll returns a process cache,
/// while every write replaces the complete durable preferences map.
class _CachedPreferences extends SharedPreferencesStorePlatform {
  _CachedPreferences(this.disk) : cache = Map.of(disk);
  final Map<String, Object> disk;
  final Map<String, Object> cache;

  void _flush() => disk
    ..clear()
    ..addAll(cache);

  @override
  Future<Map<String, Object>> getAll() async => Map.of(cache);

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    cache[key] = value;
    _flush();
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    cache.remove(key);
    _flush();
    return true;
  }

  @override
  Future<bool> clear() async {
    cache.clear();
    _flush();
    return true;
  }
}

/// Like the default Windows 3.1.2 FFI backend, each mutating operation
/// loads a fresh complete map, suspends, then replaces that complete map.
class _WholeMapStorage extends FlutterSecureStoragePlatform {
  final disk = <String, String>{};
  bool failPointerWrite = false;
  bool commitBeforeFailure = false;
  int active = 0;
  int maxActive = 0;
  Future<void> Function(String key)? beforeWrite;

  Future<void> _change(
    String key,
    void Function(Map<String, String>) change,
  ) async {
    active++;
    if (active > maxActive) maxActive = active;
    try {
      final snapshot = Map<String, String>.of(disk);
      await beforeWrite?.call(key);
      await Future<void>.delayed(Duration.zero);
      change(snapshot);
      if (key == _pointer && failPointerWrite && !commitBeforeFailure) {
        throw StateError('synthetic pointer refusal');
      }
      disk
        ..clear()
        ..addAll(snapshot);
      if (key == _pointer && failPointerWrite) {
        throw StateError('synthetic uncertain commit');
      }
    } finally {
      active--;
    }
  }

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) => _change(key, (values) => values[key] = value);
  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) => _change(key, (values) => values.remove(key));
  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async => disk[key];
  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) async => disk.containsKey(key);
  @override
  Future<Map<String, String>> readAll({
    required Map<String, String> options,
  }) async => Map.of(disk);
  @override
  Future<void> deleteAll({required Map<String, String> options}) =>
      _change('', (values) => values.clear());
}

void main() {
  group('Windows pending verification', () {
    late FlutterSecureStoragePlatform originalSecure;
    late SharedPreferencesStorePlatform originalPreferences;
    late Directory directory;
    late FileStorageTransaction transaction;
    late _WholeMapStorage backend;
    late Map<String, Object> preferencesDisk;
    var identity = 0;

    setUp(() async {
      originalSecure = FlutterSecureStoragePlatform.instance;
      originalPreferences = SharedPreferencesStorePlatform.instance;
      directory = await Directory.systemTemp.createTemp(
        'windows-recovery-test-',
      );
      transaction = FileStorageTransaction(File('${directory.path}/lease'));
      backend = _WholeMapStorage();
      FlutterSecureStoragePlatform.instance = SerializedSecureStoragePlatform(
        backend,
        transaction,
      );
      preferencesDisk = {};
    });
    tearDown(() async {
      FlutterSecureStoragePlatform.instance = originalSecure;
      SharedPreferencesStorePlatform.instance = originalPreferences;
      SharedPreferences.resetStatic();
      await directory.delete(recursive: true);
    });

    Future<SharedPreferences> preferences(_CachedPreferences store) async {
      SharedPreferences.resetStatic();
      SharedPreferencesStorePlatform.instance = store;
      return SharedPreferences.getInstance();
    }

    PendingVerificationService service(
      SharedPreferences prefs, {
      bool secure = true,
    }) => PendingVerificationService(
      const FlutterSecureStorage(),
      prefs,
      storageQueue: PendingVerificationStorageQueue(transaction: transaction),
      useSecurePublication: secure,
      newRecordKey: () => 'pending_verification_record_${identity++}',
    );

    Future<PendingVerification> save(
      PendingVerificationService target,
      String id, {
      bool Function()? active,
    }) async => (await target.save(
      deviceCode: '$id-device',
      verifier: '$id-verifier',
      email: 'fixture@example.com',
      isCurrentActivation: active,
    ))!;

    test('cached unrelated preferences cannot restore a retired pointer after restart', () async {
      final oldStore = _CachedPreferences(preferencesDisk);
      final oldPreferences = await preferences(oldStore);
      final older = await save(service(oldPreferences, secure: false), 'older');
      final newStore = _CachedPreferences(preferencesDisk);
      final newer = await save(service(await preferences(newStore)), 'newer');
      expect(backend.disk, isNot(contains(older.attemptId)));

      SharedPreferencesStorePlatform.instance = oldStore;
      await oldPreferences.setBool('unrelated_setting', true);
      expect(preferencesDisk['flutter.$_pointer'], older.attemptId);
      final restarted = service(
        await preferences(_CachedPreferences(preferencesDisk)),
      );
      expect((await restarted.load())?.attemptId, newer.attemptId);
      expect((await restarted.load())?.deviceCode, 'newer-device');
      expect(await restarted.loadAttempt(older.attemptId!), isNull);
    });

    test('migration adopts only the published legacy slot and ignores staged records', () async {
      final prefs = await preferences(_CachedPreferences(preferencesDisk));
      final old = await save(service(prefs, secure: false), 'legacy');
      backend.disk['pending_verification_record_orphan'] = '{}';
      final migrated = service(prefs);
      expect((await migrated.load())?.attemptId, old.attemptId);
      expect(backend.disk[_pointer], old.attemptId);
      expect((await service(prefs).load())?.deviceCode, 'legacy-device');
    });

    test('an unavailable lease fails before mutation and retains read/cleanup failure handling', () async {
      final prefs = await preferences(_CachedPreferences(preferencesDisk));
      final parentFile = File('${directory.path}/not-a-directory')
        ..writeAsStringSync('fixture');
      final unavailable = PendingVerificationService(
        const FlutterSecureStorage(),
        prefs,
        storageQueue: PendingVerificationStorageQueue(
          transaction: FileStorageTransaction(File('${parentFile.path}/lease')),
        ),
        useSecurePublication: true,
      );
      await expectLater(
        save(unavailable, 'refused'),
        throwsA(isA<FileSystemException>()),
      );
      expect(await unavailable.load(), isNull);
      await unavailable.clearAttempt(
        PendingVerification(
          deviceCode: 'fixture-device',
          verifier: 'fixture-verifier',
          email: 'fixture@example.com',
          createdAt: DateTime.now(),
          attemptId: 'pending_verification_record_fixture',
        ),
      );
      expect(backend.disk, isEmpty);
    });

    test('legacy tuple retirement preserves the new publication and unrelated map data', () async {
      final prefs = await preferences(_CachedPreferences(preferencesDisk));
      backend.disk.addAll({
        'pending_verification_device_code': 'legacy-device',
        'pending_verification_verifier': 'legacy-verifier',
        'pending_verification_email': 'fixture@example.com',
        'pending_verification_created_at': DateTime.now().toIso8601String(),
        'pending_verification_invite_code': 'retired-fixture',
        'pending_verification_owner_public_key_hex': '',
        'unrelated_key': 'synthetic-value',
      });
      final target = service(prefs);
      expect((await target.load())?.deviceCode, 'legacy-device');
      final newer = await save(target, 'newer');
      expect(backend.disk.keys.toSet(), {
        _pointer,
        newer.attemptId,
        'unrelated_key',
      });
      expect((await service(prefs).load())?.attemptId, newer.attemptId);
      expect(backend.disk['unrelated_key'], 'synthetic-value');
    });

    test('a staging failure preserves the previous committed attempt without fencing', () async {
      final prefs = await preferences(_CachedPreferences(preferencesDisk));
      final target = service(prefs);
      final older = await save(target, 'older');
      backend.beforeWrite = (key) async {
        if (key.startsWith('pending_verification_record_') &&
            key != older.attemptId) {
          throw StateError('synthetic staging failure');
        }
      };
      await expectLater(save(target, 'refused'), throwsStateError);
      expect((await target.load())?.attemptId, older.attemptId);
    });

    test('retirement during staging removes only the staged record', () async {
      final prefs = await preferences(_CachedPreferences(preferencesDisk));
      final target = service(prefs);
      final older = await save(target, 'older');
      var active = true;
      backend.beforeWrite = (key) async {
        if (key.startsWith('pending_verification_record_') &&
            key != older.attemptId) {
          active = false;
        }
      };
      expect(
        await target.save(
          deviceCode: 'retired-device',
          verifier: 'retired-verifier',
          email: 'fixture@example.com',
          isCurrentActivation: () => active,
        ),
        isNull,
      );
      expect((await target.load())?.attemptId, older.attemptId);
      expect(backend.disk.keys.toSet(), {_pointer, older.attemptId});
    });

    for (final committed in [false, true]) {
      test(
        'uncertain migration retains the legacy publication for restart (committed $committed)',
        () async {
          final prefs = await preferences(_CachedPreferences(preferencesDisk));
          final older = await save(service(prefs, secure: false), 'older');
          final target = service(prefs);
          backend
            ..failPointerWrite = true
            ..commitBeforeFailure = committed;
          expect(await target.load(), isNull);
          await target.clearAttempt(older);
          expect(backend.disk[older.attemptId], contains('older-device'));
          backend.failPointerWrite = false;
          expect((await service(prefs).load())?.attemptId, older.attemptId);
        },
      );

      test(
        'uncertain secure publication retains both records and fences cleanup (committed $committed)',
        () async {
          final prefs = await preferences(_CachedPreferences(preferencesDisk));
          final first = service(prefs);
          final older = await save(first, 'older');
          backend
            ..failPointerWrite = true
            ..commitBeforeFailure = committed;
          await expectLater(save(first, 'newer'), throwsStateError);
          await first.clearAttempt(older);
          expect(backend.disk[older.attemptId], contains('older-device'));
          expect(
            backend.disk.values.where(
              (value) => value.contains('newer-device'),
            ),
            hasLength(1),
          );
          expect(await first.load(), isNull);
          backend.failPointerWrite = false;
          final restarted = service(prefs);
          expect(
            (await restarted.load())?.deviceCode,
            committed ? 'newer-device' : 'older-device',
          );
        },
      );
    }

    test(
      'whole save excludes other secure-map writes and preserves sibling cleanup',
      () async {
        final prefs = await preferences(_CachedPreferences(preferencesDisk));
        final first = service(prefs);
        final staged = Completer<void>();
        final release = Completer<void>();
        backend.beforeWrite = (key) async {
          if (key.startsWith('pending_verification_record_') &&
              !staged.isCompleted) {
            staged.complete();
            await release.future;
          }
        };
        final firstSave = save(first, 'first');
        await staged.future;
        final unrelated = const FlutterSecureStorage().write(
          key: 'unrelated_token',
          value: 'synthetic-token',
        );
        final secondSave = save(service(prefs), 'second');
        release.complete();
        final older = await firstSave;
        await unrelated;
        final newer = await secondSave;
        await first.clearAttempt(older);
        expect((await service(prefs).load())?.attemptId, newer.attemptId);
        expect(backend.disk['unrelated_token'], 'synthetic-token');
        expect(
          backend.disk.keys
              .where((key) => key.startsWith('pending_verification_'))
              .toSet(),
          {_pointer, newer.attemptId},
        );
        expect(backend.maxActive, 1);
      },
    );

    test(
      'retired activation and delayed cleanup cannot delete the successor',
      () async {
        final prefs = await preferences(_CachedPreferences(preferencesDisk));
        final first = service(prefs);
        final older = await save(first, 'older');
        final newer = await save(service(prefs), 'newer');
        expect(
          await first.save(
            deviceCode: 'retired-device',
            verifier: 'retired-verifier',
            email: 'fixture@example.com',
            isCurrentActivation: () => false,
          ),
          isNull,
        );
        await first.clearAttempt(older);
        expect((await service(prefs).load())?.attemptId, newer.attemptId);
      },
    );
  });
}
