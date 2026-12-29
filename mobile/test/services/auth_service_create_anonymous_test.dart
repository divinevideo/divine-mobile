// ABOUTME: Unit tests for AuthService anonymous-account creation —
// ABOUTME: createAnonymousAccount identity generation and terms acceptance.
//
// #4741 PR1 gap-fill: covers the previously-uncovered anonymous-signup paths
// (fresh identity generation + acceptTerms) using a real channel-backed
// SecureKeyStorage. Transitively exercises
// createNewIdentity and acceptTerms.

import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show generatePrivateKey;
import 'package:openvine/models/known_account.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/following_prefetch_marker.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/auth_service_test_harness.dart';

class _MockUserDataCleanupService extends Mock
    implements UserDataCleanupService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthService anonymous account creation', () {
    late _MockUserDataCleanupService mockCleanupService;
    late AuthServiceChannelMocks channelMocks;

    setUp(() {
      mockCleanupService = _MockUserDataCleanupService();
      stubUserDataCleanupSuccess(mockCleanupService);
      channelMocks = AuthServiceChannelMocks.install();
      SharedPreferences.setMockInitialValues({kKnownAccountsKey: '[]'});
    });

    tearDown(AuthServiceChannelMocks.remove);

    AuthService createAuthService({
      Future<void> Function(String pubkeyHex)? preFetchFollowing,
    }) => buildTestAuthService(
      cleanupService: mockCleanupService,
      preFetchFollowing: preFetchFollowing,
    );

    test('createAnonymousAccount generates an automatic identity and '
        'accepts terms', () async {
      final authService = createAuthService();
      addTearDown(authService.dispose);

      await ignoringDiscoveryErrors(authService.createAnonymousAccount);

      expect(authService.isAuthenticated, isTrue);
      expect(
        authService.authenticationSource,
        equals(AuthenticationSource.automatic),
      );
      expect(authService.currentIdentity, isA<LocalNostrIdentity>());
      expect(authService.currentPublicKeyHex, isNotNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('terms_accepted_at'), isNotNull);
      expect(prefs.getBool('age_verified_16_plus'), isTrue);
    });

    test('createAnonymousAccount marks following known empty and '
        'skips the prefetch', () async {
      var prefetchCalls = 0;
      final authService = createAuthService(
        preFetchFollowing: (_) async => prefetchCalls++,
      );
      addTearDown(authService.dispose);

      await ignoringDiscoveryErrors(authService.createAnonymousAccount);

      final prefs = await SharedPreferences.getInstance();
      final pubkey = authService.currentPublicKeyHex!;
      final encoded = prefs.getString(FollowingCacheRecord.storageKey(pubkey));
      expect(encoded, isNull);
      expect(hasFollowingPrefetchMarker(prefs, pubkey), isTrue);
      expect(prefetchCalls, 0);
    });

    for (final useFixedKey in [false, true]) {
      test('anonymous creation preserves cleanup failure '
          '(fixed key: $useFixedKey) and does not accept terms', () async {
        when(
          () => mockCleanupService.shouldClearDataForUser(any()),
        ).thenReturn(true);
        when(
          () => mockCleanupService.clearUserSpecificData(
            reason: any(named: 'reason'),
            isIdentityChange: any(named: 'isIdentityChange'),
            userPubkey: any(named: 'userPubkey'),
            deleteUserData: any(named: 'deleteUserData'),
          ),
        ).thenThrow(
          const UserDataCleanupException('Account cache unavailable'),
        );
        final authService = createAuthService();
        addTearDown(authService.dispose);

        await expectLater(
          useFixedKey
              ? authService.createAnonymousAccountFromPrivateKeyHex('a' * 64)
              : authService.createAnonymousAccount(),
          throwsA(isA<UserDataCleanupException>()),
        );

        expect(authService.isAuthenticated, isFalse);
        expect(authService.currentIdentity, isNull);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('terms_accepted_at'), isNull);
        expect(prefs.getBool('age_verified_16_plus'), isNot(true));
      });
    }

    test('createAnonymousAccount preserves both account markers with a real '
        'UserDataCleanupService', () async {
      // The mocked cleanup service above answers shouldClearDataForUser with
      // false, so use the real collaborator and leave the first account stored
      // while creating the second. Both pubkey-scoped markers must survive the
      // identity change so either account can skip prefetch when restored.
      final prefs = await SharedPreferences.getInstance();
      var prefetchCalls = 0;
      final first = buildTestAuthService(
        cleanupService: UserDataCleanupService(prefs),
        preFetchFollowing: (_) async => prefetchCalls++,
      );
      await ignoringDiscoveryErrors(first.createAnonymousAccount);
      final firstPubkey = first.currentPublicKeyHex!;
      await first.dispose();

      final second = buildTestAuthService(
        cleanupService: UserDataCleanupService(prefs),
        preFetchFollowing: (_) async => prefetchCalls++,
      );
      addTearDown(second.dispose);

      await ignoringDiscoveryErrors(second.createAnonymousAccount);

      final secondPubkey = second.currentPublicKeyHex!;
      expect(secondPubkey, isNot(equals(firstPubkey)));
      expect(
        hasFollowingPrefetchMarker(prefs, firstPubkey),
        isTrue,
        reason: 'the outgoing account marker remains safely pubkey-scoped',
      );
      expect(hasFollowingPrefetchMarker(prefs, secondPubkey), isTrue);
      expect(prefetchCalls, 0);
    });

    test(
      'known private-key import preserves an existing following cache',
      () async {
        final privateKeyHex = generatePrivateKey();
        final pubkey = SecureKeyContainer.fromPrivateKeyHex(
          privateKeyHex,
        ).publicKeyHex;
        final prefs = await SharedPreferences.getInstance();
        final existing = FollowingCacheRecord(
          pubkeys: const ['followed-pubkey'],
          createdAt: 123,
          eventId: 'event-id',
        ).encode();
        await prefs.setString(
          FollowingCacheRecord.storageKey(pubkey),
          existing,
        );
        await prefs.setString('current_user_pubkey_hex', pubkey);
        final authService = createAuthService();
        addTearDown(authService.dispose);

        await ignoringDiscoveryErrors(
          () => authService.createAnonymousAccountFromPrivateKeyHex(
            privateKeyHex,
          ),
        );

        expect(
          prefs.getString(FollowingCacheRecord.storageKey(pubkey)),
          existing,
        );
        expect(hasFollowingPrefetchMarker(prefs, pubkey), isFalse);
      },
    );

    test(
      'new-account marker is written after identity-change cleanup',
      () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('current_user_pubkey_hex', 'departing-pubkey');
        var prefetchCalls = 0;
        final authService = buildTestAuthService(
          cleanupService: UserDataCleanupService(prefs),
          preFetchFollowing: (_) async => prefetchCalls++,
        );
        addTearDown(authService.dispose);

        await ignoringDiscoveryErrors(authService.createAnonymousAccount);

        final pubkey = authService.currentPublicKeyHex!;
        expect(hasFollowingPrefetchMarker(prefs, pubkey), isTrue);
        expect(prefetchCalls, 0);
      },
    );

    group('after signing out of an account with no saved copy of its key', () {
      late String oldPubkey;
      late String oldSlot;
      late AuthService authService;

      setUp(() async {
        final oldPrivateKey = generatePrivateKey();
        final oldKeys = SecureKeyContainer.fromPrivateKeyHex(oldPrivateKey);
        oldPubkey = oldKeys.publicKeyHex;
        oldSlot = 'saved_identity_${oldKeys.npub}';
        channelMocks.failWritesFor.add(oldSlot);
        authService = createAuthService();
        await ignoringDiscoveryErrors(
          () => authService.importFromHex(oldPrivateKey),
        );
        await ignoringDiscoveryErrors(authService.signOut);
        expect(channelMocks.secureStorage, isNot(contains(oldSlot)));
      });

      // Picks the old account on the welcome screen after an app restart.
      Future<AuthService> continueAsOldAccount() async {
        await authService.dispose();
        SharedPreferences.resetStatic();
        final restarted = createAuthService();
        addTearDown(restarted.dispose);
        await ignoringDiscoveryErrors(restarted.initialize);
        await ignoringDiscoveryErrors(
          () => restarted.signInForAccount(
            oldPubkey,
            AuthenticationSource.importedKeys,
          ),
        );
        return restarted;
      }

      test('createAnonymousAccount saves that key first', () async {
        channelMocks.failWritesFor.clear();

        await ignoringDiscoveryErrors(authService.createAnonymousAccount);

        expect(authService.currentPublicKeyHex, isNot(equals(oldPubkey)));
        final restarted = await continueAsOldAccount();
        expect(restarted.currentPublicKeyHex, equals(oldPubkey));
      });

      test('createAnonymousAccount refuses when it cannot save it', () async {
        await expectLater(
          authService.createAnonymousAccount(),
          throwsA(isA<Exception>()),
        );

        expect(authService.isAuthenticated, isFalse);
        final restarted = await continueAsOldAccount();
        expect(restarted.currentPublicKeyHex, equals(oldPubkey));
      });

      test('createAnonymousAccount leaves key storage alone when an '
          'interrupted sign-in blocks it', () async {
        channelMocks.failWritesFor.clear();
        await authService.dispose();
        await AccountActivationCoordinator.forPreferences(
          await SharedPreferences.getInstance(),
        ).begin(ownerPubkey: oldPubkey, isCurrent: () => true);
        SharedPreferences.resetStatic();
        final restarted = createAuthService();
        addTearDown(restarted.dispose);
        final storedKeys = Map.of(channelMocks.secureStorage);

        await expectLater(
          restarted.createAnonymousAccount(),
          throwsA(isA<UserDataCleanupException>()),
        );

        expect(channelMocks.secureStorage, equals(storedKeys));
      });

      test('createAnonymousAccountFromPrivateKeyHex refuses when it cannot '
          'save it', () async {
        await expectLater(
          authService.createAnonymousAccountFromPrivateKeyHex(
            generatePrivateKey(),
          ),
          throwsA(isA<UserDataCleanupException>()),
        );

        expect(
          channelMocks.secureStorage['nostr_primary_key'],
          contains(oldPubkey),
        );
      });
    });
  });
}
