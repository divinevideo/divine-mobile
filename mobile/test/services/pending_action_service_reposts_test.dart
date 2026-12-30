// ABOUTME: Runs the reposts repository on the real offline queue and database,
// ABOUTME: so that a repost the button shows is never lost between them (#10810).

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart' hide Filter;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/pending_action_service.dart';
import 'package:reposts_repository/reposts_repository.dart';

import '../helpers/test_pubkeys.dart';

final String _user = testPubkeyFromSeed(1);
final String _author = testPubkeyFromSeed(2);
final _video = '34236:$_author:queued-repost';

class _MockConnectionStatusService extends Mock
    implements ConnectionStatusService {}

/// One relay, which stores what it is sent and answers from that.
class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    when(() => publicKey).thenReturn(_user);
    when(resolvePublicKey).thenAnswer((_) async => _user);
    when(
      () => subscribe(any(), subscriptionId: any(named: 'subscriptionId')),
    ).thenAnswer((_) => const Stream<Event>.empty());
    when(() => unsubscribe(any())).thenAnswer((_) async {});
    when(
      () => readEvents(
        any(),
        requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        timeout: any(named: 'timeout'),
      ),
    ).thenAnswer(
      (invocation) =>
          _read(invocation.positionalArguments.single as List<Filter>),
    );
    when(
      () => sendGenericRepost(
        addressableId: _video,
        targetKind: any(named: 'targetKind'),
        authorPubkey: _author,
        eventId: any(named: 'eventId'),
      ),
    ).thenAnswer((_) async {
      if (!acceptsReposts) return null;
      addRepost(DateTime.now());
      publishedReposts++;
      final sent = _store.last;
      await publishGate?.future;
      return sent;
    });
    when(() => deleteEvent(any())).thenAnswer((invocation) async {
      onDelete?.call();
      if (!acceptsDeletions) return null;
      final id = invocation.positionalArguments.single as String;
      _store.add(
        Event(_user, EventKind.eventDeletion, [
          ['e', id],
        ], ''),
      );
      return confirmsDeletions ? _store.last : null;
    });
  }

  final List<Event> _store = [];

  /// Whether a read ends with the relay's answer. Without one, the repository
  /// cannot tell whether the video is reposted.
  bool answers = true;

  /// The relay can accept deletions even if it returns no reposts.
  bool listsReposts = true;

  /// Whether a relay takes the reposts it is sent.
  bool acceptsReposts = true;

  /// Whether a deletion's OK reaches this device.
  bool confirmsDeletions = true;

  /// Whether the relay stores the deletion at all.
  bool acceptsDeletions = true;

  /// Runs while the relay is deciding whether to accept the deletion.
  void Function()? onDelete;

  /// Holds every read back until it completes.
  Completer<void>? readGate;

  /// Holds back the answer to a repost that the relay has stored already.
  Completer<void>? publishGate;

  int publishedReposts = 0;

  List<String> get liveReposts => [
    for (final event in _store)
      if (event.kind == EventKind.genericRepost && !_isDeleted(event)) event.id,
  ];

  void addRepost(DateTime createdAt, {String? coordinate}) => _store.add(
    Event(
      _user,
      EventKind.genericRepost,
      [
        ['k', (coordinate ?? _video).split(':').first],
        ['a', coordinate ?? _video],
        ['p', _author],
      ],
      '',
      createdAt: createdAt.millisecondsSinceEpoch ~/ 1000,
    ),
  );

  bool _isDeleted(Event event) => _store.any(
    (other) =>
        other.kind == EventKind.eventDeletion &&
        other.tags.any((tag) => tag[0] == 'e' && tag[1] == event.id),
  );

  int reads = 0;

  Future<QueryResult> _read(List<Filter> filters) async {
    reads++;
    await readGate?.future;
    return QueryResult(
      events: [
        if (answers)
          for (final event in _store)
            if ((listsReposts || event.kind != EventKind.genericRepost) &&
                filters.any((filter) => filter.checkEvent(event)) &&
                !_isDeleted(event))
              event,
      ],
      endedBy: answers ? QueryEnd.complete : QueryEnd.deadline,
      answeredNetworkRelayCount: answers ? 1 : 0,
    );
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(Duration.zero);
  });

  group('PendingActionService with RepostsRepository (#10810)', () {
    late AppDatabase database;
    late _MockNostrClient client;
    late bool isOnline;
    late PendingActionService queue;
    late RepostsRepository repository;

    /// Runs after a replayed repost failed and before the queue tries again.
    Future<void> Function()? onRepostRetry;

    Future<List<PendingActionType>> queued() async => [
      for (final action in await database.pendingActionsDao.getPendingActions(
        _user,
      ))
        action.type,
    ];

    Future<String> repost() => repository.repostVideo(
      addressableId: _video,
      originalAuthorPubkey: _author,
    );

    /// Starts the queue and the repository side by side, as the app does.
    Future<void> startApp() async {
      final connection = _MockConnectionStatusService();
      when(() => connection.isOnline).thenAnswer((_) => isOnline);
      when(
        () => connection.statusStream,
      ).thenAnswer((_) => const Stream<bool>.empty());
      queue = PendingActionService(
        connectionStatusService: connection,
        pendingActionsDao: database.pendingActionsDao,
        userPubkey: _user,
        retryConfig: const PendingActionRetryConfig(
          initialDelay: Duration.zero,
          maxDelay: Duration.zero,
        ),
      );
      final started = queue.initialize();
      repository = RepostsRepository(
        nostrClient: client,
        queuedDeletions: queue.getUnsettledRepostDeletions,
        localStorage: DbRepostsLocalStorage(
          dao: database.personalRepostsDao,
          userPubkey: _user,
        ),
        isOnline: () => isOnline,
        queueOfflineAction:
            ({
              required isRepost,
              required addressableId,
              required originalAuthorPubkey,
              eventId,
              takenBackAt,
            }) => queue.queueAction(
              type: isRepost
                  ? PendingActionType.repost
                  : PendingActionType.unrepost,
              targetId: isRepost ? addressableId : eventId ?? addressableId,
              authorPubkey: originalAuthorPubkey,
              addressableId: addressableId,
              requestedAt: takenBackAt,
            ),
      );
      final running = repository;
      queue
        ..registerExecutor(PendingActionType.repost, (action) async {
          try {
            await running.executeRepostAction(
              addressableId: action.targetId,
              originalAuthorPubkey: action.authorPubkey!,
              requestedAt: action.createdAt,
            );
          } on RepostFailedException {
            final hook = onRepostRetry;
            onRepostRetry = null;
            await hook?.call();
            rethrow;
          }
        })
        ..registerExecutor(
          PendingActionType.unrepost,
          (action) => running.executeUnrepostAction(
            action.queueTarget,
            takenBackAt: action.createdAt,
            repostEventId: action.takenBackRepostId,
          ),
        );
      await repository.initialize();
      await started;
    }

    void stopApp() {
      queue.dispose();
      repository.dispose();
    }

    setUp(() async {
      database = AppDatabase.test(NativeDatabase.memory());
      client = _MockNostrClient();
      isOnline = true;
      onRepostRetry = null;
      await startApp();
    });

    tearDown(() async {
      stopApp();
      await database.close();
    });

    /// The queue sends what waits, and the sync finds nothing afterwards.
    Future<void> expectNoLiveRepost() async {
      client.answers = true;
      isOnline = true;
      await queue.syncPendingActions();
      await repository.syncUserReposts();

      expect(client.liveReposts, isEmpty);
      expect(await repository.isReposted(_video), isFalse);
      expect(await queued(), isEmpty);
    }

    Future<void> expectOneLiveRepost() async {
      client
        ..answers = true
        ..acceptsReposts = true;
      isOnline = true;
      await queue.syncPendingActions();

      expect(client.liveReposts, hasLength(1));
      expect(await repository.isReposted(_video), isTrue);
      expect(await queued(), isEmpty);
    }

    test('publishes a repost made after a take-back between two '
        'replays', () async {
      client.answers = false;
      await repost();
      onRepostRetry = () => repository.unrepostVideo(_video);
      await queue.syncPendingActions();
      expect(client.liveReposts, isEmpty);
      expect(await queued(), equals([PendingActionType.unrepost]));

      isOnline = false;
      await repost();

      await expectOneLiveRepost();
    });

    test('publishes a repost made after the take-back of one the queue gave '
        'up on', () async {
      client.answers = false;
      await repost();
      final waiting = await database.pendingActionsDao.getPendingActions(_user);
      await database.pendingActionsDao.updateStatus(
        waiting.single.id,
        PendingActionStatus.failed,
      );
      await repository.unrepostVideo(_video);
      expect(await queued(), equals([PendingActionType.unrepost]));

      await repost();

      await expectOneLiveRepost();
    });

    test('sends a known deletion after restart even when the relay returns '
        'no reposts', () async {
      client.addRepost(DateTime.now().subtract(const Duration(minutes: 5)));
      await repository.syncUserReposts();
      isOnline = false;
      await repository.unrepostVideo(_video);
      stopApp();
      client.listsReposts = false;
      await startApp();

      await expectNoLiveRepost();
    });

    test('keeps the original deletion target when a second offline take-back '
        'cancels a waiting repost', () async {
      client.addRepost(DateTime.now().subtract(const Duration(minutes: 5)));
      await repository.syncUserReposts();
      isOnline = false;
      await repository.unrepostVideo(_video);
      await repost();
      await repository.unrepostVideo(_video);
      client.listsReposts = false;

      await expectNoLiveRepost();
      expect(client.publishedReposts, isZero);
    });

    test('takes back a known repost from a faster clock after an offline '
        'restart', () async {
      client.addRepost(DateTime.now().add(const Duration(minutes: 2)));
      await repository.syncUserReposts();
      isOnline = false;
      await repository.unrepostVideo(_video);
      stopApp();
      await startApp();

      await expectNoLiveRepost();
    });

    test('retries a refused deletion of a known repost from a faster '
        'clock', () async {
      client.addRepost(DateTime.now().add(const Duration(minutes: 2)));
      await repository.syncUserReposts();
      client.acceptsDeletions = false;
      await repository.unrepostVideo(_video);
      await queue.syncPendingActions();
      expect(await queued(), equals([PendingActionType.unrepost]));

      client.acceptsDeletions = true;
      await expectNoLiveRepost();
    });

    test('does not show a repost again on a sync while its deletion waits '
        'for the next round', () async {
      client.addRepost(DateTime.now().subtract(const Duration(minutes: 5)));
      await repository.syncUserReposts();
      isOnline = false;
      await repository.unrepostVideo(_video);
      isOnline = true;
      client.acceptsDeletions = false;
      await queue.syncPendingActions();
      expect(await queued(), equals([PendingActionType.unrepost]));

      await repository.syncUserReposts();
      expect(await repository.isReposted(_video), isFalse);

      client.acceptsDeletions = true;
      await expectNoLiveRepost();
    });

    test('uses the tap time when a failed deletion reaches the queue after '
        'another device reposts', () async {
      var now = DateTime.now().subtract(const Duration(minutes: 1));
      client.addRepost(now.subtract(const Duration(minutes: 5)));
      await repository.syncUserReposts();
      client
        ..confirmsDeletions = false
        ..onDelete = () {
          now = now.add(const Duration(seconds: 2));
          client.addRepost(now);
        };
      await withClock(Clock(() => now), () => repository.unrepostVideo(_video));
      final later = client.liveReposts.single;
      client
        ..onDelete = null
        ..confirmsDeletions = true;
      stopApp();
      isOnline = false;
      await startApp();
      await expectOneLiveRepost();
      expect(client.liveReposts, equals([later]));
    });

    test('publishes a repost made after a deletion whose OK got '
        'lost', () async {
      client.addRepost(DateTime.now().subtract(const Duration(minutes: 5)));
      await repository.syncUserReposts();
      client.confirmsDeletions = false;
      await repository.unrepostVideo(_video);
      expect(client.liveReposts, isEmpty);
      expect(await queued(), equals([PendingActionType.unrepost]));

      client
        ..confirmsDeletions = true
        ..answers = false;
      await repost();

      await expectOneLiveRepost();
    });

    test('takes back both coordinates of a horizontal video after an '
        'offline restart', () async {
      final horizontal = _video.replaceFirst('34236', '34235');
      final earlier = DateTime.now().subtract(const Duration(minutes: 5));
      client.addRepost(earlier);
      await repository.syncUserReposts();
      isOnline = false;
      await repository.unrepostVideo(horizontal);
      stopApp();
      // Another relay knew about the current coordinate before the take-back.
      client.addRepost(earlier, coordinate: horizontal);
      await startApp();

      await expectNoLiveRepost();
      expect(await repository.isReposted(horizontal), isFalse);
    });

    test('replaces a live repost that was taken back and made again '
        'offline', () async {
      client.addRepost(DateTime.now().subtract(const Duration(minutes: 5)));
      final first = client.liveReposts.single;
      await repository.syncUserReposts();
      isOnline = false;
      await repository.unrepostVideo(_video);
      await repost();

      await expectOneLiveRepost();
      expect(client.liveReposts, isNot(contains(first)));
    });

    test('does not adopt an event that a pending deletion will remove '
        'after a new online tap', () async {
      client.addRepost(DateTime.now().subtract(const Duration(minutes: 5)));
      final first = client.liveReposts.single;
      await repository.syncUserReposts();
      isOnline = false;
      await repository.unrepostVideo(_video);
      isOnline = true;
      client.acceptsDeletions = false;
      await queue.syncPendingActions();
      await repost();

      client.acceptsDeletions = true;
      await expectOneLiveRepost();
      expect(client.liveReposts, isNot(contains(first)));
    });

    test('waits for a failed take-back before replaying a later repost '
        'of the same video', () async {
      client.addRepost(DateTime.now().subtract(const Duration(minutes: 5)));
      final first = client.liveReposts.single;
      await repository.syncUserReposts();
      isOnline = false;
      await repository.unrepostVideo(_video);
      await repost();
      isOnline = true;
      client.acceptsDeletions = false;
      await queue.syncPendingActions();
      expect(await queued(), [
        PendingActionType.unrepost,
        PendingActionType.repost,
      ]);

      client.acceptsDeletions = true;
      await expectOneLiveRepost();
      expect(client.liveReposts, isNot(contains(first)));
    });

    test('publishes a repost the app was closed on during the relay '
        'check', () async {
      // Never answered: a closed app does not go on with the call.
      client.readGate = Completer<void>();
      unawaited(repost());
      await pumpEventQueue();
      expect(await repository.isReposted(_video), isTrue);
      expect(await queued(), isEmpty);
      stopApp();
      client.readGate = null;

      isOnline = false;
      await startApp();

      expect(await queued(), equals([PendingActionType.repost]));
      await expectOneLiveRepost();
    });

    test('queues a repost that already waits only once at the next '
        'start', () async {
      isOnline = false;
      await repost();
      stopApp();

      await startApp();

      expect(await queued(), equals([PendingActionType.repost]));
      await expectOneLiveRepost();
    });

    test('takes a repost back that the app was closed on before its answer '
        'arrived', () async {
      // Never answered: a closed app does not go on with the call.
      client.publishGate = Completer<void>();
      unawaited(repost());
      await pumpEventQueue();
      expect(client.liveReposts, hasLength(1));
      await repository.unrepostVideo(_video);
      stopApp();

      await startApp();

      await expectNoLiveRepost();
    });

    test('keeps a repost made again while the first one was still being '
        'published', () async {
      client.publishGate = Completer<void>();
      final first = repost();
      await pumpEventQueue();
      await repository.unrepostVideo(_video);
      await repost();
      client.publishGate!.complete();
      client.publishGate = null;
      await first;

      await expectOneLiveRepost();
    });

    for (final isAnswered in [true, false]) {
      test(
        'keeps a repost made again during the replay of the first one, '
        'which ${isAnswered ? 'no relay takes' : 'the relays leave open'}',
        () async {
          isOnline = false;
          await repost();
          isOnline = true;
          client
            ..readGate = Completer<void>()
            ..answers = isAnswered
            ..acceptsReposts = false;
          final replay = queue.syncPendingActions();
          await pumpEventQueue();
          await repository.unrepostVideo(_video);
          await repost();
          client.readGate!.complete();
          client.readGate = null;
          await replay;
          expect(client.liveReposts, isEmpty);

          await expectOneLiveRepost();
        },
      );
    }

    test('never publishes a repost that was taken back during its replay when '
        'the app was closed', () async {
      isOnline = false;
      await repost();
      isOnline = true;
      client.readGate = Completer<void>();
      unawaited(queue.syncPendingActions());
      await pumpEventQueue();
      await repository.unrepostVideo(_video);
      stopApp();
      client.readGate = null;

      await startApp();

      await expectNoLiveRepost();
      expect(client.publishedReposts, isZero);
    });

    for (final wentOffline in [true, false]) {
      test('takes back an older repost of the video too when the waiting one '
          'is taken back ${wentOffline ? 'offline' : 'online'}', () async {
        client
          ..addRepost(DateTime.now().subtract(const Duration(minutes: 5)))
          ..answers = false;
        await repost();
        expect(await queued(), equals([PendingActionType.repost]));
        isOnline = !wentOffline;
        await repository.unrepostVideo(_video);

        await expectNoLiveRepost();
        expect(client.publishedReposts, isZero);
      });
    }

    test('moves on to the next action when the relays do not answer', () async {
      client.answers = false;
      await repost();
      await repository.unrepostVideo(_video);
      await pumpEventQueue();
      final checks = client.reads;

      await queue.syncPendingActions();

      expect(client.reads - checks, equals(1));
      expect(await queued(), equals([PendingActionType.unrepost]));
    });
  });
}
