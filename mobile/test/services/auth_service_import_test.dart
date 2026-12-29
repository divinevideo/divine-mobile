// ABOUTME: Unit tests for AuthService key-import flows — importFromNsec,
// ABOUTME: importFromHex, and importFromNcryptsec (NIP-49). No emulator needed.
//
// #4741 PR1 gap-fill: covers the previously-uncovered validation/error branches
// (invalid nsec, invalid hex, wrong ncryptsec password) plus the happy path into
// a LocalNostrIdentity, using a real channel-backed SecureKeyStorage.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show
        Nip19,
        Nip49,
        NostrRemoteSigner,
        NostrRemoteSignerInfo,
        generatePrivateKey;
import 'package:openvine/models/known_account.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import 'support/auth_service_test_harness.dart';

class _MockUserDataCleanupService extends Mock
    implements UserDataCleanupService {}

class _MockNostrRemoteSigner extends Mock implements NostrRemoteSigner {}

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthService key import', () {
    late _MockUserDataCleanupService mockCleanupService;
    late AuthServiceChannelMocks channelMocks;
    late _RecordingCrashReporter crashReporter;

    setUp(() {
      mockCleanupService = _MockUserDataCleanupService();
      stubUserDataCleanupSuccess(mockCleanupService);
      channelMocks = AuthServiceChannelMocks.install();
      crashReporter = _RecordingCrashReporter();
      SharedPreferences.setMockInitialValues({kKnownAccountsKey: '[]'});
      return LogCaptureService().clearAllLogs();
    });

    tearDown(AuthServiceChannelMocks.remove);

    void expectNoKeyLeaked(
      AuthService authService,
      AuthResult result,
      List<String> secrets,
    ) {
      final logged = LogCaptureService()
          .getRecentLogs()
          .map((log) => log.message)
          .join('\n');
      final surfaces = {
        'log': logged,
        'errorMessage': result.errorMessage ?? '',
        'lastError': authService.lastError ?? '',
        'crash report': crashReporter.reported.single.error.toString(),
      };
      expect(logged, contains('[redacted]'));
      for (final MapEntry(:key, :value) in surfaces.entries) {
        for (final secret in secrets) {
          expect(value, isNot(contains(secret)), reason: key);
        }
      }
    }

    AuthService createAuthService({RemoteSignerFactory? remoteSignerFactory}) =>
        buildTestAuthService(
          cleanupService: mockCleanupService,
          crashReporter: crashReporter,
          remoteSignerFactory: remoteSignerFactory,
        );

    group('importFromNsec', () {
      test('imports a valid nsec into a LocalNostrIdentity', () async {
        final privateKeyHex = generatePrivateKey();
        final expectedPubkey = SecureKeyContainer.fromPrivateKeyHex(
          privateKeyHex,
        ).publicKeyHex;
        final nsec = Nip19.encodePrivateKey(privateKeyHex);
        final authService = createAuthService();
        addTearDown(authService.dispose);

        final result = await ignoringDiscoveryErrors(
          () => authService.importFromNsec(nsec),
        );

        expect(result.success, isTrue);
        expect(
          authService.authenticationSource,
          equals(AuthenticationSource.importedKeys),
        );
        expect(authService.currentIdentity, isA<LocalNostrIdentity>());
        expect(authService.currentPublicKeyHex, equals(expectedPubkey));
      });

      test('rejects an invalid nsec', () async {
        final authService = createAuthService();
        addTearDown(authService.dispose);

        final result = await authService.importFromNsec('not-a-valid-nsec');

        expect(result.success, isFalse);
        expect(result.errorMessage, contains('Invalid nsec format'));
        expect(authService.isAuthenticated, isFalse);
        expect(crashReporter.reported, isEmpty);
      });

      test(
        'leaves a signed-in account alone when the nsec is invalid',
        () async {
          final authService = createAuthService();
          addTearDown(authService.dispose);
          await ignoringDiscoveryErrors(
            () => authService.importFromHex(generatePrivateKey()),
          );
          final signedInPubkey = authService.currentPublicKeyHex;
          expect(signedInPubkey, isNotNull);

          final result = await authService.importFromNsec('nsec1typo');

          expect(result.success, isFalse);
          expect(authService.isAuthenticated, isTrue);
          expect(authService.currentPublicKeyHex, equals(signedInPubkey));
        },
      );

      test('gives way to a sign-out that starts right after it', () async {
        final authService = createAuthService();
        addTearDown(authService.dispose);
        await ignoringDiscoveryErrors(
          () => authService.importFromHex(generatePrivateKey()),
        );
        expect(authService.isAuthenticated, isTrue);

        final (result, _) = await ignoringDiscoveryErrors(
          () => (
            authService.importFromNsec(
              Nip19.encodePrivateKey(generatePrivateKey()),
            ),
            authService.signOut(),
          ).wait,
        );

        expect(result.success, isFalse);
        expect(authService.isAuthenticated, isFalse);
      });

      test('reports a storage failure without the imported key', () async {
        final privateKeyHex = generatePrivateKey();
        final nsec = Nip19.encodePrivateKey(privateKeyHex);
        channelMocks.failWrites = true;
        final authService = createAuthService();
        addTearDown(authService.dispose);

        final result = await authService.importFromNsec(nsec);

        expect(result.success, isFalse);
        expect(authService.isAuthenticated, isFalse);
        expect(crashReporter.reported, hasLength(1));
        final (:error, :reason) = crashReporter.reported.single;
        expect(reason, equals('importFromNsec'));
        expect(error, isA<KeyImportFailedException>());
        expect(error.toString(), contains('BAD_DECRYPT'));
        expect(error.toString(), isNot(contains(nsec)));
        expect(error.toString(), isNot(contains(privateKeyHex)));
      });

      test('keeps an echoed key out of the log and the error', () async {
        final privateKeyHex = generatePrivateKey();
        final nsec = Nip19.encodePrivateKey(privateKeyHex);
        channelMocks
          ..failWrites = true
          ..writeFailureMessage = 'cannot store $nsec ($privateKeyHex)';
        final authService = createAuthService();
        addTearDown(authService.dispose);

        final result = await authService.importFromNsec(nsec);

        expect(result.success, isFalse);
        expectNoKeyLeaked(authService, result, [nsec, privateKeyHex]);
      });

      test(
        'keeps a retained private cleanup cause off exposed surfaces',
        () async {
          final privateKeyHex = generatePrivateKey();
          final nsec = Nip19.encodePrivateKey(privateKeyHex);
          const privateFailure = 'private outgoing account row content';
          const safeMessage = 'Could not claim account rows safely';
          when(() => mockCleanupService.claimLegacyRows(any())).thenThrow(
            UserDataCleanupException(
              safeMessage,
              StateError('$privateFailure: $nsec ($privateKeyHex)'),
            ),
          );
          final authService = createAuthService();
          addTearDown(authService.dispose);

          final result = await authService.importFromNsec(nsec);

          expect(result.success, isFalse);
          expect(result.failureReason, AuthFailureReason.accountCleanupFailed);
          expect(
            authService.lastFailureReason,
            AuthFailureReason.accountCleanupFailed,
          );
          expect(authService.isAuthenticated, isFalse);
          expect(authService.currentIdentity, isNull);
          expect(authService.committedAccountActivationReceipt, isNull);
          expect(authService.takeFreshAccountListCreationPermit(), isNull);
          expect(crashReporter.reported, hasLength(1));
          expect(crashReporter.reported.single.reason, 'importFromNsec');
          expect(
            crashReporter.reported.single.error,
            isA<KeyImportFailedException>(),
          );
          final surfaces = [
            LogCaptureService()
                .getRecentLogs()
                .map((log) => log.message)
                .join('\n'),
            result.errorMessage ?? '',
            authService.lastError ?? '',
            crashReporter.reported.single.error.toString(),
          ];
          for (final surface in surfaces) {
            for (final secret in [privateFailure, nsec, privateKeyHex]) {
              expect(surface, isNot(contains(secret)));
            }
          }
          expect(authService.lastError, contains(safeMessage));
          expect(
            crashReporter.reported.single.error.toString(),
            allOf(contains(safeMessage), contains('StateError')),
          );
        },
      );

      test(
        'names the refusing activation check in the report without keys',
        () async {
          final privateKeyHex = generatePrivateKey();
          final nsec = Nip19.encodePrivateKey(privateKeyHex);
          final ownerPubkey = SecureKeyContainer.fromPrivateKeyHex(
            privateKeyHex,
          ).publicKeyHex;
          // An interrupted switch for another account admits only that one.
          final otherPubkey = SecureKeyContainer.fromPrivateKeyHex(
            generatePrivateKey(),
          ).publicKeyHex;
          SharedPreferences.setMockInitialValues({
            kKnownAccountsKey: '[]',
            AccountActivationCoordinator.storageKey: jsonEncode({
              'version': 1,
              'token': 'ab' * 24,
              'ownerPubkey': otherPubkey,
              'phase': 'pending',
            }),
          });
          final authService = createAuthService();
          addTearDown(authService.dispose);

          final result = await authService.importFromNsec(nsec);

          expect(result.success, isFalse);
          expect(result.failureReason, AuthFailureReason.accountCleanupFailed);
          expect(authService.isAuthenticated, isFalse);
          final (:error, :reason) = crashReporter.reported.single;
          expect(reason, 'importFromNsec');
          expect(error, isA<KeyImportFailedException>());
          expect(
            error.toString(),
            'KeyImportFailedException: Could not establish the account '
            'safely (Account activation evidence requires recovery)',
          );
          final surfaces = {
            'log': LogCaptureService()
                .getRecentLogs()
                .map((log) => log.message)
                .join('\n'),
            'lastError': authService.lastError ?? '',
            'crash report': error.toString(),
          };
          for (final MapEntry(:key, :value) in surfaces.entries) {
            for (final secret in [nsec, privateKeyHex]) {
              expect(value, isNot(contains(secret)), reason: key);
            }
          }
          for (final pubkey in [ownerPubkey, otherPubkey]) {
            expect(error.toString(), isNot(contains(pubkey)));
            expect(
              error.toString(),
              isNot(contains(Nip19.encodePubKey(pubkey))),
            );
          }
        },
      );
    });

    group('importFromHex', () {
      test('keeps an echoed key out of the log and the error', () async {
        final privateKeyHex = generatePrivateKey();
        channelMocks
          ..failWrites = true
          ..writeFailureMessage = 'cannot store $privateKeyHex';
        final authService = createAuthService();
        addTearDown(authService.dispose);

        final result = await authService.importFromHex(privateKeyHex);

        expect(result.success, isFalse);
        expect(crashReporter.reported.single.reason, equals('importFromHex'));
        expectNoKeyLeaked(authService, result, [privateKeyHex]);
      });

      test('imports a valid hex key into a LocalNostrIdentity', () async {
        final privateKeyHex = generatePrivateKey();
        final authService = createAuthService();
        addTearDown(authService.dispose);

        final result = await ignoringDiscoveryErrors(
          () => authService.importFromHex(privateKeyHex),
        );

        expect(result.success, isTrue);
        expect(authService.currentIdentity, isA<LocalNostrIdentity>());
      });

      test('rejects an invalid hex key', () async {
        final authService = createAuthService();
        addTearDown(authService.dispose);

        final result = await authService.importFromHex('not-hex');

        expect(result.success, isFalse);
        expect(result.errorMessage, contains('Invalid private key format'));
        expect(authService.isAuthenticated, isFalse);
      });
    });

    group('over an account whose key cannot be backed up', () {
      late String oldPrivateKey;
      late String oldPubkey;
      late _MockNostrRemoteSigner remoteSigner;
      late AuthService authService;

      setUp(() async {
        oldPrivateKey = generatePrivateKey();
        final oldKeys = SecureKeyContainer.fromPrivateKeyHex(oldPrivateKey);
        oldPubkey = oldKeys.publicKeyHex;
        channelMocks.failWritesFor.add('saved_identity_${oldKeys.npub}');
        remoteSigner = _MockNostrRemoteSigner();
        authService = createAuthService(
          remoteSignerFactory: (_, _) => remoteSigner,
        );
        await ignoringDiscoveryErrors(
          () => authService.importFromHex(oldPrivateKey),
        );
        expect(authService.currentPublicKeyHex, equals(oldPubkey));
      });

      test('refuses and leaves that account signed in', () async {
        addTearDown(authService.dispose);
        final states = <AuthState>[];
        final subscription = authService.authStateStream.listen(states.add);
        addTearDown(subscription.cancel);

        final result = await authService.importFromHex(generatePrivateKey());
        await pumpEventQueue();

        expect(result.success, isFalse);
        expect(states, isEmpty);
        expect(authService.isAuthenticated, isTrue);
        expect(authService.currentPublicKeyHex, equals(oldPubkey));
      });

      test('leaves a sign-in that is still running alone', () async {
        addTearDown(authService.dispose);
        final bunkerPubkey = freshPubkeyHex();
        final url = 'bunker://$bunkerPubkey?relay=wss://relay.example.com';
        final approval = Completer<String?>();
        when(
          () => remoteSigner.info,
        ).thenReturn(NostrRemoteSignerInfo.parseBunkerUrl(url));
        when(remoteSigner.connect).thenAnswer((_) => approval.future);
        when(remoteSigner.pullPubkey).thenAnswer((_) async => bunkerPubkey);
        final signIn = ignoringDiscoveryErrors(
          () => authService.connectWithBunker(url),
        );
        expect(authService.authState, equals(AuthState.authenticating));

        final result = await authService.importFromHex(generatePrivateKey());

        expect(result.success, isFalse);
        expect(authService.authState, equals(AuthState.authenticating));
        approval.complete('ack');
        expect((await signIn).success, isTrue);
        expect(authService.currentPublicKeyHex, equals(bunkerPubkey));
      });

      test('restores that account on the next start', () async {
        final result = await authService.importFromHex(generatePrivateKey());
        expect(result.success, isFalse);
        await authService.dispose();
        SharedPreferences.resetStatic();
        final restarted = createAuthService();
        addTearDown(restarted.dispose);

        await ignoringDiscoveryErrors(restarted.initialize);

        expect(restarted.isAuthenticated, isTrue);
        expect(restarted.currentPublicKeyHex, equals(oldPubkey));
      });

      test('reports why without either key', () async {
        addTearDown(authService.dispose);
        final newPrivateKey = generatePrivateKey();
        final nsec = Nip19.encodePrivateKey(newPrivateKey);
        channelMocks.writeFailureMessage = 'cannot store $oldPrivateKey';

        final result = await authService.importFromNsec(nsec);

        expect(result.success, isFalse);
        expect(crashReporter.reported.single.reason, equals('importFromNsec'));
        expect(
          crashReporter.reported.single.error.toString(),
          contains('cannot store'),
        );
        expectNoKeyLeaked(authService, result, [
          oldPrivateKey,
          newPrivateKey,
          nsec,
        ]);
      });
    });

    group('importFromNcryptsec', () {
      test('decrypts and imports with the correct password', () async {
        final privateKeyHex = generatePrivateKey();
        // logN kept low so scrypt stays fast in tests.
        final ncryptsec = await Nip49.encode(
          privateKeyHex,
          'correct horse',
          logN: 4,
        );
        final authService = createAuthService();
        addTearDown(authService.dispose);

        final result = await ignoringDiscoveryErrors(
          () => authService.importFromNcryptsec(ncryptsec, 'correct horse'),
        );

        expect(result.success, isTrue);
        expect(authService.currentIdentity, isA<LocalNostrIdentity>());
      });

      test('fails with Incorrect password on a wrong password', () async {
        final ncryptsec = await Nip49.encode(
          generatePrivateKey(),
          'correct horse',
          logN: 4,
        );
        final authService = createAuthService();
        addTearDown(authService.dispose);

        final result = await authService.importFromNcryptsec(
          ncryptsec,
          'wrong password',
        );

        expect(result.success, isFalse);
        expect(result.errorMessage, equals('Incorrect password'));
        expect(result.failureReason, AuthFailureReason.incorrectPassword);
        expect(authService.isAuthenticated, isFalse);
      });

      test('leaves a signed-in account alone on a wrong password', () async {
        final ncryptsec = await Nip49.encode(
          generatePrivateKey(),
          'correct horse',
          logN: 4,
        );
        final authService = createAuthService();
        addTearDown(authService.dispose);
        await ignoringDiscoveryErrors(
          () => authService.importFromHex(generatePrivateKey()),
        );
        final signedInPubkey = authService.currentPublicKeyHex;
        expect(signedInPubkey, isNotNull);

        final result = await authService.importFromNcryptsec(
          ncryptsec,
          'wrong password',
        );

        expect(result.failureReason, AuthFailureReason.incorrectPassword);
        expect(authService.isAuthenticated, isTrue);
        expect(authService.currentPublicKeyHex, equals(signedInPubkey));
      });
    });
  });
}
