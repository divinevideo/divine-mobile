import 'dart:async';
import 'dart:convert';
import 'package:cache_sync/cache_sync.dart';
import 'package:db_client/db_client.dart' hide Filter;
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';
import 'package:nostr_sdk/relay/relay_info.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../cache_sync/test/fake_cache_dao.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    registerFallbackValue(Duration.zero);
    // Existing event-list fixtures describe complete reads. Individual tests
    // override readEvents to model the real client's partial-result metadata.
    when(() => readEvents(any(), requireAllRelaysSettled: true)).thenAnswer(
      (invocation) async => QueryResult(
        events: await queryEvents(
          invocation.positionalArguments.single as List<Filter>,
        ),
        endedBy: QueryEnd.complete,
        confirmedExhaustive: true,
      ),
    );
    // The repository also asks whether the account has no contact list at all.
    // No relay answers that here; a test that needs an answer stubs its own.
    when(
      () => readEvents(
        any(),
        useCache: false,
        requireAllRelaysSettled: true,
        timeout: any(named: 'timeout'),
      ),
    ).thenAnswer(
      (_) async => const QueryResult(events: [], endedBy: QueryEnd.noRelay),
    );
  }
}

class _MockApi extends Mock implements FunnelcakeApiClient {}

class _MockStatsDao extends Mock implements ProfileStatsDao {}

// The DAO itself has SQLite tests; this double keeps sync timing deterministic.
class _MemoryFollowersDao extends Fake implements MyFollowersDao {
  final rows = <String, Map<String, int?>>{};
  int replacements = 0;
  @override
  Future<List<({String pubkey, int? followedAt})>> followersOf(
    String owner,
  ) async => [
    for (final row in (rows[owner] ?? <String, int?>{}).entries)
      (pubkey: row.key, followedAt: row.value),
  ];
  @override
  Future<int?> newestFollowedAt(String owner) async {
    final dates =
        (rows[owner] ?? <String, int?>{}).values.whereType<int>().toList()
          ..sort();
    return dates.lastOrNull;
  }

  @override
  Future<void> upsertAll({
    required String ownerPubkey,
    required Iterable<({String pubkey, int? followedAt})> followers,
    required int seenAt,
  }) async {
    final target = rows.putIfAbsent(ownerPubkey, () => {});
    for (final follower in followers) {
      final previous = target[follower.pubkey];
      final next = follower.followedAt;
      target[follower.pubkey] =
          previous == null || (next != null && next > previous)
          ? next
          : previous;
    }
  }

  @override
  Future<void> replaceAll({
    required String ownerPubkey,
    required Iterable<({String pubkey, int? followedAt})> followers,
    required int seenAt,
  }) async {
    replacements++;
    rows[ownerPubkey] = {};
    await upsertAll(
      ownerPubkey: ownerPubkey,
      followers: followers,
      seenAt: seenAt,
    );
  }
}

class _DelayedWriteFollowersDao extends _MemoryFollowersDao {
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> upsertAll({
    required String ownerPubkey,
    required Iterable<({String pubkey, int? followedAt})> followers,
    required int seenAt,
  }) async {
    started.complete();
    await release.future;
    await super.upsertAll(
      ownerPubkey: ownerPubkey,
      followers: followers,
      seenAt: seenAt,
    );
  }
}

class _UnreadableFollowersDao extends _MemoryFollowersDao {
  @override
  Future<List<({String pubkey, int? followedAt})>> followersOf(
    String owner,
  ) async => throw StateError('database is locked');
}

class _FlakyFollowersDao extends _MemoryFollowersDao {
  bool failReads = false;
  @override
  Future<List<({String pubkey, int? followedAt})>> followersOf(String owner) {
    if (failReads) throw StateError('database is locked');
    return super.followersOf(owner);
  }
}

class _UnwritableFollowersDao extends _MemoryFollowersDao {
  void Function()? beforeFailure;
  @override
  Future<void> replaceAll({
    required String ownerPubkey,
    required Iterable<({String pubkey, int? followedAt})> followers,
    required int seenAt,
  }) async {
    beforeFailure?.call();
    throw StateError('database is full');
  }
}

class _CappedFollowerIndexer extends _CompleteFollowerIndexer {
  _CappedFollowerIndexer(
    super.url,
    super.relayStatus,
    super.follower, {
    this.count = 1,
    int? maxLimit = 1,
  }) {
    if (maxLimit != null) {
      info = RelayInfo('', '', '', '', const [], '', '', maxLimit: maxLimit);
    }
  }
  final int count;
  late List<dynamic> request;
  @override
  Future<bool> doConnect() async {
    request = List<dynamic>.of(pendingMessages.first);
    for (var i = 0; i < count; i++) {
      await onMessage?.call(this, [
        'EVENT',
        'test',
        {
          'pubkey': i == 0 ? follower : i.toRadixString(16).padLeft(64, '0'),
          'created_at': 100,
        },
      ]);
    }
    await onMessage?.call(this, ['EOSE', 'test']);
    return true;
  }
}

class _DelayedCapIndexer extends _CappedFollowerIndexer {
  _DelayedCapIndexer(super.url, super.relayStatus, super.follower)
    : super(maxLimit: null) {
    info = null;
  }

  final infoRequested = Completer<void>();
  final delayedInfo = Completer<void>();

  @override
  Future<void> getRelayInfo(String url) async {
    if (!infoRequested.isCompleted) infoRequested.complete();
    await delayedInfo.future;
    info = RelayInfo('', '', '', '', const [], '', '', maxLimit: 1);
  }
}

class _MissingInfoIndexer extends _CompleteFollowerIndexer {
  _MissingInfoIndexer(super.url, super.relayStatus, super.follower) {
    info = null;
  }
}

class _PartialRelay extends RelayBase {
  _PartialRelay(super.url, super.relayStatus, this.follower) {
    info = RelayInfo('', '', '', '', const [], '', '');
  }
  @override
  Future<void> getRelayInfo(String url) async {}
  final String follower;
  @override
  Future<bool> doConnect() async {
    await onMessage?.call(this, [
      'EVENT',
      'test',
      {'pubkey': follower, 'created_at': 100},
    ]);
    return true;
  }

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async => true;
  @override
  Future<void> disconnect() async {}
}

class _CompleteFollowerIndexer extends _PartialRelay {
  _CompleteFollowerIndexer(super.url, super.relayStatus, super.follower);

  @override
  Future<bool> doConnect() async {
    await super.doConnect();
    await onMessage?.call(this, ['EOSE', 'test']);
    return true;
  }
}

/// An indexer that answers only once [answer] completes.
class _SlowFollowerIndexer extends _CompleteFollowerIndexer {
  _SlowFollowerIndexer(
    super.url,
    super.relayStatus,
    super.follower,
    this.answer,
  );

  final Future<void> answer;

  @override
  Future<bool> doConnect() async {
    await answer;
    return super.doConnect();
  }
}

// Only transport is scripted: the production SDK verifies frames and computes
// the outcome metadata from the exact filter emitted by FollowRepository.
class _FollowerContractRelay extends Relay {
  _FollowerContractRelay()
    : super('wss://followers.example', RelayStatus('wss://followers.example'));

  late Completer<String> nextRequest;

  @override
  Future<bool> doConnect() async {
    relayStatus.connected = ClientConnected.connected;
    return true;
  }

  @override
  Future<void> disconnect() async {
    relayStatus.connected = ClientConnected.disconnect;
  }

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    return true;
  }

  @override
  void saveQuery(Subscription subscription) {
    super.saveQuery(subscription);
    nextRequest.complete(subscription.id);
  }

  Future<void> deliver(List<dynamic> message) async {
    final handler = onMessage;
    expect(handler, isNotNull);
    final result = handler!(this, message);
    if (result is Future) await result;
  }
}

void main() {
  group('persistent follower sync', () {
    final owner = 'a' * 64;
    final otherOwner = 'b' * 64;
    final first = '1' * 64;
    final second = '2' * 64;
    final stale = '3' * 64;
    late _MockNostrClient client;
    late _MockApi api;
    late _MemoryFollowersDao dao;
    late FollowRepository repository;
    late int now;
    late bool online;
    late bool canSign;

    Event contact(String author, int at) => Event(
      author,
      EventKind.contactList,
      [
        ['p', owner],
      ],
      '',
      createdAt: at,
    );
    FollowRepository build({
      List<String> indexers = const [],
      RelayFactory? relayFactory,
      bool withDao = true,
      ProfileStatsDao? statsDao,
      Duration indexerTimeout = const Duration(milliseconds: 10),
      DateTime Function()? clock,
    }) => FollowRepository(
      nostrClient: client,
      indexerRelayUrls: indexers,
      funnelcakeApiClient: api,
      myFollowersDao: withDao ? dao : null,
      profileStatsDao: statsDao,
      nowSeconds: () => now,
      now: clock,
      // The app's isOnline also requires a ready signer.
      isOnline: () => online && canSign,
      isConnected: () => online,
      relayFactory: relayFactory,
      indexerQueryTimeout: indexerTimeout,
      indexerOperationTimeout: indexerTimeout * 2,
    );
    Future<void> stamp({int? full, int? incremental}) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('my_followers_full_sync_$owner', full ?? now);
      await prefs.setInt(
        'my_followers_watermark_$owner',
        await dao.newestFollowedAt(owner) ?? 0,
      );
      await prefs.setInt(
        'my_followers_incremental_sync_$owner',
        incremental ?? now,
      );
    }

    setUpAll(() => registerFallbackValue(<Filter>[]));
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      now = 1700000000;
      online = true;
      canSign = true;
      dao = _MemoryFollowersDao();
      client = _MockNostrClient();
      api = _MockApi();
      when(() => client.publicKey).thenReturn(owner);
      when(() => client.hasKeys).thenReturn(true);
      // Resolves what the cache holds, as the client does once it is filled.
      when(() => client.resolvePublicKey()).thenAnswer((_) async {
        final key = client.publicKey;
        return key.isEmpty ? null : key;
      });
      when(() => client.queryEvents(any())).thenAnswer((_) async => []);
      when(
        () => client.subscribe(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
        ),
      ).thenAnswer((_) => const Stream<Event>.empty());
      when(() => client.unsubscribe(any())).thenAnswer((_) async {});
      when(() => api.isAvailable).thenReturn(false);
      repository = build();
    });
    tearDown(() => repository.dispose());

    test(
      'initialize loads persisted followers so relationshipTo is mutual with no fetch',
      () async {
        dao.rows[owner] = {first: 100};
        SharedPreferences.setMockInitialValues({
          'following_list_$owner': jsonEncode([first]),
        });
        await repository.initialize();
        expect(repository.relationshipTo(first), FollowRelationship.mutual);
        verifyNever(() => client.queryEvents(any()));
      },
    );
    test(
      'keys arriving before a skipped initialize settles start hydration',
      () async {
        dao.rows[owner] = {first: 100};
        await repository.dispose();
        var relayQueries = 0;
        repository = FollowRepository(
          nostrClient: client,
          myFollowersDao: dao,
          indexerRelayUrls: const [],
          queryContactList:
              ({
                required eventStream,
                required pubkey,
                fallbackTimeoutSeconds = 10,
              }) async {
                relayQueries++;
                return null;
              },
        );
        when(() => client.hasKeys).thenReturn(false);
        final skipped = repository.initialize();
        when(() => client.hasKeys).thenReturn(true);
        final ready = repository.initialize();
        await Future.wait([skipped, ready]);
        expect(repository.isInitialized, isTrue);
        await expectLater(repository.initialized, completes);
        expect(repository.relationshipTo(first), FollowRelationship.followsYou);
        expect(relayQueries, 1);
        verify(
          () => client.subscribe(
            any(),
            subscriptionId: any(
              named: 'subscriptionId',
              that: startsWith('follow_repo_contact_list'),
            ),
          ),
        ).called(1);
      },
    );

    test(
      'initialize still loads the following list when persisted followers '
      'cannot be read',
      () async {
        dao = _UnreadableFollowersDao();
        await repository.dispose();
        repository = build();
        SharedPreferences.setMockInitialValues({
          'following_list_$owner': jsonEncode([first]),
        });
        await repository.initialize();
        expect(repository.isInitialized, isTrue);
        expect(repository.followingPubkeys, [first]);
        expect(repository.relationshipTo(first), FollowRelationship.youFollow);
      },
    );
    test('seed replaces the table on full success', () async {
      when(
        () => client.queryEvents(any()),
      ).thenAnswer((_) async => [contact(first, 100)]);
      await repository.syncMyFollowers();
      expect(dao.rows[owner], {first: 100});
      expect(dao.replacements, 1);
      expect(repository.relationshipTo(first), FollowRelationship.followsYou);
      expect(
        (await SharedPreferences.getInstance()).getInt(
          'my_followers_full_sync_$owner',
        ),
        now,
      );
    });
    test(
      'cleared owner checkpoints reseed while other owner markers survive',
      () async {
        final checkpoints = MyFollowersSyncState();
        await repository.syncMyFollowers();
        await checkpoints.stampFull(otherOwner, 123, watermark: 99);
        await checkpoints.stampFullAttempt(otherOwner, 456);
        await checkpoints.clear(owner);
        expect(await checkpoints.readWatermark(owner), 0);
        expect(await checkpoints.readWatermark(otherOwner), 99);
        expect(await checkpoints.read(owner), (
          full: null,
          incremental: null,
          attempt: null,
          fullAttempt: null,
        ));
        expect(await checkpoints.read(otherOwner), (
          full: 123,
          incremental: 123,
          attempt: 456,
          fullAttempt: 456,
        ));
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) async => [contact(first, 100)]);
        await repository.syncMyFollowers();
        expect(dao.rows[owner], {first: 100});
        expect((await checkpoints.read(owner)).full, now);
        verify(() => client.queryEvents(any())).called(2);
      },
    );
    test(
      'a database reset clears every owner and reseeds the emptied table',
      () async {
        final checkpoints = MyFollowersSyncState();
        await repository.syncMyFollowers();
        await checkpoints.stampFull(otherOwner, 123, watermark: 99);
        await checkpoints.stampFullAttempt(otherOwner, 456);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('unrelated_setting', 7);
        dao.rows.clear();
        await checkpoints.clearAll();
        for (final account in [owner, otherOwner]) {
          expect(await checkpoints.readWatermark(account), 0);
          expect(await checkpoints.read(account), (
            full: null,
            incremental: null,
            attempt: null,
            fullAttempt: null,
          ));
        }
        expect(prefs.getInt('unrelated_setting'), 7);
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) async => [contact(first, 100)]);
        await repository.syncMyFollowers();
        expect(dao.rows[owner], {first: 100});
        expect(dao.replacements, 2);
      },
    );

    test(
      'queued full fetch rejects an owner that changed while waiting',
      () async {
        final started = Completer<void>();
        final response = Completer<List<Event>>();
        when(() => client.queryEvents(any())).thenAnswer((_) {
          started.complete();
          return response.future;
        });
        final firstFetch = repository.getMyFollowers();
        await started.future;
        final queued = repository.getMyFollowers();
        when(() => client.publicKey).thenReturn(otherOwner);
        response.complete([contact(first, 100)]);
        await firstFetch;
        expect(await queued, isEmpty);
        expect(dao.rows, isEmpty);
        verify(() => client.queryEvents(any())).called(1);
      },
    );

    test('successful empty seed is not repeated on the next open', () async {
      await repository.syncMyFollowers();
      now += 901;
      await repository.syncMyFollowers();
      verify(() => client.queryEvents(any())).called(2);
      expect(dao.replacements, 1);
      expect(dao.rows[owner], isEmpty);
    });

    test(
      'partial full attempts retry daily with merge-only incrementals between',
      () async {
        when(
          () => client.readEvents(any(), requireAllRelaysSettled: true),
        ).thenAnswer(
          (_) async => QueryResult(
            events: [contact(first, 100)],
            endedBy: QueryEnd.deadline,
          ),
        );
        await repository.syncMyFollowers();
        expect(
          (await SharedPreferences.getInstance()).getInt(
            'my_followers_full_sync_$owner',
          ),
          isNull,
        );
        await repository.syncMyFollowers();
        verify(
          () => client.readEvents(any(), requireAllRelaysSettled: true),
        ).called(1);
        now += 901;
        await repository.syncMyFollowers();
        verify(
          () => client.readEvents(any(), requireAllRelaysSettled: true),
        ).called(1);
        expect(dao.replacements, 0);
        expect(dao.rows[owner], {first: 100});
        now += 86400;
        when(
          () => client.readEvents(any(), requireAllRelaysSettled: true),
        ).thenAnswer(
          (_) async => QueryResult(
            events: [contact(first, 100), contact(second, 50)],
            endedBy: QueryEnd.complete,
            confirmedExhaustive: true,
          ),
        );
        await repository.syncMyFollowers();
        expect(dao.rows[owner], {first: 100, second: 50});
        expect(
          (await SharedPreferences.getInstance()).getInt(
            'my_followers_full_sync_$owner',
          ),
          now,
        );
      },
    );

    test(
      'picker emits while background sync is pending and persists in order',
      () async {
        dao.rows[owner] = {stale: 50};
        await stamp(incremental: now - 901);
        final started = Completer<void>();
        final response = Completer<List<Event>>();
        when(() => client.queryEvents(any())).thenAnswer((_) {
          started.complete();
          return response.future;
        });
        final sync = repository.syncMyFollowers();
        await started.future;
        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getFollowers(pubkey: owner, limit: 5000)).thenAnswer(
          (_) async => PaginatedPubkeys(pubkeys: [first], total: 1),
        );
        when(
          () => client.readEvents(any(), requireAllRelaysSettled: true),
        ).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            confirmedExhaustive: true,
          ),
        );
        final emissions = <List<String>>[];
        final stream = repository.streamMyFollowers().forEach(emissions.add);
        await pumpEventQueue();
        expect(emissions, [
          [first],
        ]);
        expect(dao.rows[owner], {stale: 50});
        response.complete([contact(second, now)]);
        await sync;
        await stream;
        expect(dao.rows[owner], {first: null});
        expect(dao.replacements, 1);
      },
    );

    test(
      'canceled picker still finishes its full reconcile before queued sync',
      () async {
        dao.rows[owner] = {stale: 50};
        final response = Completer<List<Event>>();
        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getFollowers(pubkey: owner, limit: 5000)).thenAnswer(
          (_) async => PaginatedPubkeys(pubkeys: [first], total: 1),
        );
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) => response.future);
        final subscription = repository.streamMyFollowers().listen((_) {});
        await pumpEventQueue();
        final canceled = subscription.cancel();
        now += 901;
        final sync = repository.syncMyFollowers();
        await pumpEventQueue();
        expect(dao.rows[owner], {stale: 50});
        response.complete([contact(second, 100)]);
        await canceled;
        await sync;
        await repository.stopFollowerWrites(owner);
        expect(dao.rows[owner], {first: null, second: 100});
        expect(dao.replacements, 1);
        expect((await MyFollowersSyncState().read(owner)).full, now);
        verify(() => client.queryEvents(any())).called(1);
      },
    );

    for (final boundary in ['switch owner', 'stop writes']) {
      test(
        'canceled picker rejects late persistence after $boundary',
        () async {
          dao.rows[owner] = {stale: 50};
          final firstEmission = Completer<void>();
          final response = Completer<List<Event>>();
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getFollowers(pubkey: owner, limit: 5000)).thenAnswer(
            (_) async => PaginatedPubkeys(pubkeys: [first], total: 1),
          );
          when(
            () => client.queryEvents(any()),
          ).thenAnswer((_) => response.future);
          final subscription = repository.streamMyFollowers().listen((_) {
            if (!firstEmission.isCompleted) firstEmission.complete();
          });
          await firstEmission.future;
          await subscription.cancel();
          now += 901;
          final queued = repository.syncMyFollowers();
          if (boundary == 'switch owner') {
            when(() => client.publicKey).thenReturn(otherOwner);
          } else {
            await repository.stopFollowerWrites(owner);
          }
          response.complete([contact(second, 100)]);
          await queued;
          expect(dao.rows, {
            owner: {stale: 50},
          });
          expect(dao.replacements, 0);
          expect((await MyFollowersSyncState().read(owner)).full, isNull);
          expect((await MyFollowersSyncState().read(otherOwner)).full, isNull);
        },
      );
    }

    test(
      'other users follower lists use the ordinary relay query',
      () async {
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) async => [contact(first, 100)]);
        final followers = await repository.getFollowers(otherOwner);
        expect(followers, [first]);
        final filters =
            verify(() => client.queryEvents(captureAny())).captured.single
                as List<Filter>;
        expect(filters.single.limit, isNull);
        verifyNever(
          () => client.readEvents(any(), requireAllRelaysSettled: true),
        );
      },
    );

    test(
      'queued picker persistence rejects an account switched during fetch',
      () async {
        await stamp(incremental: now - 901);
        final started = Completer<void>();
        final response = Completer<List<Event>>();
        when(() => client.queryEvents(any())).thenAnswer((_) {
          started.complete();
          return response.future;
        });
        final sync = repository.syncMyFollowers();
        await started.future;
        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getFollowers(pubkey: owner, limit: 5000)).thenAnswer(
          (_) async => PaginatedPubkeys(pubkeys: [first], total: 1),
        );
        when(
          () => client.readEvents(any(), requireAllRelaysSettled: true),
        ).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            confirmedExhaustive: true,
          ),
        );
        final emissions = <List<String>>[];
        final stream = repository.streamMyFollowers().forEach(emissions.add);
        await pumpEventQueue();
        expect(emissions, [
          [first],
        ]);
        when(() => client.publicKey).thenReturn(otherOwner);
        response.complete([contact(second, now)]);
        await sync;
        await stream;
        expect(dao.rows, isEmpty);
        expect((await MyFollowersSyncState().read(otherOwner)).full, isNull);
        expect(repository.relationshipTo(first), FollowRelationship.none);
      },
    );

    for (final fullPath in ['get', 'stream']) {
      test(
        '$fullPath orders partial full persistence before an eligible incremental',
        () async {
          dao.rows[owner] = {first: 100};
          await stamp(incremental: now - 901);
          final started = Completer<void>();
          final response = Completer<QueryResult>();
          when(
            () => client.readEvents(any(), requireAllRelaysSettled: true),
          ).thenAnswer((call) async {
            final filter =
                (call.positionalArguments.single as List<Filter>).single;
            if (filter.since != null) {
              return QueryResult(
                events: [contact(second, now)],
                endedBy: QueryEnd.complete,
              );
            }
            started.complete();
            return response.future;
          });
          final full = fullPath == 'get'
              ? repository.getMyFollowers()
              : repository.streamMyFollowers().toList();
          await started.future;
          verify(
            () => client.readEvents(any(), requireAllRelaysSettled: true),
          ).called(1);
          now += 901;
          final incremental = repository.syncMyFollowers();
          await pumpEventQueue();
          // The incremental fetch must not overlap an older full snapshot.
          verifyNever(
            () => client.readEvents(any(), requireAllRelaysSettled: true),
          );
          response.complete(
            QueryResult(
              events: [contact(first, 100)],
              endedBy: QueryEnd.deadline,
            ),
          );
          await full;
          await incremental;
          verify(
            () => client.readEvents(any(), requireAllRelaysSettled: true),
          ).called(1);
          expect(dao.rows[owner], {first: 100, second: now});
          expect(
            (await SharedPreferences.getInstance()).getInt(
              'my_followers_incremental_sync_$owner',
            ),
            now,
          );
        },
      );
    }

    for (final completedEmpty in [false, true]) {
      test(
        'durable ${completedEmpty ? "empty" : "populated"} snapshot outranks older CacheSync before live network',
        () async {
          final cacheDao = FakeCacheDao();
          await CacheSync.init(dao: cacheDao);
          await cacheDao.write(
            key: '$owner:my_followers',
            payload: FollowersSnapshot(pubkeys: [stale], count: 12).toJson(),
          );
          dao.rows[owner] = completedEmpty ? {} : {first: 100};
          if (completedEmpty) await stamp();
          final stats = _MockStatsDao();
          when(() => stats.getStatsRaw(owner)).thenAnswer(
            (_) async => ProfileStatRow(
              pubkey: owner,
              followerCount: 99,
              cachedAt: DateTime.now(),
            ),
          );
          when(
            () => stats.upsertStats(
              pubkey: any(named: 'pubkey'),
              followerCount: any(named: 'followerCount'),
              followingCount: any(named: 'followingCount'),
            ),
          ).thenAnswer((_) async {});
          await repository.dispose();
          repository = build(statsDao: stats);
          final started = Completer<void>();
          final response = Completer<List<Event>>();
          when(() => client.queryEvents(any())).thenAnswer((_) {
            if (!started.isCompleted) started.complete();
            return response.future;
          });
          final results = <CacheResult<FollowersSnapshot>>[];
          final done = Completer<void>();
          final subscription = repository.watchMyFollowersCached().listen(
            results.add,
            onDone: done.complete,
          );
          await started.future;
          await pumpEventQueue();
          expect(results, hasLength(1));
          expect(results.single.isStale, isTrue);
          expect(
            results.single.data.pubkeys,
            completedEmpty ? isEmpty : [first],
          );
          expect(
            results.single.data.count,
            99,
            reason:
                'authoritative baseline is independent of relationship rows and older cache',
          );
          response.complete([contact(second, 200)]);
          await done.future;
          expect(results, hasLength(2));
          expect(results.last.isLive, isTrue);
          expect(results.last.data.pubkeys, [second]);
          await subscription.cancel();
        },
      );
    }

    test('durable rows do not invent an authoritative count', () async {
      await CacheSync.init(dao: FakeCacheDao());
      dao.rows[owner] = {first: 100};
      final snapshot = await repository.watchMyFollowersCached().first;
      expect(snapshot.isStale, isTrue);
      expect(snapshot.data.pubkeys, [first]);
      expect(snapshot.data.count, 0);
    });

    group('watchMyFollowersCached network failure', () {
      const timeout = FunnelcakeTimeoutException(
        'https://api.example/followers',
      );
      late Completer<void> started;
      late Completer<PaginatedPubkeys> response;

      setUp(() async {
        await CacheSync.init(dao: FakeCacheDao());
        started = Completer<void>();
        response = Completer<PaginatedPubkeys>();
        when(() => api.isAvailable).thenReturn(true);
        // The same outage fails the count request, which falls back to relays.
        when(() => api.getSocialCounts(owner)).thenThrow(timeout);
        when(() => api.getFollowers(pubkey: owner, limit: 5000)).thenAnswer((
          _,
        ) {
          started.complete();
          return response.future;
        });
        // No relay finds a follower, so the REST timeout fails the fetch.
        when(() => client.queryEvents(any())).thenAnswer((_) async => []);
      });

      test('reaches a listener that is still subscribed', () async {
        final emitted = expectLater(
          repository.watchMyFollowersCached(),
          emitsInOrder([emitsError(timeout), emitsDone]),
        );
        await started.future;
        response.completeError(timeout);
        await emitted;
      });

      test('is not raised through cancel once the listener has left', () async {
        final subscription = repository.watchMyFollowersCached().listen(null);
        await started.future;
        // Emitter.onEach drops this future, so an error delivered through it
        // has no handler and reaches the app zone as an uncaught error.
        final canceled = subscription.cancel();
        response.completeError(timeout);
        await expectLater(canceled, completes);
      });
    });

    group('watchMyFollowerSummary', () {
      setUp(() {
        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getFollowing(pubkey: owner)).thenAnswer(
          (_) async => PaginatedPubkeys(pubkeys: [second]),
        );
        when(() => api.getSocialCounts(owner)).thenAnswer(
          (_) async => SocialCounts(
            pubkey: owner,
            followerCount: 1200,
            followingCount: 250,
          ),
        );
      });

      test('remounting the header never fetches follower lists', () async {
        dao.rows[owner] = {first: 100};
        await repository.initialize();
        for (var mount = 0; mount < 2; mount++) {
          final summary = await repository.watchMyFollowerSummary(owner).first;
          expect(summary.count, 1200);
          expect(summary.pubkeys, [first]);
        }

        verify(() => api.getSocialCounts(owner)).called(1);
        verifyNever(() => api.getFollowers(pubkey: owner, limit: 5000));
        verifyNever(() => client.queryEvents(any()));
      });

      test('picks up local followers hydrated after the count', () async {
        final results = <FollowersSnapshot>[];
        final subscription = repository
            .watchMyFollowerSummary(owner)
            .listen(results.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();
        expect(results.single.pubkeys, isEmpty);
        dao.rows[owner] = {first: 100};
        await repository.initialize();
        await pumpEventQueue();
        expect(results.last.pubkeys, [first]);
        expect(results.last.count, 1200);
      });

      test('drops an outstanding count when the account switches', () async {
        final pending = Completer<SocialCounts>();
        when(
          () => api.getSocialCounts(owner),
        ).thenAnswer((_) => pending.future);
        final result = repository.watchMyFollowerSummary(owner).toList();
        await pumpEventQueue();
        verify(() => api.getSocialCounts(owner)).called(1);
        when(() => client.publicKey).thenReturn(otherOwner);
        pending.complete(
          SocialCounts(pubkey: owner, followerCount: 123, followingCount: 1),
        );
        expect(await result, isEmpty);
      });

      SocialCounts socialCounts(int followers, {int following = 250}) =>
          SocialCounts(
            pubkey: owner,
            followerCount: followers,
            followingCount: following,
          );

      List<FollowersSnapshot> watchSummary() {
        final results = <FollowersSnapshot>[];
        final subscription = repository
            .watchMyFollowerSummary(owner)
            .listen(results.add);
        addTearDown(subscription.cancel);
        return results;
      }

      test('follows a newer count and keeps it during a reload', () async {
        var clock = DateTime(2026);
        await repository.dispose();
        repository = build(clock: () => clock);
        final results = watchSummary();
        await pumpEventQueue();
        expect(results.single.count, 1200);

        // Past the lifetime of a cached count, so each call asks again.
        clock = clock.add(const Duration(minutes: 1));
        when(
          () => api.getSocialCounts(owner),
        ).thenAnswer((_) async => socialCounts(1250));
        await repository.getFollowerStats(owner);
        await pumpEventQueue();
        expect(results.last.count, 1250);

        clock = clock.add(const Duration(minutes: 1));
        when(
          () => api.getSocialCounts(owner),
        ).thenAnswer((_) => Completer<SocialCounts>().future);
        unawaited(repository.getFollowerStats(owner));
        dao.rows[owner] = {first: 100};
        await repository.initialize();
        await pumpEventQueue();
        expect(results.last.pubkeys, [first]);
        expect(results.last.count, 1250);
      });

      for (final following in [0, 12]) {
        test('shows a zero at once when following $following', () async {
          var clock = DateTime(2026);
          await repository.dispose();
          repository = build(clock: () => clock);
          when(
            () => api.getSocialCounts(owner),
          ).thenAnswer((_) async => socialCounts(0, following: following));
          final firstOpen = watchSummary();
          await pumpEventQueue();
          expect(firstOpen.single.count, 0);

          clock = clock.add(const Duration(minutes: 1));
          final answer = Completer<SocialCounts>();
          when(
            () => api.getSocialCounts(owner),
          ).thenAnswer((_) => answer.future);
          final secondOpen = watchSummary();
          await pumpEventQueue();
          expect(secondOpen.single.count, 0);

          answer.complete(socialCounts(1200));
          await pumpEventQueue();
          expect(secondOpen.last.count, 1200);
        });
      }

      test('keeps a known count when a later lookup finds nobody', () async {
        var clock = DateTime(2026);
        await repository.dispose();
        repository = build(clock: () => clock);
        final results = watchSummary();
        await pumpEventQueue();
        expect(results.single.count, 1200);

        clock = clock.add(const Duration(minutes: 1));
        when(
          () => api.getSocialCounts(owner),
        ).thenAnswer((_) async => socialCounts(0, following: 0));
        await repository.getFollowerStats(owner);
        await pumpEventQueue();
        expect(results.last.count, 1200);
      });

      test('waits for the answer once a count was known', () async {
        var clock = DateTime(2026);
        await repository.dispose();
        repository = build(clock: () => clock);
        when(
          () => api.getSocialCounts(owner),
        ).thenAnswer((_) async => socialCounts(0, following: 0));
        watchSummary();
        await pumpEventQueue();
        when(
          () => api.getSocialCounts(owner),
        ).thenAnswer((_) async => socialCounts(1200));
        await repository.getFollowerStats(owner);

        // The stored count may be newer, so neither the zero nor the 1200 is
        // shown again before the answer.
        clock = clock.add(const Duration(minutes: 1));
        final answer = Completer<SocialCounts>();
        when(
          () => api.getSocialCounts(owner),
        ).thenAnswer((_) => answer.future);
        final reopened = watchSummary();
        await pumpEventQueue();
        expect(reopened, isEmpty);

        answer.complete(socialCounts(1250));
        await pumpEventQueue();
        expect(reopened.single.count, 1250);
      });

      test("never shows another account's zero", () async {
        when(() => api.getSocialCounts(otherOwner)).thenAnswer(
          (_) async => SocialCounts(
            pubkey: otherOwner,
            followerCount: 0,
            followingCount: 0,
          ),
        );
        await repository.getFollowerStats(otherOwner);
        when(() => api.getSocialCounts(owner)).thenThrow(
          const FunnelcakeTimeoutException('https://api.example/social'),
        );

        final results = watchSummary();
        await pumpEventQueue();

        expect(results, isEmpty);
      });

      for (final followers in [0, 1200]) {
        test('reports nothing until $followers followers are known', () async {
          when(() => api.getSocialCounts(owner)).thenThrow(
            const FunnelcakeTimeoutException('https://api.example/social'),
          );
          final results = watchSummary();
          await pumpEventQueue();
          expect(results, isEmpty);

          when(
            () => api.getSocialCounts(owner),
          ).thenAnswer((_) async => socialCounts(followers, following: 0));
          await repository.getFollowerStats(owner);
          await pumpEventQueue();
          expect(results.single.count, followers);
        });
      }

      test('loads once the signer resolves a key not cached yet', () async {
        when(() => client.publicKey).thenReturn('');
        when(() => client.hasKeys).thenReturn(false);
        when(() => client.resolvePublicKey()).thenAnswer((_) async {
          when(() => client.publicKey).thenReturn(owner);
          when(() => client.hasKeys).thenReturn(true);
          return owner;
        });

        final results = watchSummary();
        await pumpEventQueue();

        expect(results.single.count, 1200);
      });
    });

    group('watchMyFollowersCached while the indexers answer', () {
      late Completer<void> indexersAnswer;

      setUp(() async {
        await CacheSync.init(dao: FakeCacheDao());
        indexersAnswer = Completer<void>();
        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getSocialCounts(owner)).thenAnswer(
          (_) async => SocialCounts(
            pubkey: owner,
            followerCount: 2,
            followingCount: 3,
          ),
        );
        when(
          () => api.getFollowers(pubkey: owner, limit: 5000),
        ).thenAnswer((_) async => PaginatedPubkeys(pubkeys: [first]));
        await repository.dispose();
        repository = build(
          indexers: ['wss://slow.example'],
          relayFactory: (url, status) =>
              _SlowFollowerIndexer(url, status, second, indexersAnswer.future),
          indexerTimeout: const Duration(seconds: 5),
        );
      });

      test('shows the REST followers live, then adds the indexers', () async {
        final results = <CacheResult<FollowersSnapshot>>[];
        final done = repository
            .watchMyFollowersCached()
            .listen(results.add)
            .asFuture<void>();
        await pumpEventQueue();
        expect(results, hasLength(1));
        expect(results.single.isLive, isTrue);
        expect(results.single.data.pubkeys, [first]);
        expect(results.single.data.datedCount, 1);
        expect(dao.rows[owner], isNull);

        indexersAnswer.complete();
        await done;

        expect(results.last.isLive, isTrue);
        expect(results.last.data.pubkeys, [second, first]);
        expect(results.last.data.count, 2);
        expect(dao.rows[owner], {first: null, second: 100});
      });

      test(
        'adds followers new to the REST list above the stored ones',
        () async {
          dao.rows[owner] = {second: 100};
          final results = <CacheResult<FollowersSnapshot>>[];
          final done = repository
              .watchMyFollowersCached()
              .listen(results.add)
              .asFuture<void>();
          await pumpEventQueue();
          expect(results, hasLength(2));
          expect(results.first.isLive, isFalse);
          expect(results.first.data.pubkeys, [second]);
          expect(results.last.isLive, isTrue);
          expect(results.last.data.pubkeys, [first, second]);
          // The service lists followers newest first, so the added one joins
          // the dated prefix ahead of the stored one.
          expect(results.last.data.datedCount, 2);

          indexersAnswer.complete();
          await done;

          expect(results.last.data.pubkeys, [second, first]);
        },
      );

      test(
        'skips the REST followers when the relays answer while the count '
        'is still loading',
        () async {
          final countAnswer = Completer<SocialCounts>();
          when(
            () => api.getSocialCounts(owner),
          ).thenAnswer((_) => countAnswer.future);

          final results = <CacheResult<FollowersSnapshot>>[];
          final done = repository
              .watchMyFollowersCached()
              .listen(results.add)
              .asFuture<void>();
          indexersAnswer.complete();
          await pumpEventQueue();
          expect(results, isEmpty);

          countAnswer.complete(
            SocialCounts(pubkey: owner, followerCount: 2, followingCount: 3),
          );
          await done;

          expect(results, hasLength(1));
          expect(results.single.data.pubkeys, [second, first]);
        },
      );

      test('stores what the indexers add after the listener left', () async {
        final early = await repository.watchMyFollowersCached().first;
        expect(early.data.pubkeys, [first]);

        indexersAnswer.complete();
        await pumpEventQueue();

        expect(dao.rows[owner], {first: null, second: 100});
      });

      test(
        'keeps durable followers visible instead of shrinking to the early '
        'REST list',
        () async {
          dao.rows[owner] = {first: null, second: 100};

          final results = <CacheResult<FollowersSnapshot>>[];
          final done = repository
              .watchMyFollowersCached()
              .listen(results.add)
              .asFuture<void>();
          await pumpEventQueue();

          expect(results, hasLength(2));
          expect(results.first.isLive, isFalse);
          expect(results.first.data.pubkeys, [second, first]);
          // The early REST list knows only `first`; the stored rows stay.
          expect(results.last.isLive, isTrue);
          expect(results.last.data.pubkeys, [second, first]);

          indexersAnswer.complete();
          await done;

          expect(results, hasLength(3));
          expect(results.last.isLive, isTrue);
          expect(results.last.data.pubkeys, [second, first]);
          expect(results.last.data.count, 2);
        },
      );
    });

    group('watchMyFollowersCached mid-fetch boundary', () {
      Future<List<CacheResult<FollowersSnapshot>>> resultsAcross(
        Future<void> Function() midFetch,
      ) async {
        await CacheSync.init(dao: FakeCacheDao());
        final started = Completer<void>();
        final response = Completer<List<Event>>();
        when(() => client.queryEvents(any())).thenAnswer((_) {
          if (!started.isCompleted) started.complete();
          return response.future;
        });
        final results = <CacheResult<FollowersSnapshot>>[];
        final done = Completer<void>();
        repository.watchMyFollowersCached().listen(
          results.add,
          onDone: done.complete,
        );
        await started.future;
        await midFetch();
        response.complete([contact(second, 200)]);
        await done.future;
        return results;
      }

      test('emits the live result when nothing changes', () async {
        final results = await resultsAcross(() async {});
        expect(results.single.isLive, isTrue);
        expect(results.single.data.pubkeys, [second]);
      });

      test('drops the live result once the account switches', () async {
        final results = await resultsAcross(() async {
          when(() => client.publicKey).thenReturn(otherOwner);
        });
        expect(results, isEmpty);
      });

      test('drops the live result once the repository is disposed', () async {
        final results = await resultsAcross(repository.dispose);
        expect(results, isEmpty);
      });
    });

    test('partial source failure merges instead of replacing', () async {
      dao.rows[owner] = {stale: 50};
      when(() => api.isAvailable).thenReturn(true);
      when(
        () => api.getFollowers(pubkey: owner, limit: 5000),
      ).thenAnswer((_) async => PaginatedPubkeys(pubkeys: [first, second]));
      when(
        () => client.queryEvents(any()),
      ).thenThrow(StateError('relay unavailable'));
      await repository.syncMyFollowers();
      expect(dao.rows[owner], {stale: 50, first: null, second: null});
      expect(dao.replacements, 0);
      expect(repository.relationshipTo(stale), FollowRelationship.followsYou);
    });
    for (final outcome in [
      (end: QueryEnd.deadline, capped: false),
      (end: QueryEnd.complete, capped: true),
    ]) {
      test('incomplete incremental ${outcome.end} capped=${outcome.capped} '
          'retains its window for the next attempt', () async {
        final oldWatermark = now - 4000;
        final missedAt = now - 2000;
        dao.rows[owner] = {stale: oldWatermark};
        await stamp(incremental: now - 901);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('my_followers_watermark_$owner', oldWatermark);
        final filters = <Filter>[];
        Future<List<Event>> respond(List<Filter> request) async {
          filters.add(request.single);
          return [
            contact(first, now - 100),
            if (filters.length > 1 && request.single.since! <= missedAt)
              contact(second, missedAt),
          ];
        }

        when(() => client.queryEvents(any())).thenAnswer(
          (call) => respond(call.positionalArguments.single as List<Filter>),
        );
        when(
          () => client.readEvents(any(), requireAllRelaysSettled: true),
        ).thenAnswer((call) async {
          final events = await respond(
            call.positionalArguments.single as List<Filter>,
          );
          return QueryResult(
            events: events,
            endedBy: filters.length == 1 ? outcome.end : QueryEnd.complete,
            possiblyCapped: filters.length == 1 && outcome.capped,
          );
        });
        await repository.syncMyFollowers();
        expect(dao.rows[owner]![first], now - 100);
        final incompleteStamp = prefs.getInt(
          'my_followers_incremental_sync_$owner',
        );
        now += 901;
        await repository.syncMyFollowers();
        expect(dao.rows[owner]![second], missedAt);
        expect(filters[1].since, oldWatermark - 600);
        expect(filters[1].limit, 5000);
        expect(incompleteStamp, now - 901 - 901);
        expect(prefs.getInt('my_followers_watermark_$owner'), now - 100);
      });
    }

    test('partial full seed cannot move the next incremental window', () async {
      final missedAt = now - 2000;
      final filters = <Filter>[];
      Future<List<Event>> respond(List<Filter> request) async {
        filters.add(request.single);
        return [
          contact(first, now - 100),
          if (request.single.since != null && request.single.since! <= missedAt)
            contact(second, missedAt),
        ];
      }

      when(() => client.queryEvents(any())).thenAnswer(
        (call) => respond(call.positionalArguments.single as List<Filter>),
      );
      when(
        () => client.readEvents(any(), requireAllRelaysSettled: true),
      ).thenAnswer((call) async {
        final events = await respond(
          call.positionalArguments.single as List<Filter>,
        );
        return QueryResult(
          events: events,
          endedBy: filters.length == 1 ? QueryEnd.deadline : QueryEnd.complete,
        );
      });
      await repository.syncMyFollowers();
      now += 901;
      await repository.syncMyFollowers();
      expect(filters[1].since, 0);
      expect(dao.rows[owner]![second], missedAt);
      expect((await MyFollowersSyncState().read(owner)).full, isNull);
    });

    test('incremental query uses since = high-water mark minus 600', () async {
      dao.rows[owner] = {first: now - 100};
      await stamp(incremental: now - 901);
      when(
        () => client.queryEvents(any()),
      ).thenAnswer((_) async => [contact(second, now - 50)]);
      await repository.syncMyFollowers();
      final filter =
          (verify(() => client.queryEvents(captureAny())).captured.single
                  as List<Filter>)
              .single;
      expect(filter.since, now - 700);
      expect(filter.p, [owner]);
      expect(filter.kinds, [EventKind.contactList]);
      expect(dao.rows[owner], {first: now - 100, second: now - 50});
      expect(
        (await SharedPreferences.getInstance()).getInt(
          'my_followers_incremental_sync_$owner',
        ),
        now,
      );
    });
    test('high-water mark is clamped to now', () async {
      dao.rows[owner] = {first: now + 86400};
      await stamp(incremental: now - 901);
      await repository.syncMyFollowers();
      final filter =
          (verify(() => client.queryEvents(captureAny())).captured.single
                  as List<Filter>)
              .single;
      expect(filter.since, now - 600);
    });
    test('reconcile after 7 days removes an unfollower', () async {
      dao.rows[owner] = {first: 100, stale: 50};
      await stamp(full: now - 604801);
      when(
        () => client.queryEvents(any()),
      ).thenAnswer((_) async => [contact(first, 100)]);
      await repository.syncMyFollowers();
      expect(dao.rows[owner], {first: 100});
      expect(repository.relationshipTo(stale), FollowRelationship.none);
    });
    test('no sync inside the 15-minute window', () async {
      dao.rows[owner] = {first: 100};
      await stamp(incremental: now - 899);
      await repository.syncMyFollowers();
      verifyNever(() => client.queryEvents(any()));
      expect(dao.rows[owner], {first: 100});
    });
    test('offline does nothing', () async {
      online = false;
      await repository.syncMyFollowers();
      verifyNever(() => client.queryEvents(any()));
      expect(dao.rows, isEmpty);
    });
    test(
      'stamps written while the clock ran ahead do not stall sync',
      () async {
        final ahead = now + const Duration(days: 365).inSeconds;
        await stamp(full: ahead, incremental: ahead);
        await MyFollowersSyncState().stampFullAttempt(owner, ahead);
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) async => [contact(first, 100)]);
        await repository.syncMyFollowers();
        expect(dao.replacements, 1);
        expect(dao.rows[owner], {first: 100});
      },
    );
    test('a signer that cannot publish yet does not block the read', () async {
      canSign = false;
      when(
        () => client.queryEvents(any()),
      ).thenAnswer((_) async => [contact(first, 100)]);
      await repository.syncMyFollowers();
      expect(dao.rows[owner], {first: 100});
    });
    test('no keys does nothing', () async {
      when(() => client.hasKeys).thenReturn(false);
      await repository.syncMyFollowers();
      verifyNever(() => client.queryEvents(any()));
      expect(dao.rows, isEmpty);
    });
    test(
      'concurrent syncMyFollowers calls share one fetch and future',
      () async {
        final response = Completer<List<Event>>();
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) => response.future);
        final one = repository.syncMyFollowers();
        final two = repository.syncMyFollowers();
        expect(identical(one, two), isTrue);
        response.complete([contact(first, 100)]);
        await Future.wait([one, two]);
        verify(() => client.queryEvents(any())).called(1);
        expect(dao.replacements, 1);
      },
    );
    for (final failure in ['read', 'write']) {
      for (final path in ['get', 'stream', 'cached']) {
        test(
          '$path returns live followers despite durable $failure failure',
          () async {
            dao = failure == 'read'
                ? _UnreadableFollowersDao()
                : _UnwritableFollowersDao();
            await repository.dispose();
            repository = build();
            when(
              () => client.queryEvents(any()),
            ).thenAnswer((_) async => [contact(first, 100)]);
            if (path == 'get') {
              expect(await repository.getMyFollowers(), [first]);
            } else if (path == 'stream') {
              expect(await repository.streamMyFollowers().toList(), [
                [first],
              ]);
            } else {
              final cacheDao = FakeCacheDao();
              await CacheSync.init(dao: cacheDao);
              await cacheDao.write(
                key: '$owner:my_followers',
                payload: FollowersSnapshot(pubkeys: [stale], count: 1).toJson(),
              );
              final results = await repository
                  .watchMyFollowersCached()
                  .toList();
              expect(results.first.data.pubkeys, [stale]);
              expect(results.last.isLive, isTrue);
              expect(results.last.data.pubkeys, [first]);
            }
            expect(
              repository.relationshipTo(first),
              FollowRelationship.followsYou,
            );
            expect((await MyFollowersSyncState().read(owner)).full, isNull);
          },
        );
      }
    }

    test(
      'indexer advertises a smaller cap so EOSE cannot prune known rows',
      () async {
        dao.rows[owner] = {stale: 50};
        await repository.dispose();
        late _CappedFollowerIndexer indexer;
        repository = build(
          indexers: ['wss://capped.example'],
          relayFactory: (url, status) =>
              indexer = _CappedFollowerIndexer(url, status, first),
        );
        await repository.syncMyFollowers();
        final request = indexer.request;
        expect((request[2] as Map<String, dynamic>)['limit'], 500);
        expect(dao.rows[owner], {stale: 50, first: 100});
        expect(dao.replacements, 0);
        expect((await MyFollowersSyncState().read(owner)).full, isNull);
      },
    );

    test('late advertised indexer cap cannot prune stored followers', () async {
      dao.rows[owner] = {stale: 50};
      await repository.dispose();
      late _DelayedCapIndexer indexer;
      repository = build(
        indexers: ['wss://capped.example'],
        relayFactory: (url, status) =>
            indexer = _DelayedCapIndexer(url, status, first),
      );
      final sync = repository.syncMyFollowers();
      await pumpEventQueue();
      expect(dao.replacements, 0);
      indexer.delayedInfo.complete();
      await sync;
      expect(indexer.infoRequested.isCompleted, isTrue);
      expect(dao.rows[owner], {stale: 50, first: 100});
      expect(dao.replacements, 0);
    });

    test('stalled indexer information keeps the response merge-only', () async {
      dao.rows[owner] = {stale: 50};
      await repository.dispose();
      repository = build(
        indexers: ['wss://delayed.example'],
        relayFactory: (url, status) => _DelayedCapIndexer(url, status, first),
      );
      await repository.syncMyFollowers();
      expect(dao.rows[owner], {stale: 50, first: 100});
      expect(dao.replacements, 0);
      expect((await MyFollowersSyncState().read(owner)).full, isNull);
    });

    test('missing indexer information keeps the response merge-only', () async {
      dao.rows[owner] = {stale: 50};
      await repository.dispose();
      repository = build(
        indexers: ['wss://unadvertised.example'],
        relayFactory: (url, status) => _MissingInfoIndexer(url, status, first),
      );
      await repository.syncMyFollowers();
      expect(dao.rows[owner], {stale: 50, first: 100});
      expect(dao.replacements, 0);
      expect((await MyFollowersSyncState().read(owner)).full, isNull);
    });

    test(
      'indexer EOSE at the requested limit remains merge-only without NIP-11',
      () async {
        dao.rows[owner] = {stale: 50};
        await repository.dispose();
        repository = build(
          indexers: ['wss://capped.example'],
          relayFactory: (url, status) => _CappedFollowerIndexer(
            url,
            status,
            first,
            count: 500,
            maxLimit: null,
          ),
        );
        await repository.syncMyFollowers();
        expect(dao.rows[owner], hasLength(501));
        expect(dao.rows[owner]![stale], 50);
        expect(dao.replacements, 0);
        expect((await MyFollowersSyncState().read(owner)).full, isNull);
      },
    );

    test(
      'partial storage fallback keeps earlier in-memory followers',
      () async {
        final flakyDao = _FlakyFollowersDao();
        dao = flakyDao;
        await repository.dispose();
        repository = build();
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) async => [contact(first, 100)]);
        await repository.getMyFollowers();
        final completedAt = now;
        now += 901;
        flakyDao.failReads = true;
        when(
          () => client.readEvents(any(), requireAllRelaysSettled: true),
        ).thenAnswer(
          (_) async => QueryResult(
            events: [contact(second, 200)],
            endedBy: QueryEnd.deadline,
          ),
        );
        expect(await repository.getMyFollowers(), [second]);
        expect(repository.relationshipTo(first), FollowRelationship.followsYou);
        expect(
          repository.relationshipTo(second),
          FollowRelationship.followsYou,
        );
        expect((await MyFollowersSyncState().read(owner)).full, completedAt);
      },
    );

    test(
      'failed persistence cannot cache followers into a switched account',
      () async {
        final failingDao = _UnwritableFollowersDao()
          ..beforeFailure = () =>
              when(() => client.publicKey).thenReturn(otherOwner);
        dao = failingDao;
        await repository.dispose();
        repository = build();
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) async => [contact(first, 100)]);
        expect(await repository.getMyFollowers(), [first]);
        expect(repository.relationshipTo(first), FollowRelationship.none);
        expect((await MyFollowersSyncState().read(owner)).full, isNull);
        expect((await MyFollowersSyncState().read(otherOwner)).full, isNull);
      },
    );

    test('getMyFollowers persists to the table', () async {
      when(
        () => client.queryEvents(any()),
      ).thenAnswer((_) async => [contact(first, 100)]);
      expect(await repository.getMyFollowers(), [first]);
      expect(dao.rows[owner], {first: 100});
    });
    test(
      'getMyFollowers preserves stored rows after partial failure',
      () async {
        dao.rows[owner] = {stale: 50};
        when(() => api.isAvailable).thenReturn(true);
        when(
          () => api.getFollowers(pubkey: owner, limit: 5000),
        ).thenAnswer((_) async => throw StateError('api unavailable'));
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) async => [contact(first, 100)]);
        await repository.getMyFollowers();
        expect(dao.rows[owner], {stale: 50, first: 100});
      },
    );
    test('streamMyFollowers persists the completed union', () async {
      when(
        () => client.queryEvents(any()),
      ).thenAnswer((_) async => [contact(first, 100)]);
      await repository.streamMyFollowers().drain<void>();
      expect(dao.rows[owner], {first: 100});
    });
    test('relay timeout preserves stored rows', () {
      fakeAsync((async) {
        dao.rows[owner] = {stale: 50};
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) => Completer<List<Event>>().future);
        var done = false;
        unawaited(repository.syncMyFollowers().then((_) => done = true));
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 9))
          ..flushMicrotasks();
        expect(done, isTrue);
        expect(dao.rows[owner], {stale: 50});
        expect(dao.replacements, 0);
      });
    });
    test(
      'indexer partial timeout preserves stored rows and useful new rows',
      () async {
        dao.rows[owner] = {stale: 50};
        await repository.dispose();
        repository = build(
          indexers: ['wss://relay.example.com'],
          relayFactory: (url, status) => _PartialRelay(url, status, first),
        );
        await repository.syncMyFollowers();
        expect(dao.rows[owner], {stale: 50, first: 100});
        expect(dao.replacements, 0);
      },
    );
    test(
      'account switch during fetch does not persist or expose old followers',
      () async {
        final response = Completer<List<Event>>();
        final started = Completer<void>();
        when(() => client.queryEvents(any())).thenAnswer((_) {
          started.complete();
          return response.future;
        });
        final sync = repository.syncMyFollowers();
        await started.future;
        when(() => client.publicKey).thenReturn(otherOwner);
        response.complete([contact(first, 100)]);
        await sync;
        expect(dao.rows, isEmpty);
        expect(repository.relationshipTo(first), FollowRelationship.none);
      },
    );
    test(
      'stopping follower writes drains storage before owner cleanup',
      () async {
        final delayed = _DelayedWriteFollowersDao();
        dao = delayed;
        await repository.dispose();
        repository = build();
        when(() => client.queryEvents(any())).thenAnswer(
          (_) async => [contact(first, 100)],
        );
        final sync = repository.syncMyFollowers();
        await delayed.started.future;
        var stopped = false;
        final stop = repository
            .stopFollowerWrites(owner)
            .then((_) => stopped = true);
        await Future<void>.value();
        expect(stopped, isFalse);
        delayed.release.complete();
        await stop;
        dao.rows.remove(owner);
        await MyFollowersSyncState().clear(owner);
        await sync;
        expect(dao.rows[owner], isNull);
        expect((await MyFollowersSyncState().read(owner)).full, isNull);
        await repository.syncMyFollowers();
        verify(() => client.queryEvents(any())).called(1);
      },
    );

    test(
      'an owner stopped before the client key cache filled stays stopped '
      'once it fills',
      () async {
        // Account cleanup stops the departing owner while the old client may
        // not have refreshed its key yet.
        when(() => client.publicKey).thenReturn('');
        when(() => client.hasKeys).thenReturn(false);
        await repository.stopFollowerWrites(owner);
        when(() => client.publicKey).thenReturn(owner);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.queryEvents(any())).thenAnswer(
          (_) async => [contact(first, 100)],
        );

        await repository.syncMyFollowers();

        expect(dao.rows[owner], isNull);
        final state = await MyFollowersSyncState().read(owner);
        expect(state.fullAttempt, isNull);
        expect(state.full, isNull);
      },
    );

    test(
      'a picker waiting on the owner key when its owner is stopped '
      'persists nothing for that owner',
      () async {
        final resolved = Completer<String?>();
        when(() => client.publicKey).thenReturn('');
        when(() => client.hasKeys).thenReturn(false);
        when(
          () => client.resolvePublicKey(),
        ).thenAnswer((_) => resolved.future);
        when(() => client.queryEvents(any())).thenAnswer(
          (_) async => [contact(first, 100)],
        );
        final collected = repository.streamMyFollowers().toList();
        await pumpEventQueue();

        await repository.stopFollowerWrites(owner);
        when(() => client.publicKey).thenReturn(owner);
        when(() => client.hasKeys).thenReturn(true);
        resolved.complete(owner);
        await collected;

        expect(dao.rows[owner], isNull);
        final state = await MyFollowersSyncState().read(owner);
        expect(state.fullAttempt, isNull);
        expect(state.full, isNull);
      },
    );

    test(
      'removing an inactive owner does not stop the active follower sync',
      () async {
        await repository.stopFollowerWrites(otherOwner);
        when(() => client.queryEvents(any())).thenAnswer(
          (_) async => [contact(first, 100)],
        );
        await repository.syncMyFollowers();
        expect(dao.rows[owner], {first: 100});
        expect((await MyFollowersSyncState().read(owner)).full, now);
      },
    );

    test('dispose during fetch does not persist followers', () async {
      final response = Completer<List<Event>>();
      final started = Completer<void>();
      when(() => client.queryEvents(any())).thenAnswer((_) {
        started.complete();
        return response.future;
      });
      final sync = repository.syncMyFollowers();
      await started.future;
      await repository.dispose();
      response.complete([contact(first, 100)]);
      await sync;
      expect(dao.rows, isEmpty);
    });
    test('stream partial failure preserves known followers', () async {
      dao.rows[owner] = {stale: 50};
      when(() => api.isAvailable).thenReturn(true);
      when(
        () => api.getFollowers(pubkey: owner, limit: 5000),
      ).thenAnswer((_) async => throw StateError('api unavailable'));
      when(
        () => client.queryEvents(any()),
      ).thenAnswer((_) async => [contact(first, 100)]);
      await repository.streamMyFollowers().drain<void>();
      expect(dao.rows[owner], {stale: 50, first: 100});
      expect(repository.relationshipTo(stale), FollowRelationship.followsYou);
    });

    test(
      'incremental undated rows start at zero and demote future events',
      () async {
        dao.rows[owner] = {first: null};
        await stamp(incremental: now - 901);
        when(() => client.queryEvents(any())).thenAnswer(
          (_) async => [
            contact(second, now + 86400),
          ],
        );
        await repository.syncMyFollowers();
        final filter =
            (verify(() => client.queryEvents(captureAny())).captured.single
                    as List<Filter>)
                .single;
        expect(filter.since, 0);
        expect(dao.rows[owner], {first: null, second: null});
      },
    );

    test(
      'failed incremental sync retries after the attempt throttle',
      () async {
        dao.rows[owner] = {first: 100};
        await stamp(incremental: now - 901);
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) async => throw StateError('offline'));
        await expectLater(repository.syncMyFollowers(), throwsStateError);
        expect(
          (await SharedPreferences.getInstance()).getInt(
            'my_followers_incremental_sync_$owner',
          ),
          now - 901,
        );
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) async => [contact(second, 200)]);
        await repository.syncMyFollowers();
        expect(dao.rows[owner], {first: 100});
        now += 901;
        await repository.syncMyFollowers();
        expect(dao.rows[owner], {first: 100, second: 200});
      },
    );

    test('sync without a DAO or with an empty owner does nothing', () async {
      await repository.dispose();
      repository = build(withDao: false);
      await repository.syncMyFollowers();
      await repository.dispose();
      repository = build();
      when(() => client.publicKey).thenReturn('');
      await repository.syncMyFollowers();
      verifyNever(() => client.queryEvents(any()));
      expect(dao.rows, isEmpty);
    });

    test(
      'cached follower relationships are isolated after an account change',
      () async {
        when(
          () => client.queryEvents(any()),
        ).thenAnswer((_) async => [contact(first, 100)]);
        await repository.getMyFollowers();
        expect(repository.relationshipTo(first), FollowRelationship.followsYou);
        when(() => client.publicKey).thenReturn(otherOwner);
        expect(repository.relationshipTo(first), FollowRelationship.none);
        when(() => client.queryEvents(any())).thenAnswer((_) async => []);
        final snapshots = await repository.watchMyFollowers().toList();
        expect(snapshots, hasLength(1));
        expect(snapshots.single.pubkeys, isEmpty);
        expect(dao.rows[owner], {first: 100});
        expect(dao.rows[otherOwner], isEmpty);
      },
    );
    group('production SDK relay completion contract', () {
      late Nostr sdk;
      late _FollowerContractRelay relay;
      late Event followerEvent;
      late List<QueryResult> outcomes;
      late List<Filter> sentFilters;

      setUp(() async {
        sdk = Nostr(
          LocalNostrSigner('1' * 64),
          const [],
          (url) => RelayBase(url, RelayStatus(url)),
        );
        relay = _FollowerContractRelay();
        expect(await sdk.relayPool.add(relay), isTrue);
        final author = await sdk.ensurePublicKey();
        followerEvent = (await sdk.nostrSigner.signEvent(
          contact(author, 100),
        ))!;
        outcomes = [];
        sentFilters = [];
        when(
          () => client.readEvents(any(), requireAllRelaysSettled: true),
        ).thenAnswer((call) async {
          final filters = call.positionalArguments.single as List<Filter>;
          sentFilters.addAll(filters);
          relay.nextRequest = Completer<String>();
          final pending = sdk.readEvents(
            filters.map((filter) => filter.toJson()).toList(),
            requireAllRelaysSettled: true,
          );
          final id = await relay.nextRequest.future;
          await relay.deliver(['EVENT', id, followerEvent.toJson()]);
          // Ordinary EOSE: no NIP-67 finish hint.
          await relay.deliver(['EOSE', id]);
          final result = await pending;
          outcomes.add(result);
          return result;
        });
      });
      tearDown(() => sdk.close());

      test(
        'nonempty EOSE without NIP-11 completes bounded full reconciliation',
        () async {
          // Exercise the real merger with all three source adapters active.
          await repository.dispose();
          var indexerConnections = 0;
          repository = build(
            indexers: ['wss://indexer.example'],
            relayFactory: (url, status) {
              indexerConnections++;
              return _CompleteFollowerIndexer(url, status, second);
            },
          );
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getFollowers(pubkey: owner, limit: 5000)).thenAnswer(
            (_) async => PaginatedPubkeys(pubkeys: [first], total: 1),
          );
          dao.rows[owner] = {stale: 50};
          expect(relay.info, isNull);
          await repository.syncMyFollowers();
          expect(outcomes.single.endedBy, QueryEnd.complete);
          expect(outcomes.single.confirmedExhaustive, isFalse);
          expect(outcomes.single.possiblyCapped, isFalse);
          expect(sentFilters.single.limit, 5000);
          expect(dao.rows[owner], {
            first: null,
            second: 100,
            followerEvent.pubkey: 100,
          });
          expect(dao.replacements, 1);
          final checkpoint = await MyFollowersSyncState().read(owner);
          expect(checkpoint.full, now);
          expect(checkpoint.incremental, now);
          await repository.syncMyFollowers();
          expect(outcomes, hasLength(1));
          expect(indexerConnections, 1);
          verify(() => api.getFollowers(pubkey: owner, limit: 5000)).called(1);
          expect(dao.replacements, 1);
        },
      );

      test(
        'real capped EOSE merges and retries before claiming full completion',
        () async {
          relay.info = RelayInfo('', '', '', '', const [], '', '', maxLimit: 1);
          dao.rows[owner] = {stale: 50};
          await repository.syncMyFollowers();
          expect(outcomes.single.endedBy, QueryEnd.complete);
          expect(outcomes.single.possiblyCapped, isTrue);
          expect(dao.rows[owner], {stale: 50, followerEvent.pubkey: 100});
          expect(dao.replacements, 0);
          final checkpoint = await MyFollowersSyncState().read(owner);
          expect(checkpoint.full, isNull);
          expect(checkpoint.incremental, isNull);
          expect(checkpoint.attempt, now);
          await repository.syncMyFollowers();
          expect(outcomes, hasLength(1));
          now += 86401;
          await repository.syncMyFollowers();
          expect(outcomes, hasLength(2));
          expect(outcomes.last.possiblyCapped, isTrue);
          expect((await MyFollowersSyncState().read(owner)).full, isNull);
          expect(dao.rows[owner], {stale: 50, followerEvent.pubkey: 100});
          expect(dao.replacements, 0);

          // A later uncapped response can authoritatively remove the old row.
          relay.info = null;
          now += 86401;
          await repository.syncMyFollowers();
          expect(outcomes, hasLength(3));
          expect(outcomes.last.possiblyCapped, isFalse);
          expect(dao.rows[owner], {followerEvent.pubkey: 100});
          expect(dao.replacements, 1);
          expect((await MyFollowersSyncState().read(owner)).full, now);
        },
      );
    });

    for (final outcome in [
      QueryEnd.deadline,
      QueryEnd.settledEarly,
      QueryEnd.socketDropped,
      QueryEnd.relayClosed,
      QueryEnd.noRelay,
      QueryEnd.complete,
    ]) {
      test(
        // The complete case is capped: an uncapped complete read reconciles.
        'returned ${outcome == QueryEnd.complete ? 'capped ' : ''}$outcome '
        'relay outcome preserves known followers',
        () async {
          dao.rows[owner] = {stale: 50};
          final events = outcome == QueryEnd.noRelay
              ? <Event>[]
              : [contact(first, 100), contact(second, 200)];
          when(() => client.queryEvents(any())).thenAnswer((_) async => events);
          when(
            () => client.readEvents(any(), requireAllRelaysSettled: true),
          ).thenAnswer(
            (_) async => QueryResult(
              events: events,
              endedBy: outcome,
              possiblyCapped: outcome == QueryEnd.complete,
            ),
          );
          await repository.syncMyFollowers();
          expect(dao.rows[owner], {
            stale: 50,
            if (events.isNotEmpty) first: 100,
            if (events.isNotEmpty) second: 200,
          });
          expect(dao.replacements, 0);
          verify(
            () => client.readEvents(any(), requireAllRelaysSettled: true),
          ).called(1);
        },
      );
    }

    for (final operation in ['get', 'stream']) {
      test(
        '$operation retains stored followers for a partial relay read',
        () async {
          dao.rows[owner] = {stale: 50};
          final events = [contact(first, 100)];
          when(() => client.queryEvents(any())).thenAnswer((_) async => events);
          when(
            () => client.readEvents(any(), requireAllRelaysSettled: true),
          ).thenAnswer(
            (_) async => QueryResult(
              events: events,
              endedBy: QueryEnd.deadline,
            ),
          );
          if (operation == 'get') {
            expect(await repository.getMyFollowers(), [first]);
          } else {
            expect(await repository.streamMyFollowers().toList(), [
              [first],
            ]);
          }
          expect(dao.rows[owner], {stale: 50, first: 100});
          expect(dao.replacements, 0);
        },
      );
    }

    for (final hasMore in [true, false]) {
      test(
        'API page hasMore=$hasMore preserves followers beyond the page',
        () async {
          dao.rows[owner] = {stale: 50};
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.getFollowers(pubkey: owner, limit: 5000)).thenAnswer(
            (_) async => PaginatedPubkeys(
              pubkeys: [first, second],
              hasMore: hasMore,
              total: hasMore ? 0 : 3,
            ),
          );
          await repository.syncMyFollowers();
          expect(dao.rows[owner], {stale: 50, first: null, second: null});
          expect(dao.replacements, 0);
          verify(() => api.getFollowers(pubkey: owner, limit: 5000)).called(1);
        },
      );
    }
  });
}
