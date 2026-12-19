import 'dart:async';

import 'package:cache_sync/cache_sync.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quest_repository/quest_repository.dart';
import 'package:test/test.dart';

import '../../../cache_sync/test/fake_cache_dao.dart';
import '../helpers/progress_json.dart';

class _MockQuestApiClient extends Mock implements QuestApiClient {}

class _FakeQuestReport extends Fake implements QuestReport {}

class _FakeQuestReferral extends Fake implements QuestReferral {}

class _FakeQuestFeaturingChoice extends Fake implements QuestFeaturingChoice {}

/// Delays the completion signal for a single write, after storing the data.
class _PendingWriteDao extends FakeCacheDao {
  final started = Completer<void>();
  final release = Completer<void>();
  bool holdNext = false;

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {
    await super.write(key: key, payload: payload, ttl: ttl);
    if (!holdNext) return;
    holdNext = false;
    started.complete();
    await release.future;
  }
}

/// A cache whose storage fails, as a full or corrupt disk would.
class _FailingCacheDao extends FakeCacheDao {
  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async => throw StateError('cache write failed');

  @override
  Future<void> delete(String key) async =>
      throw StateError('cache delete failed');
}

const _alice =
    'a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90';
const _bob = 'f0e1d2c3b4a5968778695a4b3c2d1e0ff0e1d2c3b4a5968778695a4b3c2d1e0f';

final _progressCache = QuestProgressCache(
  watch: (key, ttl, fetch, toJson) => CacheSync.watchOne<QuestProgressDocument>(
    key: key,
    ttl: ttl,
    fetch: fetch,
    fromJson: QuestProgressDocument.parse,
    toJson: toJson,
  ).map((result) => (data: result.data, isLive: result.isLive)),
  write: CacheSync.write<QuestProgressDocument>,
  invalidate: CacheSync.invalidate,
);

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeQuestReport());
    registerFallbackValue(_FakeQuestReferral());
    registerFallbackValue(_FakeQuestFeaturingChoice());
  });

  group(QuestRepository, () {
    late _MockQuestApiClient client;
    late FakeCacheDao cacheDao;
    late DateTime now;
    late List<QuestRepository> repositories;

    QuestRepository build({String pubkey = _alice}) {
      final repository = QuestRepository(
        pubkey: pubkey,
        client: client,
        cache: _progressCache,
        resolveTimeZone: () async => 'Europe/London',
        now: () => now,
      );
      repositories.add(repository);
      return repository;
    }

    void stubFetch(QuestProgressDocument document, {String pubkey = _alice}) {
      when(
        () => client.fetchProgress(
          pubkey: pubkey,
          timeZone: any(named: 'timeZone'),
        ),
      ).thenAnswer((_) async => document);
    }

    void stubReport(QuestProgressDocument document) {
      when(
        () => client.reportQuest(
          pubkey: any(named: 'pubkey'),
          report: any(named: 'report'),
        ),
      ).thenAnswer((_) async => document);
    }

    QuestReport capturedReport() =>
        verify(
              () => client.reportQuest(
                pubkey: _alice,
                report: captureAny(named: 'report'),
              ),
            ).captured.single
            as QuestReport;

    setUp(() async {
      client = _MockQuestApiClient();
      cacheDao = FakeCacheDao();
      await CacheSync.init(dao: cacheDao);
      now = DateTime.utc(2026, 11, 25, 12);
      repositories = [];
    });

    tearDown(() async {
      for (final repository in repositories) {
        await repository.dispose();
      }
    });

    group('watchProgress', () {
      test(
        'fetches in the resolved time zone and caches per account',
        () async {
          stubFetch(progressDocument(today: 3));
          final repository = build();

          final emitted = await repository.watchProgress().toList();

          expect(emitted.single.today, equals(3));
          verify(
            () =>
                client.fetchProgress(pubkey: _alice, timeZone: 'Europe/London'),
          ).called(1);
          final cached = await cacheDao.readEntry(
            '$_alice:thirty_days_quest_progress',
          );
          expect(cached, isNotNull);
          expect(repository.currentProgress?.today, equals(3));
        },
      );

      test('emits the cached progress before the live progress', () async {
        stubFetch(progressDocument(today: 3));
        await build().watchProgress().drain<void>();
        stubFetch(progressDocument(today: 4));

        final emitted = await build().watchProgress().toList();

        expect(emitted.map((p) => p.today), equals([3, 4]));
      });

      for (final watchFirst in [true, false]) {
        test(
          'the later live response wins when watchFirst is $watchFirst',
          () async {
            final started = Completer<void>();
            final slow = Completer<QuestProgressDocument>();
            when(
              () => client.fetchProgress(
                pubkey: _alice,
                timeZone: any(named: 'timeZone'),
              ),
            ).thenAnswer((_) {
              started.complete();
              return slow.future;
            });
            final repository = build();
            final first = watchFirst
                ? repository.watchProgress().toList()
                : repository.refreshProgress().then((progress) => [progress]);
            await started.future;
            stubFetch(progressDocument(today: 6));
            if (watchFirst) {
              expect((await repository.refreshProgress()).today, 6);
            } else {
              expect((await repository.watchProgress().last).today, 6);
            }
            slow.complete(progressDocument(today: 5));
            final result = await first;
            expect(repository.currentProgress?.today, 6);
            expect(
              result.map((progress) => progress.today),
              watchFirst ? isEmpty : [6],
            );
            final cached = await cacheDao.readEntry(
              repository.progressCacheKey,
            );
            expect(
              QuestProgressDocument.parse(cached!.payload).progress.today,
              6,
            );
          },
        );
      }

      test(
        'an action sees a winning watch before its cache write returns',
        () async {
          final pending = _PendingWriteDao();
          await CacheSync.init(dao: pending);
          final repository = build();
          stubFetch(progressDocument(today: 10));
          await repository.refreshProgress();
          now = now.add(const Duration(days: 1));

          final started = Completer<void>();
          final slow = Completer<QuestProgressDocument>();
          when(
            () => client.fetchProgress(
              pubkey: _alice,
              timeZone: any(named: 'timeZone'),
            ),
          ).thenAnswer((_) {
            started.complete();
            return slow.future;
          });
          final action = repository.reportAppAction(QuestAppAction.messageSent);
          await started.future;
          stubFetch(progressDocument(today: 11));
          stubReport(
            progressDocument(today: 11, days: {11: withState('done')}),
          );
          pending.holdNext = true;
          final watch = repository.watchProgress().toList();
          await pending.started.future;
          slow.complete(progressDocument(today: 11));
          final reported = await action;
          pending.release.complete();
          await watch;
          expect(reported?.day, 11);
          expect(
            repository.currentProgress?.days[10].state,
            QuestDayState.done,
          );
        },
      );

      test('a stale cache cannot replace known live progress', () async {
        final repository = build();
        stubFetch(progressDocument(today: 4));
        await repository.refreshProgress();
        expect(repository.currentProgress?.today, 4);
        await cacheDao.write(
          key: repository.progressCacheKey,
          payload: progressDocument(today: 3).json,
        );
        stubFetch(progressDocument(today: 5));

        final values = await repository.watchProgress().toList();
        expect(values.map((progress) => progress.today), [5]);
        expect(repository.currentProgress?.today, 5);
      });

      test("never shows another account's cached progress", () async {
        stubFetch(progressDocument(today: 3));
        await build().watchProgress().drain<void>();
        when(
          () => client.fetchProgress(
            pubkey: _bob,
            timeZone: any(named: 'timeZone'),
          ),
        ).thenThrow(const QuestNetworkException('offline'));
        final bobs = build(pubkey: _bob);
        final emitted = <QuestProgress>[];

        await expectLater(
          bobs.watchProgress().forEach(emitted.add),
          throwsA(isA<QuestNetworkException>()),
        );
        expect(emitted, isEmpty);
        expect(bobs.currentProgress, isNull);
      });

      test('keeps an unknown quest id from the server', () async {
        stubFetch(
          progressDocument(
            days: {
              4: (
                questId: 'future_quest',
                confirmation: 'carrier_pigeon',
                state: 'paused',
              ),
            },
          ),
        );
        final repository = build();

        final progress = await repository.watchProgress().last;

        final day4 = progress.days[3];
        expect(day4.questId, equals('future_quest'));
        expect(day4.confirmation, equals(QuestConfirmation.unknown));
        expect(day4.state, equals(QuestDayState.locked));
      });

      test('skips a corrupt cache entry and shows the live progress', () async {
        await cacheDao.write(
          key: '$_alice:thirty_days_quest_progress',
          payload: '{"version": "nope"}',
        );
        stubFetch(progressDocument(today: 5));

        final emitted = await build().watchProgress().toList();

        expect(emitted.map((p) => p.today), equals([5]));
      });

      test('forwards a failed request after the cached progress', () async {
        stubFetch(progressDocument(today: 3));
        await build().watchProgress().drain<void>();
        when(
          () => client.fetchProgress(
            pubkey: _alice,
            timeZone: any(named: 'timeZone'),
          ),
        ).thenThrow(
          const QuestApiError(statusCode: 500, code: QuestApiErrorCode.unknown),
        );
        final emitted = <QuestProgress>[];

        await expectLater(
          build().watchProgress().forEach(emitted.add),
          throwsA(isA<QuestApiError>()),
        );
        expect(emitted.map((p) => p.today), equals([3]));
      });

      test('publishes each value to progressChanges', () async {
        stubFetch(progressDocument(today: 6));
        final repository = build();
        final changes = <QuestProgress>[];
        final subscription = repository.progressChanges.listen(changes.add);

        await repository.watchProgress().drain<void>();
        await pumpEventQueue();

        expect(changes.map((p) => p.today), equals([6]));
        await subscription.cancel();
      });
    });

    group('refreshProgress', () {
      test('fetches, caches and returns the progress', () async {
        stubFetch(progressDocument(today: 7));
        final repository = build();

        final progress = await repository.refreshProgress();

        expect(progress.today, equals(7));
        expect(repository.currentProgress, equals(progress));
        final emitted = await build().watchProgress().first;
        expect(emitted.today, equals(7));
      });
    });

    group('reportAppAction', () {
      test(
        'reports the open app-confirmed day with only its id and day',
        () async {
          stubFetch(progressDocument(today: 11));
          stubReport(
            progressDocument(today: 11, days: {11: withState('done')}),
          );
          final repository = build();
          await repository.refreshProgress();

          final reported = await repository.reportAppAction(
            QuestAppAction.messageSent,
          );

          expect(reported?.day, equals(11));
          final report = capturedReport();
          expect(
            report.toJson(),
            equals({'questId': 'send_message', 'day': 11}),
          );
          expect(
            repository.currentProgress?.days[10].state,
            QuestDayState.done,
          );
        },
      );

      test('caches the progress the report returns', () async {
        stubFetch(progressDocument(today: 11));
        stubReport(progressDocument(today: 11, days: {11: withState('done')}));
        final repository = build();
        await repository.refreshProgress();

        await repository.reportAppAction(QuestAppAction.messageSent);

        when(
          () => client.fetchProgress(
            pubkey: _alice,
            timeZone: any(named: 'timeZone'),
          ),
        ).thenThrow(const QuestNetworkException('offline'));
        final emitted = <QuestProgress>[];
        await expectLater(
          build().watchProgress().forEach(emitted.add),
          throwsA(isA<QuestNetworkException>()),
        );
        expect(emitted.single.days[10].state, equals(QuestDayState.done));
      });

      test('reads progress first when none is known yet', () async {
        stubFetch(progressDocument(today: 16));
        stubReport(progressDocument(today: 16, days: {16: withState('done')}));

        final reported = await build().reportAppAction(
          QuestAppAction.groupChatCreated,
        );

        expect(reported?.questId, equals('start_group_chat'));
        verify(
          () => client.fetchProgress(pubkey: _alice, timeZone: 'Europe/London'),
        ).called(1);
      });

      test('reuses progress read within the freshness window', () async {
        stubFetch(progressDocument(today: 26));
        stubReport(progressDocument(today: 26, days: {26: withState('done')}));
        final repository = build();
        await repository.refreshProgress();
        now = now.add(
          QuestRepository.defaultProgressTtl - const Duration(seconds: 1),
        );

        await repository.reportAppAction(QuestAppAction.listShared);

        verify(
          () => client.fetchProgress(
            pubkey: _alice,
            timeZone: any(named: 'timeZone'),
          ),
        ).called(1);
        expect(capturedReport().questId, equals('share_list'));
      });

      test('rereads stale progress before deciding', () async {
        stubFetch(progressDocument(today: 10));
        final repository = build();
        await repository.refreshProgress();
        now = now.add(QuestRepository.defaultProgressTtl);
        stubFetch(progressDocument(today: 11));
        stubReport(progressDocument(today: 11, days: {11: withState('done')}));

        final reported = await repository.reportAppAction(
          QuestAppAction.messageSent,
        );

        expect(reported?.day, equals(11));
      });

      test('reports nothing for a day that has not unlocked', () async {
        stubFetch(progressDocument(today: 10));

        final reported = await build().reportAppAction(
          QuestAppAction.messageSent,
        );

        expect(reported, isNull);
        verifyNever(
          () => client.reportQuest(
            pubkey: any(named: 'pubkey'),
            report: any(named: 'report'),
          ),
        );
      });

      test('sends no request once the matching day is done', () async {
        stubFetch(progressDocument(days: {11: withState('done')}));
        final repository = build();
        await repository.refreshProgress();
        now = now.add(const Duration(days: 1));

        final reported = await repository.reportAppAction(
          QuestAppAction.messageSent,
        );

        expect(reported, isNull);
        verify(
          () => client.fetchProgress(
            pubkey: _alice,
            timeZone: any(named: 'timeZone'),
          ),
        ).called(1);
        verifyNever(
          () => client.reportQuest(
            pubkey: any(named: 'pubkey'),
            report: any(named: 'report'),
          ),
        );
      });

      for (final status in [
        'completed',
        'expired',
        'holdout',
        'not_eligible',
      ]) {
        test('sends no request for a $status account', () async {
          stubFetch(
            status == 'completed' || status == 'expired'
                ? progressDocument(status: status)
                : QuestProgressDocument.parse(
                    '{"version":1,"status":"$status","days":[]}',
                  ),
          );
          final repository = build();
          await repository.refreshProgress();
          now = now.add(const Duration(days: 1));

          final reported = await repository.reportAppAction(
            QuestAppAction.messageSent,
          );

          expect(reported, isNull);
          verify(
            () => client.fetchProgress(
              pubkey: _alice,
              timeZone: any(named: 'timeZone'),
            ),
          ).called(1);
          verifyNever(
            () => client.reportQuest(
              pubkey: any(named: 'pubkey'),
              report: any(named: 'report'),
            ),
          );
        });
      }

      test('reports nothing for a day the server confirms itself', () async {
        stubFetch(
          progressDocument(
            days: {11: (questId: null, confirmation: 'public', state: null)},
          ),
        );

        final reported = await build().reportAppAction(
          QuestAppAction.messageSent,
        );

        expect(reported, isNull);
      });

      test(
        'reports nothing when a protected account has a substitute',
        () async {
          stubFetch(
            progressDocument(
              days: {
                11: (
                  questId: 'follow_more_creators',
                  confirmation: 'public',
                  state: null,
                ),
              },
            ),
          );

          final reported = await build().reportAppAction(
            QuestAppAction.messageSent,
          );

          expect(reported, isNull);
        },
      );

      test(
        'reports the earliest open invite quest for an invite share',
        () async {
          stubFetch(progressDocument(days: {7: withState('done')}));
          stubReport(
            progressDocument(
              days: {7: withState('done'), 15: withState('done')},
            ),
          );

          final reported = await build().reportAppAction(
            QuestAppAction.inviteLinkShared,
          );

          expect(reported?.day, equals(15));
          expect(capturedReport().questId, equals('share_invite_link'));
        },
      );

      test(
        'reports the newer invite quest while a refresh is caching progress',
        () async {
          final pending = _PendingWriteDao();
          await CacheSync.init(dao: pending);
          final repository = build();
          stubFetch(progressDocument());
          stubReport(
            progressDocument(
              days: {7: withState('done'), 15: withState('done')},
            ),
          );

          pending.holdNext = true;
          final reported = repository.reportAppAction(
            QuestAppAction.inviteLinkShared,
          );
          await pending.started.future;

          try {
            stubFetch(progressDocument(days: {7: withState('done')}));
            await repository.watchProgress().drain<void>();
            expect(
              repository.currentProgress?.days[6].state,
              QuestDayState.done,
            );
          } finally {
            pending.release.complete();
          }

          expect((await reported)?.day, 15);
          expect(capturedReport().questId, 'share_invite_link');
        },
      );

      test(
        'reports against a live watch before its cache write returns',
        () async {
          final pending = _PendingWriteDao();
          await CacheSync.init(dao: pending);
          final repository = build();
          stubFetch(progressDocument());
          await repository.refreshProgress();
          stubFetch(progressDocument(days: {7: withState('done')}));
          stubReport(
            progressDocument(
              days: {7: withState('done'), 15: withState('done')},
            ),
          );

          pending.holdNext = true;
          final watch = repository.watchProgress().drain<void>();
          await pending.started.future;
          QuestDay? reported;
          try {
            reported = await repository.reportAppAction(
              QuestAppAction.inviteLinkShared,
            );
          } finally {
            pending.release.complete();
            await watch;
          }

          expect(reported?.day, 15);
          expect(capturedReport().questId, 'share_invite_link');
        },
      );

      test('maps each action to its quest', () async {
        final expected = {
          QuestAppAction.messageSent: (11, 'send_message'),
          QuestAppAction.inviteLinkShared: (7, 'invite_friend'),
          QuestAppAction.groupChatCreated: (16, 'start_group_chat'),
          QuestAppAction.videoSharedOutside: (20, 'share_external'),
          QuestAppAction.videoSharedToGroup: (21, 'share_to_group'),
          QuestAppAction.listShared: (26, 'share_list'),
        };
        for (final MapEntry(key: action, value: (day, questId))
            in expected.entries) {
          stubFetch(progressDocument());
          stubReport(progressDocument(days: {day: withState('done')}));

          final reported = await build().reportAppAction(action);

          expect(reported?.day, equals(day), reason: action.name);
          expect(capturedReport().questId, equals(questId));
        }
      });

      test('reports a quest once when two actions race', () async {
        stubFetch(progressDocument(today: 11));
        final reply = Completer<QuestProgressDocument>();
        when(
          () => client.reportQuest(
            pubkey: any(named: 'pubkey'),
            report: any(named: 'report'),
          ),
        ).thenAnswer((_) => reply.future);
        final repository = build();

        final first = repository.reportAppAction(QuestAppAction.messageSent);
        final second = repository.reportAppAction(QuestAppAction.messageSent);
        await pumpEventQueue();
        reply.complete(
          progressDocument(today: 11, days: {11: withState('done')}),
        );

        expect(await first, isNotNull);
        expect(await second, isNull);
        verify(
          () => client.reportQuest(
            pubkey: any(named: 'pubkey'),
            report: any(named: 'report'),
          ),
        ).called(1);
      });

      test('reports even when the progress cannot be cached', () async {
        await CacheSync.init(dao: _FailingCacheDao());
        stubFetch(progressDocument(today: 11));
        stubReport(progressDocument(today: 11, days: {11: withState('done')}));
        final repository = build();

        final reported = await repository.reportAppAction(
          QuestAppAction.messageSent,
        );

        expect(reported?.day, equals(11));
        expect(
          repository.currentProgress?.days[10].state,
          equals(QuestDayState.done),
        );
      });

      test('rethrows a rejected report and keeps serving later ones', () async {
        stubFetch(progressDocument(today: 11));
        when(
          () => client.reportQuest(
            pubkey: any(named: 'pubkey'),
            report: any(named: 'report'),
          ),
        ).thenThrow(
          const QuestApiError(
            statusCode: 410,
            code: QuestApiErrorCode.deadlinePassed,
          ),
        );
        final repository = build();

        await expectLater(
          repository.reportAppAction(QuestAppAction.messageSent),
          throwsA(isA<QuestApiError>()),
        );
        stubReport(progressDocument(today: 11, days: {26: withState('done')}));
        stubFetch(progressDocument(today: 26));
        now = now.add(QuestRepository.defaultProgressTtl);

        final reported = await repository.reportAppAction(
          QuestAppAction.listShared,
        );
        expect(reported?.day, equals(26));
      });
    });

    group('recordReferral', () {
      test('records the inviter for this account', () async {
        when(
          () => client.recordReferral(
            pubkey: any(named: 'pubkey'),
            referral: any(named: 'referral'),
          ),
        ).thenAnswer((_) async {});

        await build().recordReferral(_bob);

        final referral =
            verify(
                  () => client.recordReferral(
                    pubkey: _alice,
                    referral: captureAny(named: 'referral'),
                  ),
                ).captured.single
                as QuestReferral;
        expect(referral.inviterPubkeyHex, equals(_bob));
      });
    });

    group('setFeaturingOptIn', () {
      test('saves the choice and drops the cached progress', () async {
        stubFetch(progressDocument(today: 11));
        when(
          () => client.setFeaturing(
            pubkey: any(named: 'pubkey'),
            choice: any(named: 'choice'),
          ),
        ).thenAnswer((_) async {});
        final repository = build();
        await repository.refreshProgress();

        await repository.setFeaturingOptIn(optIn: true);

        final choice =
            verify(
                  () => client.setFeaturing(
                    pubkey: _alice,
                    choice: captureAny(named: 'choice'),
                  ),
                ).captured.single
                as QuestFeaturingChoice;
        expect(choice.optIn, isTrue);
        expect(
          await cacheDao.readEntry('$_alice:thirty_days_quest_progress'),
          isNull,
        );
      });

      test('sends a later choice only after the earlier one settles', () async {
        final optIn = Completer<void>();
        final sent = <bool>[];
        when(
          () => client.setFeaturing(
            pubkey: any(named: 'pubkey'),
            choice: any(named: 'choice'),
          ),
        ).thenAnswer((invocation) {
          final choice =
              invocation.namedArguments[#choice] as QuestFeaturingChoice;
          sent.add(choice.optIn);
          return choice.optIn ? optIn.future : Future<void>.value();
        });
        final repository = build();

        final first = repository.setFeaturingOptIn(optIn: true);
        final second = repository.setFeaturingOptIn(optIn: false);
        await pumpEventQueue();

        expect(sent, equals([true]));
        optIn.complete();
        await Future.wait([first, second]);
        expect(sent, equals([true, false]));
      });

      test('sends a later choice after an earlier one fails', () async {
        final sent = <bool>[];
        when(
          () => client.setFeaturing(
            pubkey: any(named: 'pubkey'),
            choice: any(named: 'choice'),
          ),
        ).thenAnswer((invocation) async {
          final choice =
              invocation.namedArguments[#choice] as QuestFeaturingChoice;
          sent.add(choice.optIn);
          if (choice.optIn) throw const QuestNetworkException('offline');
        });
        final repository = build();

        final first = repository.setFeaturingOptIn(optIn: true);
        final second = repository.setFeaturingOptIn(optIn: false);

        await expectLater(first, throwsA(isA<QuestNetworkException>()));
        await second;
        expect(sent, equals([true, false]));
      });

      test('saves the choice even when the cache cannot be cleared', () async {
        await CacheSync.init(dao: _FailingCacheDao());
        stubFetch(progressDocument(today: 11));
        stubReport(progressDocument(today: 11, days: {11: withState('done')}));
        when(
          () => client.setFeaturing(
            pubkey: any(named: 'pubkey'),
            choice: any(named: 'choice'),
          ),
        ).thenAnswer((_) async {});
        final repository = build();
        await repository.refreshProgress();

        await repository.setFeaturingOptIn(optIn: true);
        await repository.reportAppAction(QuestAppAction.messageSent);

        verify(
          () => client.fetchProgress(
            pubkey: _alice,
            timeZone: any(named: 'timeZone'),
          ),
        ).called(2);
      });

      test('makes the next report reread progress', () async {
        stubFetch(progressDocument(today: 11));
        stubReport(progressDocument(today: 11, days: {11: withState('done')}));
        when(
          () => client.setFeaturing(
            pubkey: any(named: 'pubkey'),
            choice: any(named: 'choice'),
          ),
        ).thenAnswer((_) async {});
        final repository = build();
        await repository.refreshProgress();

        await repository.setFeaturingOptIn(optIn: false);
        await repository.reportAppAction(QuestAppAction.messageSent);

        verify(
          () => client.fetchProgress(
            pubkey: _alice,
            timeZone: any(named: 'timeZone'),
          ),
        ).called(2);
      });

      test(
        'keeps a concurrent watchProgress read from overwriting a newer report',
        () async {
          final slowRead = Completer<QuestProgressDocument>();
          var fetchCalls = 0;
          when(
            () => client.fetchProgress(
              pubkey: _alice,
              timeZone: any(named: 'timeZone'),
            ),
          ).thenAnswer((_) {
            fetchCalls++;
            return fetchCalls == 1
                ? Future.value(progressDocument(today: 11))
                : slowRead.future;
          });
          stubReport(
            progressDocument(today: 11, days: {11: withState('done')}),
          );
          final repository = build();
          await repository.refreshProgress();

          final watchDone = repository.watchProgress().toList();
          await pumpEventQueue();
          await repository.reportAppAction(QuestAppAction.messageSent);

          slowRead.complete(progressDocument(today: 11));
          await watchDone;

          expect(
            repository.currentProgress?.days[10].state,
            equals(QuestDayState.done),
          );
          final cached = await cacheDao.readEntry(
            '$_alice:thirty_days_quest_progress',
          );
          expect(
            QuestProgressDocument.parse(
              cached!.payload,
            ).progress.days[10].state,
            equals(QuestDayState.done),
          );
        },
      );

      test(
        'keeps a concurrent refreshProgress read from restoring invalidated '
        'featuring cache',
        () async {
          final slowRead = Completer<QuestProgressDocument>();
          when(
            () => client.fetchProgress(
              pubkey: _alice,
              timeZone: any(named: 'timeZone'),
            ),
          ).thenAnswer((_) => slowRead.future);
          when(
            () => client.setFeaturing(
              pubkey: _alice,
              choice: any(named: 'choice'),
            ),
          ).thenAnswer((_) async {});
          final repository = build();
          final refresh = repository.refreshProgress();
          await pumpEventQueue();

          await repository.setFeaturingOptIn(optIn: true);
          slowRead.complete(progressDocument(today: 29));
          await refresh;

          expect(
            await cacheDao.readEntry('$_alice:thirty_days_quest_progress'),
            isNull,
          );
          expect(repository.currentProgress, isNull);
        },
      );

      test(
        'refreshes after local midnight even within the five-minute TTL',
        () async {
          now = DateTime(2026, 11, 25, 23, 59);
          var fetchCalls = 0;
          when(
            () => client.fetchProgress(
              pubkey: _alice,
              timeZone: any(named: 'timeZone'),
            ),
          ).thenAnswer((_) async {
            fetchCalls++;
            return fetchCalls == 1
                ? progressDocument(today: 10)
                : progressDocument(today: 11);
          });
          stubReport(
            progressDocument(today: 11, days: {11: withState('done')}),
          );
          final repository = build();
          await repository.refreshProgress();

          // Two minutes later it is past local midnight and day 11 unlocked.
          now = DateTime(2026, 11, 26, 0, 1);
          final reported = await repository.reportAppAction(
            QuestAppAction.messageSent,
          );

          expect(reported?.day, equals(11));
          expect(fetchCalls, equals(2));
        },
      );
    });

    group('freshness', () {
      // A day unlocks at local midnight, so a snapshot only describes the
      // day its request started in, however late the response lands, and
      // only while the clock keeps moving forward.
      void stubFetches(List<Future<QuestProgressDocument> Function()> replies) {
        var calls = 0;
        when(
          () => client.fetchProgress(
            pubkey: _alice,
            timeZone: any(named: 'timeZone'),
          ),
        ).thenAnswer((_) => replies[calls++]());
      }

      test('treats a refresh sent before midnight as stale after it', () async {
        final beforeMidnight = Completer<QuestProgressDocument>();
        stubFetches([
          () => beforeMidnight.future,
          () async => progressDocument(today: 11),
        ]);
        stubReport(progressDocument(today: 11, days: {11: withState('done')}));
        final repository = build();
        now = DateTime(2026, 11, 25, 23, 59, 59);
        final refresh = repository.refreshProgress();
        await pumpEventQueue();

        now = DateTime(2026, 11, 26, 0, 0, 1);
        beforeMidnight.complete(progressDocument(today: 10));
        await refresh;
        now = DateTime(2026, 11, 26, 0, 0, 30);
        final reported = await repository.reportAppAction(
          QuestAppAction.messageSent,
        );

        expect(reported?.day, equals(11));
      });

      test(
        'treats a watched read sent before midnight as stale after it',
        () async {
          final beforeMidnight = Completer<QuestProgressDocument>();
          stubFetches([
            () => beforeMidnight.future,
            () async => progressDocument(today: 11),
          ]);
          stubReport(
            progressDocument(today: 11, days: {11: withState('done')}),
          );
          final repository = build();
          now = DateTime(2026, 11, 25, 23, 59, 59);
          final watched = repository.watchProgress().toList();
          await pumpEventQueue();

          now = DateTime(2026, 11, 26, 0, 0, 1);
          beforeMidnight.complete(progressDocument(today: 10));
          await watched;
          now = DateTime(2026, 11, 26, 0, 0, 30);
          final reported = await repository.reportAppAction(
            QuestAppAction.messageSent,
          );

          expect(reported?.day, equals(11));
        },
      );

      test('treats progress as stale once the clock moves back', () async {
        // A clock set back can land before the last read on the same day;
        // that read's age is then unknown, so it is not trusted.
        stubFetches([
          () async => progressDocument(today: 10),
          () async => progressDocument(today: 11),
        ]);
        stubReport(progressDocument(today: 11, days: {11: withState('done')}));
        final repository = build();
        now = DateTime(2026, 11, 25, 12, 5);
        await repository.refreshProgress();

        now = DateTime(2026, 11, 25, 11);
        final reported = await repository.reportAppAction(
          QuestAppAction.messageSent,
        );

        expect(reported?.day, equals(11));
      });

      test('treats a report sent before midnight as stale after it', () async {
        stubFetches([
          () async => progressDocument(today: 10),
          () async => progressDocument(
            today: 11,
            days: {7: withState('done')},
          ),
        ]);
        final inviteReply = Completer<QuestProgressDocument>();
        var reports = 0;
        when(
          () => client.reportQuest(
            pubkey: any(named: 'pubkey'),
            report: any(named: 'report'),
          ),
        ).thenAnswer(
          (_) => reports++ == 0
              ? inviteReply.future
              : Future.value(
                  progressDocument(
                    today: 11,
                    days: {7: withState('done'), 11: withState('done')},
                  ),
                ),
        );
        final repository = build();
        now = DateTime(2026, 11, 25, 23, 59);
        await repository.refreshProgress();

        now = DateTime(2026, 11, 25, 23, 59, 59);
        final invite = repository.reportAppAction(
          QuestAppAction.inviteLinkShared,
        );
        await pumpEventQueue();
        now = DateTime(2026, 11, 26, 0, 0, 1);
        inviteReply.complete(
          progressDocument(today: 10, days: {7: withState('done')}),
        );
        await invite;
        now = DateTime(2026, 11, 26, 0, 0, 30);
        final reported = await repository.reportAppAction(
          QuestAppAction.messageSent,
        );

        expect(reported?.day, equals(11));
      });
    });

    group('dispose', () {
      test('keeps a read that lands afterwards out of the cache', () async {
        final reply = Completer<QuestProgressDocument>();
        when(
          () => client.fetchProgress(
            pubkey: _alice,
            timeZone: any(named: 'timeZone'),
          ),
        ).thenAnswer((_) => reply.future);
        final repository = build();
        final read = repository.watchProgress().toList();
        await pumpEventQueue();

        // Sign-out clears the account's entries, then disposes the repository.
        await CacheSync.invalidatePrefix(_alice);
        await repository.dispose();
        reply.complete(progressDocument(today: 3));
        await read;

        expect(
          await cacheDao.readEntry('$_alice:thirty_days_quest_progress'),
          isNull,
        );
      });

      test('keeps a report that lands afterwards out of the cache', () async {
        stubFetch(progressDocument(today: 11));
        final reply = Completer<QuestProgressDocument>();
        when(
          () => client.reportQuest(
            pubkey: any(named: 'pubkey'),
            report: any(named: 'report'),
          ),
        ).thenAnswer((_) => reply.future);
        final repository = build();
        await repository.refreshProgress();
        final report = repository.reportAppAction(QuestAppAction.messageSent);
        await pumpEventQueue();

        await CacheSync.invalidatePrefix(_alice);
        await repository.dispose();
        reply.complete(
          progressDocument(today: 11, days: {11: withState('done')}),
        );
        await report;

        expect(
          await cacheDao.readEntry('$_alice:thirty_days_quest_progress'),
          isNull,
        );
      });

      test('closes progressChanges', () async {
        final repository = QuestRepository(
          pubkey: _alice,
          client: client,
          cache: _progressCache,
          resolveTimeZone: () async => 'UTC',
        );
        final done = repository.progressChanges.toList();

        await repository.dispose();

        expect(await done, isEmpty);
      });
    });
  });
}
