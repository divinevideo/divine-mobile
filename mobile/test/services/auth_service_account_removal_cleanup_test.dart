// ABOUTME: Regression tests for #10281 — removing an account from the device
// ABOUTME: cleans up local DM/account data even when key deletion disposes
// ABOUTME: the cached SecureKeyContainer held by AuthService.

import 'dart:async';
import 'dart:convert';

import 'package:cache_sync/cache_sync.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event, Nip19, generatePrivateKey;
import 'package:openvine/models/known_account.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/account_session_store.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/relay_discovery_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test_setup.dart';
import 'support/auth_service_test_harness.dart';

class _MockRelayDiscoveryService extends Mock
    implements RelayDiscoveryService {}

class _RecordingCacheDao implements CacheDao {
  final Map<String, String> store = {};
  final List<String> deletedPrefixes = [];

  @override
  Future<CacheEntry?> readEntry(String key) async {
    final payload = store[key];
    return payload == null
        ? null
        : CacheEntry(payload: payload, isStale: false);
  }

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {
    store[key] = payload;
  }

  @override
  Future<void> delete(String key) async {
    store.remove(key);
  }

  @override
  Future<void> deletePrefix(String prefix) async {
    deletedPrefixes.add(prefix);
    store.removeWhere((key, _) => key.startsWith(prefix));
  }

  @override
  Future<int> totalPayloadBytes() async =>
      store.values.fold<int>(0, (sum, v) => sum + v.length);

  @override
  Future<void> evictOldest(int bytesToFree) async {}
}

/// A real [SecureKeyStorage] that keeps its cached [SecureKeyContainer] across
/// [clearCache] calls, preserving the exact aliasing condition from #10281
/// where [AuthService] holds the same container instance that
/// [SecureKeyStorage.deleteOwnedLoginStrict] disposes during pre-flight key
/// deletion.
class _SharedCacheSecureKeyStorage extends SecureKeyStorage {
  _SharedCacheSecureKeyStorage()
    : super(securityConfig: SecurityConfig.desktop);

  @override
  void clearCache() {
    // Intentionally keep the cached container so _currentKeyContainer and
    // SecureKeyStorage._cachedKeyContainer remain the same object.
  }
}

/// A real [SecureKeyStorage] whose owned-login deletion fails before removing
/// anything while [failDeletion] is set.
class _FailingOwnedLoginDeleteStorage extends SecureKeyStorage {
  _FailingOwnedLoginDeleteStorage()
    : super(securityConfig: SecurityConfig.desktop);

  bool failDeletion = false;

  @override
  Future<void> deleteOwnedLoginStrict(
    String ownerPubkey, {
    void Function()? ensureCurrent,
  }) {
    if (failDeletion) {
      throw const SecureKeyStorageException(
        'Platform key deletion failed',
        code: 'platform_deletion_failed',
      );
    }
    return super.deleteOwnedLoginStrict(
      ownerPubkey,
      ensureCurrent: ensureCurrent,
    );
  }
}

void main() {
  setupTestEnvironment();

  group('AuthService account removal cleanup (#10281)', () {
    late _MockRelayDiscoveryService discovery;
    late _RecordingCacheDao cacheDao;
    late List<({String? userPubkey, bool deleteUserData, bool forgetAccount})>
    databaseCleanups;

    setUp(() async {
      AuthServiceChannelMocks.install();
      SharedPreferences.setMockInitialValues({kKnownAccountsKey: '[]'});
      cacheDao = _RecordingCacheDao();
      await CacheSync.init(dao: cacheDao);
      databaseCleanups = [];
      discovery = _MockRelayDiscoveryService();
      when(() => discovery.discoverRelays(any())).thenAnswer(
        (_) async =>
            RelayDiscoveryResult.failure('No network in removal tests'),
      );
      when(() => discovery.clearCache(any())).thenAnswer((_) async {});
    });

    tearDown(() async {
      AuthServiceChannelMocks.remove();
    });

    Future<UserDataCleanupService> createCleanupService() async {
      final prefs = await SharedPreferences.getInstance();
      return UserDataCleanupService(prefs)
        ..onDatabaseCleanup =
            ({
              String? userPubkey,
              bool deleteUserData = false,
              bool preserveActiveSession = false,
              bool forgetAccount = false,
            }) async {
              databaseCleanups.add((
                userPubkey: userPubkey,
                deleteUserData: deleteUserData,
                forgetAccount: forgetAccount,
              ));
            };
    }

    Future<AuthService> createAuthService({
      SecureKeyStorage? keyStorage,
      UserDataCleanupService? cleanupService,
    }) async {
      final cleanup = cleanupService ?? await createCleanupService();
      return AuthService(
        backgroundActivityManager: BackgroundActivityManager(),
        userDataCleanupService: cleanup,
        keyStorage:
            keyStorage ??
            SecureKeyStorage(securityConfig: SecurityConfig.desktop),
        flutterSecureStorage: const FlutterSecureStorage(),
        relayDiscoveryService: discovery,
        profileCheckIndexerUrl: 'unsupported://profile.invalid',
      );
    }

    Future<void> seedAccountLocalState(String pubkeyHex) async {
      await CacheSync.write<String>(
        key: '$pubkeyHex:dm_conversations',
        value: '{"conversations":1}',
        toJson: (value) => value,
      );
    }

    Future<bool> Function() registerSignedTeardownProbe(
      AuthService authService,
      String pubkeyHex,
    ) {
      var signedOk = false;
      authService.registerBeforeSessionTeardownCallback(() async {
        final identity = authService.currentIdentity;
        if (identity == null) return;
        final signed = await identity.signEvent(
          Event(pubkeyHex, 1, const [], 'push-deregistration-probe'),
        );
        signedOk = signed != null && signed.sig.isNotEmpty;
      });
      return () async => signedOk;
    }

    Future<void> expectAccountFullyCleaned({
      required AuthService authService,
      required SecureKeyStorage keyStorage,
      required String pubkeyHex,
      required String npub,
      NostrIdentity? priorIdentity,
    }) async {
      expect(authService.isAuthenticated, isFalse);
      expect(authService.currentIdentity, isNull);
      expect(authService.currentPublicKeyHex, isNull);
      expect(await keyStorage.hasKeys(), isFalse);
      if (priorIdentity is LocalNostrIdentity) {
        expect(
          () => priorIdentity.withPrivateKeyHex((hex) => hex),
          throwsA(isA<SecureKeyException>()),
          reason:
              'Detached outgoing SecureKeyContainer must be disposed after '
              'sign-out teardown finishes',
        );
      }

      expect(
        databaseCleanups,
        contains((
          userPubkey: pubkeyHex,
          deleteUserData: false,
          forgetAccount: true,
        )),
        reason:
            'DM conversations and messages must be cleared for the removed '
            'account with forgetAccount: true',
      );
      verify(() => discovery.clearCache(npub)).called(1);
      expect(cacheDao.deletedPrefixes, contains(pubkeyHex));
      expect(
        cacheDao.store.containsKey('$pubkeyHex:dm_conversations'),
        isFalse,
      );

      final prefs = await SharedPreferences.getInstance();
      final knownAccounts = (jsonDecode(
        prefs.getString(kKnownAccountsKey) ?? '[]',
      ) as List<dynamic>).cast<Map<String, dynamic>>();
      expect(
        knownAccounts.any((account) => account['pubkeyHex'] == pubkeyHex),
        isFalse,
      );
    }

    test('removing an imported nsec account immediately cleans up local data '
        'even when key deletion disposes the cached container', () async {
      final keyStorage = _SharedCacheSecureKeyStorage();
      final authService = await createAuthService(keyStorage: keyStorage);
      addTearDown(authService.dispose);

      final privateKeyHex = generatePrivateKey();
      final nsec = Nip19.encodePrivateKey(privateKeyHex);
      final importResult = await authService.importFromNsec(nsec);
      expect(importResult.success, isTrue);

      final pubkeyHex = authService.currentPublicKeyHex!;
      final npub = authService.currentNpub!;
      await seedAccountLocalState(pubkeyHex);
      final signedDuringTeardown = registerSignedTeardownProbe(
        authService,
        pubkeyHex,
      );

      await authService.signOut(
        deleteKeys: true,
        abortOnKeyDeletionFailure: true,
      );

      expect(
        await signedDuringTeardown(),
        isTrue,
        reason:
            'beforeSessionTeardownCallback (e.g. push deregistration) must '
            'still be able to sign before AuthService disposes the container',
      );
      await expectAccountFullyCleaned(
        authService: authService,
        keyStorage: keyStorage,
        pubkeyHex: pubkeyHex,
        npub: npub,
      );
    });

    test('removing a newly created account immediately cleans up local data '
        'even when key deletion disposes the cached container', () async {
      final keyStorage = _SharedCacheSecureKeyStorage();
      final authService = await createAuthService(keyStorage: keyStorage);
      addTearDown(authService.dispose);

      await ignoringDiscoveryErrors(authService.createAnonymousAccount);
      expect(authService.isAuthenticated, isTrue);

      final pubkeyHex = authService.currentPublicKeyHex!;
      final npub = authService.currentNpub!;
      await seedAccountLocalState(pubkeyHex);
      final signedDuringTeardown = registerSignedTeardownProbe(
        authService,
        pubkeyHex,
      );

      await authService.signOut(
        deleteKeys: true,
        abortOnKeyDeletionFailure: true,
      );

      expect(await signedDuringTeardown(), isTrue);
      await expectAccountFullyCleaned(
        authService: authService,
        keyStorage: keyStorage,
        pubkeyHex: pubkeyHex,
        npub: npub,
      );
    });

    test(
      'removing an account restored via _checkExistingAuth with unmodified '
      'SecureKeyStorage signs teardown callbacks and cleans up local data',
      () async {
        // Session 1: import key and remove immediately with unmodified
        // SecureKeyStorage.
        final keyStorage1 = SecureKeyStorage(
          securityConfig: SecurityConfig.desktop,
        );
        final auth1 = await createAuthService(keyStorage: keyStorage1);
        addTearDown(auth1.dispose);

        final nsec1 = Nip19.encodePrivateKey(generatePrivateKey());
        expect((await auth1.importFromNsec(nsec1)).success, isTrue);
        final pubkey1 = auth1.currentPublicKeyHex!;
        final npub1 = auth1.currentNpub!;
        await seedAccountLocalState(pubkey1);

        await auth1.signOut(deleteKeys: true, abortOnKeyDeletionFailure: true);

        await expectAccountFullyCleaned(
          authService: auth1,
          keyStorage: keyStorage1,
          pubkeyHex: pubkey1,
          npub: npub1,
        );

        // Session 2: restore through _checkExistingAuth (kLastUsedNpubKey
        // absent, kKnownAccountsKey empty, kAuthenticationSourceKey set),
        // which genuinely aliases AuthService._currentKeyContainer to
        // SecureKeyStorage._cachedKeyContainer with unmodified SecureKeyStorage.
        databaseCleanups.clear();
        cacheDao.deletedPrefixes.clear();
        reset(discovery);
        when(() => discovery.discoverRelays(any())).thenAnswer(
          (_) async =>
              RelayDiscoveryResult.failure('No network in removal tests'),
        );
        when(() => discovery.clearCache(any())).thenAnswer((_) async {});

        final keyStorage2a = SecureKeyStorage(
          securityConfig: SecurityConfig.desktop,
        );
        final auth2a = await createAuthService(keyStorage: keyStorage2a);
        final nsec2 = Nip19.encodePrivateKey(generatePrivateKey());
        expect((await auth2a.importFromNsec(nsec2)).success, isTrue);
        final pubkey2 = auth2a.currentPublicKeyHex!;
        final npub2 = auth2a.currentNpub!;
        await auth2a.dispose();

        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(kLastUsedNpubKey);
        await prefs.setString(kKnownAccountsKey, '[]');

        final keyStorage2b = SecureKeyStorage(
          securityConfig: SecurityConfig.desktop,
        );
        final auth2b = await createAuthService(keyStorage: keyStorage2b);
        addTearDown(auth2b.dispose);
        await auth2b.initialize();
        expect(auth2b.isAuthenticated, isTrue);
        expect(auth2b.currentPublicKeyHex, pubkey2);
        final priorIdentity2 = auth2b.currentIdentity;
        await seedAccountLocalState(pubkey2);
        final signedDuringTeardown = registerSignedTeardownProbe(
          auth2b,
          pubkey2,
        );

        await auth2b.signOut(deleteKeys: true, abortOnKeyDeletionFailure: true);

        expect(
          await signedDuringTeardown(),
          isTrue,
          reason:
              'Unmodified SecureKeyStorage + _checkExistingAuth aliasing must '
              'keep the live container usable until teardown callbacks finish',
        );
        await expectAccountFullyCleaned(
          authService: auth2b,
          keyStorage: keyStorage2b,
          pubkeyHex: pubkey2,
          npub: npub2,
          priorIdentity: priorIdentity2,
        );
      },
    );

    test(
      'disposes the detached container even if activation is retired while '
      'teardown callbacks run after pre-flight key deletion',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final outgoingStorage = _SharedCacheSecureKeyStorage();
        final outgoing = await createAuthService(keyStorage: outgoingStorage);
        addTearDown(outgoing.dispose);

        final nsec1 = Nip19.encodePrivateKey(generatePrivateKey());
        expect((await outgoing.importFromNsec(nsec1)).success, isTrue);
        final priorIdentity = outgoing.currentIdentity! as LocalNostrIdentity;
        final pubkeyHex = outgoing.currentPublicKeyHex!;

        final entered = Completer<void>();
        final resume = Completer<void>();
        var signedDuringTeardown = false;
        outgoing.registerBeforeSessionTeardownCallback(() async {
          // Complete even when signing throws, so a regression fails the
          // assertions below instead of hanging on entered.future.
          try {
            final signed = await priorIdentity.signEvent(
              Event(pubkeyHex, 1, const [], 'teardown-before-retirement'),
            );
            signedDuringTeardown = signed != null && signed.sig.isNotEmpty;
          } finally {
            entered.complete();
          }
          await resume.future;
        });

        final signOutFuture = expectLater(
          outgoing.signOut(
            deleteKeys: true,
            abortOnKeyDeletionFailure: true,
          ),
          throwsA(isA<AccountActivationRetiredException>()),
        );

        final incoming = await createAuthService();
        addTearDown(incoming.dispose);
        Future<AuthResult>? incomingImport;
        try {
          await entered.future;
          final begun = AccountActivationCoordinator.forPreferences(
            prefs,
          ).changes.first;
          final nsec2 = Nip19.encodePrivateKey(generatePrivateKey());
          incomingImport = incoming.importFromNsec(nsec2);
          await begun;
          resume.complete();
          await signOutFuture;
          expect((await incomingImport).success, isTrue);
        } finally {
          if (!resume.isCompleted) resume.complete();
          await signOutFuture;
          if (incomingImport != null) await incomingImport;
        }

        expect(signedDuringTeardown, isTrue);
        expect(
          () => priorIdentity.withPrivateKeyHex((hex) => hex),
          throwsA(isA<SecureKeyException>()),
          reason:
              'Outgoing container must be disposed in finally even when '
              'ensureCurrent throws after pre-flight key deletion',
        );
        expect(incoming.isAuthenticated, isTrue);
      },
    );

    test(
      'retrying signOut succeeds when a retired pre-flight deletion left '
      '_currentKeyContainer disposed',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final outgoingStorage = _SharedCacheSecureKeyStorage();
        final outgoing = await createAuthService(keyStorage: outgoingStorage);
        addTearDown(outgoing.dispose);

        final nsec1 = Nip19.encodePrivateKey(generatePrivateKey());
        expect((await outgoing.importFromNsec(nsec1)).success, isTrue);
        final priorIdentity = outgoing.currentIdentity! as LocalNostrIdentity;

        final entered = Completer<void>();
        final resume = Completer<void>();
        final unregister = outgoing.registerBeforeSessionTeardownCallback(
          () async {
            entered.complete();
            await resume.future;
          },
        );

        final firstSignOut = expectLater(
          outgoing.signOut(
            deleteKeys: true,
            abortOnKeyDeletionFailure: true,
          ),
          throwsA(isA<AccountActivationRetiredException>()),
        );

        final incoming = await createAuthService();
        addTearDown(incoming.dispose);
        Future<AuthResult>? incomingImport;
        try {
          await entered.future;
          final begun = AccountActivationCoordinator.forPreferences(
            prefs,
          ).changes.first;
          final nsec2 = Nip19.encodePrivateKey(generatePrivateKey());
          incomingImport = incoming.importFromNsec(nsec2);
          await begun;
          resume.complete();
          await firstSignOut;
          expect((await incomingImport).success, isTrue);
        } finally {
          if (!resume.isCompleted) resume.complete();
          await firstSignOut;
          if (incomingImport != null) await incomingImport;
        }

        // Pre-flight deletion's finally disposed _currentKeyContainer while
        // the retired AuthService still holds its prior authenticated state.
        expect(outgoing.isAuthenticated, isTrue);
        expect(
          () => priorIdentity.withPrivateKeyHex((hex) => hex),
          throwsA(isA<SecureKeyException>()),
        );

        // Once the competing activation signs out, retrying the removal on the
        // retired instance must not throw SecureKeyException reading the
        // disposed _currentKeyContainer, and must still clean up the outgoing
        // account through currentPublicKeyHex / currentNpub.
        await incoming.signOut();
        unregister();
        await outgoing.signOut(
          deleteKeys: true,
          abortOnKeyDeletionFailure: true,
        );
        expect(outgoing.isAuthenticated, isFalse);
        expect(
          databaseCleanups,
          contains((
            userPubkey: priorIdentity.pubkey,
            deleteUserData: false,
            forgetAccount: true,
          )),
        );
        expect(cacheDao.deletedPrefixes, contains(priorIdentity.pubkey));
      },
    );

    test('removing a newly created account with real SecureKeyStorage cleans '
        'up local data immediately', () async {
      final keyStorage = SecureKeyStorage(
        securityConfig: SecurityConfig.desktop,
      );
      final authService = await createAuthService(keyStorage: keyStorage);
      addTearDown(authService.dispose);

      await ignoringDiscoveryErrors(authService.createAnonymousAccount);
      expect(authService.isAuthenticated, isTrue);

      final pubkeyHex = authService.currentPublicKeyHex!;
      final npub = authService.currentNpub!;
      await seedAccountLocalState(pubkeyHex);

      await authService.signOut(
        deleteKeys: true,
        abortOnKeyDeletionFailure: true,
      );

      await expectAccountFullyCleaned(
        authService: authService,
        keyStorage: keyStorage,
        pubkeyHex: pubkeyHex,
        npub: npub,
      );
    });

    test('keeps the account signed in and able to sign when pre-flight key '
        'deletion fails, then removes it on retry', () async {
      final keyStorage = _FailingOwnedLoginDeleteStorage();
      final authService = await createAuthService(keyStorage: keyStorage);
      addTearDown(authService.dispose);

      final nsec = Nip19.encodePrivateKey(generatePrivateKey());
      expect((await authService.importFromNsec(nsec)).success, isTrue);
      final pubkeyHex = authService.currentPublicKeyHex!;
      final npub = authService.currentNpub!;
      final priorIdentity = authService.currentIdentity! as LocalNostrIdentity;

      keyStorage.failDeletion = true;
      await expectLater(
        authService.signOut(deleteKeys: true, abortOnKeyDeletionFailure: true),
        throwsA(isA<SecureKeyStorageException>()),
      );

      expect(authService.isAuthenticated, isTrue);
      final signed = await priorIdentity.signEvent(
        Event(pubkeyHex, 1, const [], 'after-failed-removal'),
      );
      expect(signed?.sig, isNotEmpty);

      keyStorage.failDeletion = false;
      await seedAccountLocalState(pubkeyHex);
      await authService.signOut(
        deleteKeys: true,
        abortOnKeyDeletionFailure: true,
      );

      await expectAccountFullyCleaned(
        authService: authService,
        keyStorage: keyStorage,
        pubkeyHex: pubkeyHex,
        npub: npub,
        priorIdentity: priorIdentity,
      );
    });
  });
}
