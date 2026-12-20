// ABOUTME: Tests for authentication provider wiring.
// ABOUTME: Guards secure storage options that affect session persistence.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:db_client/db_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as models show UserProfile;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event, EventKind, Nip19;
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/following_prefetch_marker.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/nip07_service.dart';
import 'package:openvine/services/nip07_types.dart';
import 'package:openvine/services/zendesk_support_service.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/committed_list_account.dart';
import '../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockIdentityVerificationsDao extends Mock
    implements IdentityVerificationsDao {}

class _MockIdentityEventsDao extends Mock implements IdentityEventsDao {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockVerifierClient extends Mock implements VerifierClient {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockUserProfilesDao extends Mock implements UserProfilesDao {}

const _accountPubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _firstFollow =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _secondFollow =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const _removedFollow =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _contactListEventId =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

class _FakeExtension extends NostrExtension {
  @override
  Future<String> getPublicKey() async =>
      'a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90';
}

final _authStateMirrorProvider = Provider<AuthState>(
  (ref) => ref.watch(currentAuthStateProvider),
);

class _RecordingAnalytics implements AnalyticsEventSink {
  final userIds = <String?>[];

  @override
  Future<void> setUserId(String? userId) async => userIds.add(userId);

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {}

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
    Map<String, Object>? parameters,
  }) async {}
}

void main() {
  group('persistFollowingPrefetchForAuthRedirect', () {
    test('marks a successful empty result without fabricating data', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await persistFollowingPrefetchForAuthRedirect(
        prefs: prefs,
        pubkeyHex: 'account-pubkey',
        pubkeys: const [],
      );

      final encoded = prefs.getString(
        FollowingCacheRecord.storageKey('account-pubkey'),
      );
      expect(encoded, isNull);
      expect(hasFollowingPrefetchMarker(prefs, 'account-pubkey'), isTrue);
    });

    test('preserves a successful non-empty result', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await persistFollowingPrefetchForAuthRedirect(
        prefs: prefs,
        pubkeyHex: 'account-pubkey',
        pubkeys: const ['followed-pubkey'],
      );

      final encoded = prefs.getString(
        FollowingCacheRecord.storageKey('account-pubkey'),
      );
      expect(FollowingCacheRecord.decode(encoded!).pubkeys, [
        'followed-pubkey',
      ]);
      expect(hasFollowingPrefetchMarker(prefs, 'account-pubkey'), isTrue);
    });

    test('records nothing when the index contradicts its own page', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await persistFollowingPrefetchForAuthRedirect(
        prefs: prefs,
        pubkeyHex: 'account-pubkey',
        pubkeys: const [],
        reportedTotal: 12,
      );

      expect(
        prefs.getString(FollowingCacheRecord.storageKey('account-pubkey')),
        isNull,
      );
      expect(hasFollowingPrefetchMarker(prefs, 'account-pubkey'), isFalse);
    });

    test('preserves a follow written while the prefetch is pending', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final response = Completer<List<String>>();
      final persistence = () async {
        final pubkeys = await response.future;
        await persistFollowingPrefetchForAuthRedirect(
          prefs: prefs,
          pubkeyHex: _accountPubkey,
          pubkeys: pubkeys,
        );
      }();

      final newerRecord = FollowingCacheRecord(
        pubkeys: const [_firstFollow, _secondFollow],
        createdAt: 1234,
        eventId: _contactListEventId,
      );
      await prefs.setString(
        FollowingCacheRecord.storageKey(_accountPubkey),
        newerRecord.encode(),
      );
      final beforeRelease = FollowingCacheRecord.decode(
        prefs.getString(FollowingCacheRecord.storageKey(_accountPubkey))!,
      );
      expect(beforeRelease.pubkeys, hasLength(2));

      response.complete(const [_firstFollow]);
      await persistence;

      final persisted = FollowingCacheRecord.decode(
        prefs.getString(FollowingCacheRecord.storageKey(_accountPubkey))!,
      );
      expect(persisted.pubkeys, const [_firstFollow, _secondFollow]);
      expect(persisted.createdAt, 1234);
      expect(persisted.eventId, _contactListEventId);
      expect(hasFollowingPrefetchMarker(prefs, _accountPubkey), isTrue);
    });

    test(
      'preserves an unfollow written while the prefetch is pending',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final response = Completer<List<String>>();
        final persistence = () async {
          final pubkeys = await response.future;
          await persistFollowingPrefetchForAuthRedirect(
            prefs: prefs,
            pubkeyHex: _accountPubkey,
            pubkeys: pubkeys,
          );
        }();

        final newerRecord = FollowingCacheRecord(
          pubkeys: const [_firstFollow],
          createdAt: 1234,
          eventId: _contactListEventId,
        );
        await prefs.setString(
          FollowingCacheRecord.storageKey(_accountPubkey),
          newerRecord.encode(),
        );
        final beforeRelease = FollowingCacheRecord.decode(
          prefs.getString(FollowingCacheRecord.storageKey(_accountPubkey))!,
        );
        expect(beforeRelease.pubkeys, const [_firstFollow]);

        response.complete(const [_firstFollow, _removedFollow]);
        await persistence;

        final persisted = FollowingCacheRecord.decode(
          prefs.getString(FollowingCacheRecord.storageKey(_accountPubkey))!,
        );
        expect(persisted.pubkeys, const [_firstFollow]);
        expect(persisted.createdAt, 1234);
        expect(persisted.eventId, _contactListEventId);
        expect(hasFollowingPrefetchMarker(prefs, _accountPubkey), isTrue);
      },
    );
  });

  group('identityClaimsRepositoryProvider', () {
    test(
      'signs the Confirmation access check without user interaction',
      () async {
        final authService = _MockAuthService();
        final database = _MockAppDatabase();
        final verifierClient = _MockVerifierClient();
        when(
          () => database.identityVerificationsDao,
        ).thenReturn(_MockIdentityVerificationsDao());
        when(
          () => database.identityEventsDao,
        ).thenReturn(_MockIdentityEventsDao());
        when(
          () => verifierClient.confirmationAccessUrl,
        ).thenReturn('https://verifier.example/auth/confirmation-access');
        when(
          () => authService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
            allowUserInteraction: any(named: 'allowUserInteraction'),
          ),
        ).thenAnswer((_) async => null);
        final container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(authService),
            databaseProvider.overrideWithValue(database),
            nostrServiceProvider.overrideWithValue(_MockNostrClient()),
            verifierClientProvider.overrideWithValue(verifierClient),
          ],
        );
        addTearDown(container.dispose);

        final access = await container
            .read(identityClaimsRepositoryProvider)
            .confirmationAccess();

        // A declined passive signature is not a "no".
        expect(access, ConfirmationAccess.unknown);
        verify(
          () => authService.createAndSignEvent(
            kind: 27235,
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
            allowUserInteraction: false,
          ),
        ).called(1);
        // Nothing else was signed, so no interactive signature either.
        verifyNoMoreInteractions(authService);
      },
    );
  });

  group('flutterSecureStorageProvider', () {
    test('keeps Android secure storage encrypted without reset-on-error', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final storage = container.read(flutterSecureStorageProvider);
      final androidOptions = storage.aOptions.toMap();

      expect(androidOptions['encryptedSharedPreferences'], 'true');
      expect(androidOptions['resetOnError'], 'false');
    });
  });

  group('webAuthServiceProvider', () {
    test('hands WebAuthService the shared NIP-07 bridge', () {
      final container = ProviderContainer(
        overrides: [
          nip07ServiceProvider.overrideWithValue(
            Nip07Service.withExtension(_FakeExtension()),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(webAuthServiceProvider).isNip07Available, isTrue);
    });

    test('keeps one WebAuthService alive between readers', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final first = container.read(webAuthServiceProvider);
      // Gives an autoDispose provider — which this must not be — the chance
      // to drop the unlistened instance.
      await container.pump();

      expect(container.read(webAuthServiceProvider), same(first));
    });

    test('disposes WebAuthService with its container', () async {
      final container = ProviderContainer(
        overrides: [
          nip07ServiceProvider.overrideWithValue(
            Nip07Service.withExtension(_FakeExtension()),
          ),
        ],
      );
      final service = container.read(webAuthServiceProvider);
      await service.authenticateWithNip07();
      expect(service.isAuthenticated, isTrue);

      container.dispose();

      expect(service.isAuthenticated, isFalse);
    });
  });

  group('currentAuthStateProvider', () {
    testWidgets(
      'updates dependent providers without rebuilding its subscription',
      (
        tester,
      ) async {
        final authStateController = StreamController<AuthState>.broadcast();
        addTearDown(authStateController.close);
        final authService = _MockAuthService();
        var authState = AuthState.checking;
        when(() => authService.authState).thenAnswer((_) => authState);
        when(
          () => authService.authStateStream,
        ).thenAnswer((_) => authStateController.stream);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authServiceProvider.overrideWithValue(authService)],
            child: Consumer(
              builder: (context, ref, child) {
                return SizedBox(
                  key: ValueKey(ref.watch(_authStateMirrorProvider)),
                );
              },
            ),
          ),
        );
        expect(find.byKey(const ValueKey(AuthState.checking)), findsOneWidget);

        authState = AuthState.authenticated;
        authStateController.add(authState);
        await tester.pump();
        await tester.pump();

        expect(
          find.byKey(const ValueKey(AuthState.authenticated)),
          findsOneWidget,
        );
        verify(() => authService.authStateStream).called(1);
      },
    );
  });

  group('currentAuthRpcCapabilityProvider', () {
    testWidgets('updates consumers without rebuilding its subscription', (
      tester,
    ) async {
      final capabilityController =
          StreamController<AuthRpcCapability>.broadcast();
      addTearDown(capabilityController.close);
      final authService = _MockAuthService();
      when(
        () => authService.authRpcCapability,
      ).thenReturn(AuthRpcCapability.unavailable);
      when(
        () => authService.authRpcCapabilityStream,
      ).thenAnswer((_) => capabilityController.stream);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authServiceProvider.overrideWithValue(authService)],
          child: Consumer(
            builder: (context, ref, child) {
              return SizedBox(
                key: ValueKey(ref.watch(currentAuthRpcCapabilityProvider)),
              );
            },
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey(AuthRpcCapability.unavailable)),
        findsOneWidget,
      );

      capabilityController.add(AuthRpcCapability.rpcReady);
      await tester.pump();
      await tester.pump();

      expect(
        find.byKey(const ValueKey(AuthRpcCapability.rpcReady)),
        findsOneWidget,
      );
      verify(() => authService.authRpcCapabilityStream).called(1);
    });
  });

  group('hasExpiredOAuthSessionProvider', () {
    test('notifies listeners when the flag flips with no auth-state '
        'change', () {
      // #9943: a refused mid-session refresh flips the flag while auth state
      // stays authenticated, so this provider is the only signal.
      final expired = ValueNotifier(false);
      addTearDown(expired.dispose);
      final authService = _MockAuthService();
      when(() => authService.expiredOAuthSessionListenable).thenReturn(expired);
      final container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(authService)],
      );
      addTearDown(container.dispose);
      final seen = <bool>[];
      container.listen(
        hasExpiredOAuthSessionProvider,
        (_, next) => seen.add(next),
        fireImmediately: true,
      );

      expired.value = true;

      expect(seen, equals([false, true]));
    });
  });

  group('zendeskIdentitySyncProvider', () {
    const channel = MethodChannel('com.openvine/zendesk_support');
    final firstNpub = Nip19.encodePubKey(syntheticTestPubkey);
    final secondNpub = Nip19.encodePubKey(syntheticOtherTestPubkey);

    late _MockAuthService authService;
    late _MockProfileRepository profileRepository;
    late StreamController<AuthState> authStates;
    late Map<String, Completer<models.UserProfile?>> profileReads;
    late int tickets;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      ZendeskSupportService.resetForTesting();
      tickets = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'createTicket') tickets++;
            return true;
          });
      ZendeskSupportService.configure(
        appId: 'test-app',
        clientId: 'test-client',
        zendeskUrl: 'https://example.test',
      );
      authStates = StreamController<AuthState>.broadcast();
      authService = _MockAuthService();
      when(() => authService.isAuthenticated).thenReturn(true);
      when(
        () => authService.currentPublicKeyHex,
      ).thenReturn(syntheticTestPubkey);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => authStates.stream);
      profileReads = {
        syntheticTestPubkey: Completer<models.UserProfile?>(),
        syntheticOtherTestPubkey: Completer<models.UserProfile?>(),
      };
      profileRepository = _MockProfileRepository();
      when(
        () => profileRepository.getCachedProfile(pubkey: any(named: 'pubkey')),
      ).thenAnswer(
        (invocation) =>
            profileReads[invocation.namedArguments[#pubkey]]!.future,
      );
    });

    tearDown(() async {
      await authStates.close();
      ZendeskSupportService.resetForTesting();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    void startSync() {
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          profileRepositoryProvider.overrideWithValue(profileRepository),
        ],
      );
      addTearDown(container.dispose);
      container.read(zendeskIdentitySyncProvider);
    }

    Future<void> signOut() async {
      authStates.add(AuthState.unauthenticated);
      await pumpEventQueue();
    }

    Future<void> signInSecondAccount() async {
      when(
        () => authService.currentPublicKeyHex,
      ).thenReturn(syntheticOtherTestPubkey);
      authStates.add(AuthState.authenticated);
      await pumpEventQueue();
    }

    Future<bool> submitFirstAccountsForm() =>
        ZendeskSupportService.createFeatureRequest(
          subject: 'Drag to reorder',
          description: 'Let me change the order of these items.',
          userPubkey: syntheticTestPubkey,
        );

    models.UserProfile profile(String pubkey, String name) =>
        models.UserProfile(
          pubkey: pubkey,
          displayName: name,
          rawData: const {},
          createdAt: DateTime.utc(2026),
          eventId: pubkey,
        );

    test('sends nothing for the previous account while the new one is still '
        'loading its profile', () async {
      startSync();
      await signOut();
      await signInSecondAccount();

      expect(await submitFirstAccountsForm(), isFalse);
      expect(tickets, 0);
      expect(ZendeskSupportService.userNpub, secondNpub);
    });

    test('still sends a form after sign-out when nobody else signed '
        'in', () async {
      startSync();
      await signOut();

      expect(await submitFirstAccountsForm(), isTrue);
      expect(tickets, 1);
    });

    test('a late profile does not bring back the previous account', () async {
      startSync();
      await signOut();
      await signInSecondAccount();
      profileReads[syntheticOtherTestPubkey]!.complete(
        profile(syntheticOtherTestPubkey, 'Second'),
      );
      await pumpEventQueue();
      expect(ZendeskSupportService.userName, 'Second');

      profileReads[syntheticTestPubkey]!.complete(
        profile(syntheticTestPubkey, 'First'),
      );
      await pumpEventQueue();

      expect(ZendeskSupportService.userNpub, secondNpub);
      expect(ZendeskSupportService.userName, 'Second');
    });

    test('a late profile does not undo a sign-out', () async {
      startSync();
      await signOut();

      profileReads[syntheticTestPubkey]!.complete(
        profile(syntheticTestPubkey, 'First'),
      );
      await pumpEventQueue();

      expect(ZendeskSupportService.userNpub, isNull);
    });

    test('keeps the account when its profile cannot be read', () async {
      startSync();
      profileReads[syntheticTestPubkey]!.completeError(Exception('database'));
      await pumpEventQueue();

      expect(ZendeskSupportService.userNpub, firstNpub);
    });

    test('keeps the name while the same account is set again', () async {
      startSync();
      profileReads[syntheticTestPubkey]!.complete(
        profile(syntheticTestPubkey, 'First'),
      );
      await pumpEventQueue();
      expect(ZendeskSupportService.userName, 'First');
      profileReads[syntheticTestPubkey] = Completer<models.UserProfile?>();

      authStates.add(AuthState.authenticated);
      await pumpEventQueue();

      expect(ZendeskSupportService.userName, 'First');
    });
  });

  group('analyticsIdentitySyncProvider', () {
    const pubkey =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

    test('fans restored login identity out and clears it on logout', () async {
      final authStateController = StreamController<AuthState>.broadcast();
      addTearDown(authStateController.close);
      final authService = _MockAuthService();
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
      when(() => authService.authStateStream)
          .thenAnswer((_) => authStateController.stream);

      final analytics = _RecordingAnalytics();
      final crashUserIds = <String?>[];
      final identityCoordinator = AnalyticsIdentityCoordinator(
        analytics: analytics,
        setCrashUserId: (userId) async => crashUserIds.add(userId),
      );
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          profileRepositoryProvider.overrideWithValue(null),
          analyticsIdentityCoordinatorProvider.overrideWithValue(
            identityCoordinator,
          ),
        ],
      );
      addTearDown(container.dispose);

      container.read(analyticsIdentitySyncProvider);
      await pumpEventQueue();

      expect(analytics.userIds, [pubkey]);
      expect(crashUserIds, [pubkey]);

      authStateController.add(AuthState.unauthenticated);
      await pumpEventQueue();

      expect(analytics.userIds, [pubkey, null]);
      expect(crashUserIds, [pubkey, null]);
    });

    test('does not depend on the Zendesk identity sync being read', () async {
      final authStateController = StreamController<AuthState>.broadcast();
      addTearDown(authStateController.close);
      final authService = _MockAuthService();
      when(() => authService.isAuthenticated).thenReturn(false);
      when(() => authService.currentPublicKeyHex).thenReturn(null);
      when(() => authService.authStateStream)
          .thenAnswer((_) => authStateController.stream);

      final analytics = _RecordingAnalytics();
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          profileRepositoryProvider.overrideWithValue(null),
          analyticsIdentityCoordinatorProvider.overrideWithValue(
            AnalyticsIdentityCoordinator(
              analytics: analytics,
              setCrashUserId: (_) async {},
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Only the analytics sync is read — the Zendesk provider stays cold.
      container.read(analyticsIdentitySyncProvider);
      when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
      authStateController.add(AuthState.authenticated);
      await pumpEventQueue();

      expect(analytics.userIds, [pubkey]);
    });
  });

  group('registeredKeyConflictProvider', () {
    const pubkey =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

    Future<void> commitActivation(_MockAuthService authService) async {
      when(() => authService.isAuthenticated).thenReturn(true);
      when(
        () => authService.accountActivationChanges,
      ).thenAnswer((_) => const Stream<AccountActivationReceipt?>.empty());
      SharedPreferences.setMockInitialValues({});
      await stubCommittedListAccount(
        auth: authService,
        preferences: await SharedPreferences.getInstance(),
      );
    }

    test('clears cached recovery on activation-only retirement', () async {
      final activationChanges =
          StreamController<AccountActivationReceipt?>.broadcast(sync: true);
      addTearDown(activationChanges.close);
      final authService = _MockAuthService();
      when(() => authService.authState).thenReturn(AuthState.authenticated);
      when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      await commitActivation(authService);
      when(
        () => authService.accountActivationChanges,
      ).thenAnswer((_) => activationChanges.stream);
      final container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(authService)],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        registeredKeyConflictProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(subscription.close);
      final store = container.read(registeredKeyConflictStoreProvider);
      final activation = authService.committedAccountActivationReceipt!;
      store.record(expectedPubkeyHex: pubkey, expectedActivation: activation);
      await pumpEventQueue();
      expect(subscription.read()?.pubkeyHex, pubkey);

      await AccountActivationCoordinator.forPreferences(
        await SharedPreferences.getInstance(),
      ).begin(
        ownerPubkey: pubkey,
        replaceLiveAccount: true,
        isCurrent: () => true,
      );
      expect(activation.isCurrent, isFalse);
      when(() => authService.committedAccountActivationReceipt)
          .thenReturn(null);
      activationChanges.add(null);
      await pumpEventQueue();

      expect(authService.authState, AuthState.authenticated);
      expect(authService.isAuthenticated, isTrue);
      expect(store.current, isNull);
      expect(subscription.read(), isNull);
    });

    test('publishes conflicts without rebuilding auth subscriptions', () async {
      final authStateController = StreamController<AuthState>.broadcast();
      addTearDown(authStateController.close);
      final authService = _MockAuthService();
      when(() => authService.authState).thenReturn(AuthState.authenticated);
      when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => authStateController.stream);
      await commitActivation(authService);
      final container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(authService)],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        registeredKeyConflictProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(subscription.close);
      final store = container.read(registeredKeyConflictStoreProvider);

      store.record(
        expectedPubkeyHex: pubkey,
        expectedActivation: authService.committedAccountActivationReceipt,
      );
      await pumpEventQueue();
      final first = subscription.read();
      expect(first?.pubkeyHex, pubkey);

      store.record(
        expectedPubkeyHex: pubkey,
        expectedActivation: authService.committedAccountActivationReceipt,
      );
      await pumpEventQueue();
      expect(subscription.read()?.pubkeyHex, pubkey);
      expect(identical(first, subscription.read()), isFalse);
      // The auth-state mirror and conflict notifier each subscribe once.
      verify(() => authService.authStateStream).called(2);
    });

    test('clears the active conflict when authentication ends', () async {
      var authState = AuthState.authenticated;
      final authStateController = StreamController<AuthState>.broadcast();
      addTearDown(authStateController.close);
      final authService = _MockAuthService();
      when(() => authService.authState).thenAnswer((_) => authState);
      when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => authStateController.stream);
      await commitActivation(authService);
      final container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(authService)],
      );
      addTearDown(container.dispose);

      expect(container.read(registeredKeyConflictProvider), isNull);
      container
          .read(registeredKeyConflictStoreProvider)
          .record(
            expectedPubkeyHex: pubkey,
            expectedActivation: authService.committedAccountActivationReceipt,
          );
      await pumpEventQueue();
      expect(
        container.read(registeredKeyConflictProvider)?.pubkeyHex,
        pubkey,
      );

      authState = AuthState.unauthenticated;
      authStateController.add(authState);
      await pumpEventQueue();

      expect(container.read(registeredKeyConflictProvider), isNull);
    });

    test('clears the conflict when the active key changes', () async {
      const authState = AuthState.authenticated;
      final authStateController = StreamController<AuthState>.broadcast();
      addTearDown(authStateController.close);
      final authService = _MockAuthService();
      when(() => authService.authState).thenAnswer((_) => authState);
      when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => authStateController.stream);
      await commitActivation(authService);
      final container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(authService)],
      );
      addTearDown(container.dispose);

      container
          .read(registeredKeyConflictStoreProvider)
          .record(
            expectedPubkeyHex: pubkey,
            expectedActivation: authService.committedAccountActivationReceipt,
          );
      await pumpEventQueue();
      expect(
        container.read(registeredKeyConflictProvider)?.pubkeyHex,
        pubkey,
      );

      when(() => authService.currentPublicKeyHex).thenReturn(_accountPubkey);
      authStateController.add(authState);
      await pumpEventQueue();

      expect(container.read(registeredKeyConflictProvider), isNull);
    });
  });

  group('cacheDiscoveredExistingProfile', () {
    setUpAll(() {
      registerFallbackValue(
        models.UserProfile(
          pubkey: _accountPubkey,
          rawData: const {},
          createdAt: DateTime(2025),
          eventId: _contactListEventId,
        ),
      );
    });

    Event buildKind0Event() => Event(
      _accountPubkey,
      EventKind.metadata,
      const <List<String>>[],
      '{"name":"alice","display_name":"Alice","about":"Hello"}',
      createdAt: 1700000000,
    );

    test('writes through ProfileRepository.cacheProfile when ready', () async {
      final profileRepository = _MockProfileRepository();
      final userProfilesDao = _MockUserProfilesDao();
      when(
        () => profileRepository.cacheProfile(any()),
      ).thenAnswer((_) async {});

      final event = buildKind0Event();
      await cacheDiscoveredExistingProfile(
        event: event,
        profileRepository: profileRepository,
        userProfilesDao: userProfilesDao,
      );

      final captured =
          verify(() => profileRepository.cacheProfile(captureAny()))
                  .captured
                  .single
              as models.UserProfile;
      expect(captured.pubkey, equals(_accountPubkey));
      expect(captured.displayName, equals('Alice'));
      expect(captured.name, equals('alice'));
      expect(captured.about, equals('Hello'));
      verifyNever(() => userProfilesDao.upsertProfile(any()));
    });

    test(
      'falls back to UserProfilesDao.upsertProfile when ProfileRepository '
      'is not ready yet',
      () async {
        final userProfilesDao = _MockUserProfilesDao();
        when(
          () => userProfilesDao.upsertProfile(any()),
        ).thenAnswer((_) async {});

        final event = buildKind0Event();
        await cacheDiscoveredExistingProfile(
          event: event,
          profileRepository: null,
          userProfilesDao: userProfilesDao,
        );

        final captured =
            verify(() => userProfilesDao.upsertProfile(captureAny()))
                    .captured
                    .single
                as models.UserProfile;
        expect(captured.pubkey, equals(_accountPubkey));
        expect(captured.displayName, equals('Alice'));
        expect(captured.name, equals('alice'));
        expect(captured.about, equals('Hello'));
      },
    );
  });
}
