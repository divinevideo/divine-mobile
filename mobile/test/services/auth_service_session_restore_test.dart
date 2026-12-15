// ABOUTME: Tests that AuthService.initialize restores the last-used account
// ABOUTME: from one PRIMARY read and reports a session whose key is gone.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show generatePrivateKey;
import 'package:openvine/models/known_account.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/auth_service_test_harness.dart';

class _MockUserDataCleanupService extends Mock
    implements UserDataCleanupService {}

class _RecordingCrashReporter implements CrashReporter {
  final reported = <({Object error, String? reason})>[];

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  void log(String message) {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    reported.add((error: error, reason: reason));
  }
}

const _primaryKeyId = 'nostr_primary_key';

String _primaryRecord(SecureKeyContainer keys) => keys.withPrivateKey(
  (privateKeyHex) =>
      'privateKeyHex:$privateKeyHex'
      '|publicKeyHex:${keys.publicKeyHex}'
      '|npub:${keys.npub}',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthService session restore', () {
    late _MockUserDataCleanupService mockCleanupService;
    late _RecordingCrashReporter crashReporter;
    late AuthServiceChannelMocks channels;

    setUp(() {
      mockCleanupService = _MockUserDataCleanupService();
      stubUserDataCleanupSuccess(mockCleanupService);
      channels = AuthServiceChannelMocks.install();
      crashReporter = _RecordingCrashReporter();
    });

    tearDown(AuthServiceChannelMocks.remove);

    AuthService createAuthService() => buildTestAuthService(
      cleanupService: mockCleanupService,
      crashReporter: crashReporter,
    );

    group('initialize', () {
      test('restores the last-used account with one PRIMARY read', () async {
        final keys = SecureKeyContainer.fromPrivateKeyHex(generatePrivateKey());
        addTearDown(keys.dispose);
        channels.secureStorage[_primaryKeyId] = _primaryRecord(keys);
        SharedPreferences.setMockInitialValues({
          kKnownAccountsKey: '[]',
          'authentication_source': 'imported_keys',
          'last_used_npub': keys.npub,
        });
        final authService = createAuthService();
        addTearDown(authService.dispose);

        await ignoringDiscoveryErrors(authService.initialize);

        expect(authService.authState, equals(AuthState.authenticated));
        expect(authService.currentPublicKeyHex, equals(keys.publicKeyHex));
        expect(
          channels.reads.where((key) => key == _primaryKeyId),
          hasLength(1),
        );
      });

      test(
        'reads PRIMARY again when a write lands during the restore read',
        () async {
          final keys = SecureKeyContainer.fromPrivateKeyHex(
            generatePrivateKey(),
          );
          addTearDown(keys.dispose);
          final replacement = SecureKeyContainer.fromPrivateKeyHex(
            generatePrivateKey(),
          );
          addTearDown(replacement.dispose);
          channels.secureStorage[_primaryKeyId] = _primaryRecord(keys);
          SharedPreferences.setMockInitialValues({
            kKnownAccountsKey: '[]',
            'authentication_source': 'imported_keys',
            'last_used_npub': keys.npub,
          });
          var replaced = false;
          channels.onRead = (key) async {
            if (key != _primaryKeyId || replaced) return;
            replaced = true;
            await PlatformSecureStorage.instance.storeKey(
              keyId: _primaryKeyId,
              keyContainer: replacement,
              requireHardwareBacked: false,
            );
          };
          final authService = createAuthService();
          addTearDown(authService.dispose);

          await ignoringDiscoveryErrors(authService.initialize);

          expect(replaced, isTrue);
          expect(authService.isAuthenticated, isFalse);
          expect(
            authService.lastFailureReason,
            equals(AuthFailureReason.accountCleanupFailed),
          );
          expect(
            channels.reads.where((key) => key == _primaryKeyId),
            hasLength(2),
          );
        },
      );

      test('reports a signed-in session whose stored key is gone', () async {
        final npub = SecureKeyContainer.fromPrivateKeyHex(
          generatePrivateKey(),
        ).npub;
        SharedPreferences.setMockInitialValues({
          kKnownAccountsKey: '[]',
          'authentication_source': 'imported_keys',
          'last_used_npub': npub,
        });
        final authService = createAuthService();
        addTearDown(authService.dispose);

        await authService.initialize();

        expect(authService.authState, equals(AuthState.unauthenticated));
        expect(
          crashReporter.reported.map((report) => report.reason),
          contains('_checkExistingAuth no stored key'),
        );
      });

      test('does not report a fresh install', () async {
        SharedPreferences.setMockInitialValues({kKnownAccountsKey: '[]'});
        final authService = createAuthService();
        addTearDown(authService.dispose);

        await authService.initialize();

        expect(authService.authState, equals(AuthState.unauthenticated));
        expect(crashReporter.reported, isEmpty);
      });
    });
  });
}
