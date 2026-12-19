// ABOUTME: Tests the 30 Days of Divine wiring: the flag gate, NIP-98 signing,
// ABOUTME: the per-account repository, signer readiness and the reporter.

import 'package:cache_sync/cache_sync.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/thirty_days_quest_providers.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:quest_repository/quest_repository.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockNip98AuthService extends Mock implements Nip98AuthService {}

class _MockEvent extends Mock implements Event {}

class _MockQuestRepository extends Mock implements QuestRepository {}

class _MockCacheDao extends Mock implements CacheDao {}

class _Session extends NostrSession {
  _Session(this.initial);

  final NostrSessionReadiness initial;

  @override
  NostrSessionReadiness build() => initial;
}

class _Capability extends CurrentAuthRpcCapability {
  @override
  AuthRpcCapability build() => AuthRpcCapability.rpcReady;

  void set(AuthRpcCapability value) => state = value;
}

void setCapability(ProviderContainer container, AuthRpcCapability value) =>
    (container.read(currentAuthRpcCapabilityProvider.notifier) as _Capability)
        .set(value);

const _holdoutBody = '{"version":1,"status":"holdout"}';

void main() {
  final alice = testPubkeyFromSeed(1);
  final bob = testPubkeyFromSeed(2);

  late _MockAuthService authService;
  late _MockNip98AuthService nip98;
  late List<http.BaseRequest> requests;

  setUpAll(() => registerFallbackValue(HttpMethod.get));

  setUp(() {
    authService = _MockAuthService();
    nip98 = _MockNip98AuthService();
    requests = [];
    when(() => authService.canPublishNostrWritesNow).thenReturn(true);
  });

  void stubSigner(String pubkey) {
    final event = _MockEvent();
    when(() => event.pubkey).thenReturn(pubkey);
    when(
      () => nip98.createAuthToken(
        url: any(named: 'url'),
        method: any(named: 'method'),
        payload: any(named: 'payload'),
        allowUserInteraction: any(named: 'allowUserInteraction'),
      ),
    ).thenAnswer(
      (_) async => Nip98Token(
        token: 'signed',
        signedEvent: event,
        createdAt: DateTime.utc(2026, 11, 25),
        expiresAt: DateTime.utc(2026, 11, 25, 0, 1),
      ),
    );
  }

  ProviderContainer containerFor({
    bool enabled = true,
    String? pubkey,
    List<Override> overrides = const [],
  }) {
    final container = ProviderContainer(
      overrides: [
        isFeatureEnabledProvider(
          FeatureFlag.thirtyDaysOfDivine,
        ).overrideWithValue(enabled),
        nostrSessionProvider.overrideWith(
          () => _Session(
            pubkey == null
                ? const NostrSessionReadiness.signedOut()
                : NostrSessionReadiness.identityKnown(pubkey: pubkey),
          ),
        ),
        authServiceProvider.overrideWithValue(authService),
        currentAuthRpcCapabilityProvider.overrideWith(_Capability.new),
        nip98AuthServiceProvider.overrideWithValue(nip98),
        instrumentedHttpClientFactoryProvider.overrideWithValue(
          () => MockClient((request) async {
            requests.add(request);
            return http.Response(_holdoutBody, 200);
          }),
        ),
        questTimeZoneResolverProvider.overrideWithValue(
          () async => 'Pacific/Auckland',
        ),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('questApiClientProvider', () {
    test('is null while the flag is off', () {
      final container = containerFor(enabled: false, pubkey: alice);

      expect(container.read(questApiClientProvider), isNull);
    });

    test('signs passively over the exact request URL', () async {
      stubSigner(alice);
      final container = containerFor(pubkey: alice);
      final client = container.read(questApiClientProvider)!;

      await client.fetchProgress(pubkey: alice, timeZone: 'Europe/London');

      verify(
        () => nip98.createAuthToken(
          url:
              'https://badges.divine.video/v1/quests/thirty-days/progress'
              '?tz=Europe%2FLondon',
          method: HttpMethod.get,
          allowUserInteraction: false,
        ),
      ).called(1);
      expect(requests.single.headers['Authorization'], equals('Nostr signed'));
    });

    test('refuses a request when signing fails', () async {
      when(
        () => nip98.createAuthToken(
          url: any(named: 'url'),
          method: any(named: 'method'),
          payload: any(named: 'payload'),
          allowUserInteraction: any(named: 'allowUserInteraction'),
        ),
      ).thenAnswer((_) async => null);
      final container = containerFor(pubkey: alice);
      final client = container.read(questApiClientProvider)!;

      await expectLater(
        client.fetchProgress(pubkey: alice, timeZone: 'UTC'),
        throwsA(isA<QuestAuthorizationException>()),
      );
      expect(requests, isEmpty);
    });
  });

  group('questRepositoryProvider', () {
    test('is null while signed out', () {
      final container = containerFor();

      expect(container.read(questRepositoryProvider), isNull);
    });

    test('is null while the flag is off', () {
      final container = containerFor(enabled: false, pubkey: alice);

      expect(container.read(questRepositoryProvider), isNull);
    });

    test('is null until the account can sign, then appears', () {
      when(() => authService.canPublishNostrWritesNow).thenReturn(false);
      final container = containerFor(pubkey: alice);
      setCapability(container, AuthRpcCapability.unavailable);
      expect(container.read(questRepositoryProvider), isNull);

      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      setCapability(container, AuthRpcCapability.rpcReady);

      expect(container.read(questRepositoryProvider)?.pubkey, equals(alice));
    });

    test('serves a new repository for another account', () {
      final container = containerFor(pubkey: alice);
      final first = container.read(questRepositoryProvider);
      expect(first?.pubkey, equals(alice));

      container
          .read(nostrSessionProvider.notifier)
          .update(NostrSessionReadiness.identityKnown(pubkey: bob));

      final second = container.read(questRepositoryProvider);
      expect(second?.pubkey, equals(bob));
      expect(second?.progressCacheKey, isNot(first?.progressCacheKey));
    });

    test('shows account-cached progress before refreshing it', () async {
      final cacheDao = _MockCacheDao();
      final key = '$alice:thirty_days_quest_progress';
      when(() => cacheDao.readEntry(key)).thenAnswer(
        (_) async => const CacheEntry(
          payload: '{"version":1,"status":"not_eligible"}',
          isStale: true,
        ),
      );
      when(
        () => cacheDao.write(
          key: key,
          payload: _holdoutBody,
          ttl: QuestRepository.defaultProgressTtl,
        ),
      ).thenAnswer((_) async {});
      await CacheSync.init(dao: cacheDao);
      stubSigner(alice);
      final container = containerFor(pubkey: alice);

      final progress = await container
          .read(questRepositoryProvider)!
          .watchProgress()
          .toList();

      expect(progress.map((value) => value.status), [
        QuestStatus.notEligible,
        QuestStatus.holdout,
      ]);
      expect(requests, hasLength(1));
      verify(
        () => cacheDao.write(
          key: key,
          payload: _holdoutBody,
          ttl: QuestRepository.defaultProgressTtl,
        ),
      ).called(1);
    });

    test('reads progress in the device time zone', () async {
      final cacheDao = _MockCacheDao();
      when(
        () => cacheDao.write(
          key: any(named: 'key'),
          payload: any(named: 'payload'),
          ttl: any(named: 'ttl'),
        ),
      ).thenAnswer((_) async {});
      await CacheSync.init(dao: cacheDao);
      stubSigner(alice);
      final container = containerFor(pubkey: alice);

      await container.read(questRepositoryProvider)!.refreshProgress();

      expect(
        requests.single.url.queryParameters['tz'],
        equals('Pacific/Auckland'),
      );
    });
  });

  group('reportQuestActionProvider', () {
    test('does nothing without a repository', () {
      final container = containerFor();

      expect(
        () => container.read(reportQuestActionProvider)(
          QuestAppAction.messageSent,
        ),
        returnsNormally,
      );
      expect(requests, isEmpty);
    });

    test('hands the action to the repository', () async {
      final repository = _MockQuestRepository();
      when(
        () => repository.reportAppAction(QuestAppAction.listShared),
      ).thenAnswer((_) async => null);
      final container = containerFor(
        pubkey: alice,
        overrides: [questRepositoryProvider.overrideWithValue(repository)],
      );

      container.read(reportQuestActionProvider)(QuestAppAction.listShared);
      await pumpEventQueue();

      verify(
        () => repository.reportAppAction(QuestAppAction.listShared),
      ).called(1);
    });
  });

  group('startQuestActionProvider', () {
    late List<QuestAppAction> reported;
    late String? activeAccount;

    setUp(() {
      reported = [];
      activeAccount = alice;
      when(
        () => authService.currentPublicKeyHex,
      ).thenAnswer((_) => activeAccount);
    });

    ProviderContainer recordingContainer() => containerFor(
      pubkey: alice,
      overrides: [reportQuestActionProvider.overrideWithValue(reported.add)],
    );

    test('credits an action that finishes on the same account', () {
      final credit = recordingContainer().read(startQuestActionProvider)();
      expect(reported, isEmpty);

      credit(QuestAppAction.listShared);

      expect(reported, equals([QuestAppAction.listShared]));
    });

    test('credits nothing once another account is active', () {
      final credit = recordingContainer().read(startQuestActionProvider)();
      activeAccount = bob;

      credit(QuestAppAction.listShared);

      expect(reported, isEmpty);
    });

    test('uses the repository that exists when the action finishes', () async {
      final cacheDao = _MockCacheDao();
      when(
        () => cacheDao.write(
          key: any(named: 'key'),
          payload: any(named: 'payload'),
          ttl: any(named: 'ttl'),
        ),
      ).thenAnswer((_) async {});
      await CacheSync.init(dao: cacheDao);
      stubSigner(alice);
      when(() => authService.canPublishNostrWritesNow).thenReturn(false);
      final container = containerFor(pubkey: alice);
      setCapability(container, AuthRpcCapability.unavailable);
      final credit = container.read(startQuestActionProvider)();
      expect(container.read(questRepositoryProvider), isNull);

      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      setCapability(container, AuthRpcCapability.rpcReady);
      credit(QuestAppAction.listShared);
      await pumpEventQueue();

      expect(requests, hasLength(1));
    });

    test('outlives the nested scope it was read from', () {
      final scope = Provider<int>((ref) => 0);
      final nested = ProviderContainer(
        parent: recordingContainer(),
        overrides: [scope.overrideWithValue(1)],
      );
      final credit = nested.read(startQuestActionProvider)();
      nested.dispose();

      credit(QuestAppAction.listShared);

      expect(reported, equals([QuestAppAction.listShared]));
    });

    test('does nothing after its container is replaced', () async {
      final logCapture = LogCaptureService();
      await logCapture.clearAllLogs();
      addTearDown(logCapture.clearAllLogs);
      final container = recordingContainer();
      final credit = container.read(startQuestActionProvider)();
      container.dispose();

      credit(QuestAppAction.listShared);
      await pumpEventQueue();

      expect(reported, isEmpty);
      expect(
        logCapture.getRecentLogs().where(
          (entry) => entry.name == 'ThirtyDaysQuest',
        ),
        isEmpty,
      );
    });
  });
}
