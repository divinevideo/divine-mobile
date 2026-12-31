// ABOUTME: Tests that dmRepositoryProvider drives the gift-wrap subscription
// ABOUTME: lifecycle for the entire authenticated session, not just while
// ABOUTME: InboxPage is mounted. Regression guard for #2931.

import 'dart:async';
import 'dart:convert';
import 'dart:ui' show AppLifecycleState;

import 'package:account_state_repository/account_state_repository.dart';
import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:nostr_sdk/subscription.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/feature_flags/services/feature_flag_service.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/notifications/routing/dm_message_visibility.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/dm_typing_preference_service.dart';
import 'package:openvine/services/notification_preferences_service.dart';
import 'package:openvine/services/push_notification_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/test_pubkeys.dart';
import '../services/support/fake_account_state.dart';

class _HeldReadStore extends InMemorySharedPreferencesStore {
  _HeldReadStore(this.key) : super.withData({});
  final String key;
  final entered = Completer<void>();
  final release = Completer<void>();
  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (key == 'flutter.${this.key}' && !entered.isCompleted) {
      entered.complete();
      await release.future;
    }
    return super.setValue(valueType, key, value);
  }
}

class _RegistrationEnvironment extends CurrentEnvironmentNotifier {
  @override
  EnvironmentConfig build() => EnvironmentConfig.production;

  void use(EnvironmentConfig config) => state = config;

  @override
  bool updateShouldNotify(EnvironmentConfig previous, EnvironmentConfig next) =>
      true;
}

class _TicketPreferencesStore extends Fake
    implements NotificationPreferencesStore {}

class _LocalRegistrationTickets extends Fake implements DmPushTickets {
  Set<String> active = {'primary'};

  @override
  Future<DmTicketRegistrationSnapshot?> registrationSnapshot(
    String ownerPubkey,
  ) async => (
    active: active,
    revoked: <String>{},
    withheld: <String>{},
    isCurrent: () => true,
  );

  @override
  Future<void> absorbRevoked(
    String ownerPubkey,
    Map<String, int> revokedAt,
  ) async {}
}

class _RegistrationRelay extends Fake implements PushNotificationService {
  final deliveries = <DmTicketPublish>[];
  Completer<bool>? acknowledgement;
  bool readable = true;
  int reads = 0;

  @override
  Future<DmTicketRead?> fetchPublishedTicketState() async {
    reads++;
    if (!readable) return null;
    return (
      active: deliveries.lastOrNull?.active ?? <String>{},
      latestRevoked: <String>{},
      revoked: <String>{},
      revokedAt: <String, int>{},
      found: deliveries.isNotEmpty,
      activeFound: deliveries.isNotEmpty,
      revokedFound: deliveries.any((delivery) => delivery.revoked != null),
    );
  }

  @override
  Future<bool> updatePreferences(
    NotificationPreferences prefs, {
    DmTicketPublish? dmTickets,
    bool Function()? isTicketWorkCurrent,
  }) async {
    if (!(isTicketWorkCurrent?.call() ?? true)) return false;
    deliveries.add(dmTickets!);
    return acknowledgement?.future ?? true;
  }
}

/// Stands in for the protected-minor DM restriction, so a test can lift it.
final _dmRestricted = StateProvider<bool>((_) => false);

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockFeatureFlagService extends Mock implements FeatureFlagService {}

/// A flag service that only notifies: what its flags say is the test's own.
class _NotifyingFeatureFlags extends ChangeNotifier
    implements FeatureFlagService {
  void notify() => notifyListeners();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockFollowRepository extends Mock implements FollowRepository {}

/// A follow repository whose list, relay confirmation and in-flight edits a
/// test sets, and whose list changes it emits.
class _FollowListHarness {
  _FollowListHarness(this.current) {
    when(() => follows.isInitialized).thenReturn(true);
    when(() => follows.followingPubkeys).thenAnswer((_) => current);
    when(
      () => follows.isFollowingConfirmedByRelay,
    ).thenAnswer((_) => confirmed);
    when(
      () => follows.isFollowingSettledByRelay,
    ).thenAnswer((_) => confirmed);
    when(() => follows.settledChanges).thenAnswer((_) => _settled.stream);
    when(
      () => follows.hasPendingContactListChange,
    ).thenAnswer((_) => pending);
    when(
      () => follows.relationshipTo(any()),
    ).thenReturn(FollowRelationship.youFollow);
    when(() => follows.followingStream).thenAnswer((_) => _following.stream);
    when(
      () => follows.confirmedUnfollowStream,
    ).thenAnswer((_) => _confirmedUnfollows.stream);
    when(
      () => follows.rolledBackFollowStream,
    ).thenAnswer((_) => _rolledBackFollows.stream);
  }

  final follows = _MockFollowRepository();
  final _following = StreamController<List<String>>.broadcast();
  final _confirmedUnfollows = StreamController<String>.broadcast();
  final _settled = StreamController<void>.broadcast();
  final _rolledBackFollows = StreamController<String>.broadcast();
  List<String> current;
  bool confirmed = true;
  bool pending = false;

  /// A list change, as the real repository emits it: never twice the same.
  void emit(List<String> list) {
    expect(list, isNot(equals(current)), reason: 'emissions are distinct');
    current = list;
    _following.add(list);
  }

  /// The list settled without changing: a publish finished, a relay answered.
  void settle() => _settled.add(null);

  /// A follow of [pubkey] failed to publish and was taken back out.
  void rollBackFollow(String pubkey) => _rolledBackFollows.add(pubkey);

  Future<void> close() async {
    await _following.close();
    await _confirmedUnfollows.close();
    await _settled.close();
    await _rolledBackFollows.close();
  }
}

class _FakeNotificationPreferences extends Fake
    implements NotificationPreferencesService {
  _FakeNotificationPreferences({required this.alertsOn, this.onLoad});

  bool alertsOn;
  final Future<void> Function()? onLoad;
  final _changes = StreamController<void>.broadcast();

  /// Turns DM alerts on, as the settings switch does.
  void turnAlertsOn() {
    alertsOn = true;
    _changes.add(null);
  }

  @override
  Stream<void> get preferenceChanges => _changes.stream;

  @override
  Future<NotificationPreferences> loadPreferences() async {
    await onLoad?.call();
    return NotificationPreferences(directMessagesEnabled: alertsOn);
  }
}

class _FakeFilter extends Fake implements nostr_filter.Filter {}

/// Counts what the signer is asked: sealing a typing signal costs one
/// encrypt and one sign.
class _CountingSigner implements NostrSigner {
  _CountingSigner(String secret) : _inner = LocalNostrSigner(secret);

  final LocalNostrSigner _inner;

  /// Every request, of any kind.
  int calls = 0;
  int encrypts = 0;
  int signs = 0;

  @override
  Future<String?> getPublicKey() {
    calls++;
    return _inner.getPublicKey();
  }

  @override
  Future<Event?> signEvent(Event event) {
    calls++;
    signs++;
    return _inner.signEvent(event);
  }

  @override
  Future<Map<dynamic, dynamic>?> getRelays() {
    calls++;
    return _inner.getRelays();
  }

  @override
  Future<String?> encrypt(String pubkey, String plaintext) {
    calls++;
    return _inner.encrypt(pubkey, plaintext);
  }

  @override
  Future<String?> decrypt(String pubkey, String ciphertext) {
    calls++;
    return _inner.decrypt(pubkey, ciphertext);
  }

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) {
    calls++;
    encrypts++;
    return _inner.nip44Encrypt(pubkey, plaintext);
  }

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) {
    calls++;
    return _inner.nip44Decrypt(pubkey, ciphertext);
  }

  @override
  void close() => _inner.close();
}

class _TestNostrSession extends NostrSession {
  _TestNostrSession(this._readiness);

  final NostrSessionReadiness _readiness;

  @override
  NostrSessionReadiness build() => _readiness;
}

const String _followedStrangerPubkey = syntheticOtherTestPubkey;

const _ordinaryPeerPubkey =
    'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';

void main() {
  // 64-character hex pubkey for tests.
  const testPubkey =
      'a1b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012';
  // 64-character hex private key for tests.
  const testPrivateKey =
      '0000000000000000000000000000000000000000000000000000000000000001';

  setUpAll(() {
    registerFallbackValue(<nostr_filter.Filter>[_FakeFilter()]);
    registerFallbackValue(Duration.zero);
    registerFallbackValue(Event(syntheticTestPubkey, 1, const [], ''));
  });

  group('dmRepositoryProvider (#2931)', () {
    late _MockNostrClient mockNostrClient;
    late _MockAuthService mockAuthService;
    late LocalNostrSigner signer;
    late AppDatabase database;
    late SharedPreferences prefs;

    setUp(() async {
      mockNostrClient = _MockNostrClient();
      mockAuthService = _MockAuthService();
      signer = LocalNostrSigner(testPrivateKey);
      database = AppDatabase.test(NativeDatabase.memory());

      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();

      // NostrClient stubs needed by DmRepository.startListening()'s
      // diagnostic logging and subscription path.
      when(() => mockNostrClient.connectedRelayCount).thenReturn(1);
      when(() => mockNostrClient.configuredRelayCount).thenReturn(1);
      when(() => mockNostrClient.hasKeys).thenReturn(true);
      when(() => mockNostrClient.publicKey).thenReturn(testPubkey);
      when(() => mockNostrClient.signer).thenReturn(signer);
      when(
        () => mockNostrClient.subscribe(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
        ),
      ).thenAnswer((invocation) {
        // A relay that has nothing stored: the REQ stays open and its stored
        // events end, which is when the deletions REQ is opened.
        final onEnd =
            invocation.namedArguments[#onStoredEventsEnd]
                as void Function(StoredEventsEnd)?;
        scheduleMicrotask(
          () => onEnd?.call(const StoredEventsEnd(deliveredEventCount: 0)),
        );
        return StreamController<Event>().stream;
      });
      when(() => mockNostrClient.unsubscribe(any())).thenAnswer((_) async {});
      when(
        () => mockNostrClient.queryEventsDetailed(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          useCache: any(named: 'useCache'),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => (
          events: const <Event>[],
          noRelays: false,
          timedOut: false,
        ),
      );

      // AuthService stubs for auth-state-driven providers.
      when(() => mockAuthService.isAuthenticated).thenReturn(true);
      when(() => mockAuthService.currentPublicKeyHex).thenReturn(testPubkey);
      when(() => mockAuthService.currentIdentity).thenReturn(null);
      when(() => mockAuthService.userRelays).thenReturn(const []);
      when(
        () => mockAuthService.authStateStream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
    });

    tearDown(() async {
      await database.close();
    });

    /// Feature flags with every switch off but ticket issuance, set to [on].
    FeatureFlagService ticketIssuanceFlags({required bool on}) {
      final flags = _MockFeatureFlagService();
      when(() => flags.isLoaded).thenReturn(true);
      for (final flag in FeatureFlag.values) {
        when(
          () => flags.isEnabled(flag),
        ).thenReturn(flag == FeatureFlag.dmPushTicketIssuance && on);
      }
      return flags;
    }

    ProviderContainer createContainer({
      required NostrSessionReadiness readiness,
      FeatureFlagService? featureFlagService,
      FollowRepository? followRepository,
      NotificationPreferencesService? ticketPreferences,
      bool restricted = false,
      List<Override> extraOverrides = const [],
      AccountStateRepository? accountState,
    }) {
      return ProviderContainer(
        overrides: [
          ...extraOverrides,
          accountDmStateProvider.overrideWithValue(accountState),
          if (ticketPreferences != null) ...[
            notificationPreferencesServiceProvider.overrideWithValue(
              ticketPreferences,
            ),
            isDmRestrictedProvider.overrideWithValue(restricted),
          ],
          if (featureFlagService != null)
            featureFlagServiceProvider.overrideWithValue(featureFlagService),
          if (followRepository != null)
            followRepositoryProvider.overrideWithValue(followRepository),
          nostrServiceProvider.overrideWithValue(mockNostrClient),
          authServiceProvider.overrideWithValue(mockAuthService),
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          nostrSessionProvider.overrideWith(() => _TestNostrSession(readiness)),
          databaseProvider.overrideWithValue(database),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
    }

    for (final disposed in [false, true]) {
      test(
        'erasure drains ${disposed ? 'disposed' : 'live'} DM native writes',
        () async {
          final original = SharedPreferencesStorePlatform.instance;
          final key = DmSyncState.readStateStorageKey(testPubkey);
          final native = _HeldReadStore(key);
          SharedPreferencesStorePlatform.instance = native;
          addTearDown(() => SharedPreferencesStorePlatform.instance = original);
          final sync = DmSyncState(prefs);
          await sync.rememberReadCursors(_ordinaryPeerPubkey, {'other': 200});
          await database.conversationsDao.upsertConversation(
            id: 'held-read',
            participantPubkeys: '["$testPubkey","$_ordinaryPeerPubkey"]',
            isGroup: false,
            createdAt: 1,
            lastMessageTimestamp: 100,
            isRead: false,
            ownerPubkey: testPubkey,
          );
          final container = createContainer(
            readiness: const NostrSessionReadiness.identityKnown(
              pubkey: testPubkey,
            ),
          );
          final barrier = container.read(accountStateWriteBarrierProvider);
          final repository = container.read(dmRepositoryProvider);
          final read = repository.markConversationAsRead('held-read');
          await native.entered.future;
          if (disposed) container.dispose();
          var erased = false;
          final erase = barrier.stop(testPubkey).then((_) async {
            for (final key in DmSyncState.readStateStorageKeys(testPubkey)) {
              await prefs.remove(key);
            }
            erased = true;
          });
          await pumpEventQueue();
          final erasedBeforeWrite = erased;
          native.release.complete();
          await read;
          await erase;
          await prefs.reload();
          expect(erasedBeforeWrite, isFalse);
          expect(sync.readCursors(testPubkey), isEmpty);
          expect(sync.readCursors(_ordinaryPeerPubkey), {'other': 200});
          if (!disposed) container.dispose();
          await repository.stopListening();
        },
      );
    }

    test('opens gift-wrap subscription when Nostr session is ready', () async {
      // ARRANGE
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: testPubkey,
          client: mockNostrClient,
        ),
      );
      addTearDown(container.dispose);

      // ACT — touching the provider triggers the build
      final repository = container.read(dmRepositoryProvider);

      // The provider calls startListening() asynchronously via unawaited(),
      // so let microtasks drain before asserting.
      await pumpEventQueue();

      // ASSERT — the gift-wrap subscription was opened on the relay
      // client. This is the proof that the auth-scoped lifecycle is
      // active and DMs will be ingested even without InboxPage mounting.
      verify(
        () => mockNostrClient.subscribe(
          any(that: _readsGiftWraps),
          subscriptionId: any(named: 'subscriptionId'),
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
        ),
      ).called(1);
      expect(repository.isInitialized, isTrue);
      expect(repository.userPubkey, equals(testPubkey));
      expect(
        container.read(dmReactionsRepositoryProvider).hasDmInboxRelayResolver,
        isTrue,
      );
      // #8446: a reaction's own copy reaches the sender's own inbox relays,
      // which only this repository can resolve.
      expect(
        container.read(dmReactionsRepositoryProvider).hasSelfWrapRelayResolver,
        isTrue,
      );
    });

    /// Binds the account's block list, advertises no DM inbox and stores a
    /// 1:1 chat the account has already written in, for an account signed in
    /// with [source]. Returns the follow list the test can change.
    Future<_FollowListHarness> arrangeTypingChat({
      AuthenticationSource source = AuthenticationSource.importedKeys,
    }) async {
      when(() => mockAuthService.authenticationSource).thenReturn(source);
      final following = _FollowListHarness(const []);
      addTearDown(following.close);
      // The block list is bound to this account, so the audience is known.
      await prefs.setString('blocklist_active_pubkey', testPubkey);
      // The account advertises no DM inbox, so reads use the default pool.
      when(
        () => mockNostrClient.queryEventsDetailed(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          useCache: any(named: 'useCache'),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
          silentRelayTimeout: any(named: 'silentRelayTimeout'),
        ),
      ).thenAnswer(
        (_) async => (
          events: const <Event>[],
          noRelays: false,
          timedOut: false,
        ),
      );
      await database.conversationsDao.upsertConversation(
        id: DmRepository.computeConversationId([
          testPubkey,
          _ordinaryPeerPubkey,
        ]),
        participantPubkeys: '["$testPubkey","$_ordinaryPeerPubkey"]',
        isGroup: false,
        createdAt: 100,
        currentUserHasSent: true,
        ownerPubkey: testPubkey,
      );
      return following;
    }

    Future<void> openChat(ProviderContainer container) async {
      final repository = container.read(dmRepositoryProvider);
      addTearDown(repository.stopListening);
      final subscription = repository
          .watchTypingSignals(peerPubkey: _ordinaryPeerPubkey)
          .listen((_) {});
      addTearDown(subscription.cancel);
      await pumpEventQueue();
    }

    Matcher readsTypingSignals() => predicate<List<nostr_filter.Filter>>(
      (filters) => filters.any(
        (f) => f.kinds?.contains(EventKind.ephemeralGiftWrap) ?? false,
      ),
      'a filter list reading kind 21059',
    );

    test('the repository reads typing signals when the account shares '
        'typing, and not before', () async {
      final following = await arrangeTypingChat();
      final typingRequests = <String>[];
      when(
        () => mockNostrClient.subscribe(
          any(that: readsTypingSignals()),
          subscriptionId: any(named: 'subscriptionId'),
          tempRelays: any(named: 'tempRelays'),
        ),
      ).thenAnswer((invocation) {
        typingRequests.add(
          invocation.namedArguments[#subscriptionId] as String,
        );
        return StreamController<Event>().stream;
      });
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: testPubkey,
          client: mockNostrClient,
        ),
        followRepository: following.follows,
        extraOverrides: [isDmRestrictedProvider.overrideWithValue(false)],
      );
      addTearDown(container.dispose);
      await openChat(container);
      expect(typingRequests, isEmpty);

      await container
          .read(dmTypingPreferenceServiceProvider)!
          .setSharesTyping(true);
      // The window is sampled when the audience changes.
      following.emit([_followedStrangerPubkey]);
      await pumpEventQueue();

      expect(
        typingRequests,
        equals([dmTypingSubscriptionId(testPubkey)]),
      );
    });

    test(
      'cancels the typing REQ synchronously on AppLifecycleState.hidden '
      'without pumping a frame, and keeps it open on inactive',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        addTearDown(
          () => TestWidgetsFlutterBinding.instance
              .handleAppLifecycleStateChanged(AppLifecycleState.resumed),
        );
        final following = await arrangeTypingChat();
        var cancelled = false;
        when(
          () => mockNostrClient.subscribe(
            any(that: readsTypingSignals()),
            subscriptionId: any(named: 'subscriptionId'),
            tempRelays: any(named: 'tempRelays'),
          ),
        ).thenAnswer((_) {
          final controller = StreamController<Event>(
            onCancel: () => cancelled = true,
          );
          return controller.stream;
        });
        final container = createContainer(
          readiness: NostrSessionReadiness.nostrReady(
            pubkey: testPubkey,
            client: mockNostrClient,
          ),
          followRepository: following.follows,
          extraOverrides: [isDmRestrictedProvider.overrideWithValue(false)],
        );
        addTearDown(container.dispose);
        await container
            .read(dmTypingPreferenceServiceProvider)!
            .setSharesTyping(true);
        await openChat(container);
        expect(cancelled, isFalse);

        // Notification shade / desktop focus loss: read stays open.
        TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        expect(cancelled, isFalse);

        // Desktop window hide / background: cancels synchronously before any
        // frame or microtask pump.
        TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
          AppLifecycleState.hidden,
        );
        expect(cancelled, isTrue);
      },
    );

    /// The account whose key is `testPrivateKey`, which seals a typing
    /// signal, and the person it signals, who lists [typingInboxRelay] and
    /// [otherInboxRelay] as their inbox.
    final sendingOwner = getPublicKey(testPrivateKey);
    final typingPeer = testPubkeyFromSeed(7);
    final typingInboxRelay = EnvironmentConfig.production.relayUrl;
    const otherInboxRelay = 'wss://relay.other.example';

    /// Feature flags with every switch off but typing send, set to [on].
    FeatureFlagService typingSendFlags({required bool on}) {
      final flags = _MockFeatureFlagService();
      when(() => flags.isLoaded).thenReturn(true);
      for (final flag in FeatureFlag.values) {
        when(
          () => flags.isEnabled(flag),
        ).thenReturn(flag == FeatureFlag.dmTypingSend && on);
      }
      return flags;
    }

    /// Builds the container for an account signed in with [source] that
    /// shares typing, in a 1:1 chat with [typingPeer], who shares it too.
    /// Returns the events the client published and the signer, which only a
    /// typing signal asks. A helper, not a nested group: under a group, this
    /// file's shared setUp stubs would count as inherited (#8399).
    Future<
      ({
        ProviderContainer container,
        List<({Event event, List<String>? relays})> published,
        _CountingSigner signer,
      })
    >
    arrangeTypingSend({
      required bool flagOn,
      bool canSign = true,
      AuthenticationSource source = AuthenticationSource.importedKeys,
    }) async {
      final following = _FollowListHarness(const []);
      addTearDown(following.close);
      when(() => mockAuthService.authenticationSource).thenReturn(source);
      final typingSigner = _CountingSigner(testPrivateKey);
      when(() => mockNostrClient.signer).thenReturn(typingSigner);
      // The account already advertises its inbox, so nothing else signs.
      await DmSyncState(prefs).markDmRelayListPublished(sendingOwner);
      when(
        () => mockAuthService.canPublishNostrWritesNow,
      ).thenReturn(canSign);
      when(() => mockNostrClient.publicKey).thenReturn(sendingOwner);
      when(() => mockNostrClient.isRelayAllowed(any())).thenReturn(true);
      final published = <({Event event, List<String>? relays})>[];
      when(
        () => mockNostrClient.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((call) async {
        final event = call.positionalArguments.first as Event;
        published.add((
          event: event,
          relays: call.namedArguments[#targetRelays] as List<String>?,
        ));
        return PublishSuccess(event: event);
      });
      when(
        () => mockNostrClient.queryEventsDetailed(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          useCache: any(named: 'useCache'),
          tempRelays: any(named: 'tempRelays'),
          relayTypes: any(named: 'relayTypes'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          acceptRelayClosedWhenOthersAnswered: any(
            named: 'acceptRelayClosedWhenOthersAnswered',
          ),
          timeout: any(named: 'timeout'),
          silentRelayTimeout: any(named: 'silentRelayTimeout'),
        ),
      ).thenAnswer((call) async {
        final filters =
            call.positionalArguments.first as List<nostr_filter.Filter>;
        final asksPeer = filters.any(
          (filter) => filter.authors?.contains(typingPeer) ?? false,
        );
        return (
          events: [
            if (asksPeer)
              Event(
                typingPeer,
                EventKind.dmRelaysList,
                [
                  ['relay', otherInboxRelay],
                  ['relay', typingInboxRelay],
                ],
                '',
                createdAt: 100,
              ),
          ],
          noRelays: false,
          timedOut: false,
        );
      });
      await prefs.setString('blocklist_active_pubkey', sendingOwner);
      await prefs.setBool(
        DmTypingPreferenceService.storageKey(sendingOwner),
        true,
      );
      final conversationId = DmRepository.computeConversationId([
        sendingOwner,
        typingPeer,
      ]);
      await database.conversationsDao.upsertConversation(
        id: conversationId,
        participantPubkeys: '["$sendingOwner","$typingPeer"]',
        isGroup: false,
        createdAt: 100,
        currentUserHasSent: true,
        ownerPubkey: sendingOwner,
      );
      await database.directMessagesDao.insertMessage(
        id: 'peer-message',
        conversationId: conversationId,
        senderPubkey: typingPeer,
        content: 'hi',
        createdAt: 100,
        giftWrapId: 'peer-wrap',
        tagsJson: jsonEncode([
          ['p', sendingOwner],
          [dmSignalsTagName, dmSignalsTypingValue],
        ]),
        ownerPubkey: sendingOwner,
      );
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: sendingOwner,
          client: mockNostrClient,
        ),
        featureFlagService: typingSendFlags(on: flagOn),
        followRepository: following.follows,
        extraOverrides: [
          isDmRestrictedProvider.overrideWithValue(false),
          dmSendPolicyProvider.overrideWithValue(
            (_) async => DmSendPolicyDecision.allowed,
          ),
        ],
      );
      addTearDown(container.dispose);
      final repository = container.read(dmRepositoryProvider);
      addTearDown(repository.stopListening);
      await pumpEventQueue();
      return (container: container, published: published, signer: typingSigner);
    }

    for (final (source, typing) in [
      (AuthenticationSource.importedKeys, true),
      (AuthenticationSource.automatic, true),
      (AuthenticationSource.divineOAuth, true),
      (AuthenticationSource.amber, false),
      (AuthenticationSource.bunker, false),
      (AuthenticationSource.nip07, false),
    ]) {
      final account =
          'an account signed in with ${source.name} that shares '
          'typing';

      /// Builds the container for that account, recording the typing REQs it
      /// opens. A helper, not a nested group: under a group, this file's
      /// shared setUp stubs would count as inherited (#8399).
      Future<
        ({
          ProviderContainer container,
          List<String> typingRequests,
          _FollowListHarness following,
        })
      >
      arrangeSharingAccount() async {
        final following = await arrangeTypingChat(source: source);
        final typingRequests = <String>[];
        when(
          () => mockNostrClient.subscribe(
            any(that: readsTypingSignals()),
            subscriptionId: any(named: 'subscriptionId'),
            tempRelays: any(named: 'tempRelays'),
          ),
        ).thenAnswer((invocation) {
          typingRequests.add(
            invocation.namedArguments[#subscriptionId] as String,
          );
          return StreamController<Event>().stream;
        });
        await prefs.setBool(
          DmTypingPreferenceService.storageKey(testPubkey),
          true,
        );
        final container = createContainer(
          readiness: NostrSessionReadiness.nostrReady(
            pubkey: testPubkey,
            client: mockNostrClient,
          ),
          followRepository: following.follows,
          extraOverrides: [
            isDmRestrictedProvider.overrideWithValue(false),
            dmSendPolicyProvider.overrideWithValue(
              (_) async => DmSendPolicyDecision.allowed,
            ),
          ],
        );
        addTearDown(container.dispose);
        return (
          container: container,
          typingRequests: typingRequests,
          following: following,
        );
      }

      test('$account ${typing ? 'reads' : 'never reads'} typing '
          'signals', () async {
        final (:container, :typingRequests, :following) =
            await arrangeSharingAccount();
        await openChat(container);
        following.emit([_followedStrangerPubkey]);
        await pumpEventQueue();

        expect(
          typingRequests,
          typing ? equals([dmTypingSubscriptionId(testPubkey)]) : isEmpty,
        );
      });

      test('$account ${typing ? 'marks' : 'never marks'} a message it '
          'sends', () async {
        final (:container, typingRequests: _, following: _) =
            await arrangeSharingAccount();
        final repository = container.read(dmRepositoryProvider);
        addTearDown(repository.stopListening);
        await pumpEventQueue();

        final result = await repository.enqueueSend(
          recipientPubkey: _ordinaryPeerPubkey,
          content: 'hello there',
        );
        expect(result.queuedRumorId, isNotNull);

        final row = (await database.outgoingDmsDao.getAllForOwner(
          testPubkey,
        )).single;
        final rumor = Event.fromJson(
          jsonDecode(row.rumorEventJson) as Map<String, dynamic>,
        );
        expect(
          rumor.tags.any(
            (tag) =>
                tag.length == 2 &&
                tag[0] == dmSignalsTagName &&
                tag[1] == dmSignalsTypingValue,
          ),
          typing,
        );
      });

      test('$account ${typing ? 'sends' : 'never sends'} a typing '
          'signal', () async {
        final (:container, :published, :signer) = await arrangeTypingSend(
          flagOn: true,
          source: source,
        );

        final outcome = await container
            .read(dmRepositoryProvider)
            .sendTypingSignal(peerPubkey: typingPeer)
            .timeout(const Duration(seconds: 10));

        expect(
          outcome,
          typing ? DmTypingSendOutcome.sent : DmTypingSendOutcome.notEligible,
        );
        expect(published, hasLength(typing ? 1 : 0));
        // Sealing a signal costs one encrypt and one sign. A signer that asks
        // the person to approve each request must hear none.
        expect(signer.encrypts, typing ? 1 : 0);
        expect(signer.signs, typing ? 1 : 0);
        expect(signer.calls, typing ? isPositive : isZero);
      });
    }

    test(
      'typing send follows the dmTypingSend flag: off sends nothing',
      () async {
        final (:container, :published, signer: _) = await arrangeTypingSend(
          flagOn: false,
        );

        final outcome = await container
            .read(dmRepositoryProvider)
            .sendTypingSignal(peerPubkey: typingPeer);

        expect(outcome, DmTypingSendOutcome.sendDisabled);
        expect(published, isEmpty);
      },
    );

    // The sender waits for the first value of every stream the repository
    // was given, so a stream that does not replay would hang this send.
    test('typing send follows the dmTypingSend flag: on sends one wrap, to '
        'the environment relay alone', () async {
      final (:container, :published, signer: _) = await arrangeTypingSend(
        flagOn: true,
      );
      expect(
        container.read(currentEnvironmentProvider).relayUrl,
        typingInboxRelay,
        reason: 'the person lists the relay of the environment the app is in',
      );

      final outcome = await container
          .read(dmRepositoryProvider)
          .sendTypingSignal(peerPubkey: typingPeer)
          .timeout(const Duration(seconds: 10));

      expect(outcome, DmTypingSendOutcome.sent);
      expect(published, hasLength(1));
      expect(published.single.event.kind, EventKind.ephemeralGiftWrap);
      expect(published.single.relays, [
        container.read(currentEnvironmentProvider).relayUrl,
      ]);
    });

    test('typing send stays off while the account cannot sign, whatever the '
        'flag says', () async {
      final (:container, :published, signer: _) = await arrangeTypingSend(
        flagOn: true,
        canSign: false,
      );

      final outcome = await container
          .read(dmRepositoryProvider)
          .sendTypingSignal(peerPubkey: typingPeer);

      expect(outcome, DmTypingSendOutcome.sendDisabled);
      expect(published, isEmpty);
    });

    test('a protected minor sharing typing gets no read until the '
        'restriction lifts', () async {
      final following = await arrangeTypingChat();
      final typingRequests = <String>[];
      when(
        () => mockNostrClient.subscribe(
          any(that: readsTypingSignals()),
          subscriptionId: any(named: 'subscriptionId'),
          tempRelays: any(named: 'tempRelays'),
        ),
      ).thenAnswer((invocation) {
        typingRequests.add(
          invocation.namedArguments[#subscriptionId] as String,
        );
        return StreamController<Event>().stream;
      });
      await prefs.setBool(
        DmTypingPreferenceService.storageKey(testPubkey),
        true,
      );
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: testPubkey,
          client: mockNostrClient,
        ),
        followRepository: following.follows,
        extraOverrides: [
          isDmRestrictedProvider.overrideWith(
            (ref) => ref.watch(_dmRestricted),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(_dmRestricted.notifier).state = true;
      await openChat(container);
      expect(typingRequests, isEmpty);

      container.read(_dmRestricted.notifier).state = false;
      following.emit([_followedStrangerPubkey]);
      await pumpEventQueue();

      expect(
        typingRequests,
        equals([dmTypingSubscriptionId(testPubkey)]),
      );
    });

    test(
      'attaches credentials to the replacement client once its session '
      'is ready',
      () async {
        // The session still holds the previous ready client while a
        // dependency rebuild has published an uninitialized replacement.
        final previousClient = _MockNostrClient();
        when(() => previousClient.hasKeys).thenReturn(true);
        when(() => previousClient.publicKey).thenReturn(testPubkey);
        final container = createContainer(
          readiness: NostrSessionReadiness.nostrReady(
            pubkey: testPubkey,
            client: previousClient,
          ),
        );
        addTearDown(container.dispose);
        expect(
          container.read(nostrSessionProvider).isReadyForActiveClient,
          isTrue,
        );

        final repository = container.read(dmRepositoryProvider);
        await pumpEventQueue();

        expect(repository.isInitialized, isFalse);
        expect(
          container.read(dmReactionsRepositoryProvider).isInitialized,
          isFalse,
        );
        verifyNever(
          () => mockNostrClient.subscribe(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            onStoredEventsStart: any(named: 'onStoredEventsStart'),
            onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
          ),
        );

        container
            .read(nostrSessionProvider.notifier)
            .update(
              NostrSessionReadiness.nostrReady(
                pubkey: testPubkey,
                client: mockNostrClient,
              ),
            );

        expect(container.read(dmRepositoryProvider).isInitialized, isTrue);
        expect(
          container.read(dmReactionsRepositoryProvider).isInitialized,
          isTrue,
        );
        await pumpEventQueue();
        verify(
          () => mockNostrClient.subscribe(
            any(that: _readsGiftWraps),
            subscriptionId: any(named: 'subscriptionId'),
            onStoredEventsStart: any(named: 'onStoredEventsStart'),
            onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
          ),
        ).called(1);
      },
    );

    // #8391: the removal policy is what stops ANY caller destroying a Divine
    // Moderation enforcement notice. The repository default is permissive, so
    // a forgotten injection here would silently reopen the hole this fixed —
    // which is exactly how the bug arose, one layer up.
    test('injects a removal policy that protects a moderation thread', () {
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: testPubkey,
          client: mockNostrClient,
        ),
      );
      addTearDown(container.dispose);

      final repository = container.read(dmRepositoryProvider);

      expect(
        repository.isRemovalProtected(
          DmConversation(
            id: 'moderation-thread',
            participantPubkeys: const [testPubkey, kModerationPubkeyHex],
            isGroup: false,
            createdAt: 0,
          ),
        ),
        isTrue,
        reason: 'the current moderation key must be protected',
      );
      expect(
        repository.isRemovalProtected(
          DmConversation(
            id: 'retired-moderation-thread',
            participantPubkeys: [
              testPubkey,
              kLegacyModerationPubkeys.first,
            ],
            isGroup: false,
            createdAt: 0,
          ),
        ),
        isTrue,
        reason: 'a retired key still carries enforcement history (#8302)',
      );
      expect(
        repository.isRemovalProtected(
          DmConversation(
            id: 'ordinary-thread',
            participantPubkeys: const [
              testPubkey,
              _ordinaryPeerPubkey,
            ],
            isGroup: false,
            createdAt: 0,
          ),
        ),
        isFalse,
        reason: 'an ordinary peer stays removable',
      );
    });

    // #7338: a room someone else starts reaches group surfaces that still
    // assume the user picked its members, so receiving one follows the same
    // flag as starting one. The repository default is off, so a forgotten
    // injection would leave receiving rooms off even with the flag on.
    test('receives peer rooms exactly while groupMessages is on', () {
      final flags = _MockFeatureFlagService();
      var groupMessages = false;
      when(
        () => flags.isEnabled(FeatureFlag.groupMessages),
      ).thenAnswer((_) => groupMessages);
      // A session that has not drained its DM history asks the issuance
      // switch whether to start a drain.
      when(() => flags.isLoaded).thenReturn(true);
      when(
        () => flags.isEnabled(FeatureFlag.dmPushTicketIssuance),
      ).thenReturn(false);
      final container = createContainer(
        readiness: const NostrSessionReadiness.identityKnown(
          pubkey: testPubkey,
        ),
        featureFlagService: flags,
      );
      addTearDown(container.dispose);
      final repository = container.read(dmRepositoryProvider);

      expect(repository.receivesPeerRooms, isFalse);

      groupMessages = true;

      expect(
        repository.receivesPeerRooms,
        isTrue,
        reason: 'the flag is read per rumor, not captured at build',
      );
    });

    // #8179: the repository records the ids of a removed conversation only
    // when it is handed the DAO, and it defaults to none. A forgotten
    // injection here leaves every unit test green while the fix does nothing
    // in the app.
    test(
      "syncs a dismissed conversation through the account's DM state",
      () async {
        final participants = [testPubkey, _ordinaryPeerPubkey]..sort();
        final conversationId = DmRepository.computeConversationId(participants);
        await database.conversationsDao.upsertConversation(
          id: conversationId,
          participantPubkeys: jsonEncode(participants),
          isGroup: false,
          createdAt: 1,
          ownerPubkey: testPubkey,
        );
        final accountState = FakeAccountState(testPubkey);
        final container = createContainer(
          readiness: const NostrSessionReadiness.identityKnown(
            pubkey: testPubkey,
          ),
          accountState: accountState,
        );
        addTearDown(container.dispose);

        await container
            .read(dmRepositoryProvider)
            .setConversationDismissed(conversationId, dismissed: true);

        expect(accountState.data.keys, equals([participants.join(',')]));
      },
    );

    test('injects the DAO that records removed message ids', () async {
      const conversationId = 'removable-conversation';
      const messageId =
          '1111111111111111111111111111111111111111111111111111111111111111';
      await database.conversationsDao.upsertConversation(
        id: conversationId,
        participantPubkeys: '["$testPubkey","$_ordinaryPeerPubkey"]',
        isGroup: false,
        createdAt: 1,
        ownerPubkey: testPubkey,
      );
      final inserted = await database.directMessagesDao.insertMessage(
        id: messageId,
        conversationId: conversationId,
        senderPubkey: _ordinaryPeerPubkey,
        content: 'removed with its conversation',
        createdAt: 1,
        giftWrapId: 'wrap-removable',
        ownerPubkey: testPubkey,
      );
      expect(inserted, isTrue, reason: 'the fixture row must really exist');
      final container = createContainer(
        readiness: const NostrSessionReadiness.identityKnown(
          pubkey: testPubkey,
        ),
      );
      addTearDown(container.dispose);
      final repository = container.read(dmRepositoryProvider);

      expect(
        await repository.removeConversation(conversationId),
        ConversationRemovalOutcome.removed,
      );

      expect(
        await database.removedMessageIdsDao.contains(
          rumorId: messageId,
          ownerPubkey: testPubkey,
        ),
        isTrue,
      );
    });

    test('does NOT open subscription before Nostr session is ready', () async {
      // ARRANGE — pre-auth or initialization-pending state
      await database.conversationsDao.upsertConversation(
        id: 'identity-known-conversation',
        participantPubkeys: '["$testPubkey","$_ordinaryPeerPubkey"]',
        isGroup: false,
        createdAt: 1,
        ownerPubkey: testPubkey,
      );
      final container = createContainer(
        readiness: const NostrSessionReadiness.identityKnown(
          pubkey: testPubkey,
        ),
      );
      addTearDown(container.dispose);

      // ACT
      final repository = container.read(dmRepositoryProvider);
      await pumpEventQueue();

      // ASSERT — the repository exists for read-only operations but no
      // relay traffic is generated until Nostr session readiness flips true.
      verifyNever(
        () => mockNostrClient.subscribe(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
        ),
      );
      expect(repository.isInitialized, isFalse);
      expect(
        repository.userPubkey,
        equals(testPubkey),
        reason: 'identityKnown scopes local storage before signing is ready',
      );
      expect(
        await repository.getConversation('identity-known-conversation'),
        isNotNull,
        reason: 'local history must not wait for signer/client initialization',
      );
    });

    test('drops the storage owner while the session is tearing down', () {
      final container = createContainer(
        readiness: const NostrSessionReadiness.tearingDown(pubkey: testPubkey),
      );
      addTearDown(container.dispose);

      final repository = container.read(dmRepositoryProvider);

      expect(repository.userPubkey, isEmpty);
      expect(repository.isInitialized, isFalse);
    });

    test('tears down subscription on container dispose', () async {
      // ARRANGE
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: testPubkey,
          client: mockNostrClient,
        ),
      );
      container.read(dmRepositoryProvider);
      await pumpEventQueue();
      final opened = verify(
        () => mockNostrClient.subscribe(
          any(),
          subscriptionId: captureAny(named: 'subscriptionId'),
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
        ),
      ).captured;
      expect(opened, isNotEmpty);

      // ACT — disposing the container fires ref.onDispose hooks, which
      // include repository.stopListening.
      container.dispose();
      await pumpEventQueue();

      // ASSERT — every subscription the repository opened was closed.
      final closed = verify(
        () => mockNostrClient.unsubscribe(captureAny()),
      ).captured;
      expect(closed, unorderedEquals(opened));
    });

    test(
      'seeds wrap audience from cached follows before FollowRepository '
      'finishes initializing',
      () async {
        await prefs.setString('blocklist_active_pubkey', testPubkey);
        await prefs.setString(
          FollowingCacheRecord.storageKey(testPubkey),
          FollowingCacheRecord(pubkeys: [_ordinaryPeerPubkey]).encode(),
        );
        final follows = _MockFollowRepository();
        final followInitCompleter = Completer<void>();
        final followingController = StreamController<List<String>>.broadcast();
        addTearDown(followingController.close);

        when(() => follows.isInitialized).thenReturn(false);
        when(follows.initialize).thenAnswer((_) => followInitCompleter.future);
        when(() => follows.followingPubkeys).thenReturn(const <String>[]);
        when(() => follows.followingStream).thenAnswer(
          (_) => followingController.stream,
        );

        await database.conversationsDao.upsertConversation(
          id: 'follow-cache-room',
          participantPubkeys: '["$testPubkey","$_ordinaryPeerPubkey"]',
          isGroup: false,
          createdAt: 100,
          ownerPubkey: testPubkey,
        );
        await database.directMessagesDao.insertMessage(
          id: 'follow-cache-rumor',
          conversationId: 'follow-cache-room',
          senderPubkey: _ordinaryPeerPubkey,
          content: 'Hello from cached followed peer',
          createdAt: 100,
          giftWrapId: 'follow-cache-wrap',
          ownerPubkey: testPubkey,
        );

        final container = createContainer(
          readiness: NostrSessionReadiness.nostrReady(
            pubkey: testPubkey,
            client: mockNostrClient,
          ),
          followRepository: follows,
        );
        addTearDown(container.dispose);
        final repository = container.read(dmRepositoryProvider);
        addTearDown(repository.stopListening);

        final emissions = <DmWrapLookup>[];
        final subscription = repository
            .watchWrapLookup(
              ownerPubkey: testPubkey,
              giftWrapId: 'follow-cache-wrap',
            )
            .listen(emissions.add);
        addTearDown(subscription.cancel);

        await pumpEventQueue();
        verify(follows.initialize).called(1);
        expect(followInitCompleter.isCompleted, isFalse);
        expect(emissions.last, isA<DmWrapFound>());
        final initial = emissions.last as DmWrapFound;
        expect(initial.isRequest, isFalse);
        expect(initial.messageId, 'follow-cache-rumor');

        followingController.add(const []);
        await pumpEventQueue();

        expect(emissions.last, isA<DmWrapFound>());
        expect((emissions.last as DmWrapFound).isRequest, isTrue);
      },
    );

    test(
      'does not leave unfollowed or hidden-member group wraps pending when '
      'FollowRepository is uninitialized without cache',
      () async {
        await prefs.setString('blocklist_active_pubkey', testPubkey);
        const visibleStranger =
            '1111111111111111111111111111111111111111111111111111111111111111';
        const mutedPeer =
            '2222222222222222222222222222222222222222222222222222222222222222';
        final follows = _MockFollowRepository();
        final followInitCompleter = Completer<void>();
        final followingController = StreamController<List<String>>.broadcast();
        addTearDown(followingController.close);

        when(() => follows.isInitialized).thenReturn(false);
        when(follows.initialize).thenAnswer((_) => followInitCompleter.future);
        when(() => follows.followingPubkeys).thenReturn(const <String>[]);
        when(() => follows.followingStream).thenAnswer(
          (_) => followingController.stream,
        );

        await database.conversationsDao.upsertConversation(
          id: 'stranger-dm-room',
          participantPubkeys: '["$testPubkey","$visibleStranger"]',
          isGroup: false,
          createdAt: 100,
          ownerPubkey: testPubkey,
        );
        await database.directMessagesDao.insertMessage(
          id: 'stranger-dm-rumor',
          conversationId: 'stranger-dm-room',
          senderPubkey: visibleStranger,
          content: 'Unfollowed 1:1 request',
          createdAt: 100,
          giftWrapId: 'stranger-dm-wrap',
          ownerPubkey: testPubkey,
        );

        await database.conversationsDao.upsertConversation(
          id: 'hidden-group-room',
          participantPubkeys: '["$testPubkey","$visibleStranger","$mutedPeer"]',
          isGroup: true,
          createdAt: 100,
          ownerPubkey: testPubkey,
        );
        await database.directMessagesDao.insertMessage(
          id: 'hidden-group-rumor',
          conversationId: 'hidden-group-room',
          senderPubkey: visibleStranger,
          content: 'Group request with muted co-participant',
          createdAt: 100,
          giftWrapId: 'hidden-group-wrap',
          ownerPubkey: testPubkey,
        );

        final container = createContainer(
          readiness: NostrSessionReadiness.nostrReady(
            pubkey: testPubkey,
            client: mockNostrClient,
          ),
          followRepository: follows,
        );
        addTearDown(container.dispose);
        await container
            .read(contentBlocklistRepositoryProvider)
            .blockUser(mutedPeer);
        final repository = container.read(dmRepositoryProvider);
        addTearDown(repository.stopListening);

        final strangerLookup = await repository
            .watchWrapLookup(
              ownerPubkey: testPubkey,
              giftWrapId: 'stranger-dm-wrap',
            )
            .first;
        final groupLookup = await repository
            .watchWrapLookup(
              ownerPubkey: testPubkey,
              giftWrapId: 'hidden-group-wrap',
            )
            .first;

        expect(strangerLookup, isA<DmWrapFound>());
        expect((strangerLookup as DmWrapFound).isRequest, isTrue);
        expect(
          shouldDisplayDmAlert(
            strangerLookup,
            owner: testPubkey,
            restricted: false,
            allowedPeer: (_) => false,
            visible: (_, _, _) => false,
          ),
          isFalse,
        );

        expect(groupLookup, isA<DmWrapSuppressed>());
        expect(
          shouldDisplayDmAlert(
            groupLookup,
            owner: testPubkey,
            restricted: false,
            allowedPeer: (_) => false,
            visible: (_, _, _) => false,
          ),
          isFalse,
        );
      },
    );

    test(
      'ignores stale cached follows once FollowRepository is initialized',
      () async {
        await prefs.setString('blocklist_active_pubkey', testPubkey);
        await prefs.setString(
          FollowingCacheRecord.storageKey(testPubkey),
          FollowingCacheRecord(pubkeys: [_ordinaryPeerPubkey]).encode(),
        );
        final follows = _MockFollowRepository();
        final followingController = StreamController<List<String>>.broadcast();
        addTearDown(followingController.close);

        when(() => follows.isInitialized).thenReturn(true);
        when(() => follows.followingPubkeys).thenReturn(const <String>[]);
        when(() => follows.followingStream).thenAnswer(
          (_) => followingController.stream,
        );

        await database.conversationsDao.upsertConversation(
          id: 'stale-cache-room',
          participantPubkeys: '["$testPubkey","$_ordinaryPeerPubkey"]',
          isGroup: false,
          createdAt: 100,
          ownerPubkey: testPubkey,
        );
        await database.directMessagesDao.insertMessage(
          id: 'stale-cache-rumor',
          conversationId: 'stale-cache-room',
          senderPubkey: _ordinaryPeerPubkey,
          content: 'Unfollowed peer despite stale disk cache',
          createdAt: 100,
          giftWrapId: 'stale-cache-wrap',
          ownerPubkey: testPubkey,
        );

        final container = createContainer(
          readiness: NostrSessionReadiness.nostrReady(
            pubkey: testPubkey,
            client: mockNostrClient,
          ),
          followRepository: follows,
        );
        addTearDown(container.dispose);
        final repository = container.read(dmRepositoryProvider);
        addTearDown(repository.stopListening);

        final lookup = await repository
            .watchWrapLookup(
              ownerPubkey: testPubkey,
              giftWrapId: 'stale-cache-wrap',
            )
            .first;

        verifyNever(follows.initialize);
        expect(lookup, isA<DmWrapFound>());
        expect((lookup as DmWrapFound).isRequest, isTrue);
      },
    );

    test(
      'keeps a foreground lookup resolving across a same-account readiness '
      'rebuild',
      () async {
        await prefs.setString('blocklist_active_pubkey', testPubkey);
        final follows = _MockFollowRepository();
        final followingController = StreamController<List<String>>.broadcast();
        addTearDown(followingController.close);
        when(() => follows.isInitialized).thenReturn(false);
        when(follows.initialize).thenAnswer((_) => Completer<void>().future);
        when(() => follows.followingPubkeys).thenReturn(const <String>[]);
        when(
          () => follows.followingStream,
        ).thenAnswer((_) => followingController.stream);

        final container = createContainer(
          readiness: const NostrSessionReadiness.identityKnown(
            pubkey: testPubkey,
          ),
          followRepository: follows,
        );
        addTearDown(container.dispose);
        final repository = container.read(dmRepositoryProvider);

        final emissions = <DmWrapLookup>[];
        final subscription = repository
            .watchWrapLookup(
              ownerPubkey: testPubkey,
              giftWrapId: 'rebuild-wrap',
            )
            .listen(emissions.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();
        expect(emissions.last, isA<DmWrapPending>());

        // Readiness for the same account rebuilds the DM provider while the
        // foreground lookup is still subscribed to the first repository.
        container
            .read(nostrSessionProvider.notifier)
            .update(
              NostrSessionReadiness.nostrReady(
                pubkey: testPubkey,
                client: mockNostrClient,
              ),
            );
        expect(container.read(dmRepositoryProvider), isNot(same(repository)));

        followingController.add(const <String>[]);
        await database.conversationsDao.upsertConversation(
          id: 'rebuild-room',
          participantPubkeys: '["$testPubkey","$_ordinaryPeerPubkey"]',
          isGroup: false,
          createdAt: 100,
          ownerPubkey: testPubkey,
        );
        await database.directMessagesDao.insertMessage(
          id: 'rebuild-rumor',
          conversationId: 'rebuild-room',
          senderPubkey: _ordinaryPeerPubkey,
          content: 'Request delivered after readiness',
          createdAt: 100,
          giftWrapId: 'rebuild-wrap',
          ownerPubkey: testPubkey,
        );
        await pumpEventQueue();

        expect(emissions.last, isA<DmWrapFound>());
        expect((emissions.last as DmWrapFound).isRequest, isTrue);
      },
    );

    test(
      "resolves a wrap for the signed-in account while the client's key "
      'cache is still empty',
      () async {
        // The client's key cache stays '' until its key refresh (#8321).
        when(() => mockNostrClient.publicKey).thenReturn('');
        await prefs.setString('blocklist_active_pubkey', testPubkey);
        final follows = _MockFollowRepository();
        when(() => follows.isInitialized).thenReturn(true);
        when(
          () => follows.followingPubkeys,
        ).thenReturn(const [_ordinaryPeerPubkey]);
        when(
          () => follows.followingStream,
        ).thenAnswer((_) => const Stream<List<String>>.empty());

        await database.conversationsDao.upsertConversation(
          id: 'cold-key-room',
          participantPubkeys: '["$testPubkey","$_ordinaryPeerPubkey"]',
          isGroup: false,
          createdAt: 100,
          ownerPubkey: testPubkey,
        );
        await database.directMessagesDao.insertMessage(
          id: 'cold-key-rumor',
          conversationId: 'cold-key-room',
          senderPubkey: _ordinaryPeerPubkey,
          content: 'Hello while the key cache is cold',
          createdAt: 100,
          giftWrapId: 'cold-key-wrap',
          ownerPubkey: testPubkey,
        );

        final container = createContainer(
          readiness: const NostrSessionReadiness.identityKnown(
            pubkey: testPubkey,
          ),
          followRepository: follows,
        );
        addTearDown(container.dispose);
        final repository = container.read(dmRepositoryProvider);

        final lookup = await repository
            .watchWrapLookup(
              ownerPubkey: testPubkey,
              giftWrapId: 'cold-key-wrap',
            )
            .first;

        expect(lookup, isA<DmWrapFound>());
        expect((lookup as DmWrapFound).messageId, equals('cold-key-rumor'));
      },
    );

    const contact =
        '3333333333333333333333333333333333333333333333333333333333333333';
    const messaged =
        '4444444444444444444444444444444444444444444444444444444444444444';

    Future<void> issue(String peer, String ticket) =>
        database.dmPushTicketsDao.store(
          ownerPubkey: testPubkey,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket,
          updatedAt: 100,
        );

    Future<Set<String>> revokedOnce() => database.dmPushTicketsDao
        .watchRevokedHashes(testPubkey)
        .firstWhere((hashes) => hashes.isNotEmpty)
        .timeout(const Duration(seconds: 10));

    Future<List<String>> issuedTo(String peer) async => [
      for (final row in await database.dmPushTicketsDao.issuedTo(
        ownerPubkey: testPubkey,
        peerPubkey: peer,
      ))
        row.ticket,
    ];

    test('hands both DM repositories the account’s DM hides (#8353)', () async {
      await prefs.setString('blocklist_active_pubkey', testPubkey);
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: testPubkey,
          client: mockNostrClient,
        ),
      );
      addTearDown(container.dispose);
      final repository = container.read(dmRepositoryProvider);
      addTearDown(repository.stopListening);
      final reactions = container.read(dmReactionsRepositoryProvider);
      expect(repository.isDmRecipientHidden!(testPubkey, contact), isFalse);
      expect(reactions.isDmRecipientHidden!(testPubkey, contact), isFalse);

      await container
          .read(contentBlocklistRepositoryProvider)
          .blockUser(contact);

      expect(repository.isDmRecipientHidden!(testPubkey, contact), isTrue);
      expect(
        repository.isDmRecipientHidden!(testPubkey, contact.toUpperCase()),
        isTrue,
      );
      expect(reactions.isDmRecipientHidden!(testPubkey, contact), isTrue);
      expect(
        repository.isDmRecipientHidden!(testPubkey, _ordinaryPeerPubkey),
        isFalse,
      );
      expect(
        repository.isDmRecipientHidden!(_ordinaryPeerPubkey, contact),
        isNull,
        reason:
            'another account must defer until blocklist adopts its identity '
            '(neither inheriting active hides nor failing open)',
      );
    });

    test('blocking a contact revokes their ticket', () async {
      await prefs.setString('blocklist_active_pubkey', testPubkey);
      await issue(contact, '1' * 64);
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: testPubkey,
          client: mockNostrClient,
        ),
      );
      addTearDown(container.dispose);
      final repository = container.read(dmRepositoryProvider);
      addTearDown(repository.stopListening);

      await container
          .read(contentBlocklistRepositoryProvider)
          .blockUser(contact);

      expect(
        await revokedOnce(),
        equals({DmPushTickets.hashOf('1' * 64)}),
      );
      expect(await issuedTo(contact), isEmpty);
    });

    test('a committed unfollow revokes the ticket of a contact the account '
        'never messaged, and keeps one it messaged', () async {
      await prefs.setString('blocklist_active_pubkey', testPubkey);
      // A device that already drained its DM history once.
      await DmSyncState(prefs).markHistoryDrainComplete(testPubkey);
      await issue(contact, '1' * 64);
      await issue(messaged, '2' * 64);
      await database.conversationsDao.upsertConversation(
        id: DmRepository.computeConversationId([testPubkey, messaged]),
        participantPubkeys: '["$testPubkey","$messaged"]',
        isGroup: false,
        createdAt: 100,
        currentUserHasSent: true,
        ownerPubkey: testPubkey,
      );
      final follows = _MockFollowRepository();
      final following = StreamController<List<String>>.broadcast();
      final confirmedUnfollows = StreamController<String>.broadcast();
      addTearDown(following.close);
      addTearDown(confirmedUnfollows.close);
      var current = const <String>[contact, messaged];
      when(() => follows.isInitialized).thenReturn(true);
      when(() => follows.isFollowingConfirmedByRelay).thenReturn(true);
      when(() => follows.isFollowingSettledByRelay).thenReturn(true);
      when(() => follows.hasPendingContactListChange).thenReturn(false);
      when(
        () => follows.settledChanges,
      ).thenAnswer((_) => const Stream<void>.empty());
      when(() => follows.followingPubkeys).thenAnswer((_) => current);
      when(
        () => follows.followingStream,
      ).thenAnswer((_) => following.stream);
      when(
        () => follows.confirmedUnfollowStream,
      ).thenAnswer((_) => confirmedUnfollows.stream);
      when(
        () => follows.rolledBackFollowStream,
      ).thenAnswer((_) => const Stream<String>.empty());
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: testPubkey,
          client: mockNostrClient,
        ),
        followRepository: follows,
      );
      addTearDown(container.dispose);
      final repository = container.read(dmRepositoryProvider);
      addTearDown(repository.stopListening);

      // Unfollows are watched once the initial history drain completed,
      // which is when the ticket state first reaches the publisher.
      await container
          .read(dmTicketHashFeedProvider)
          .stream
          .first
          .timeout(const Duration(seconds: 10));
      // Two unfollows that commit. They are judged in turn, so the messaged
      // contact's check is done before the revocation awaited below lands.
      current = const [];
      following.add(current);
      confirmedUnfollows
        ..add(messaged)
        ..add(contact);

      expect(
        await revokedOnce(),
        equals({DmPushTickets.hashOf('1' * 64)}),
      );
      expect(await issuedTo(contact), isEmpty);
      expect(await issuedTo(messaged), equals(['2' * 64]));
    });

    const handedOverStranger =
        '7777777777777777777777777777777777777777777777777777777777777777';
    late _FollowListHarness followListHarness;
    late DmRepository followListRepository;
    const followFiller =
        '8888888888888888888888888888888888888888888888888888888888888888';

    /// [handedOverStranger] and [contact] were each handed a ticket while followed.
    Future<void> startWithHandedOverTickets() async {
      await prefs.setString('blocklist_active_pubkey', testPubkey);
      await DmSyncState(prefs).markHistoryDrainComplete(testPubkey);
      for (final (peer, ticket) in [
        (handedOverStranger, '4' * 64),
        (contact, '5' * 64),
      ]) {
        await issue(peer, ticket);
        await database.dmPushTicketsDao.recordHandoffQueued(
          ownerPubkey: testPubkey,
          peerPubkey: peer,
          ticketHash: DmPushTickets.hashOf(ticket),
          queuedAt: 100,
        );
        await database.dmPushTicketsDao.recordHandoffDelivered(
          ownerPubkey: testPubkey,
          peerPubkey: peer,
          ticketHash: DmPushTickets.hashOf(ticket),
          deliveredAt: 101,
        );
      }
      followListHarness = _FollowListHarness(const [
        contact,
        handedOverStranger,
      ]);
      addTearDown(followListHarness.close);
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: testPubkey,
          client: mockNostrClient,
        ),
        followRepository: followListHarness.follows,
      );
      addTearDown(container.dispose);
      followListRepository = container.read(dmRepositoryProvider);
      addTearDown(followListRepository.stopListening);
      await container
          .read(dmTicketHashFeedProvider)
          .stream
          .first
          .timeout(const Duration(seconds: 10));
    }

    Future<void> settleFollowListSweeps() async {
      for (var i = 0; i < 20; i++) {
        await pumpEventQueue();
      }
    }

    Future<Set<String>> revokedHashes() =>
        database.dmPushTicketsDao.revokedHashes(testPubkey);

    test('handed-over tickets: a list no relay settled revokes nothing, '
        'however often it omits a contact, and does not count toward the '
        'two', () async {
      await startWithHandedOverTickets();
      followListHarness
        ..confirmed = false
        ..emit(const [contact])
        ..emit(const [contact, followFiller]);
      await settleFollowListSweeps();
      expect(await revokedHashes(), isEmpty);
      expect(await issuedTo(handedOverStranger), equals(['4' * 64]));

      // Settled now: that list is the first of the two, and not enough.
      followListHarness
        ..confirmed = true
        ..settle();
      await settleFollowListSweeps();
      expect(await revokedHashes(), isEmpty);

      followListHarness.emit(const [contact]);
      expect(
        await revokedOnce(),
        equals({DmPushTickets.hashOf('4' * 64)}),
      );
    });

    test('handed-over tickets: a follow that rolls back still revokes the '
        'ticket a handoff gave the stranger, and keeps the one of a contact '
        'still followed', () async {
      await startWithHandedOverTickets();
      // The rollback lands while the edit is in flight.
      followListHarness
        ..pending = true
        ..emit(const [contact]);
      await settleFollowListSweeps();
      expect(await revokedHashes(), isEmpty);

      // The edit resolves: the list settles without changing.
      followListHarness
        ..pending = false
        ..settle();
      await settleFollowListSweeps();
      expect(await revokedHashes(), isEmpty);

      // The next settled list still omits the stranger.
      followListHarness.emit(const [contact, followFiller]);
      expect(
        await revokedOnce(),
        equals({DmPushTickets.hashOf('4' * 64)}),
      );
      expect(await issuedTo(handedOverStranger), isEmpty);
      expect(await issuedTo(contact), equals(['5' * 64]));
    });

    test('handed-over tickets: an optimistic unfollow that rolls back '
        'revokes nothing, even when it slips past the pending gate', () async {
      await startWithHandedOverTickets();

      // The settled list is swept first, so the optimistic list is the
      // second sweep: a revocation on the contact's first absence would land
      // there. Each list is swept before the next arrives.
      followListHarness.settle();
      await settleFollowListSweeps();
      followListHarness.emit(const [handedOverStranger]);
      await settleFollowListSweeps();
      followListHarness.emit(const [handedOverStranger, contact]);
      await settleFollowListSweeps();

      expect(await revokedHashes(), isEmpty);
      expect(await issuedTo(contact), equals(['5' * 64]));
    });

    test('handed-over tickets: a settle that shows the list already swept '
        'is not a second list', () async {
      await startWithHandedOverTickets();
      followListHarness.emit(const [contact]);
      await settleFollowListSweeps();

      followListHarness.settle();
      await settleFollowListSweeps();

      expect(await revokedHashes(), isEmpty);
    });

    test('handed-over tickets: an edit in flight defers the sweep until it '
        'settles', () async {
      await startWithHandedOverTickets();
      followListHarness
        ..pending = true
        ..emit(const [contact])
        ..emit(const [contact, followFiller]);
      await settleFollowListSweeps();
      expect(await revokedHashes(), isEmpty);

      followListHarness
        ..pending = false
        ..settle();
      await settleFollowListSweeps();
      followListHarness.emit(const [contact]);
      expect(
        await revokedOnce(),
        equals({DmPushTickets.hashOf('4' * 64)}),
      );
    });

    test('handed-over tickets: removing a conversation revokes at once on a '
        'settled list, and keeps the ticket of a contact still '
        'followed', () async {
      await startWithHandedOverTickets();
      followListHarness.emit(const [contact]);
      await settleFollowListSweeps();
      for (final peer in [handedOverStranger, contact]) {
        final conversationId = DmRepository.computeConversationId([
          testPubkey,
          peer,
        ]);
        await database.conversationsDao.upsertConversation(
          id: conversationId,
          participantPubkeys: '["$testPubkey","$peer"]',
          isGroup: false,
          createdAt: 100,
          ownerPubkey: testPubkey,
        );
        await followListRepository.removeConversation(conversationId);
      }

      expect(
        await revokedOnce(),
        equals({DmPushTickets.hashOf('4' * 64)}),
      );
      expect(await issuedTo(contact), equals(['5' * 64]));
      expect(
        await database.dmPushTicketsDao.deferredRevocationChecks(testPubkey),
        isEmpty,
      );
    });

    test('handed-over tickets: a follow that failed to publish loses its '
        'ticket as soon as the list settles, with no second list', () async {
      await startWithHandedOverTickets();
      // The rollback lands while the edit is still in flight.
      followListHarness
        ..pending = true
        ..emit(const [contact])
        ..rollBackFollow(handedOverStranger);
      await settleFollowListSweeps();
      expect(await revokedHashes(), isEmpty);

      followListHarness
        ..pending = false
        ..settle();

      expect(
        await revokedOnce(),
        equals({DmPushTickets.hashOf('4' * 64)}),
      );
      expect(await issuedTo(handedOverStranger), isEmpty);
      expect(await issuedTo(contact), equals(['5' * 64]));
    });

    test('handed-over tickets: a removal judged while the list is unsettled '
        'is made on the first settled list', () async {
      await startWithHandedOverTickets();
      final conversationId = DmRepository.computeConversationId([
        testPubkey,
        handedOverStranger,
      ]);
      await database.conversationsDao.upsertConversation(
        id: conversationId,
        participantPubkeys: '["$testPubkey","$handedOverStranger"]',
        isGroup: false,
        createdAt: 100,
        ownerPubkey: testPubkey,
      );
      followListHarness
        ..confirmed = false
        ..emit(const [contact]);
      await settleFollowListSweeps();

      await followListRepository.removeConversation(conversationId);
      await settleFollowListSweeps();
      expect(await revokedHashes(), isEmpty);
      expect(
        await database.dmPushTicketsDao.deferredRevocationChecks(testPubkey),
        equals([handedOverStranger]),
      );

      // Settled: the user asked for the removal, so one proven list is
      // enough.
      followListHarness
        ..confirmed = true
        ..settle();
      expect(
        await revokedOnce(),
        equals({DmPushTickets.hashOf('4' * 64)}),
      );
      expect(
        await database.dmPushTicketsDao.deferredRevocationChecks(testPubkey),
        isEmpty,
      );
    });

    DmTicketRegistration registrationWith({required bool flagOn}) {
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(mockAuthService),
          sharedPreferencesProvider.overrideWithValue(prefs),
          isDmRestrictedProvider.overrideWithValue(false),
          featureFlagServiceProvider.overrideWithValue(
            ticketIssuanceFlags(on: flagOn),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container.read(dmTicketRegistrationProvider)!;
    }

    test('ticket registration: registers only while the issuance switch is '
        'on', () {
      expect(registrationWith(flagOn: false).enabled(), isFalse);
      expect(registrationWith(flagOn: true).enabled(), isTrue);
    });

    test('first registration on a fresh second service waits for its own '
        'history and a readable relay', () async {
      final identity = LocalNostrIdentity(
        keyContainer: SecureKeyContainer.fromPrivateKeyHex(
          generatePrivateKey(),
        ),
      );
      final owner = identity.pubkey;
      when(() => mockNostrClient.publicKey).thenReturn(owner);
      when(() => mockAuthService.currentIdentity).thenReturn(identity);
      final state = FakeAccountState(owner, {
        'notifications/directMessagesEnabled': true,
      });
      final account = AccountPreferenceStore(prefs);
      await account.bind(state);
      addTearDown(account.dispose);
      addTearDown(state.close);

      final environment = _RegistrationEnvironment();
      final primary = _RegistrationRelay();
      final secondary = _RegistrationRelay()..readable = false;
      final local = _LocalRegistrationTickets();
      fakeAsync((time) {
        final container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(mockAuthService),
            sharedPreferencesProvider.overrideWithValue(prefs),
            accountPreferenceStoreProvider.overrideWithValue(account),
            notificationPreferencesStoreProvider.overrideWithValue(
              _TicketPreferencesStore(),
            ),
            featureFlagServiceProvider.overrideWithValue(
              ticketIssuanceFlags(on: true),
            ),
            isDmRestrictedProvider.overrideWithValue(false),
            nostrSessionProvider.overrideWith(
              () => _TestNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: owner,
                  client: mockNostrClient,
                ),
              ),
            ),
            currentEnvironmentProvider.overrideWith(() => environment),
            dmPushTicketsProvider.overrideWithValue(local),
            pushNotificationServiceProvider.overrideWith(
              (ref) => ref.watch(currentEnvironmentProvider).isProduction
                  ? primary
                  : secondary,
            ),
          ],
        );
        try {
          container.listen(notificationPreferencesServiceProvider, (_, _) {});
          final first = container.read(dmTicketRegistrationProvider)!;
          final oldFeed = container.read(dmTicketHashFeedProvider)
            ..add((
              owner: owner,
              active: local.active,
              revoked: <String>{},
              withheld: <String>{},
            ));
          time.elapse(const Duration(seconds: 6));
          expect(primary.deliveries.single.active, {'primary'});
          final original = first.lastPublished(owner)!;
          final lateAck = primary.acknowledgement = Completer<bool>();
          local.active = {'late-primary'};
          oldFeed.add((
            owner: owner,
            active: local.active,
            revoked: <String>{},
            withheld: <String>{},
          ));
          time.elapse(const Duration(seconds: 6));
          expect(primary.deliveries.last.active, {'primary', 'late-primary'});

          environment.use(
            const EnvironmentConfig(environment: AppEnvironment.staging),
          );
          final next = container.read(dmTicketRegistrationProvider)!;
          container.read(notificationPreferencesServiceProvider);
          time.elapse(const Duration(seconds: 12));
          expect(secondary.deliveries, isEmpty);
          final readsBeforeHistory = secondary.reads;

          local.active = {'secondary'};
          container.read(dmTicketHashFeedProvider).add((
            owner: owner,
            active: local.active,
            revoked: <String>{},
            withheld: <String>{},
          ));
          time.elapse(const Duration(seconds: 6));
          expect(secondary.deliveries, isEmpty);
          expect(secondary.reads, greaterThan(0));
          secondary.readable = true;
          time.elapse(const Duration(seconds: 6));
          expect(secondary.deliveries.map((d) => d.active), [
            {'secondary'},
          ]);
          expect(readsBeforeHistory, 0);
          expect(oldFeed.isClosed, isTrue);
          final secondDelivery = next.lastPublished(owner);
          expect(secondDelivery, isNotNull);
          lateAck.complete(true);
          time.flushMicrotasks();
          expect(next.lastPublished(owner), secondDelivery);
          expect(first.lastPublished(owner), original);
          expect(next.everPublished('f' * 64), isFalse);
        } finally {
          container.dispose();
        }
      });
    });

    test('ticket registration: the last publish survives a restart, for the '
        'next app start to compare with', () async {
      final delivery = (at: DateTime(2026, 12, 7, 9), state: 'fingerprint');
      final first = registrationWith(flagOn: true);
      expect(first.everPublished(testPubkey), isFalse);
      expect(first.lastPublished(testPubkey), isNull);

      await first.markPublished(testPubkey, delivery);

      // A new process: only what was stored remains.
      final restarted = registrationWith(flagOn: true);
      expect(restarted.everPublished(testPubkey), isTrue);
      expect(restarted.lastPublished(testPubkey), equals(delivery));
      expect(restarted.lastPublished('d' * 64), isNull);
    });

    for (final legacy in <Object>[true, '1234:legacy-fingerprint']) {
      test('legacy ticket delivery (${legacy.runtimeType}) has unknown '
          'destination and cannot skip a scoped read', () async {
        final key = NotificationPreferencesService.ticketsPublishedStorageKey(
          testPubkey,
        );
        if (legacy is bool) {
          await prefs.setBool(key, legacy);
        } else {
          await prefs.setString(key, legacy as String);
        }
        final registration = registrationWith(flagOn: true);
        expect(registration.everPublished(testPubkey), isFalse);
        expect(registration.hasUnboundPublication(testPubkey), isTrue);
        expect(registration.lastPublished(testPubkey), isNull);
        final delivery = (at: DateTime.utc(2026), state: 'scoped');
        await registration.markPublished(testPubkey, delivery);
        expect(registration.hasUnboundPublication(testPubkey), isTrue);
        expect(registration.everPublished(testPubkey), isTrue);
        expect(registration.lastPublished(testPubkey)!.state, delivery.state);
      });
    }

    test('ticket registration: the issuance switch turning on registers at '
        'once, through the flag service the publisher listens to', () async {
      var enabled = false;
      final flags = _NotifyingFeatureFlags();
      final feed = StreamController<DmTicketHashes>.broadcast(sync: true);
      addTearDown(feed.close);
      final published = <DmTicketPublish>[];
      final identity = LocalNostrIdentity(
        keyContainer: SecureKeyContainer.fromPrivateKeyHex(
          generatePrivateKey(),
        ),
      );
      final owner = identity.pubkey;
      final state = FakeAccountState(owner, {
        'notifications/directMessagesEnabled': true,
      });
      final account = AccountPreferenceStore(prefs);
      await account.bind(state);
      addTearDown(account.dispose);
      addTearDown(state.close);
      var reads = 0;
      when(() => mockAuthService.currentIdentity).thenReturn(identity);
      addTearDown(
        () => when(() => mockAuthService.currentIdentity).thenReturn(null),
      );
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(mockAuthService),
          sharedPreferencesProvider.overrideWithValue(prefs),
          accountPreferenceStoreProvider.overrideWithValue(
            account,
          ),
          featureFlagServiceProvider.overrideWithValue(flags),
          dmTicketRegistrationProvider.overrideWithValue(
            DmTicketRegistration(
              registeredHashes: feed.stream,
              localState: (_) async => (
                active: {'h1'},
                revoked: <String>{},
                withheld: <String>{},
                isCurrent: () => true,
              ),
              absorbRevoked: (_, _) async {},
              readPublished: (_) async {
                reads++;
                return (
                  active: published.isEmpty
                      ? <String>{}
                      : published.last.active,
                  latestRevoked: <String>{},
                  revoked: <String>{},
                  revokedAt: <String, int>{},
                  found: published.isNotEmpty,
                  activeFound: published.isNotEmpty,
                  revokedFound: published.isNotEmpty,
                );
              },
              everPublished: (_) => false,
              lastPublished: (_) => null,
              markPublished: (_, _) async {},
              publish: (_, _, tickets, _) async {
                published.add(tickets);
                return true;
              },
              enabled: () => enabled,
              debounce: Duration.zero,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(notificationPreferencesServiceProvider);
      feed.add((
        owner: owner,
        active: {'h1'},
        revoked: <String>{},
        withheld: <String>{},
        restricted: false,
      ));
      await pumpEventQueue();
      expect(published, isEmpty);
      expect(reads, isZero);

      enabled = true;
      flags.notify();
      await pumpEventQueue();

      expect(published.single.active, {'h1'});
    });

    test('closing the issuance switch during the preference read '
        'prevents attachment', () async {
      await prefs.setString('blocklist_active_pubkey', testPubkey);
      final flags = ticketIssuanceFlags(on: true);
      final loadEntered = Completer<void>();
      final release = Completer<void>();
      final container = createContainer(
        readiness: const NostrSessionReadiness.identityKnown(
          pubkey: testPubkey,
        ),
        featureFlagService: flags,
        ticketPreferences: _FakeNotificationPreferences(
          alertsOn: true,
          onLoad: () {
            loadEntered.complete();
            return release.future;
          },
        ),
      );
      addTearDown(container.dispose);
      final mayAttach = container
          .read(dmPushTicketsProvider)
          .mayIssueTo(testPubkey, _ordinaryPeerPubkey);
      await loadEntered.future;
      when(() => flags.isEnabled(FeatureFlag.dmPushTicketIssuance))
          .thenReturn(false);
      release.complete();
      expect(await mayAttach, isFalse);
    });

    for (final (flagOn, alertsOn, restricted, issues) in [
      (true, true, false, true),
      (false, true, false, false),
      (true, false, false, false),
      (true, true, true, false),
    ]) {
      test('issues a ticket only while the issuance switch and DM alerts are '
          'on and the account is not a protected minor (switch: $flagOn, '
          'alerts: $alertsOn, minor: $restricted)', () async {
        await prefs.setString('blocklist_active_pubkey', testPubkey);
        const peer =
            '5555555555555555555555555555555555555555555555555555555555555555';
        final container = ProviderContainer(
          overrides: [
            nostrServiceProvider.overrideWithValue(mockNostrClient),
            authServiceProvider.overrideWithValue(mockAuthService),
            currentAuthStateProvider.overrideWithValue(
              AuthState.authenticated,
            ),
            nostrSessionProvider.overrideWith(
              () => _TestNostrSession(
                const NostrSessionReadiness.identityKnown(pubkey: testPubkey),
              ),
            ),
            databaseProvider.overrideWithValue(database),
            sharedPreferencesProvider.overrideWithValue(prefs),
            isDmRestrictedProvider.overrideWithValue(restricted),
            notificationPreferencesServiceProvider.overrideWithValue(
              _FakeNotificationPreferences(alertsOn: alertsOn),
            ),
            featureFlagServiceProvider.overrideWithValue(
              ticketIssuanceFlags(on: flagOn),
            ),
          ],
        );
        addTearDown(container.dispose);

        final ticket = await container
            .read(dmPushTicketsProvider)
            .ticketFor(testPubkey, peer);

        expect(DmPushTickets.isValidTicket(ticket), equals(issues));
        expect(
          await database.dmPushTicketsDao.issuedTo(
            ownerPubkey: testPubkey,
            peerPubkey: peer,
          ),
          hasLength(issues ? 1 : 0),
        );
      });
    }

    for (final (restricted, expected) in [
      (false, ['b', 'c', 'a']),
      (true, <String>[]),
    ]) {
      test(
        'plans handoffs to followed accounts, mutual follows first and '
        'newest first, never for a protected minor (minor: $restricted)',
        () async {
          await prefs.setString('blocklist_active_pubkey', testPubkey);
          String key(String letter) => letter * 64;
          final follows = _MockFollowRepository();
          when(() => follows.isInitialized).thenReturn(true);
          // Handing over reads the loaded list as it stands: unsettled, with
          // an edit in flight, it still plans.
          when(() => follows.isFollowingConfirmedByRelay).thenReturn(false);
          when(() => follows.isFollowingSettledByRelay).thenReturn(false);
          when(() => follows.hasPendingContactListChange).thenReturn(true);
          // Oldest follow first, as the contact list keeps them.
          when(
            () => follows.followingPubkeys,
          ).thenReturn([key('a'), key('b'), key('c')]);
          when(() => follows.relationshipTo(any())).thenReturn(
            FollowRelationship.youFollow,
          );
          when(
            () => follows.relationshipTo(key('b')),
          ).thenReturn(FollowRelationship.mutual);
          final container = ProviderContainer(
            overrides: [
              nostrServiceProvider.overrideWithValue(mockNostrClient),
              authServiceProvider.overrideWithValue(mockAuthService),
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
              nostrSessionProvider.overrideWith(
                () => _TestNostrSession(
                  const NostrSessionReadiness.identityKnown(pubkey: testPubkey),
                ),
              ),
              databaseProvider.overrideWithValue(database),
              sharedPreferencesProvider.overrideWithValue(prefs),
              followRepositoryProvider.overrideWithValue(follows),
              isDmRestrictedProvider.overrideWithValue(restricted),
              notificationPreferencesServiceProvider.overrideWithValue(
                _FakeNotificationPreferences(alertsOn: true),
              ),
              featureFlagServiceProvider.overrideWithValue(
                ticketIssuanceFlags(on: true),
              ),
            ],
          );
          addTearDown(container.dispose);

          final plan = await container
              .read(dmPushTicketsProvider)
              .planHandoffs(testPubkey);

          expect(
            [for (final target in plan.targets) target.peer],
            equals([for (final letter in expected) key(letter)]),
          );
        },
      );
    }

    // Only a drain stamps the drain version.
    int drainVersion() => DmSyncState(prefs).drainVersion(testPubkey);

    // Long enough for a drain started by the session to stamp it.
    Future<void> settleSession() async {
      for (var i = 0; i < 10; i++) {
        await pumpEventQueue();
      }
    }

    Future<ProviderContainer> startSession({
      required bool flagOn,
      required _FakeNotificationPreferences preferences,
      bool restricted = false,
    }) async {
      final container = createContainer(
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: testPubkey,
          client: mockNostrClient,
        ),
        featureFlagService: ticketIssuanceFlags(on: flagOn),
        ticketPreferences: preferences,
        restricted: restricted,
      );
      addTearDown(container.dispose);
      final repository = container.read(dmRepositoryProvider);
      addTearDown(repository.stopListening);
      await settleSession();
      return container;
    }

    test('the first DM history drain starts while the account may issue '
        'tickets, with no DM screen open', () async {
      expect(drainVersion(), isZero);

      await startSession(
        flagOn: true,
        preferences: _FakeNotificationPreferences(alertsOn: true),
      );

      expect(drainVersion(), DmSyncState.currentDrainVersion);
    });

    for (final (why, flagOn, alertsOn, restricted) in [
      ('the issuance switch is off', false, true, false),
      ('DM alerts are off', true, false, false),
      ('the account is a protected minor', true, true, true),
    ]) {
      test('the first DM history drain does not start while $why', () async {
        await startSession(
          flagOn: flagOn,
          preferences: _FakeNotificationPreferences(alertsOn: alertsOn),
          restricted: restricted,
        );

        expect(drainVersion(), isZero);
      });
    }

    test(
      'the first DM history drain starts once DM alerts are turned on',
      () async {
        final preferences = _FakeNotificationPreferences(alertsOn: false);
        await startSession(flagOn: true, preferences: preferences);
        expect(drainVersion(), isZero);

        preferences.turnAlertsOn();
        await settleSession();

        expect(drainVersion(), DmSyncState.currentDrainVersion);
      },
    );

    test('the first DM history drain does not start for an account that '
        'already drained', () async {
      // The block list loaded, so the drained account's ticket state flows
      // and every gate is watched, as after any drain.
      await prefs.setString('blocklist_active_pubkey', testPubkey);
      await DmSyncState(prefs).markHistoryDrainComplete(testPubkey);

      final container = await startSession(
        flagOn: true,
        preferences: _FakeNotificationPreferences(alertsOn: true),
      );
      await container
          .read(dmTicketHashFeedProvider)
          .stream
          .first
          .timeout(const Duration(seconds: 10));
      await settleSession();

      expect(drainVersion(), isZero);
    });

    const hiddenPeer =
        '7777777777777777777777777777777777777777777777777777777777777777';
    const unfollowed =
        '8888888888888888888888888888888888888888888888888888888888888888';
    final hiddenTicket = '1' * 64;
    final unfollowedTicket = '2' * 64;

    /// A crash reporter in place of the app's for one test, which also
    /// starts with an empty log.
    Future<_RecordingCrashReporter> recordCrashReports() async {
      await LogCaptureService().clearAllLogs();
      addTearDown(LogCaptureService().clearAllLogs);
      final originalReporter = detachedFailureReporter;
      final reporter = _RecordingCrashReporter();
      detachedFailureReporter = reporter;
      addTearDown(() => detachedFailureReporter = originalReporter);
      return reporter;
    }

    /// Revokes after a block, and after [unfollow] (by default a committed
    /// unfollow), against a store whose revocations fail with [failure] of
    /// the tickets they revoke, and returns the log once [settled] says
    /// both failures were handled.
    Future<String> revokeAgainst(
      Object Function(Iterable<String> tickets) failure, {
      required bool Function(String logs) settled,
      void Function(StreamController<String> unfollows)? unfollow,
    }) async {
      await DmSyncState(prefs).markHistoryDrainComplete(testPubkey);
      final dao = _RevokeFailingDao(database, failure);
      for (final (peer, ticket) in [
        (hiddenPeer, hiddenTicket),
        (unfollowed, unfollowedTicket),
      ]) {
        await dao.store(
          ownerPubkey: testPubkey,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket,
          updatedAt: 100,
        );
      }
      final follows = _MockFollowRepository();
      final confirmedUnfollows = StreamController<String>.broadcast();
      addTearDown(confirmedUnfollows.close);
      when(() => follows.isInitialized).thenReturn(true);
      when(() => follows.followingPubkeys).thenReturn(const []);
      when(() => follows.isFollowingSettledByRelay).thenReturn(true);
      when(() => follows.hasPendingContactListChange).thenReturn(false);
      when(
        () => follows.settledChanges,
      ).thenAnswer((_) => const Stream<void>.empty());
      when(
        () => follows.followingStream,
      ).thenAnswer((_) => const Stream<List<String>>.empty());
      when(
        () => follows.confirmedUnfollowStream,
      ).thenAnswer((_) => confirmedUnfollows.stream);
      when(
        () => follows.rolledBackFollowStream,
      ).thenAnswer((_) => const Stream<String>.empty());
      final container = ProviderContainer(
        overrides: [
          accountDmStateProvider.overrideWithValue(null),
          followRepositoryProvider.overrideWithValue(follows),
          nostrServiceProvider.overrideWithValue(mockNostrClient),
          authServiceProvider.overrideWithValue(mockAuthService),
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          nostrSessionProvider.overrideWith(
            () => _TestNostrSession(
              NostrSessionReadiness.nostrReady(
                pubkey: testPubkey,
                client: mockNostrClient,
              ),
            ),
          ),
          databaseProvider.overrideWithValue(database),
          sharedPreferencesProvider.overrideWithValue(prefs),
          dmPushTicketsProvider.overrideWithValue(
            DmPushTickets(
              dao: dao,
              conversationsDao: database.conversationsDao,
              outgoingDmsDao: database.outgoingDmsDao,
              hiddenPeers: (_) => {hiddenPeer},
              follows: (_, _) => false,
              mayIssue: (_) async => false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final repository = container.read(dmRepositoryProvider);
      addTearDown(repository.stopListening);
      await container
          .read(dmTicketHashFeedProvider)
          .stream
          .first
          .timeout(const Duration(seconds: 10));

      if (unfollow != null) {
        unfollow(confirmedUnfollows);
      } else {
        confirmedUnfollows.add(unfollowed);
      }
      var logs = '';
      for (var i = 0; i < 50; i++) {
        await pumpEventQueue();
        logs = (await LogCaptureService().getAllLogsAsText()).join('\n');
        if (settled(logs)) break;
      }
      return logs;
    }

    test('a failing ticket store: a database error is logged by its type, '
        'after a block and after an unfollow, and never reported', () async {
      final reporter = await recordCrashReports();
      final logs = await revokeAgainst(
        (tickets) => SqliteException(
          extendedResultCode: 19,
          message: 'constraint failed',
          causingStatement: 'UPDATE dm_push_tickets SET revoked_at = ?',
          parametersToStatement: tickets.toList(),
        ),
        settled: (logs) =>
            'upkeep failed: SqliteException'.allMatches(logs).length >= 2,
      );

      expect(
        'DM push ticket upkeep failed: SqliteException'.allMatches(logs),
        hasLength(2),
        reason: 'both the block and the unfollow revocation failed',
      );
      expect(logs, isNot(contains(hiddenTicket)));
      expect(logs, isNot(contains(unfollowedTicket)));
      expect(reporter.recordedErrors, isEmpty);
    });

    test('a failing ticket store: a programming error reaches crash '
        'reporting as a stand-in that names only its type', () async {
      final reporter = await recordCrashReports();
      final logs = await revokeAgainst(
        (tickets) => StateError(
          'constraint failed, parameters: ${tickets.join(', ')}',
        ),
        settled: (_) => reporter.recordedErrors.length >= 2,
      );

      expect(
        reporter.recordedErrors,
        hasLength(2),
        reason: 'both the block and the unfollow revocation failed',
      );
      for (final error in reporter.recordedErrors.map((error) => '$error')) {
        expect(error, contains('upkeep failed: StateError'));
        expect(error, isNot(contains(hiddenTicket)));
        expect(error, isNot(contains(unfollowedTicket)));
      }
      expect(logs, isNot(contains(hiddenTicket)));
      expect(logs, isNot(contains(unfollowedTicket)));
    });

    test('a failing ticket store: a watched source failing with a '
        'programming error is reported the same way', () async {
      final reporter = await recordCrashReports();
      final logs = await revokeAgainst(
        (tickets) => StateError(
          'constraint failed, parameters: ${tickets.join(', ')}',
        ),
        unfollow: (unfollows) => unfollows.addError(
          StateError('unfollow lost, parameters: $unfollowedTicket'),
        ),
        settled: (_) => reporter.recordedErrors.length >= 2,
      );

      expect(
        reporter.recordedErrors,
        hasLength(2),
        reason: 'the block revocation and the unfollow source failed',
      );
      for (final error in reporter.recordedErrors.map((error) => '$error')) {
        expect(error, contains('upkeep failed: StateError'));
        expect(error, isNot(contains(unfollowedTicket)));
      }
      expect(logs, isNot(contains(unfollowedTicket)));
    });
  });
}

/// Matches a REQ filter list that asks for NIP-17 gift wraps (kind 1059).
final Matcher _readsGiftWraps = predicate<List<nostr_filter.Filter>>(
  (filters) => filters.any((f) => f.kinds?.contains(1059) ?? false),
  'a filter list reading kind 1059',
);

/// A ticket store whose revocations fail with [failure] of the tickets they
/// revoke: a database error quotes them, bare, among its statement's
/// parameters.
class _RevokeFailingDao extends DmPushTicketsDao {
  _RevokeFailingDao(super.attachedDatabase, this.failure);

  final Object Function(Iterable<String> tickets) failure;

  @override
  Future<void> revoke({
    required String ownerPubkey,
    required Map<String, String> tickets,
    required int revokedAt,
    Set<String> revokedHashes = const {},
  }) => Future.error(failure(tickets.keys));
}

/// A crash reporter that keeps every error it is asked to record.
class _RecordingCrashReporter implements CrashReporter {
  final recordedErrors = <Object>[];

  @override
  void log(String message) {}

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {
    recordedErrors.add(error);
  }
}
