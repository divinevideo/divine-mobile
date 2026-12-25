// ABOUTME: Runs the production Windows adapter against the actual pinned DPAPI backend
// ABOUTME: Uses an isolated temporary support directory, never the application's store

import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_secure_storage_windows/flutter_secure_storage_windows.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/file_storage_transaction.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/services/windows_secure_storage.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TemporarySupportDirectory extends PathProviderPlatform {
  _TemporarySupportDirectory(this.directory);
  final Directory directory;

  @override
  Future<String?> getApplicationSupportPath() async => directory.path;
}

void main() {
  group('Windows secure storage native', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('Windows DPAPI preserves publication and unrelated data under nested parallel cleanup', () async {
      // Explicitly invoked only by the Windows Desktop CI job. A misplaced job
      // must fail rather than silently skipping native validation.
      expect(Platform.isWindows, isTrue);
      final directory = await Directory.systemTemp.createTemp(
        'divine-dpapi-test-',
      );
      final originalPath = PathProviderPlatform.instance;
      final originalSecure = FlutterSecureStoragePlatform.instance;
      try {
        PathProviderPlatform.instance = _TemporarySupportDirectory(directory);
        FlutterSecureStorageWindows.registerWith();
        await WindowsSecureStorage.initialize();
        var transaction = WindowsSecureStorage.transaction!;
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        PendingVerificationService service() => PendingVerificationService(
          const FlutterSecureStorage(),
          preferences,
          storageQueue: PendingVerificationStorageQueue(
            transaction: transaction,
          ),
        );
        final first = service();
        final legacy = {
          'pending_verification_device_code': 'legacy-device',
          'pending_verification_verifier': 'legacy-verifier',
          'pending_verification_email': 'fixture@example.com',
          'pending_verification_created_at': DateTime.now().toIso8601String(),
          'pending_verification_invite_code': 'retired-fixture',
          'pending_verification_owner_public_key_hex': '',
        };
        await Future.wait([
          for (final entry in legacy.entries)
            const FlutterSecureStorage().write(
              key: entry.key,
              value: entry.value,
            ),
        ]);
        expect((await first.load())?.deviceCode, 'legacy-device');
        final older = (await first.save(
          deviceCode: 'older-device',
          verifier: 'older-verifier',
          email: 'fixture@example.com',
        ))!;
        expect(await const FlutterSecureStorage().readAll(), hasLength(2));
        await Future.wait([
          const FlutterSecureStorage().write(
            key: 'unrelated_key',
            value: 'synthetic-value',
          ),
          ...List.generate(
            8,
            (index) => const FlutterSecureStorage().write(
              key: 'temporary_$index',
              value: 'fixture-$index',
            ),
          ),
        ]);
        final newer = (await service().save(
          deviceCode: 'newer-device',
          verifier: 'newer-verifier',
          email: 'fixture@example.com',
        ))!;
        await Future.wait([
          first.clearAttempt(older),
          ...List.generate(
            8,
            (index) =>
                const FlutterSecureStorage().delete(key: 'temporary_$index'),
          ),
        ]);
        expect((await service().load())?.attemptId, newer.attemptId);
        expect((await service().load())?.deviceCode, 'newer-device');
        expect(
          await const FlutterSecureStorage().read(key: 'unrelated_key'),
          'synthetic-value',
        );
        expect(
          await const FlutterSecureStorage().containsKey(key: older.attemptId!),
          isFalse,
        );
        expect(await const FlutterSecureStorage().readAll(), hasLength(3));
        // Reconstruct the actual plugin and adapter, as a fresh process does.
        transaction = FileStorageTransaction(
          File('${directory.path}/divine_secure_storage.lock'),
        );
        FlutterSecureStoragePlatform.instance = SerializedSecureStoragePlatform(
          FlutterSecureStorageWindows(),
          transaction,
        );
        expect((await service().load())?.attemptId, newer.attemptId);
        await service().clearAttempt(newer);
        expect(await service().load(), isNull);
        await const FlutterSecureStorage().deleteAll();
        expect(await const FlutterSecureStorage().readAll(), isEmpty);
      } finally {
        FlutterSecureStoragePlatform.instance = originalSecure;
        PathProviderPlatform.instance = originalPath;
        SharedPreferences.resetStatic();
        await directory.delete(recursive: true);
      }
    });
  });
}
