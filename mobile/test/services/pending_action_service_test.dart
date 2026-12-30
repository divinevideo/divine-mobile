// ABOUTME: Unit tests for PendingActionService
// ABOUTME: Tests offline action queuing, sync on reconnect, and action
// ABOUTME: cancellation using Drift database

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/pending_action_service.dart';

class MockConnectionStatusService extends Mock
    implements ConnectionStatusService {}

class MockPendingActionsDao extends Mock implements PendingActionsDao {}

class _ThrowOncePendingActionsDao extends PendingActionsDao {
  _ThrowOncePendingActionsDao(super.attachedDatabase);

  var _shouldThrow = true;

  @override
  Future<bool> updateStatus(
    String id,
    PendingActionStatus status, {
    String? lastError,
    int? retryCount,
  }) {
    if (_shouldThrow) {
      _shouldThrow = false;
      throw StateError('database unavailable');
    }
    return super.updateStatus(
      id,
      status,
      lastError: lastError,
      retryCount: retryCount,
    );
  }
}

class _CountingPendingActionsDao extends PendingActionsDao {
  _CountingPendingActionsDao(super.attachedDatabase);

  int getPendingActionsCalls = 0;

  @override
  Future<List<PendingAction>> getPendingActions(String userPubkey) {
    getPendingActionsCalls++;
    return super.getPendingActions(userPubkey);
  }
}

class _FailingStartPendingActionsDao extends PendingActionsDao {
  _FailingStartPendingActionsDao(super.attachedDatabase);

  var _shouldThrow = true;

  @override
  Future<int> resetSyncingToPending(String userPubkey) {
    if (_shouldThrow) {
      _shouldThrow = false;
      throw StateError('database unavailable');
    }
    return super.resetSyncingToPending(userPubkey);
  }
}

class _TerminalActionException implements TerminalSocialActionException {
  const _TerminalActionException();
}

void main() {
  late PendingActionService service;
  late MockConnectionStatusService mockConnectionService;
  late StreamController<bool> connectivityEdges;
  late AppDatabase database;
  late PendingActionsDao dao;

  const testUserPubkey = 'test_user_pubkey_123';

  setUpAll(() {
    // Register fallback values for mocktail
    registerFallbackValue(PendingActionType.like);
  });

  setUp(() async {
    // Create in-memory database for testing
    database = AppDatabase.test(NativeDatabase.memory());
    dao = database.pendingActionsDao;

    mockConnectionService = MockConnectionStatusService();

    // Default to online
    when(() => mockConnectionService.isOnline).thenReturn(true);

    // The service subscribes to connectivity *edges* rather than to every
    // notification, so that a relay dial cannot trigger a sync (#8331).
    connectivityEdges = StreamController<bool>.broadcast();
    when(
      () => mockConnectionService.statusStream,
    ).thenAnswer((_) => connectivityEdges.stream);

    service = PendingActionService(
      connectionStatusService: mockConnectionService,
      pendingActionsDao: dao,
      userPubkey: testUserPubkey,
      retryConfig: const PendingActionRetryConfig(
        maxRetries: 1,
        initialDelay: Duration.zero,
        maxDelay: Duration.zero,
      ),
    );

    await service.initialize();
  });

  tearDown(() async {
    service.dispose();
    await connectivityEdges.close();
    await database.close();
  });

  group('PendingActionService', () {
    group('initialization', () {
      test('initializes successfully', () async {
        expect(service.isInitialized, isTrue);
        expect(service.pendingActions, isEmpty);
      });

      test('loads existing actions from database on init', () async {
        // Queue an action
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );

        expect(service.pendingActions.length, equals(1));

        // Set offline to prevent auto-sync when new service initializes
        when(() => mockConnectionService.isOnline).thenReturn(false);

        // Create a new service instance to simulate app restart
        final newService = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: dao,
          userPubkey: testUserPubkey,
        );
        await newService.initialize();

        expect(newService.pendingActions.length, equals(1));
        expect(newService.pendingActions.first.targetId, equals('event123'));

        newService.dispose();
      });

      test('runs once for calls that overlap', () async {
        final countingDao = _CountingPendingActionsDao(database);
        final other = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: countingDao,
          userPubkey: testUserPubkey,
        );
        addTearDown(other.dispose);

        await Future.wait([other.initialize(), other.initialize()]);

        expect(other.isInitialized, isTrue);
        expect(countingDao.getPendingActionsCalls, equals(1));
      });

      test('runs again after it failed', () async {
        final other = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: _FailingStartPendingActionsDao(database),
          userPubkey: testUserPubkey,
        );
        addTearDown(other.dispose);

        await expectLater(other.initialize(), throwsStateError);
        await other.initialize();

        expect(other.isInitialized, isTrue);
      });

      test('leaves nothing listening when it is disposed meanwhile', () async {
        final edges = StreamController<bool>.broadcast();
        addTearDown(edges.close);
        when(
          () => mockConnectionService.statusStream,
        ).thenAnswer((_) => edges.stream);
        final other = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: dao,
          userPubkey: testUserPubkey,
        );

        final starting = other.initialize();
        other.dispose();
        await starting;

        expect(edges.hasListener, isFalse);
      });

      test('is awaited by a queued action, so that one the closed app was '
          'replaying counts as waiting', () async {
        await dao.upsertAction(
          PendingAction(
            id: 'interrupted',
            type: PendingActionType.repost,
            targetId: 'video',
            status: PendingActionStatus.syncing,
            userPubkey: testUserPubkey,
            createdAt: DateTime(2026, 12, 29),
          ),
        );
        final other = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: dao,
          userPubkey: testUserPubkey,
        );
        addTearDown(other.dispose);

        await other.queueAction(
          type: PendingActionType.repost,
          targetId: 'video',
        );

        expect(
          other.pendingActions.map((action) => action.id),
          equals(['interrupted']),
        );
      });
    });

    group('dispose', () {
      test('leaves the actions alone that another service is replaying when '
          'one is queued later', () async {
        await dao.upsertAction(
          PendingAction(
            id: 'replayed',
            type: PendingActionType.like,
            targetId: 'event123',
            status: PendingActionStatus.syncing,
            userPubkey: testUserPubkey,
            createdAt: DateTime(2026, 12, 29),
          ),
        );
        final disposed = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: dao,
          userPubkey: testUserPubkey,
        )..dispose();

        await disposed.queueAction(
          type: PendingActionType.like,
          targetId: 'event456',
        );

        expect(
          {
            for (final action in await dao.getAllActions(testUserPubkey))
              action.targetId: action.status,
          },
          equals({
            'event123': PendingActionStatus.syncing,
            'event456': PendingActionStatus.pending,
          }),
        );
      });
    });

    group('queueAction', () {
      var stored = 0;

      // Each row counts as tapped a second after the one before.
      Future<void> store(
        String id,
        PendingActionType type,
        PendingActionStatus status, {
        String targetId = 'video',
      }) => dao.upsertAction(
        PendingAction(
          id: id,
          type: type,
          targetId: targetId,
          status: status,
          userPubkey: testUserPubkey,
          createdAt: DateTime(2026, 12, 29, 0, 0, stored++),
        ),
      );

      test('queues a like action', () async {
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
          addressableId: '34236:author123:video1',
          targetKind: 34236,
        );

        expect(service.pendingActions.length, equals(1));

        final action = service.pendingActions.first;
        expect(action.type, equals(PendingActionType.like));
        expect(action.targetId, equals('event123'));
        expect(action.authorPubkey, equals('author123'));
        expect(action.addressableId, equals('34236:author123:video1'));
        expect(action.targetKind, equals(34236));
        expect(action.status, equals(PendingActionStatus.pending));
      });

      test('queues a follow action', () async {
        await service.queueAction(
          type: PendingActionType.follow,
          targetId: 'pubkey123',
        );

        expect(service.pendingActions.length, equals(1));

        final action = service.pendingActions.first;
        expect(action.type, equals(PendingActionType.follow));
        expect(action.targetId, equals('pubkey123'));
      });

      test('cancels opposite actions on same target', () async {
        // Queue a like
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );
        expect(service.pendingActions.length, equals(1));

        // Queue an unlike on same target - should cancel out
        await service.queueAction(
          type: PendingActionType.unlike,
          targetId: 'event123',
          authorPubkey: 'author123',
        );
        expect(service.pendingActions.length, equals(0));
      });

      test('cancels a waiting like although an earlier one was '
          'sent', () async {
        await store('sent', .like, .completed);
        await store('undone', .unlike, .completed);
        await store('again', .like, .pending);

        await service.queueAction(
          type: PendingActionType.unlike,
          targetId: 'video',
        );

        expect(service.pendingActions, isEmpty);
      });

      test('queues an unlike beside a like that is being sent', () async {
        await store('sending', .like, .syncing);

        await service.queueAction(
          type: PendingActionType.unlike,
          targetId: 'video',
        );

        expect(
          {
            for (final action in await dao.getAllActions(testUserPubkey))
              action.type: action.status,
          },
          equals({
            PendingActionType.like: PendingActionStatus.syncing,
            PendingActionType.unlike: PendingActionStatus.pending,
          }),
        );
      });

      test('cancels follow/unfollow on same target', () async {
        // Queue a follow
        await service.queueAction(
          type: PendingActionType.follow,
          targetId: 'pubkey123',
        );
        expect(service.pendingActions.length, equals(1));

        // Queue an unfollow on same target - should cancel out
        await service.queueAction(
          type: PendingActionType.unfollow,
          targetId: 'pubkey123',
        );
        expect(service.pendingActions.length, equals(0));
      });

      group('for reposts (#10810)', () {
        Future<void> queue(PendingActionType type) =>
            service.queueAction(type: type, targetId: 'video');

        Future<List<PendingActionType>> waiting() async => [
          for (final action in await dao.getPendingActions(testUserPubkey))
            action.type,
        ];

        test('keeps a waiting take-back when the video is reposted '
            'again', () async {
          await queue(PendingActionType.unrepost);
          await queue(PendingActionType.repost);

          expect(
            await waiting(),
            equals([PendingActionType.unrepost, PendingActionType.repost]),
          );
        });

        test('queues a waiting repost only once', () async {
          await queue(PendingActionType.repost);
          await queue(PendingActionType.repost);

          expect(await waiting(), equals([PendingActionType.repost]));
        });

        test('replaces what waits with a take-back', () async {
          await queue(PendingActionType.unrepost);
          final earlier = service.pendingActions.single.id;
          await queue(PendingActionType.repost);

          await queue(PendingActionType.unrepost);

          expect(await waiting(), equals([PendingActionType.unrepost]));
          expect(service.pendingActions.single.id, isNot(earlier));
        });

        test('drops a repost that was taken back while the closed app was '
            'replaying it', () async {
          await store('given-up', .repost, .failed);
          await store('taken-back', .repost, .syncing);
          await store('take-back', .unrepost, .pending);
          await store('again', .repost, .pending);
          await store('other', .repost, .pending, targetId: 'other-video');
          await store('last', .unrepost, .pending, targetId: 'third-video');
          final other = PendingActionService(
            connectionStatusService: mockConnectionService,
            pendingActionsDao: dao,
            userPubkey: testUserPubkey,
          );
          addTearDown(other.dispose);

          await other.initialize();

          expect(
            [
              for (final action in await dao.getAllActions(testUserPubkey))
                action.id,
            ],
            equals(['given-up', 'take-back', 'again', 'other', 'last']),
          );
        });

        test('drops every waiting repost on a take-back', () async {
          await store('one', .repost, .pending);
          await store('two', .repost, .pending);

          await queue(PendingActionType.unrepost);

          expect(await waiting(), equals([PendingActionType.unrepost]));
        });

        test('queues the take-back of a repost that is being '
            'replayed', () async {
          await store('replayed', .repost, .syncing);
          await store('waiting', .repost, .pending);

          await queue(PendingActionType.unrepost);

          expect(await waiting(), equals([PendingActionType.unrepost]));
          expect(
            (await dao.getAction('replayed'))?.status,
            equals(PendingActionStatus.syncing),
          );
        });

        test('queues a repost although another one is being '
            'replayed', () async {
          await store('replayed', .repost, .syncing);

          await queue(PendingActionType.repost);

          expect(await waiting(), equals([PendingActionType.repost]));
        });
      });

      test('allows multiple actions on different targets', () async {
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event1',
          authorPubkey: 'author1',
        );
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event2',
          authorPubkey: 'author2',
        );
        await service.queueAction(
          type: PendingActionType.follow,
          targetId: 'pubkey1',
        );

        expect(service.pendingActions.length, equals(3));
      });
    });

    group('hasPendingAction', () {
      test('returns true when action exists', () async {
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );

        expect(
          service.hasPendingAction('event123', PendingActionType.like),
          isTrue,
        );
      });

      test('returns false when action does not exist', () {
        expect(
          service.hasPendingAction('event123', PendingActionType.like),
          isFalse,
        );
      });

      test('returns false for different action type on same target', () async {
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );

        expect(
          service.hasPendingAction('event123', PendingActionType.unlike),
          isFalse,
        );
      });
    });

    group('getUnsettledLikeActions', () {
      test('lists queued likes and unlikes oldest first', () async {
        when(() => mockConnectionService.isOnline).thenReturn(false);
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );
        await service.queueAction(
          type: PendingActionType.follow,
          targetId: 'author456',
        );
        await service.queueAction(
          type: PendingActionType.unlike,
          targetId: 'event456',
        );

        expect(
          await service.getUnsettledLikeActions(),
          equals([
            (eventId: 'event123', isLike: true),
            (eventId: 'event456', isLike: false),
          ]),
        );
      });

      test('keeps a like while its replay is running', () async {
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );
        final replay = Completer<void>();
        service.registerExecutor(PendingActionType.like, (_) => replay.future);

        final sync = service.syncPendingActions();
        await pumpEventQueue();
        final whileReplaying = await service.getUnsettledLikeActions();
        replay.complete();
        await sync;

        expect(whileReplaying, equals([(eventId: 'event123', isLike: true)]));
        expect(await service.getUnsettledLikeActions(), isEmpty);
      });

      test('drops a like the queue gave up on', () async {
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );
        service.registerExecutor(
          PendingActionType.like,
          (_) async => throw const _TerminalActionException(),
        );

        await service.syncPendingActions();

        expect(
          service.allActions.single.status,
          equals(PendingActionStatus.failed),
        );
        expect(await service.getUnsettledLikeActions(), isEmpty);
      });
    });

    group('registerFailureHandler', () {
      late List<PendingAction> abandoned;

      setUp(() {
        abandoned = [];
        service.registerFailureHandler(
          PendingActionType.like,
          (action) async => abandoned.add(action),
        );
      });

      test('hands over an action account policy refuses', () async {
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );
        service.registerExecutor(
          PendingActionType.like,
          (_) async => throw const _TerminalActionException(),
        );

        await service.syncPendingActions();
        await pumpEventQueue();

        expect(abandoned.map((a) => a.targetId), equals(['event123']));
      });

      test('hands over an action once its last retry fails', () async {
        await dao.upsertAction(
          PendingAction(
            id: 'last_try',
            type: PendingActionType.like,
            targetId: 'event123',
            status: PendingActionStatus.pending,
            userPubkey: testUserPubkey,
            createdAt: DateTime(2026, 11, 13),
            retryCount: PendingAction.maxRetries - 1,
          ),
        );
        service.registerExecutor(
          PendingActionType.like,
          (_) async => throw Exception('connection refused'),
        );

        await service.syncPendingActions();
        await pumpEventQueue();

        expect(abandoned.map((a) => a.targetId), equals(['event123']));
      });

      test('keeps an action it will retry', () async {
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );
        service.registerExecutor(
          PendingActionType.like,
          (_) async => throw Exception('connection refused'),
        );

        await service.syncPendingActions();
        await pumpEventQueue();

        expect(
          service.pendingActions.single.status,
          equals(PendingActionStatus.pending),
        );
        expect(abandoned, isEmpty);
      });
    });

    group('cancelAction', () {
      test('removes action from queue', () async {
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );

        final actionId = service.pendingActions.first.id;
        await service.cancelAction(actionId);

        expect(service.pendingActions, isEmpty);
      });
    });

    group('syncPendingActions', () {
      test('skips sync when offline', () async {
        when(() => mockConnectionService.isOnline).thenReturn(false);

        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );

        // Register a mock executor that would fail if called
        var executorCalled = false;
        service.registerExecutor(PendingActionType.like, (_) async {
          executorCalled = true;
        });

        await service.syncPendingActions();

        expect(executorCalled, isFalse);
        expect(service.pendingActions.length, equals(1));
      });

      test('syncs actions when online', () async {
        when(() => mockConnectionService.isOnline).thenReturn(true);

        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );

        // Register executor
        final executedActions = <PendingAction>[];
        service.registerExecutor(PendingActionType.like, (action) async {
          executedActions.add(action);
        });

        await service.syncPendingActions();

        expect(executedActions.length, equals(1));
        expect(executedActions.first.targetId, equals('event123'));
        expect(service.pendingActions, isEmpty);
      });

      test('retries an online action queued after initialization', () async {
        service.dispose();
        service = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: dao,
          userPubkey: testUserPubkey,
          retryConfig: const PendingActionRetryConfig(
            maxRetries: 0,
            initialDelay: Duration.zero,
            maxDelay: Duration.zero,
            resyncDelay: Duration.zero,
          ),
        );
        await service.initialize();

        var calls = 0;
        final completed = Completer<void>();
        service.addListener(() {
          if (calls >= 2 &&
              !service.isSyncing &&
              service.pendingActions.isEmpty &&
              !completed.isCompleted) {
            completed.complete();
          }
        });
        service.registerExecutor(PendingActionType.like, (_) async {
          calls++;
          if (calls == 1) throw Exception('Network error');
        });

        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );
        await completed.future;

        expect(
          calls,
          equals(2),
          reason: 'a transient failure must retain the existing retry cadence',
        );
      });

      test(
        'does not run twice when called again during the DAO read',
        () async {
          // Regression for a TOCTOU window (#6934). _isSyncing used to be set
          // only AFTER `await _dao.getPendingActions(...)`, so two calls
          // arriving inside that suspension point both cleared the guard and
          // both ran the loop — publishing every queued action twice. The 30s
          // ConnectionStatusService loop produced exactly such a pair, 100ms
          // apart. The guard is now claimed before the first await.
          when(() => mockConnectionService.isOnline).thenReturn(true);

          await service.queueAction(
            type: PendingActionType.like,
            targetId: 'event123',
            authorPubkey: 'author123',
          );

          final gate = Completer<void>();
          var executorCalls = 0;
          service.registerExecutor(PendingActionType.like, (_) async {
            executorCalls++;
            await gate.future;
          });

          // No yield between the two calls. An async body runs synchronously up
          // to its first await, so the fixed version claims _isSyncing before
          // suspending on the DAO read and the second call bails out. With the
          // flag set after that await instead, both calls clear the guard and
          // both run the loop — which is the bug. Yielding here would hide it,
          // because the first call would have set the flag either way.
          final first = service.syncPendingActions();
          final second = service.syncPendingActions();

          gate.complete();
          await Future.wait([first, second]);

          expect(
            executorCalls,
            equals(1),
            reason: 'a concurrent call must not re-publish the queued action',
          );
        },
      );

      test('skips an action that was cancelled while an earlier one was '
          'syncing', () async {
        when(() => mockConnectionService.isOnline).thenReturn(true);
        for (final (second, type, targetId) in [
          (1, PendingActionType.like, 'first'),
          (2, PendingActionType.unlike, 'second'),
        ]) {
          await dao.upsertAction(
            PendingAction(
              id: targetId,
              type: type,
              targetId: targetId,
              status: PendingActionStatus.pending,
              userPubkey: testUserPubkey,
              createdAt: DateTime(2026, 11, 13, 0, 0, second),
            ),
          );
        }
        final executed = <PendingActionType>[];
        service
          ..registerExecutor(PendingActionType.like, (action) async {
            executed.add(action.type);
            // The user likes the video again, which cancels the unlike.
            await service.queueAction(
              type: PendingActionType.like,
              targetId: 'second',
            );
          })
          ..registerExecutor(
            PendingActionType.unlike,
            (action) async => executed.add(action.type),
          );

        await service.syncPendingActions();

        expect(executed, equals([PendingActionType.like]));
        expect(service.pendingActions, isEmpty);
      });

      test('releases the sync guard when the DAO throws', () async {
        // _syncAction catches executor failures, so they cannot escape the
        // sync loop. A DAO failure while marking an action as syncing does
        // escape, and used to leave _isSyncing true because the reset lived
        // only on the success path.
        final mockDao = MockPendingActionsDao();
        final action = PendingAction.create(
          type: PendingActionType.like,
          targetId: 'event123',
          userPubkey: testUserPubkey,
          authorPubkey: 'author123',
        );
        var pendingReads = 0;
        when(
          () => mockDao.resetSyncingToPending(testUserPubkey),
        ).thenAnswer((_) async => 0);
        when(
          () => mockDao.getPendingActions(testUserPubkey),
        ).thenAnswer((_) async => pendingReads++ == 0 ? const [] : [action]);
        when(
          () => mockDao.getAllActions(testUserPubkey),
        ).thenAnswer((_) async => const []);
        when(
          () => mockDao.watchPendingActions(testUserPubkey),
        ).thenAnswer((_) => const Stream.empty());
        when(
          () => mockDao.updateStatus(action.id, PendingActionStatus.syncing),
        ).thenThrow(StateError('database unavailable'));

        final failingService = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: mockDao,
          userPubkey: testUserPubkey,
        );
        addTearDown(failingService.dispose);
        await failingService.initialize();
        failingService.registerExecutor(PendingActionType.like, (_) async {});

        await expectLater(
          failingService.syncPendingActions(),
          throwsA(isA<StateError>()),
        );
        await expectLater(
          failingService.syncPendingActions(),
          throwsA(isA<StateError>()),
        );

        verify(
          () => mockDao.updateStatus(action.id, PendingActionStatus.syncing),
        ).called(2);
      });

      test('retries after a DAO error releases the sync guard', () async {
        when(() => mockConnectionService.isOnline).thenReturn(false);

        service.dispose();
        service = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: _ThrowOncePendingActionsDao(database),
          userPubkey: testUserPubkey,
          retryConfig: const PendingActionRetryConfig(
            maxRetries: 0,
            initialDelay: Duration.zero,
            maxDelay: Duration.zero,
            resyncDelay: Duration.zero,
          ),
        );
        await service.initialize();

        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );

        when(() => mockConnectionService.isOnline).thenReturn(true);
        var executorCalls = 0;
        service.registerExecutor(PendingActionType.like, (_) async {
          executorCalls++;
        });

        await expectLater(service.syncPendingActions(), throwsStateError);

        expect(service.isSyncing, isFalse);
        await pumpEventQueue();
        expect(executorCalls, equals(1));
        expect(service.pendingActions, isEmpty);
      });

      test('marks action as failed after max retries', () async {
        when(() => mockConnectionService.isOnline).thenReturn(true);

        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );

        // Register executor that always fails
        service.registerExecutor(PendingActionType.like, (_) async {
          throw Exception('Network error');
        });

        // Run sync - it will fail
        await service.syncPendingActions();

        // After failure, action should still exist with updated retry count
        final allActions = service.allActions;
        expect(allActions.length, equals(1));
        expect(allActions.first.retryCount, greaterThan(0));
      });

      test('terminalizes account-policy failures without retrying', () async {
        when(() => mockConnectionService.isOnline).thenReturn(true);
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );

        var attempts = 0;
        service.registerExecutor(PendingActionType.like, (_) async {
          attempts++;
          throw const _TerminalActionException();
        });

        await service.syncPendingActions();

        expect(attempts, 1);
        expect(service.pendingActions, isEmpty);
        expect(service.allActions.single.status, PendingActionStatus.failed);
        expect(service.allActions.single.retryCount, 0);
      });
    });

    group('connectivity edges', () {
      test('regaining connectivity syncs the queue exactly once', () async {
        when(() => mockConnectionService.isOnline).thenReturn(false);
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );
        expect(
          service.pendingActions,
          hasLength(1),
          reason: 'queued while offline',
        );

        var executorCalls = 0;
        service.registerExecutor(PendingActionType.like, (_) async {
          executorCalls++;
        });

        when(() => mockConnectionService.isOnline).thenReturn(true);
        connectivityEdges.add(true);
        await pumpEventQueue();

        expect(executorCalls, equals(1));
        expect(service.pendingActions, isEmpty);
      });
    });

    group('dispose during an in-flight sync', () {
      // The service is owned by a keepAlive Riverpod provider that watches auth
      // state, so any sign-out or account switch disposes it. When a retry
      // backoff is in flight at that moment the sync method is suspended inside
      // AsyncScope and its continuation runs after dispose (#8457).
      late PendingActionService disposableService;

      Future<void> setUpDisposableService({
        required ActionExecutor executor,
      }) async {
        disposableService = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: dao,
          userPubkey: testUserPubkey,
          retryConfig: const PendingActionRetryConfig(
            maxRetries: 3,
            initialDelay: Duration(milliseconds: 20),
            maxDelay: Duration(milliseconds: 40),
            resyncDelay: Duration(milliseconds: 20),
          ),
        );
        await disposableService.initialize();
        disposableService.registerExecutor(PendingActionType.like, executor);
        await disposableService.queueAction(
          type: PendingActionType.like,
          targetId: 'event_dispose',
          authorPubkey: 'author_dispose',
        );
      }

      test('stops invoking the executor once disposed mid-backoff', () async {
        var executorCalls = 0;
        var disposed = false;
        var callsAfterDispose = 0;
        final firstExecutorCall = Completer<void>();

        await setUpDisposableService(
          executor: (_) async {
            executorCalls++;
            if (!firstExecutorCall.isCompleted) firstExecutorCall.complete();
            if (disposed) callsAfterDispose++;
            throw Exception('connection refused');
          },
        );

        final fake = FakeAsync();
        fake.run((_) => unawaited(disposableService.syncPendingActions()));
        while (!firstExecutorCall.isCompleted) {
          fake.flushMicrotasks();
          await pumpEventQueue();
        }
        expect(executorCalls, 1, reason: 'first attempt ran before dispose');

        disposableService.dispose();
        disposed = true;

        // Long enough for the whole retry ladder to have fired if cancellation
        // regresses; the executor signal above, not this window, gates dispose.
        fake.elapse(const Duration(milliseconds: 150));
        await pumpEventQueue();
        fake.flushMicrotasks();

        expect(
          callsAfterDispose,
          0,
          reason: 'a disposed service must not publish to relays',
        );
      });

      // Note: _scheduleSyncRetry's own `_disposed` guard and the finally
      // block's guard are redundant by design, so removing either one alone
      // leaves behaviour unchanged and this test green. It pins the pair.
      // Detecting one redundant guard would need white-box assertions, which
      // .claude/rules/testing.md steers away from.
      test('does not reschedule itself after dispose', () async {
        // The resurrected timer re-enters syncPendingActions every
        // resyncDelay. Once the AsyncScope is disposed the retry
        // short-circuits before the executor, so the only visible trace of the
        // loop is the DAO read at the top of each pass.
        final countingDao = _CountingPendingActionsDao(database);
        final firstExecutorCall = Completer<void>();
        final service = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: countingDao,
          userPubkey: testUserPubkey,
          retryConfig: const PendingActionRetryConfig(
            maxRetries: 3,
            initialDelay: Duration(milliseconds: 20),
            maxDelay: Duration(milliseconds: 40),
            resyncDelay: Duration(milliseconds: 20),
          ),
        );
        await service.initialize();
        service.registerExecutor(
          PendingActionType.like,
          (_) async {
            if (!firstExecutorCall.isCompleted) firstExecutorCall.complete();
            throw Exception('connection refused');
          },
        );
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event_dispose',
          authorPubkey: 'author_dispose',
        );

        final escapedErrors = <Object>[];
        final fake = FakeAsync();
        fake.run(
          (_) => runZonedGuarded(
            () => unawaited(service.syncPendingActions()),
            (error, _) => escapedErrors.add(error),
          ),
        );
        while (!firstExecutorCall.isCompleted) {
          fake.flushMicrotasks();
          await pumpEventQueue();
        }
        service.dispose();

        // Snapshot immediately after dispose, before any wait. A resurrected
        // timer fires one resyncDelay later, so any window opened before this
        // line absorbs the very read the assertion is looking for.
        //
        // The resurrected loop is bounded to a single pass here: the cancelled
        // _syncAction rethrows before updating status, leaving the row
        // `syncing`, which getPendingActions excludes — so the next pass sees
        // no work and stops. One extra read is the whole signal.
        final readsAtDispose = countingDao.getPendingActionsCalls;

        // 100ms is five turns of the 20ms resync loop if it is resurrected.
        fake.elapse(const Duration(milliseconds: 100));
        await pumpEventQueue();
        fake.flushMicrotasks();

        expect(
          countingDao.getPendingActionsCalls,
          readsAtDispose,
          reason: 'the finally block must not resurrect the sync retry timer',
        );
        expect(
          escapedErrors,
          isEmpty,
          reason: 'notifyListeners must not fire through a disposed notifier',
        );
      });
    });

    group('pendingActionsStream', () {
      test('emits updates when actions are added', () async {
        final emissions = <List<PendingAction>>[];
        final subscription = service.pendingActionsStream.listen(emissions.add);

        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event123',
          authorPubkey: 'author123',
        );

        await pumpEventQueue();

        expect(emissions.isNotEmpty, isTrue);
        expect(emissions.last.length, equals(1));

        await subscription.cancel();
      });
    });

    group('clearAll', () {
      test('removes all pending actions', () async {
        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'event1',
          authorPubkey: 'author1',
        );
        await service.queueAction(
          type: PendingActionType.follow,
          targetId: 'pubkey1',
        );

        expect(service.allActions.length, equals(2));

        await service.clearAll();

        expect(service.allActions, isEmpty);
        expect(service.pendingActions, isEmpty);
      });
    });

    group('hasUnsettledFollowActions', () {
      test('returns null before initialize and false when empty', () {
        final uninitialized = PendingActionService(
          connectionStatusService: mockConnectionService,
          pendingActionsDao: dao,
          userPubkey: testUserPubkey,
        );
        addTearDown(uninitialized.dispose);

        expect(uninitialized.hasUnsettledFollowActions, isNull);
        expect(service.hasUnsettledFollowActions, isFalse);
      });

      test('ignores non-follow actions and tracks pending follow/unfollow '
          'actions until synced', () async {
        when(() => mockConnectionService.isOnline).thenReturn(false);

        await service.queueAction(
          type: PendingActionType.like,
          targetId: 'a' * 64,
          authorPubkey: 'b' * 64,
        );
        expect(service.hasUnsettledFollowActions, isFalse);

        await service.queueAction(
          type: PendingActionType.unfollow,
          targetId: 'c' * 64,
        );
        expect(service.hasUnsettledFollowActions, isTrue);

        service.registerExecutor(
          PendingActionType.unfollow,
          (_) async {},
        );
        when(() => mockConnectionService.isOnline).thenReturn(true);
        await service.syncPendingActions();

        expect(service.hasUnsettledFollowActions, isFalse);
      });
    });
  });

  group('PendingAction model', () {
    test('creates action with correct default values', () {
      final action = PendingAction.create(
        type: PendingActionType.like,
        targetId: 'event123',
        userPubkey: testUserPubkey,
        authorPubkey: 'author123',
      );

      expect(action.id, isNotEmpty);
      expect(action.type, equals(PendingActionType.like));
      expect(action.targetId, equals('event123'));
      expect(action.status, equals(PendingActionStatus.pending));
      expect(action.retryCount, equals(0));
    });

    test('isPositiveAction returns correct values', () {
      expect(
        PendingAction.create(
          type: PendingActionType.like,
          targetId: 'test',
          userPubkey: testUserPubkey,
        ).isPositiveAction,
        isTrue,
      );
      expect(
        PendingAction.create(
          type: PendingActionType.unlike,
          targetId: 'test',
          userPubkey: testUserPubkey,
        ).isPositiveAction,
        isFalse,
      );
      expect(
        PendingAction.create(
          type: PendingActionType.follow,
          targetId: 'test',
          userPubkey: testUserPubkey,
        ).isPositiveAction,
        isTrue,
      );
    });

    test('oppositeType returns correct type', () {
      final like = PendingAction.create(
        type: PendingActionType.like,
        targetId: 'test',
        userPubkey: testUserPubkey,
      );
      expect(like.oppositeType, equals(PendingActionType.unlike));

      final follow = PendingAction.create(
        type: PendingActionType.follow,
        targetId: 'test',
        userPubkey: testUserPubkey,
      );
      expect(follow.oppositeType, equals(PendingActionType.unfollow));
    });

    test('cancels returns true for opposite actions on same target', () {
      final like = PendingAction.create(
        type: PendingActionType.like,
        targetId: 'event123',
        userPubkey: testUserPubkey,
      );
      final unlike = PendingAction.create(
        type: PendingActionType.unlike,
        targetId: 'event123',
        userPubkey: testUserPubkey,
      );

      expect(like.cancels(unlike), isTrue);
      expect(unlike.cancels(like), isTrue);
    });

    test('cancels returns false for different targets', () {
      final like1 = PendingAction.create(
        type: PendingActionType.like,
        targetId: 'event123',
        userPubkey: testUserPubkey,
      );
      final unlike2 = PendingAction.create(
        type: PendingActionType.unlike,
        targetId: 'event456',
        userPubkey: testUserPubkey,
      );

      expect(like1.cancels(unlike2), isFalse);
    });
  });
}
