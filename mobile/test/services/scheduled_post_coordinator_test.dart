// ABOUTME: Tests for ScheduledPostCoordinator: the sweep order (settled rows,
// ABOUTME: hand-off, sync, client fallback, finalize), owner scoping, and the
// ABOUTME: user actions cancel / reschedule / publish now / retry.

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/repositories/scheduled_posts_repository.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/schedule_api_client.dart';
import 'package:openvine/services/scheduled_post_coordinator.dart';
import 'package:openvine/services/video_publish/published_series_episode.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockScheduleApiClient extends Mock implements ScheduleApiClient {}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

class _MockCollaboratorInviteService extends Mock
    implements CollaboratorInviteService {}

class _FakeEvent extends Fake implements Event {}

/// Lets an action finish between a Library read and the repository write.
class _Outbox extends ScheduledPostsRepository {
  _Outbox({
    required super.dao,
    required super.client,
    required super.ownerPubkey,
    required super.now,
  });

  Future<void> Function()? afterNextRead;

  @override
  Future<ScheduledPost?> getById(String eventId) async {
    final post = await super.getById(eventId);
    final hook = afterNextRead;
    afterNextRead = null;
    await hook?.call();
    return post;
  }
}

/// Holds the [pendingCallToGate]th [pending] read until [gate] completes.
class _GatedPendingRepository extends ScheduledPostsRepository {
  _GatedPendingRepository({
    required super.dao,
    required super.client,
    required super.ownerPubkey,
    required super.now,
    required this.pendingCallToGate,
  });

  final int pendingCallToGate;
  final gate = Completer<void>();
  final reachedGate = Completer<void>();
  var _pendingCalls = 0;

  @override
  Future<List<ScheduledPost>> pending() async {
    _pendingCalls++;
    if (_pendingCalls == pendingCallToGate) {
      reachedGate.complete();
      await gate.future;
    }
    return super.pending();
  }
}

void main() {
  const owner =
      'a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2';
  const collaborator =
      'b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2c3';
  final start = DateTime.utc(2026, 9, 22, 12);
  final publishAt = DateTime.utc(2026, 9, 23, 9);

  late AppDatabase database;
  late _MockScheduleApiClient client;
  late _MockDraftStorageService draftService;
  late _MockCollaboratorInviteService inviteService;
  late _Outbox repository;
  late ScheduledPostCoordinator coordinator;
  late StreamController<bool> foreground;
  late StreamController<void> reconnect;
  late DateTime now;
  late String currentPubkey;
  late List<Event> broadcasts;
  late EventPublishOutcome broadcastOutcome;
  late Object? broadcastError;
  late Future<void> Function()? duringBroadcast;
  late List<(Event, String?)> recorded;
  late List<(Event, ScheduledPost?)> seriesAppends;
  late SeriesEpisodeOutcome seriesOutcome;
  late Set<String> retryingEpisodes;
  late Future<void> Function()? duringSeriesAppend;
  late Future<void> Function()? duringSign;
  late int signCalls;
  late List<bool> interactiveSigns;
  late bool signerFails;
  late String signingPubkey;
  late bool dropOwnershipDuringSign;
  late bool leaveForegroundDuringSign;

  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(PublishStatus.draft);
  });

  setUp(() {
    database = AppDatabase.test(NativeDatabase.memory());
    client = _MockScheduleApiClient();
    draftService = _MockDraftStorageService();
    inviteService = _MockCollaboratorInviteService();
    foreground = StreamController<bool>.broadcast();
    reconnect = StreamController<void>.broadcast();
    now = start;
    currentPubkey = owner;
    broadcasts = [];
    broadcastOutcome = EventPublishOutcome.published;
    broadcastError = null;
    duringBroadcast = null;
    recorded = [];
    seriesAppends = [];
    seriesOutcome = SeriesEpisodeOutcome.settled;
    retryingEpisodes = {};
    duringSeriesAppend = null;
    duringSign = null;
    signCalls = 0;
    interactiveSigns = [];
    signerFails = false;
    signingPubkey = owner;
    dropOwnershipDuringSign = false;
    leaveForegroundDuringSign = false;

    repository = _Outbox(
      dao: database.scheduledPostsDao,
      client: client,
      ownerPubkey: owner,
      now: () => now,
    );
    coordinator = ScheduledPostCoordinator(
      repository: repository,
      broadcast: (event, {isRetry = false}) async {
        expect(isRetry, isTrue, reason: 'held events are retries');
        await duringBroadcast?.call();
        final error = broadcastError;
        if (error != null) throw error;
        broadcasts.add(event);
        return broadcastOutcome;
      },
      recordPublish: (event, {uploadId}) async =>
          recorded.add((event, uploadId)),
      sign:
          ({
            required int kind,
            required String content,
            List<List<String>>? tags,
            int? createdAt,
            bool allowUserInteraction = true,
          }) async {
            signCalls++;
            interactiveSigns.add(allowUserInteraction);
            await duringSign?.call();
            if (signerFails) return null;
            if (dropOwnershipDuringSign) currentPubkey = collaborator;
            if (leaveForegroundDuringSign) {
              foreground.add(false);
              await pumpEventQueue();
            }
            return Event(
              signingPubkey,
              kind,
              tags ?? [],
              content,
              createdAt: createdAt,
            );
          },
      draftService: draftService,
      collaboratorInviteService: inviteService,
      // Records the outbox row as it stands when the episode is added.
      appendToSeries: (event) async {
        seriesAppends.add((event, await repository.getById(event.id)));
        await duringSeriesAppend?.call();
        return retryingEpisodes.contains(event.id)
            ? SeriesEpisodeOutcome.retryLater
            : seriesOutcome;
      },
      appForegroundStream: foreground.stream,
      retryTriggerStream: reconnect.stream,
      outboxChangedStream: repository.changes,
      currentPubkey: () => currentPubkey,
      now: () => now,
    );

    when(() => draftService.deleteDraft(any())).thenAnswer((_) async {});
    when(
      () => draftService.updatePublishStatus(
        draftId: any(named: 'draftId'),
        status: any(named: 'status'),
      ),
    ).thenAnswer((_) async => true);
    when(
      () => draftService.updateScheduledAt(
        draftId: any(named: 'draftId'),
        scheduledAt: any(named: 'scheduledAt'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => inviteService.sendInvites(
        collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
        creatorPubkey: any(named: 'creatorPubkey'),
        videoAddress: any(named: 'videoAddress'),
        title: any(named: 'title'),
        thumbnailUrl: any(named: 'thumbnailUrl'),
        relayHint: any(named: 'relayHint'),
      ),
    ).thenAnswer(
      (_) async => const CollaboratorInviteBatchResult(results: {}),
    );
    when(
      () => client.list(),
    ).thenAnswer((_) async => const ScheduleListLoaded([]));
  });

  tearDown(() async {
    await coordinator.dispose();
    repository.dispose();
    await foreground.close();
    await reconnect.close();
    await database.close();
  });

  Event buildEvent({
    DateTime? at,
    String d = 'video-1',
    bool collab = false,
    String? series,
    String? proof,
  }) {
    return Event(
      owner,
      34236,
      [
        ['d', d],
        ['title', 'Plants'],
        ['image', 'https://cdn.example.com/thumb.jpg'],
        if (collab)
          ['p', collaborator, 'wss://relay.divine.video', 'collaborator'],
        if (series != null) ['a', '30005:$owner:$series', '', 'series'],
        if (proof != null) ['proofmode', proof],
      ],
      'A plant video',
      createdAt: (at ?? publishAt).millisecondsSinceEpoch ~/ 1000,
    );
  }

  Future<ScheduledPost> enqueue(
    Event event, {
    ScheduledPostStatus? status,
    String draftId = 'draft-1',
  }) async {
    final post = await repository.enqueue(
      event: event,
      draftId: draftId,
      uploadId: 'upload-1',
      expireAfterSecs: 86400,
    );
    if (status != null) {
      await database.scheduledPostsDao.updateStatus(
        eventId: event.id,
        status: status,
      );
    }
    return post;
  }

  void stubAccepted() {
    when(() => client.schedule(any())).thenAnswer((invocation) async {
      final event = invocation.positionalArguments.first as Event;
      return ScheduleSubmitAccepted(
        eventId: event.id,
        publishAt: event.createdAt,
      );
    });
  }

  ScheduledPostServerEntry serverEntry(
    Event event,
    ScheduledPostServerState state,
  ) => ScheduledPostServerEntry(
    eventId: event.id,
    kind: 34236,
    publishAt: event.createdAt,
    state: state,
    failureReason: '',
  );

  group(ScheduledPostCoordinator, () {
    group('sweep', () {
      test('hands a pending post to the relay', () async {
        stubAccepted();
        final event = buildEvent();
        await enqueue(event);

        await coordinator.sweep();

        expect(
          (await repository.getById(event.id))!.status,
          ScheduledPostStatus.scheduled,
        );
        expect(broadcasts, isEmpty);
      });

      group('a post an earlier app version signed with a PGP proof', () {
        const oldProof = '{"videoHash":"abc123","pgpSignature":"signature"}';
        const newProof = ['proofmode', '{"videoHash":"abc123"}'];

        for (final due in [false, true]) {
          test(
            'automatic cleanup never prompts the signer (due: $due)',
            () async {
              stubAccepted();
              signerFails = true;
              final event = buildEvent(proof: oldProof);
              await enqueue(event);
              if (due) now = publishAt;

              await coordinator.sweep();

              expect(interactiveSigns, [false]);
              if (due) {
                expect(broadcasts.single.id, event.id);
              } else {
                expect((await repository.list()).single.eventId, event.id);
                expect(
                  (await repository.list()).single.status,
                  ScheduledPostStatus.scheduled,
                );
              }
            },
          );
        }

        test('a real move still permits an interactive signature', () async {
          stubAccepted();
          final event = buildEvent(proof: oldProof);
          await enqueue(event);

          final outcome = await coordinator.reschedule(
            event.id,
            publishAt.add(const Duration(days: 1)),
          );

          expect(outcome, ScheduledPostActionOutcome.done);
          expect(interactiveSigns, [true]);
        });

        test('a same-second move keeps a held legacy event intact', () async {
          final event = buildEvent(proof: oldProof);
          await enqueue(event, status: ScheduledPostStatus.scheduled);

          final outcome = await coordinator.reschedule(
            event.id,
            publishAt.add(const Duration(milliseconds: 500)),
          );

          expect(outcome, ScheduledPostActionOutcome.done);
          expect((await repository.list()).single.eventId, event.id);
          expect(signCalls, 0);
          verifyNever(() => client.cancel(any()));
          verifyNever(() => client.schedule(any()));
        });

        test(
          'a restart after a lost first answer preserves the relay ID',
          () async {
            final event = buildEvent(proof: oldProof);
            final previous = ScheduledPostsRepository(
              dao: database.scheduledPostsDao,
              client: client,
              ownerPubkey: owner,
              now: () => now,
            );
            await previous.enqueue(event: event, draftId: 'draft-1');
            previous.dispose();
            // The server accepted the first POST before the app could save
            // the answer. A repeated enqueue must not reset that uncertainty.
            await enqueue(event);
            stubAccepted();
            when(() => client.list()).thenAnswer(
              (_) async => ScheduleListLoaded([
                serverEntry(event, ScheduledPostServerState.schedule),
              ]),
            );
            when(() => client.cancel(event.id))
                .thenAnswer((_) async => const ScheduleCancelled());

            await coordinator.sweep();

            expect(signCalls, 0);
            expect((await repository.list()).single.eventId, event.id);
            expect(coordinator.serverOnlyPosts, isEmpty);
            expect(
              await coordinator.cancel(event.id),
              ScheduledPostActionOutcome.done,
            );
            verify(() => client.cancel(event.id)).called(1);
          },
        );

        for (final refuse in [false, true]) {
          test(
            'a delayed signature leaves the post for direct publish (refused: $refuse)',
            () async {
              stubAccepted();
              final event = buildEvent(proof: oldProof);
              await enqueue(event);
              now = publishAt.subtract(const Duration(seconds: 130));
              signerFails = refuse;
              duringSign = () async {
                now = publishAt.subtract(const Duration(seconds: 40));
              };

              await coordinator.sweep();

              verifyNever(() => client.schedule(any()));
              final pending = (await repository.list()).single;
              expect(pending.status, ScheduledPostStatus.pendingSubmit);
              expect(pending.eventId == event.id, refuse);
              now = publishAt;
              duringSign = null;
              await coordinator.sweep();
              expect(broadcasts.single.id, pending.eventId);
              expect(await repository.list(), isEmpty);
            },
          );
        }

        test('is signed again before it reaches the relay', () async {
          stubAccepted();
          final event = buildEvent(proof: oldProof);
          await enqueue(event);

          await coordinator.sweep();

          final sent =
              verify(() => client.schedule(captureAny())).captured.single
                  as Event;
          expect(sent.tags, contains(equals(newProof)));
          expect(sent.createdAt, event.createdAt);
          final row = (await repository.list()).single;
          expect(row.eventId, sent.id);
          expect(row.draftId, 'draft-1');
          expect(row.uploadId, 'upload-1');
          expect(row.status, ScheduledPostStatus.scheduled);
        });

        test('reaches the relay as it was signed when signing fails', () async {
          stubAccepted();
          signerFails = true;
          final event = buildEvent(proof: oldProof);
          await enqueue(event);

          await coordinator.sweep();

          expect(
            (await repository.getById(event.id))!.status,
            ScheduledPostStatus.scheduled,
          );
        });

        test('keeps its id while the relay may hold it', () async {
          final event = buildEvent(proof: oldProof);
          await enqueue(event, status: ScheduledPostStatus.scheduled);

          await coordinator.sweep();

          expect(signCalls, 0);
          expect((await repository.list()).single.eventId, event.id);
          verifyNever(() => client.cancel(any()));
        });

        test(
          'an unconfirmed direct send keeps its ID when the signer returns',
          () async {
            final event = buildEvent(proof: oldProof);
            await enqueue(event);
            now = publishAt;
            signerFails = true;
            broadcastOutcome = EventPublishOutcome.transientFailure;

            await coordinator.sweep();

            expect(broadcasts.single.id, event.id);
            expect(recorded, isEmpty);
            signerFails = false;
            broadcastOutcome = EventPublishOutcome.published;
            now = now.add(repository.config.initialDelay);
            await coordinator.sweep();

            expect(broadcasts.map((sent) => sent.id), [event.id, event.id]);
            expect(recorded.single.$1.id, event.id);
            expect(signCalls, 1);
            expect(await repository.list(), isEmpty);
          },
        );

        test('is signed again when its time has already come', () async {
          final event = buildEvent(proof: oldProof);
          await enqueue(event);
          now = publishAt.add(const Duration(minutes: 5));

          await coordinator.sweep();

          expect(broadcasts.single.tags, contains(equals(newProof)));
          expect(broadcasts.single.createdAt, event.createdAt);
          expect(await repository.list(), isEmpty);
        });

        test(
          'a failed replacement insert keeps the original for the next sweep',
          () async {
            stubAccepted();
            final event = buildEvent(proof: oldProof);
            await enqueue(event);
            await database.customStatement(
              'CREATE TEMP TRIGGER fail_replacement BEFORE INSERT ON scheduled_posts '
              "BEGIN SELECT RAISE(ABORT, 'simulated insert failure'); END",
            );

            await coordinator.sweep();
            final original = (await repository.list()).single;
            expect(original.eventId, event.id);
            expect(original.status, ScheduledPostStatus.pendingSubmit);
            verifyNever(() => client.schedule(any()));

            await database.customStatement('DROP TRIGGER fail_replacement');
            await coordinator.sweep();

            final sent =
                verify(() => client.schedule(captureAny())).captured.single
                    as Event;
            expect(sent.tags, contains(equals(newProof)));
            final row = (await repository.list()).single;
            expect(row.eventId, sent.id);
            expect(row.status, ScheduledPostStatus.scheduled);
            expect(row.publishAtUtc, publishAt);
          },
        );

        for (final move in [false, true]) {
          test(
            '${move ? 'reschedule' : 'cancel'} during proof cleanup wins before handoff',
            () async {
              stubAccepted();
              final event = buildEvent(proof: oldProof);
              await enqueue(event);
              final started = Completer<void>();
              final release = Completer<void>();
              duringSign = () {
                started.complete();
                return release.future;
              };

              final sweep = coordinator.sweep();
              await started.future;
              duringSign = null;
              final later = publishAt.add(const Duration(hours: 1));
              final action = move
                  ? coordinator.reschedule(event.id, later)
                  : coordinator.cancel(event.id);
              release.complete();
              await sweep;
              expect(await action, ScheduledPostActionOutcome.done);

              final rows = await repository.list();
              if (move) {
                final sent =
                    verify(() => client.schedule(captureAny())).captured.single
                        as Event;
                expect(sent.createdAt, later.millisecondsSinceEpoch ~/ 1000);
                expect(sent.tags, contains(equals(newProof)));
                expect(rows.single.eventId, sent.id);
                expect(rows.single.status, ScheduledPostStatus.scheduled);
              } else {
                expect(rows, isEmpty);
                verifyNever(() => client.schedule(any()));
              }
              verifyNever(() => client.cancel(any()));
            },
          );
        }

        test('a retry that replaced the row cannot look cancelled', () async {
          stubAccepted();
          final event = buildEvent(proof: oldProof);
          await enqueue(event, status: ScheduledPostStatus.failed);
          final signing = Completer<void>();
          final release = Completer<void>();
          duringSign = () {
            signing.complete();
            return release.future;
          };
          final retry = coordinator.retry(event.id);
          await signing.future;
          repository.afterNextRead = () async {
            release.complete();
            expect(await retry, ScheduledPostActionOutcome.done);
          };

          final outcome = await coordinator.cancel(event.id);

          expect(outcome, ScheduledPostActionOutcome.failed);
          final kept = (await repository.list()).single;
          expect(kept.eventId, isNot(event.id));
          expect(kept.status, ScheduledPostStatus.scheduled);
          verifyNever(() => client.cancel(any()));
        });

        for (final action in [
          'retry',
          'sync then retry',
          'move to same time',
        ]) {
          test(
            'a restored failure may still be held ($action)',
            () async {
              final event = buildEvent(proof: oldProof);
              final previous = ScheduledPostsRepository(
                dao: database.scheduledPostsDao,
                client: client,
                ownerPubkey: owner,
                now: () => now,
              );
              await previous.enqueue(event: event, draftId: 'draft-1');
              // An old client lost its first acknowledgement, then persisted
              // a refusal of the second request as a failed post.
              await database.scheduledPostsDao.updateStatus(
                eventId: event.id,
                status: ScheduledPostStatus.failed,
                attemptedAt: now,
                failureReason: 'forbidden',
              );
              previous.dispose();
              when(() => client.list()).thenAnswer(
                (_) async => ScheduleListLoaded([
                  serverEntry(event, ScheduledPostServerState.schedule),
                ]),
              );
              stubAccepted();
              final syncFirst = action == 'sync then retry';
              if (syncFirst) await coordinator.sweep(force: true);

              final outcome = action == 'move to same time'
                  ? await coordinator.reschedule(event.id, publishAt)
                  : await coordinator.retry(event.id);
              expect(outcome, ScheduledPostActionOutcome.done);

              expect(signCalls, 0);
              final row = (await repository.list()).single;
              expect(row.eventId, event.id);
              expect(row.status, ScheduledPostStatus.scheduled);
              if (syncFirst) {
                verifyNever(() => client.schedule(any()));
              } else {
                final sent =
                    verify(() => client.schedule(captureAny())).captured.single
                        as Event;
                expect(sent.id, event.id);
              }
            },
          );
        }

        test(
          'a restored failed post stays failed after a refused retry',
          () async {
            final event = buildEvent(proof: oldProof);
            final previous = ScheduledPostsRepository(
              dao: database.scheduledPostsDao,
              client: client,
              ownerPubkey: owner,
              now: () => now,
            );
            await previous.enqueue(event: event, draftId: 'draft-1');
            await previous.markFailed(event.id, 'previous refusal');
            previous.dispose();
            signerFails = true;
            when(() => client.schedule(any())).thenAnswer(
              (_) async => const ScheduleSubmitRejected(
                statusCode: 403,
                kind: ScheduleRejectionKind.forbidden,
                message: 'forbidden',
              ),
            );

            final outcome = await coordinator.retry(event.id);

            expect(outcome, ScheduledPostActionOutcome.failed);
            final row = (await repository.list()).single;
            expect(row.eventId, event.id);
            expect(row.status, ScheduledPostStatus.failed);
            expect(row.failureReason, 'forbidden');
            now = publishAt;
            await coordinator.sweep();
            verify(() => client.schedule(any())).called(1);
            expect(broadcasts, isEmpty);
          },
        );

        test(
          'a failed future retry uses the original when signing is refused',
          () async {
            stubAccepted();
            signerFails = true;
            final event = buildEvent(proof: oldProof);
            await enqueue(event, status: ScheduledPostStatus.failed);

            expect(
              await coordinator.retry(event.id),
              ScheduledPostActionOutcome.done,
            );

            expect(signCalls, 1);
            final sent =
                verify(() => client.schedule(captureAny())).captured.single
                    as Event;
            expect(sent.id, event.id);
            expect(
              (await repository.list()).single.status,
              ScheduledPostStatus.scheduled,
            );
          },
        );

        test('a retry never falls back after the account changes', () async {
          dropOwnershipDuringSign = true;
          final event = buildEvent(proof: oldProof);
          await enqueue(event, status: ScheduledPostStatus.failed);

          expect(
            await coordinator.retry(event.id),
            ScheduledPostActionOutcome.failed,
          );

          final row = (await repository.list()).single;
          expect(row.status, ScheduledPostStatus.failed);
          expect(row.eventId, event.id);
          verifyNever(() => client.schedule(any()));
        });

        test(
          'a refused retry cannot requeue a post cancelled during signing',
          () async {
            final event = buildEvent(proof: oldProof);
            await enqueue(event, status: ScheduledPostStatus.failed);
            signerFails = true;
            duringSign = () async {
              expect(
                await coordinator.cancel(event.id),
                ScheduledPostActionOutcome.done,
              );
            };

            expect(
              await coordinator.retry(event.id),
              ScheduledPostActionOutcome.failed,
            );

            expect(await repository.list(), isEmpty);
            verifyNever(() => client.schedule(any()));
          },
        );

        test('is signed again when a failed one is retried', () async {
          stubAccepted();
          final event = buildEvent(proof: oldProof);
          await enqueue(event);
          await repository.markFailed(event.id, 'rate-limited');

          final outcome = await coordinator.retry(event.id);

          expect(outcome, ScheduledPostActionOutcome.done);
          final sent =
              verify(() => client.schedule(captureAny())).captured.single
                  as Event;
          expect(sent.tags, contains(equals(newProof)));
          expect(
            (await repository.list()).single.status,
            ScheduledPostStatus.scheduled,
          );
        });
      });

      test('publishes a pending post directly when its time is near', () async {
        final event = buildEvent();
        await enqueue(event);
        now = publishAt.subtract(const Duration(minutes: 1));

        await coordinator.sweep();

        verifyNever(() => client.schedule(any()));
        // Re-dated to now: the stored event was a minute in the future, and
        // the relay refuses anything more than 60 s ahead of its clock.
        final broadcast = broadcasts.single;
        expect(broadcast.createdAt, now.millisecondsSinceEpoch ~/ 1000);
        expect(broadcast.id, isNot(event.id));
        expect(recorded.single.$1.id, broadcast.id);
        expect(recorded.single.$2, 'upload-1');
        verify(() => draftService.deleteDraft('draft-1')).called(1);
        // Neither the original row nor its replacement outlives the publish.
        expect(await repository.list(), isEmpty);
      });

      test(
        'does not mint a second id when a lost hand-off is already held',
        () async {
          final event = buildEvent();
          await enqueue(event);
          await database.scheduledPostsDao.updateStatus(
            eventId: event.id,
            failureReason: 'timeout',
            attemptedAt: now,
          );
          when(() => client.list()).thenAnswer(
            (_) async => ScheduleListLoaded([
              serverEntry(event, ScheduledPostServerState.schedule),
            ]),
          );
          now = publishAt.subtract(const Duration(minutes: 1));

          await coordinator.sweep();

          expect(broadcasts, isEmpty);
          expect(
            (await repository.getById(event.id))!.status,
            ScheduledPostStatus.scheduled,
          );
        },
      );

      test(
        'does not mint a second id when a submitted hand-off cannot be listed',
        () async {
          final event = buildEvent();
          await enqueue(event);
          await database.scheduledPostsDao.updateStatus(
            eventId: event.id,
            failureReason: 'timeout',
            attemptedAt: now,
          );
          when(
            () => client.list(),
          ).thenAnswer((_) async => const ScheduleListFailure('timeout'));
          now = publishAt.subtract(const Duration(seconds: 90));

          await coordinator.sweep();

          expect(broadcasts, isEmpty);
          expect(
            (await repository.getById(event.id))!.status,
            ScheduledPostStatus.pendingSubmit,
          );
        },
      );

      test(
        'does not mint a second id when a successful list omits the original',
        () async {
          final event = buildEvent();
          await enqueue(event);
          await database.scheduledPostsDao.updateStatus(
            eventId: event.id,
            failureReason: 'timeout',
            attemptedAt: now,
          );
          when(
            () => client.list(),
          ).thenAnswer((_) async => const ScheduleListLoaded([]));
          now = publishAt.subtract(const Duration(seconds: 90));

          await coordinator.sweep();

          expect(broadcasts, isEmpty);
          expect(
            (await repository.getById(event.id))!.status,
            ScheduledPostStatus.pendingSubmit,
          );
        },
      );

      test(
        'broadcasts the original when a successful list omits it',
        () async {
          final event = buildEvent();
          await enqueue(event);
          await database.scheduledPostsDao.updateStatus(
            eventId: event.id,
            failureReason: 'timeout',
            attemptedAt: now,
          );
          when(
            () => client.list(),
          ).thenAnswer((_) async => const ScheduleListLoaded([]));
          now = publishAt.subtract(const Duration(seconds: 30));

          await coordinator.sweep();

          // Inside the relay's drift window the submitted event goes out as
          // signed: a re-dated copy would be a second post if the relay
          // holds this one after all.
          expect(broadcasts.single.id, event.id);
        },
      );

      test('broadcasts a post it cannot re-date as it was signed', () async {
        final event = buildEvent();
        await enqueue(event);
        // Inside the relay's 60 s window the signed event is still accepted.
        now = publishAt.subtract(const Duration(seconds: 30));
        signerFails = true;

        await coordinator.sweep();

        expect(broadcasts.single.id, event.id);
        expect(await repository.list(), isEmpty);
      });

      test('backs off a post it can neither re-date nor publish', () async {
        final event = buildEvent();
        await enqueue(event);
        now = publishAt.subtract(const Duration(seconds: 90));
        signerFails = true;
        broadcastOutcome = EventPublishOutcome.transientFailure;

        await coordinator.sweep();
        // Still inside the backoff: the signer is not asked again, and the
        // relay is not sent the same refused event a second time.
        await coordinator.sweep();

        expect(broadcasts.single.id, event.id);
      });

      test(
        'leaves a post the relay holds dated as the relay holds it',
        () async {
          final event = buildEvent();
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          now = publishAt.add(const Duration(minutes: 7));

          await coordinator.sweep();

          // Re-dating this one would put a second copy of the same video out
          // if the relay ever publishes the event it is holding.
          expect(broadcasts.single.id, event.id);
        },
      );

      test('finalizes a held post the relay reports as published', () async {
        final event = buildEvent(collab: true);
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            serverEntry(event, ScheduledPostServerState.published),
          ]),
        );

        await coordinator.sweep(force: true);

        expect(broadcasts, isEmpty);
        expect(recorded.single.$1.id, event.id);
        verify(
          () => inviteService.sendInvites(
            collaboratorPubkeys: {collaborator},
            creatorPubkey: owner,
            videoAddress: '34236:$owner:video-1',
            title: 'Plants',
            thumbnailUrl: 'https://cdn.example.com/thumb.jpg',
            relayHint: 'wss://relay.divine.video',
          ),
        ).called(1);
        verify(() => draftService.deleteDraft('draft-1')).called(1);
        expect(await repository.getById(event.id), isNull);
      });

      test('claims the row before the invite goes out', () async {
        final event = buildEvent(collab: true);
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            serverEntry(event, ScheduledPostServerState.published),
          ]),
        );
        // _finalizeSettled re-runs every published row each sweep, and an
        // invite is a DM that cannot be taken back. Whatever kills the app
        // between the two, the row must already be gone by the time the
        // invite is attempted, or the next sweep sends it again.
        var inviteAttempted = false;
        ScheduledPost? rowAtInviteTime;
        when(
          () => inviteService.sendInvites(
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            creatorPubkey: any(named: 'creatorPubkey'),
            videoAddress: any(named: 'videoAddress'),
            title: any(named: 'title'),
            thumbnailUrl: any(named: 'thumbnailUrl'),
            relayHint: any(named: 'relayHint'),
          ),
        ).thenAnswer((_) async {
          inviteAttempted = true;
          rowAtInviteTime = await repository.getById(event.id);
          return const CollaboratorInviteBatchResult(results: {});
        });

        await coordinator.sweep(force: true);

        // A null row proves the order only if the invite actually ran.
        expect(inviteAttempted, isTrue);
        expect(rowAtInviteTime, isNull);
      });

      test('adds a live post to its series before claiming the row', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            serverEntry(event, ScheduledPostServerState.published),
          ]),
        );

        await coordinator.sweep(force: true);

        // Adding an episode twice changes nothing, but losing it to a crash
        // after the claim would leave it out of its series for good.
        final (appended, rowAtAppend) = seriesAppends.single;
        expect(appended.id, event.id);
        expect(rowAtAppend, isNotNull);
        expect(await repository.getById(event.id), isNull);
      });

      test('adds posts that went live together in publish order', () async {
        final first = buildEvent();
        final second = buildEvent(
          d: 'video-2',
          at: publishAt.add(const Duration(hours: 1)),
        );
        await enqueue(first, status: ScheduledPostStatus.scheduled);
        await enqueue(
          second,
          status: ScheduledPostStatus.scheduled,
          draftId: 'draft-2',
        );
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            serverEntry(second, ScheduledPostServerState.published),
            serverEntry(first, ScheduledPostServerState.published),
          ]),
        );

        await coordinator.sweep(force: true);

        expect(
          [for (final (event, _) in seriesAppends) event.id],
          [first.id, second.id],
        );
      });

      group('a live post whose owner is gone before its row is claimed', () {
        late Event event;

        setUp(() async {
          event = buildEvent(collab: true);
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          when(() => client.list()).thenAnswer(
            (_) async => ScheduleListLoaded([
              serverEntry(event, ScheduledPostServerState.published),
            ]),
          );
        });

        Future<void> expectRowLeftForOwner() async {
          expect(
            (await repository.getById(event.id))?.status,
            ScheduledPostStatus.published,
          );
          verifyNever(
            () => inviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          );
        }

        test('is not appended after an account switch, and is once the owner '
            'is back', () async {
          when(() => draftService.deleteDraft(any())).thenAnswer((_) async {
            currentPubkey = collaborator;
          });

          await coordinator.sweep(force: true);

          expect(seriesAppends, isEmpty);
          await expectRowLeftForOwner();

          when(() => draftService.deleteDraft(any())).thenAnswer((_) async {});
          currentPubkey = owner;
          await coordinator.sweep(force: true);

          expect(seriesAppends.single.$1.id, event.id);
          expect(await repository.getById(event.id), isNull);
        });

        test('is not appended once the coordinator is disposed', () async {
          when(() => draftService.deleteDraft(any())).thenAnswer((_) async {
            unawaited(coordinator.dispose());
          });

          await coordinator.sweep(force: true);

          expect(seriesAppends, isEmpty);
          await expectRowLeftForOwner();
        });

        test('keeps its row when the account switches during the '
            'append', () async {
          duringSeriesAppend = () async => currentPubkey = collaborator;

          await coordinator.sweep(force: true);

          expect(seriesAppends, hasLength(1));
          await expectRowLeftForOwner();

          duringSeriesAppend = null;
          currentPubkey = owner;
          await coordinator.sweep(force: true);

          expect(seriesAppends, hasLength(2));
          expect(await repository.getById(event.id), isNull);
        });

        test('keeps its row when the coordinator is disposed during the '
            'append', () async {
          duringSeriesAppend = () async => unawaited(coordinator.dispose());

          await coordinator.sweep(force: true);

          expect(seriesAppends, hasLength(1));
          await expectRowLeftForOwner();
        });
      });

      group('a live post whose series append is to be retried', () {
        late Event event;

        setUp(() async {
          event = buildEvent(collab: true, series: 'plants');
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          when(() => client.list()).thenAnswer(
            (_) async => ScheduleListLoaded([
              serverEntry(event, ScheduledPostServerState.published),
            ]),
          );
          seriesOutcome = SeriesEpisodeOutcome.retryLater;
        });

        void verifyInvitedOnce() => verify(
          () => inviteService.sendInvites(
            collaboratorPubkeys: {collaborator},
            creatorPubkey: owner,
            videoAddress: '34236:$owner:video-1',
            title: 'Plants',
            thumbnailUrl: 'https://cdn.example.com/thumb.jpg',
            relayHint: 'wss://relay.divine.video',
          ),
        ).called(1);

        group('a sweep finds publication while cancellation is in flight', () {
          late Completer<ScheduleCancelResult> answer;
          late Future<ScheduledPostActionOutcome> cancelling;

          setUp(() async {
            when(
              () => client.list(),
            ).thenAnswer((_) async => const ScheduleListLoaded([]));
            await coordinator.initialize();
            await pumpEventQueue();

            final sent = Completer<void>();
            answer = Completer<ScheduleCancelResult>();
            when(() => client.cancel(event.id)).thenAnswer((_) {
              sent.complete();
              return answer.future;
            });
            cancelling = coordinator.cancel(event.id);
            await sent.future;
            when(() => client.list()).thenAnswer(
              (_) async => ScheduleListLoaded([
                serverEntry(event, ScheduledPostServerState.published),
              ]),
            );
          });

          for (final result in [
            const ScheduleCancelConflict('published'),
            const ScheduleCancelNotFound(),
            const ScheduleCancelled(),
            const ScheduleCancelTransientFailure('offline', unavailable: true),
          ]) {
            test(
              '${result.runtimeType} retries only the series append',
              () async {
                await coordinator.sweep(force: true);
                await pumpEventQueue();
                expect(
                  repository.isAwaitingSeries((await repository.list()).single),
                  isTrue,
                );
                expect(coordinator.hasTimer, isTrue);

                seriesOutcome = SeriesEpisodeOutcome.settled;
                answer.complete(result);
                expect(
                  await cancelling,
                  ScheduledPostActionOutcome.alreadyPublished,
                );
                await pumpEventQueue();

                expect(recorded, hasLength(1));
                verifyInvitedOnce();
                verify(() => draftService.deleteDraft('draft-1')).called(1);
                expect(seriesAppends.map((entry) => entry.$1.id), [
                  event.id,
                  event.id,
                ]);
                expect(await repository.list(), isEmpty);
                expect(coordinator.hasTimer, isFalse);
              },
            );
          }

          test('a conflict during the append cannot finalize twice', () async {
            duringSeriesAppend = () async {
              duringSeriesAppend = null;
              answer.complete(const ScheduleCancelConflict('published'));
              await pumpEventQueue();
            };
            await coordinator.sweep(force: true);
            expect(
              await cancelling,
              ScheduledPostActionOutcome.alreadyPublished,
            );
            await pumpEventQueue();

            expect(recorded, hasLength(1));
            expect(
              repository.isAwaitingSeries((await repository.list()).single),
              isTrue,
            );
            expect(coordinator.hasTimer, isTrue);
            seriesOutcome = SeriesEpisodeOutcome.settled;
            await coordinator.sweep();
            await pumpEventQueue();

            expect(await repository.list(), isEmpty);
            expect(coordinator.hasTimer, isFalse);
            verifyInvitedOnce();
          });
        });

        group('a Library menu opened before publication', () {
          final actions = {
            'cancel': () => coordinator.cancel(event.id),
            'reschedule': () => coordinator.reschedule(
              event.id,
              publishAt.add(const Duration(hours: 1)),
            ),
            'publishNow': () => coordinator.publishNow(event.id),
          };

          Future<void> expectRetryPreserved({int expectedSignCalls = 0}) async {
            final row = (await repository.list()).single;
            expect(row.eventId, event.id);
            expect(repository.isAwaitingSeries(row), isTrue);
            expect(signCalls, expectedSignCalls);
            expect(broadcasts, isEmpty);
            verifyNever(() => client.cancel(any()));
            verifyNever(() => client.schedule(any()));

            seriesOutcome = SeriesEpisodeOutcome.settled;
            await coordinator.sweep();

            expect(seriesAppends.map((entry) => entry.$1.id), [
              event.id,
              event.id,
            ]);
            expect(await repository.list(), isEmpty);
            expect(recorded, hasLength(1));
            verifyInvitedOnce();
          }

          for (final MapEntry(key: name, value: act) in actions.entries) {
            test('$name leaves an episode waiting for its series', () async {
              stubAccepted();
              await coordinator.sweep(force: true);

              final outcome = await act();

              expect(outcome, ScheduledPostActionOutcome.alreadyPublished);
              await expectRetryPreserved();
            });

            if (name != 'cancel') {
              test(
                '$name stops if a sweep finds the post live during signing',
                () async {
                  stubAccepted();
                  duringSign = () => coordinator.sweep(force: true);

                  final outcome = await act();

                  expect(outcome, ScheduledPostActionOutcome.alreadyPublished);
                  await expectRetryPreserved(expectedSignCalls: 1);
                },
              );
            }

            test('$name leaves the first series append in flight', () async {
              stubAccepted();
              ScheduledPostActionOutcome? outcome;
              duringSeriesAppend = () async {
                duringSeriesAppend = null;
                outcome = await act();
              };

              await coordinator.sweep(force: true);

              expect(outcome, ScheduledPostActionOutcome.alreadyPublished);
              await expectRetryPreserved();
            });
          }
        });

        test('joins on a later sweep, which repeats nothing else', () async {
          await coordinator.sweep(force: true);

          expect(seriesAppends, hasLength(1));
          expect(await repository.getById(event.id), isNotNull);

          await coordinator.sweep(force: true);

          expect(seriesAppends, hasLength(2));
          expect(await repository.getById(event.id), isNotNull);

          seriesOutcome = SeriesEpisodeOutcome.settled;
          await coordinator.sweep(force: true);

          expect(seriesAppends, hasLength(3));
          expect(await repository.getById(event.id), isNull);
          expect(recorded, hasLength(1));
          verify(() => draftService.deleteDraft('draft-1')).called(1);
          verifyInvitedOnce();
        });

        test('keeps its row when the account switches during a later '
            'try', () async {
          await coordinator.sweep(force: true);
          // What the other account's lists answer for this episode.
          seriesOutcome = SeriesEpisodeOutcome.settled;
          duringSeriesAppend = () async => currentPubkey = collaborator;

          await coordinator.sweep(force: true);

          expect(seriesAppends, hasLength(2));
          expect(await repository.getById(event.id), isNotNull);
        });

        test('keeps a timer armed until it has joined', () async {
          await coordinator.initialize();
          await pumpEventQueue();

          expect(await repository.pending(), isEmpty);
          expect(await repository.getById(event.id), isNotNull);
          expect(coordinator.armedDelay, const Duration(minutes: 5));

          seriesOutcome = SeriesEpisodeOutcome.settled;
          await coordinator.sweep(force: true);
          await pumpEventQueue();

          expect(await repository.getById(event.id), isNull);
          expect(coordinator.hasTimer, isFalse);
        });

        test('joins after a restart, which repeats nothing else', () async {
          await coordinator.sweep(force: true);
          await coordinator.dispose();
          final appendedAfterRestart = <String>[];
          final recordedAfterRestart = <String>[];
          final restarted = ScheduledPostCoordinator(
            repository: repository,
            broadcast: (event, {isRetry = false}) async =>
                EventPublishOutcome.published,
            recordPublish: (event, {uploadId}) async =>
                recordedAfterRestart.add(event.id),
            sign: ({
              required int kind,
              required String content,
              List<List<String>>? tags,
              int? createdAt,
              bool allowUserInteraction = true,
            }) async => null,
            draftService: draftService,
            collaboratorInviteService: inviteService,
            appendToSeries: (event) async {
              appendedAfterRestart.add(event.id);
              return SeriesEpisodeOutcome.settled;
            },
            appForegroundStream: foreground.stream,
            retryTriggerStream: reconnect.stream,
            outboxChangedStream: repository.changes,
            currentPubkey: () => owner,
            now: () => now,
          );
          addTearDown(restarted.dispose);

          await restarted.sweep(force: true);

          expect(appendedAfterRestart, [event.id]);
          expect(recordedAfterRestart, isEmpty);
          expect(await repository.getById(event.id), isNull);
          verifyInvitedOnce();
        });
      });

      test('holds a later episode back until the earlier one has joined the '
          'series, and no other series', () async {
        final first = buildEvent(series: 'kitchen');
        final second = buildEvent(
          d: 'video-2',
          at: publishAt.add(const Duration(hours: 1)),
          series: 'kitchen',
        );
        final unrelated = buildEvent(
          d: 'video-3',
          at: publishAt.add(const Duration(hours: 2)),
          series: 'garden',
        );
        for (final event in [first, second, unrelated]) {
          await enqueue(
            event,
            status: ScheduledPostStatus.scheduled,
            draftId: 'draft-${event.id}',
          );
        }
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            for (final event in [first, second, unrelated])
              serverEntry(event, ScheduledPostServerState.published),
          ]),
        );
        List<String> takeAppended() {
          final ids = [for (final (event, _) in seriesAppends) event.id];
          seriesAppends.clear();
          return ids;
        }

        retryingEpisodes = {first.id};
        await coordinator.sweep(force: true);

        expect(takeAppended(), [first.id, unrelated.id]);
        expect(
          [for (final post in await repository.list()) post.eventId],
          [first.id, second.id],
        );

        await coordinator.sweep(force: true);

        expect(takeAppended(), [first.id]);

        retryingEpisodes = {};
        await coordinator.sweep(force: true);

        expect(takeAppended(), [first.id, second.id]);
        expect(await repository.list(), isEmpty);
      });

      test('holds a post sent from here back until the sync has told that an '
          'earlier episode is out', () async {
        final first = buildEvent(series: 'kitchen');
        final second = buildEvent(
          d: 'video-2',
          at: publishAt.add(const Duration(minutes: 1)),
          series: 'kitchen',
        );
        await enqueue(first, status: ScheduledPostStatus.scheduled);
        // Too close to its time to hand off, so it goes out before the sync.
        await enqueue(second, draftId: 'draft-2');
        now = publishAt.add(const Duration(seconds: 30));
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            serverEntry(first, ScheduledPostServerState.published),
          ]),
        );

        await coordinator.sweep(force: true);
        await coordinator.sweep(force: true);

        expect(broadcasts.single.dTagValue, 'video-2');
        expect(
          [for (final (event, _) in seriesAppends) event.dTagValue],
          ['video-1', 'video-2'],
        );
        expect(await repository.list(), isEmpty);
      });

      test('logs a collaborator invite that did not go out', () async {
        final event = buildEvent(collab: true);
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            serverEntry(event, ScheduledPostServerState.published),
          ]),
        );
        when(
          () => inviteService.sendInvites(
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            creatorPubkey: any(named: 'creatorPubkey'),
            videoAddress: any(named: 'videoAddress'),
            title: any(named: 'title'),
            thumbnailUrl: any(named: 'thumbnailUrl'),
            relayHint: any(named: 'relayHint'),
          ),
        ).thenAnswer(
          (_) async => const CollaboratorInviteBatchResult(
            results: {
              collaborator: CollaboratorInviteResult(
                success: false,
                error: 'dm relay refused',
              ),
            },
          ),
        );

        await coordinator.sweep(force: true);

        final logged = LogCaptureService()
            .getRecentLogs()
            .map((entry) => entry.message)
            .where((message) => message.contains(event.id))
            .join('\n');
        expect(logged, contains('dm relay refused'));
        expect(logged, contains(collaborator));
      });

      test('returns a post cancelled elsewhere to the drafts', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            serverEntry(event, ScheduledPostServerState.cancel),
          ]),
        );

        await coordinator.sweep(force: true);

        verify(
          () => draftService.updatePublishStatus(
            draftId: 'draft-1',
            status: PublishStatus.draft,
          ),
        ).called(1);
        expect(await repository.getById(event.id), isNull);
        expect(recorded, isEmpty);
      });

      test('publishes a held post itself once the relay is late', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            serverEntry(event, ScheduledPostServerState.schedule),
          ]),
        );

        now = publishAt.add(const Duration(minutes: 5));
        await coordinator.sweep();
        expect(broadcasts, isEmpty, reason: 'inside the grace period');

        now = publishAt.add(const Duration(minutes: 6));
        await coordinator.sweep();

        expect(broadcasts.single.id, event.id);
        expect(recorded, hasLength(1));
        expect(await repository.getById(event.id), isNull);
      });

      test(
        'keeps a held post when the broadcast does not go through',
        () async {
          final event = buildEvent();
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          broadcastOutcome = EventPublishOutcome.transientFailure;
          now = publishAt.add(const Duration(minutes: 10));

          await coordinator.sweep();

          expect(broadcasts, hasLength(1));
          expect(recorded, isEmpty);
          expect(
            (await repository.getById(event.id))!.status,
            ScheduledPostStatus.scheduled,
          );
        },
      );

      test('cancel after missing signatures never submits later', () async {
        final event = buildEvent();
        await enqueue(event);
        when(() => client.schedule(any())).thenAnswer(
          (_) async => const ScheduleSubmitTransientFailure(
            'nip98_token_unavailable',
          ),
        );
        when(() => client.cancel(event.id)).thenAnswer(
          (_) async => const ScheduleCancelTransientFailure(
            'nip98_token_unavailable',
          ),
        );
        await repository.submit(event.id);
        await repository.submit(event.id);
        final pending = (await repository.list()).single;
        expect(pending.attempts, 2);
        expect(repository.isSubmitDue(pending, now), isFalse);
        expect(
          await coordinator.cancel(event.id),
          ScheduledPostActionOutcome.done,
        );
        verifyNever(() => client.cancel(any()));
        verify(() => client.schedule(any())).called(2);
        stubAccepted();
        now = publishAt.add(const Duration(minutes: 10));
        await coordinator.sweep();
        verifyNever(() => client.schedule(any()));
        expect(broadcasts, isEmpty);
        expect(await repository.list(), isEmpty);
      });

      test('a local restriction fails a never-submitted post', () async {
        final event = buildEvent();
        await enqueue(event);
        broadcastError = const AccountRestrictedPublishException(
          reason: 'blocked: account suspended',
          source: AccountRestrictionSource.webSocket,
        );
        now = publishAt.add(const Duration(minutes: 10));

        await coordinator.sweep();

        final stored = await repository.getById(event.id);
        expect(stored!.status, ScheduledPostStatus.failed);
        expect(stored.failureReason, 'blocked: account suspended');
      });

      test('does nothing for an outbox of another account', () async {
        stubAccepted();
        await enqueue(buildEvent());
        currentPubkey = collaborator;

        await coordinator.sweep();

        verifyNever(() => client.schedule(any()));
      });

      test('respects the submission backoff', () async {
        when(() => client.schedule(any())).thenAnswer(
          (_) async => const ScheduleSubmitTransientFailure('timeout'),
        );
        final event = buildEvent();
        await enqueue(event);

        await coordinator.sweep();
        await coordinator.sweep();
        verify(() => client.schedule(any())).called(1);

        now = now.add(const Duration(seconds: 30));
        await coordinator.sweep();
        verify(() => client.schedule(any())).called(1);
      });
    });

    group('posts scheduled from another device', () {
      test(
        'a forced sweep lists them and cancelRemote withdraws one',
        () async {
          final elsewhere = buildEvent(d: 'elsewhere');
          when(() => client.list()).thenAnswer(
            (_) async => ScheduleListLoaded([
              serverEntry(elsewhere, ScheduledPostServerState.schedule),
            ]),
          );
          final changes = <void>[];
          final sub = coordinator.serverOnlyChanges.listen(changes.add);
          addTearDown(sub.cancel);

          await coordinator.sweep(force: true);
          await pumpEventQueue();

          expect(coordinator.serverOnlyPosts.single.eventId, elsewhere.id);
          expect(changes, hasLength(1));

          when(
            () => client.cancel(elsewhere.id),
          ).thenAnswer((_) async => const ScheduleCancelled());
          final outcome = await coordinator.cancelRemote(elsewhere.id);
          await pumpEventQueue();

          expect(outcome, ScheduledPostActionOutcome.done);
          expect(coordinator.serverOnlyPosts, isEmpty);
          expect(changes, hasLength(2));
        },
      );

      test('an unforced sweep with an empty outbox does not sync', () async {
        await coordinator.sweep();

        verifyNever(() => client.list());
      });

      test(
        'an unforced sweep refreshes posts scheduled on another device',
        () async {
          final elsewhere = buildEvent(d: 'elsewhere');
          when(() => client.list()).thenAnswer(
            (_) async => ScheduleListLoaded([
              serverEntry(elsewhere, ScheduledPostServerState.schedule),
            ]),
          );

          await coordinator.sweep(force: true);
          verify(() => client.list()).called(1);
          expect(coordinator.serverOnlyPosts, isNotEmpty);

          now = now.add(const Duration(minutes: 5));
          await coordinator.sweep();

          verify(() => client.list()).called(1);
        },
      );
    });

    group('lifecycle', () {
      test(
        'syncs once when the provider replays that the app is open',
        () async {
          when(
            () => client.list(),
          ).thenAnswer((_) async => const ScheduleListLoaded([]));

          await coordinator.initialize();
          // appForegroundProvider is listened to with fireImmediately, so the
          // current state arrives right after initialize's own sweep starts.
          foreground.add(true);
          await pumpEventQueue();

          verify(() => client.list()).called(1);
        },
      );

      test('sweeps on initialize, foreground and reconnect', () async {
        stubAccepted();
        await enqueue(buildEvent());

        await coordinator.initialize();
        await pumpEventQueue();
        verify(() => client.schedule(any())).called(1);

        await enqueue(buildEvent(d: 'video-2'));
        await pumpEventQueue();
        verify(() => client.schedule(any())).called(1);

        foreground.add(false);
        await pumpEventQueue();
        expect(coordinator.hasTimer, isFalse);
        await enqueue(buildEvent(d: 'video-3'));
        await pumpEventQueue();
        verifyNever(() => client.schedule(any()));

        foreground.add(true);
        await pumpEventQueue();
        verify(() => client.schedule(any())).called(1);

        await enqueue(buildEvent(d: 'video-4'));
        await database.scheduledPostsDao.updateStatus(
          eventId: buildEvent(d: 'video-4').id,
          attemptedAt: now,
          failureReason: 'timeout',
        );
        reconnect.add(null);
        await pumpEventQueue();
        verifyNever(() => client.schedule(any()));
        now = now.add(const Duration(minutes: 1));
        reconnect.add(null);
        await pumpEventQueue();
        verify(() => client.schedule(any())).called(1);
      });

      test(
        'arms one timer to the next due moment and drops it on dispose',
        () async {
          await enqueue(buildEvent(), status: ScheduledPostStatus.scheduled);

          await coordinator.initialize();
          await pumpEventQueue();
          expect(coordinator.hasTimer, isTrue);
          expect(
            coordinator.armedDelay,
            lessThanOrEqualTo(const Duration(minutes: 5)),
          );

          await coordinator.dispose();
          expect(coordinator.hasTimer, isFalse);
          expect(coordinator.isInitialized, isFalse);
        },
      );

      // An account switch disposes the coordinator while a sweep is reading
      // the outbox, just before it would sync with the relay (#10291).
      test('a sweep disposed while reading the outbox does not sync', () async {
        final gated = _GatedPendingRepository(
          dao: database.scheduledPostsDao,
          client: client,
          ownerPubkey: owner,
          now: () => now,
          pendingCallToGate: 2,
        );
        addTearDown(gated.dispose);
        await gated.enqueue(
          event: buildEvent(),
          draftId: 'draft-1',
          uploadId: 'upload-1',
          expireAfterSecs: 86400,
        );
        await database.scheduledPostsDao.updateStatus(
          eventId: buildEvent().id,
          status: ScheduledPostStatus.scheduled,
        );
        final sweeping = ScheduledPostCoordinator(
          repository: gated,
          broadcast: (event, {isRetry = false}) async =>
              EventPublishOutcome.published,
          recordPublish: (event, {uploadId}) async {},
          sign: ({
            required int kind,
            required String content,
            List<List<String>>? tags,
            int? createdAt,
            bool allowUserInteraction = true,
          }) async => null,
          draftService: draftService,
          collaboratorInviteService: inviteService,
          appForegroundStream: foreground.stream,
          retryTriggerStream: reconnect.stream,
          outboxChangedStream: gated.changes,
          currentPubkey: () => owner,
          now: () => now,
        );

        final sweep = sweeping.sweep(force: true);
        await gated.reachedGate.future;
        await sweeping.dispose();
        gated.gate.complete();
        await sweep;

        verifyNever(() => client.list());
      });

      test('arms no timer with an empty outbox', () async {
        await coordinator.initialize();
        await pumpEventQueue();
        expect(coordinator.hasTimer, isFalse);
      });

      test(
        'waits the sync interval before asking a failing list again',
        () async {
          await enqueue(buildEvent(), status: ScheduledPostStatus.scheduled);
          when(
            () => client.list(),
          ).thenAnswer((_) async => const ScheduleListFailure('http_503'));

          await coordinator.initialize();
          await pumpEventQueue();

          // Offline, a signer that is not ready, or a relay without the route:
          // none of them clears in five seconds, and each retry signs a token.
          expect(coordinator.armedDelay, const Duration(minutes: 5));
        },
      );

      test(
        'retries a withdrawal even when the only row is a restored failure',
        () async {
          final event = buildEvent(proof: '{"pgpSignature":"legacy"}');
          final previous = ScheduledPostsRepository(
            dao: database.scheduledPostsDao,
            client: client,
            ownerPubkey: owner,
            now: () => now,
          );
          await previous.enqueue(event: event, draftId: 'draft-1');
          await previous.markFailed(event.id, 'forbidden');
          previous.dispose();
          await coordinator.initialize();
          await pumpEventQueue();
          expect(coordinator.hasTimer, isFalse);
          when(() => client.cancel(event.id)).thenAnswer(
            (_) async => const ScheduleCancelTransientFailure(
              'offline',
              unavailable: true,
            ),
          );

          expect(
            await coordinator.cancel(event.id),
            ScheduledPostActionOutcome.unavailable,
          );
          expect(coordinator.hasTimer, isTrue);
          expect(coordinator.armedDelay, const Duration(minutes: 5));

          when(() => client.list())
              .thenAnswer((_) async => const ScheduleListFailure('offline'));
          now = now.add(const Duration(minutes: 5));
          await coordinator.sweep();
          expect(coordinator.armedDelay, const Duration(minutes: 5));
          verify(() => client.cancel(event.id)).called(2);

          when(() => client.cancel(event.id))
              .thenAnswer((_) async => const ScheduleCancelled());
          now = now.add(const Duration(minutes: 5));
          await coordinator.sweep();
          await pumpEventQueue();
          verify(() => client.cancel(event.id)).called(1);
          verify(
            () => draftService.updatePublishStatus(
              draftId: 'draft-1',
              status: PublishStatus.draft,
            ),
          ).called(1);
          expect(await repository.list(), isEmpty);
          expect(coordinator.hasTimer, isFalse);
          expect(broadcasts, isEmpty);
        },
      );

      test(
        'waits the sync interval before retrying an offline withdrawal',
        () async {
          final event = buildEvent();
          await enqueue(event);
          when(() => client.schedule(any())).thenAnswer(
            (_) async => const ScheduleSubmitTransientFailure('offline'),
          );
          when(
            () => client.list(),
          ).thenAnswer((_) async => const ScheduleListFailure('offline'));
          when(() => client.cancel(event.id)).thenAnswer(
            (_) async => const ScheduleCancelTransientFailure(
              'offline',
              unavailable: true,
            ),
          );
          await coordinator.initialize();
          await pumpEventQueue();
          expect(
            await coordinator.cancel(event.id),
            ScheduledPostActionOutcome.unavailable,
          );

          // Long enough for the hand-off it no longer gets to be due again.
          now = now.add(const Duration(minutes: 5));
          await coordinator.sweep();

          verify(() => client.cancel(event.id)).called(2);
          expect(coordinator.armedDelay, const Duration(minutes: 5));
        },
      );
    });

    group('cancel', () {
      test('withdraws the post and returns its draft', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(
          () => client.cancel(event.id),
        ).thenAnswer((_) async => const ScheduleCancelled());

        final outcome = await coordinator.cancel(event.id);

        expect(outcome, ScheduledPostActionOutcome.done);
        verify(
          () => draftService.updatePublishStatus(
            draftId: 'draft-1',
            status: PublishStatus.draft,
          ),
        ).called(1);
        expect(await repository.getById(event.id), isNull);
      });

      test('finalizes a post the relay already published', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(
          () => client.cancel(event.id),
        ).thenAnswer((_) async => const ScheduleCancelConflict('published'));
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            serverEntry(event, ScheduledPostServerState.published),
          ]),
        );

        final outcome = await coordinator.cancel(event.id);

        expect(outcome, ScheduledPostActionOutcome.alreadyPublished);
        expect(recorded.single.$1.id, event.id);
        expect(await repository.getById(event.id), isNull);
      });

      test('leaves the post when the relay is unreachable', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(() => client.cancel(event.id)).thenAnswer(
          (_) async => const ScheduleCancelTransientFailure(
            'http_404',
            unavailable: true,
          ),
        );

        expect(
          await coordinator.cancel(event.id),
          ScheduledPostActionOutcome.unavailable,
        );
        expect(await repository.getById(event.id), isNotNull);
      });

      test(
        'keeps this device from publishing a post it could not withdraw',
        () async {
          final event = buildEvent();
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          when(() => client.cancel(event.id)).thenAnswer(
            (_) async => const ScheduleCancelTransientFailure(
              'http_404',
              unavailable: true,
            ),
          );
          expect(
            await coordinator.cancel(event.id),
            ScheduledPostActionOutcome.unavailable,
          );

          // Past the fallback grace: without the withdrawal on record this
          // device would broadcast the post its owner just took back.
          now = publishAt.add(const Duration(minutes: 10));
          await coordinator.sweep(force: true);

          expect(broadcasts, isEmpty);
          expect(await repository.getById(event.id), isNotNull);
        },
      );

      test('withdraws on a later sweep once the relay answers again', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(() => client.cancel(event.id)).thenAnswer(
          (_) async => const ScheduleCancelTransientFailure(
            'http_404',
            unavailable: true,
          ),
        );
        await coordinator.cancel(event.id);

        when(
          () => client.cancel(event.id),
        ).thenAnswer((_) async => const ScheduleCancelled());
        now = publishAt.add(const Duration(minutes: 10));
        await coordinator.sweep(force: true);

        expect(broadcasts, isEmpty);
        expect(await repository.getById(event.id), isNull);
        verify(
          () => draftService.updateScheduledAt(draftId: 'draft-1'),
        ).called(1);
      });

      test('clears the draft of the time it was withdrawn from', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(
          () => client.cancel(event.id),
        ).thenAnswer((_) async => const ScheduleCancelled());

        await coordinator.cancel(event.id);

        verify(
          () => draftService.updateScheduledAt(draftId: 'draft-1'),
        ).called(1);
      });

      test('refuses for another account', () async {
        final event = buildEvent();
        await enqueue(event);
        currentPubkey = collaborator;

        expect(
          await coordinator.cancel(event.id),
          ScheduledPostActionOutcome.failed,
        );
        expect(await repository.getById(event.id), isNotNull);
      });
    });

    group('reschedule', () {
      test('replaces the held event with a newly signed one', () async {
        stubAccepted();
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(
          () => client.cancel(event.id),
        ).thenAnswer((_) async => const ScheduleCancelled());
        final newTime = publishAt.add(const Duration(days: 1));

        final outcome = await coordinator.reschedule(event.id, newTime);

        expect(outcome, ScheduledPostActionOutcome.done);
        expect(await repository.getById(event.id), isNull);
        final replacement = (await repository.list()).single;
        expect(replacement.eventId, isNot(event.id));
        expect(replacement.publishAtUtc, newTime);
        expect(replacement.draftId, 'draft-1');
        expect(replacement.uploadId, 'upload-1');
        expect(replacement.expireAfterSecs, 86400);
        expect(replacement.status, ScheduledPostStatus.scheduled);
        final signed = ScheduledPostsRepository.decodeEvent(replacement);
        expect(signed.tags, [
          ['d', 'video-1'],
          ['title', 'Plants'],
          ['image', 'https://cdn.example.com/thumb.jpg'],
          ['published_at', '${signed.createdAt}'],
          ['expiration', '${signed.createdAt + 86400}'],
        ]);
        verify(() => client.cancel(event.id)).called(1);
      });

      test('reports a new time the relay refuses as failed', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(
          () => client.cancel(event.id),
        ).thenAnswer((_) async => const ScheduleCancelled());
        when(() => client.schedule(any())).thenAnswer(
          (_) async => const ScheduleSubmitRejected(
            statusCode: 429,
            kind: ScheduleRejectionKind.overCap,
            message: 'author already has 100 posts pending',
          ),
        );

        final outcome = await coordinator.reschedule(
          event.id,
          publishAt.add(const Duration(days: 1)),
        );

        expect(outcome, ScheduledPostActionOutcome.failed);
        expect(
          (await repository.list()).single.status,
          ScheduledPostStatus.failed,
        );
      });

      test(
        'finishes a move the app left the foreground while signing',
        () async {
          stubAccepted();
          final event = buildEvent();
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          when(
            () => client.cancel(event.id),
          ).thenAnswer((_) async => const ScheduleCancelled());
          await coordinator.initialize();
          await pumpEventQueue();
          leaveForegroundDuringSign = true;

          final outcome = await coordinator.reschedule(
            event.id,
            publishAt.add(const Duration(days: 1)),
          );

          expect(outcome, ScheduledPostActionOutcome.done);
          expect((await repository.list()).single.eventId, isNot(event.id));
        },
      );

      test('finishes a move the app left the foreground during', () async {
        stubAccepted();
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        await coordinator.initialize();
        await pumpEventQueue();
        // Pulling down Notification Center makes the app inactive, which
        // turns appForeground off while the withdraw is on the wire.
        when(() => client.cancel(event.id)).thenAnswer((_) async {
          foreground.add(false);
          await pumpEventQueue();
          return const ScheduleCancelled();
        });
        final moved = publishAt.add(const Duration(days: 1));

        final outcome = await coordinator.reschedule(event.id, moved);

        expect(outcome, ScheduledPostActionOutcome.done);
        final replacement = (await repository.list()).single;
        expect(replacement.eventId, isNot(event.id));
        expect(replacement.publishAtUtc, moved);
      });

      test('moves the draft onto the time the post was moved to', () async {
        stubAccepted();
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(
          () => client.cancel(event.id),
        ).thenAnswer((_) async => const ScheduleCancelled());
        final moved = publishAt.add(const Duration(days: 1));

        await coordinator.reschedule(event.id, moved);

        verify(
          () => draftService.updateScheduledAt(
            draftId: 'draft-1',
            scheduledAt: moved,
          ),
        ).called(1);
      });

      test(
        'keeps the only retry until the original withdrawal succeeds',
        () async {
          final event = buildEvent(series: 'plants');
          await enqueue(event);
          await database.scheduledPostsDao.updateStatus(
            eventId: event.id,
            failureReason: 'timeout',
            attemptedAt: now,
          );
          when(() => client.cancel(event.id)).thenAnswer(
            (_) async => const ScheduleCancelTransientFailure(
              'timeout',
              unavailable: true,
            ),
          );

          final result = await coordinator.reschedule(
            event.id,
            publishAt.add(const Duration(days: 1)),
          );

          expect(result, ScheduledPostActionOutcome.unavailable);
          expect((await repository.list()).single.eventId, event.id);
          verify(() => client.cancel(event.id)).called(1);
          verifyNever(() => client.schedule(any()));
          expect(broadcasts, isEmpty);
        },
      );

      test('holds a new time the relay cannot take yet as done', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(
          () => client.cancel(event.id),
        ).thenAnswer((_) async => const ScheduleCancelled());
        when(() => client.schedule(any())).thenAnswer(
          (_) async => const ScheduleSubmitTransientFailure(
            'http_404',
            unavailable: true,
          ),
        );

        final outcome = await coordinator.reschedule(
          event.id,
          publishAt.add(const Duration(days: 1)),
        );

        expect(outcome, ScheduledPostActionOutcome.done);
        expect(
          (await repository.list()).single.status,
          ScheduledPostStatus.pendingSubmit,
        );
      });

      test(
        'keeps the held event when the account changes while signing',
        () async {
          final event = buildEvent();
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          dropOwnershipDuringSign = true;

          final outcome = await coordinator.reschedule(
            event.id,
            publishAt.add(const Duration(hours: 1)),
          );

          expect(outcome, ScheduledPostActionOutcome.failed);
          expect((await repository.getById(event.id))!.eventId, event.id);
          expect(await repository.list(), hasLength(1));
        },
      );

      test('refuses an event the signer made for another account', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        signingPubkey = collaborator;

        final outcome = await coordinator.reschedule(
          event.id,
          publishAt.add(const Duration(hours: 1)),
        );

        expect(outcome, ScheduledPostActionOutcome.failed);
        verifyNever(() => client.cancel(event.id));
        expect((await repository.list()).single.eventId, event.id);
      });

      test('keeps the held event when signing fails', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        signerFails = true;

        final outcome = await coordinator.reschedule(
          event.id,
          publishAt.add(const Duration(days: 1)),
        );

        expect(outcome, ScheduledPostActionOutcome.failed);
        verifyNever(() => client.cancel(any()));
        expect(await repository.getById(event.id), isNotNull);
      });

      test('keeps the held event when the relay cannot withdraw it', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(() => client.cancel(event.id)).thenAnswer(
          (_) async => const ScheduleCancelTransientFailure('http_500'),
        );

        final outcome = await coordinator.reschedule(
          event.id,
          publishAt.add(const Duration(days: 1)),
        );

        expect(outcome, ScheduledPostActionOutcome.failed);
        expect((await repository.list()).single.eventId, event.id);
      });

      test('keeps the post when moved to the time it already has', () async {
        stubAccepted();
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(
          () => client.cancel(any()),
        ).thenAnswer((_) async => const ScheduleCancelled());
        final newTime = publishAt.add(const Duration(days: 1));
        // The first move adds `published_at` and the expiration, so
        // re-signing the result for the same time yields the same event id.
        await coordinator.reschedule(event.id, newTime);
        final held = (await repository.list()).single;
        expect(held.status, ScheduledPostStatus.scheduled);

        final outcome = await coordinator.reschedule(held.eventId, newTime);

        expect(outcome, ScheduledPostActionOutcome.done);
        final kept = await repository.getById(held.eventId);
        expect(kept?.status, ScheduledPostStatus.scheduled);
        verifyNever(() => client.cancel(held.eventId));
        verifyNever(
          () => draftService.updatePublishStatus(
            draftId: any(named: 'draftId'),
            status: any(named: 'status'),
          ),
        );
      });

      test('keeps a freshly scheduled post moved to its own time', () async {
        stubAccepted();
        final at = publishAt.millisecondsSinceEpoch ~/ 1000;
        // The publisher writes published_at and the expiration mid-list,
        // ahead of the credit tags.
        final event = Event(
          owner,
          34236,
          [
            ['d', 'video-1'],
            ['title', 'Plants'],
            ['published_at', '$at'],
            ['alt', 'Plants'],
            ['expiration', '${at + 86400}'],
            ['p', collaborator, 'wss://relay.divine.video', 'collaborator'],
          ],
          'A plant video',
          createdAt: at,
        );
        await enqueue(event, status: ScheduledPostStatus.scheduled);

        final outcome = await coordinator.reschedule(event.id, publishAt);

        expect(outcome, ScheduledPostActionOutcome.done);
        expect((await repository.list()).single.eventId, event.id);
        verifyNever(() => client.cancel(any()));
        verifyNever(() => client.schedule(any()));
      });

      test(
        'hands a failed post back to the relay when moved to its own time',
        () async {
          stubAccepted();
          final event = buildEvent();
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          when(
            () => client.cancel(any()),
          ).thenAnswer((_) async => const ScheduleCancelled());
          final newTime = publishAt.add(const Duration(days: 1));
          await coordinator.reschedule(event.id, newTime);
          final held = (await repository.list()).single;
          await repository.markFailed(held.eventId, 'rate-limited');

          final outcome = await coordinator.reschedule(held.eventId, newTime);

          expect(outcome, ScheduledPostActionOutcome.done);
          final resubmitted = await repository.getById(held.eventId);
          expect(resubmitted?.status, ScheduledPostStatus.scheduled);
          expect(resubmitted?.failureReason, isNull);
          verifyNever(() => client.cancel(held.eventId));
        },
      );
    });

    group('publishNow', () {
      test('signs for now, withdraws the held event and publishes', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(
          () => client.cancel(event.id),
        ).thenAnswer((_) async => const ScheduleCancelled());

        final outcome = await coordinator.publishNow(event.id);

        expect(outcome, ScheduledPostActionOutcome.done);
        expect(broadcasts.single.createdAt, now.millisecondsSinceEpoch ~/ 1000);
        expect(broadcasts.single.id, isNot(event.id));
        expect(recorded.single.$1.id, broadcasts.single.id);
        verify(() => draftService.deleteDraft('draft-1')).called(1);
        expect(await repository.list(), isEmpty);
      });

      test(
        'keeps the replacement for the sweep when the broadcast fails',
        () async {
          final event = buildEvent();
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          when(
            () => client.cancel(event.id),
          ).thenAnswer((_) async => const ScheduleCancelled());
          broadcastOutcome = EventPublishOutcome.transientFailure;

          final outcome = await coordinator.publishNow(event.id);

          expect(outcome, ScheduledPostActionOutcome.unavailable);
          final replacement = (await repository.list()).single;
          expect(replacement.status, ScheduledPostStatus.pendingSubmit);
          expect(replacement.publishAt, now.millisecondsSinceEpoch ~/ 1000);
        },
      );

      test('finishes a post-now the app left the foreground during', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        await coordinator.initialize();
        await pumpEventQueue();
        when(() => client.cancel(event.id)).thenAnswer((_) async {
          foreground.add(false);
          await pumpEventQueue();
          return const ScheduleCancelled();
        });

        await coordinator.publishNow(event.id);

        // The withdrawn post is replaced, not lost: the replacement waits
        // for the app to come back and goes out on that sweep.
        final replacement = (await repository.list()).single;
        expect(replacement.eventId, isNot(event.id));
        expect(replacement.status, ScheduledPostStatus.pendingSubmit);
        foreground.add(true);
        await pumpEventQueue();
        expect(broadcasts.single.id, replacement.eventId);
      });

      group('when the held event is already dated now', () {
        late Event event;

        setUp(() async {
          // A body restamped for exactly `now`, so re-signing it for now
          // reproduces the held event and its id.
          final nowSecs = now.millisecondsSinceEpoch ~/ 1000;
          event = Event(
            owner,
            34236,
            [
              ['d', 'video-1'],
              ['title', 'Plants'],
              ['published_at', '$nowSecs'],
              ['expiration', '${nowSecs + 86400}'],
            ],
            'A plant video',
            createdAt: nowSecs,
          );
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          when(
            () => client.cancel(any()),
          ).thenAnswer((_) async => const ScheduleCancelled());
        });

        test('broadcasts the held event itself', () async {
          final outcome = await coordinator.publishNow(event.id);

          expect(outcome, ScheduledPostActionOutcome.done);
          expect(broadcasts.single.id, event.id);
          verify(() => draftService.deleteDraft('draft-1')).called(1);
          verifyNever(() => client.cancel(any()));
        });

        test('keeps the only copy when the broadcast fails', () async {
          broadcastOutcome = EventPublishOutcome.transientFailure;

          final outcome = await coordinator.publishNow(event.id);

          expect(outcome, ScheduledPostActionOutcome.unavailable);
          final kept = await repository.getById(event.id);
          expect(kept?.status, ScheduledPostStatus.scheduled);
          verifyNever(() => client.cancel(any()));
        });
      });
    });

    group('retry', () {
      test('re-submits a failed post whose time is still ahead', () async {
        stubAccepted();
        final event = buildEvent();
        await enqueue(event);
        await repository.markFailed(event.id, 'rate-limited');

        final outcome = await coordinator.retry(event.id);

        expect(outcome, ScheduledPostActionOutcome.done);
        final stored = await repository.getById(event.id);
        expect(stored!.status, ScheduledPostStatus.scheduled);
        expect(stored.failureReason, isNull);
      });

      test('reports a hand-off the relay refuses again as failed', () async {
        final event = buildEvent();
        await enqueue(event);
        await repository.markFailed(event.id, 'too many pending posts');
        when(() => client.schedule(any())).thenAnswer(
          (_) async => const ScheduleSubmitRejected(
            statusCode: 429,
            kind: ScheduleRejectionKind.overCap,
            message: 'author already has 100 posts pending',
          ),
        );

        final outcome = await coordinator.retry(event.id);

        expect(outcome, ScheduledPostActionOutcome.failed);
        expect(
          (await repository.getById(event.id))!.status,
          ScheduledPostStatus.failed,
        );
      });

      test('publishes a failed post whose time has passed', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        await repository.markFailed(event.id, 'gave up');
        now = publishAt.add(const Duration(days: 2));

        final outcome = await coordinator.retry(event.id);

        expect(outcome, ScheduledPostActionOutcome.done);
        expect(broadcasts.single.createdAt, now.millisecondsSinceEpoch ~/ 1000);
        expect(await repository.list(), isEmpty);
      });

      test('ignores a post that is not failed', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);

        expect(
          await coordinator.retry(event.id),
          ScheduledPostActionOutcome.done,
        );
        verifyNever(() => client.schedule(any()));
        expect(broadcasts, isEmpty);
      });
    });

    group('settled rows', () {
      test('finishes a withdrawal a backgrounded sweep left behind', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        final listed = Completer<ScheduleListResult>();
        when(() => client.list()).thenAnswer((_) => listed.future);
        await coordinator.initialize();
        await pumpEventQueue();

        // The app leaves while the relay's list is still on its way.
        foreground.add(false);
        await pumpEventQueue();
        listed.complete(
          ScheduleListLoaded([
            serverEntry(event, ScheduledPostServerState.cancel),
          ]),
        );
        await pumpEventQueue();
        expect(
          (await repository.getById(event.id))?.status,
          ScheduledPostStatus.cancelled,
        );
        verifyNever(
          () => draftService.updatePublishStatus(
            draftId: any(named: 'draftId'),
            status: any(named: 'status'),
          ),
        );

        when(
          () => client.list(),
        ).thenAnswer((_) async => const ScheduleListLoaded([]));
        foreground.add(true);
        await pumpEventQueue();

        verify(
          () => draftService.updatePublishStatus(
            draftId: 'draft-1',
            status: PublishStatus.draft,
          ),
        ).called(1);
        expect(await repository.getById(event.id), isNull);
      });

      test('keeps a draft held while another live row still owns it', () async {
        final withdrawn = buildEvent();
        final live = buildEvent(d: 'video-2');
        await enqueue(withdrawn, status: ScheduledPostStatus.cancelled);
        await enqueue(live, status: ScheduledPostStatus.scheduled);

        await coordinator.sweep(force: true);

        expect(await repository.getById(withdrawn.id), isNull);
        expect(await repository.getById(live.id), isNotNull);
        verifyNever(
          () => draftService.updatePublishStatus(
            draftId: any(named: 'draftId'),
            status: any(named: 'status'),
          ),
        );
      });
    });

    group('a Library action during a fallback broadcast', () {
      late Event event;
      late Completer<void> started;
      late Completer<void> release;

      setUp(() {
        event = buildEvent(collab: true, series: 'plants');
        now = publishAt.add(const Duration(minutes: 7));
        started = Completer<void>();
        release = Completer<void>();
        duringBroadcast = () {
          duringBroadcast = null;
          started.complete();
          return release.future;
        };
      });

      void verifyPublishedOnce() {
        expect(recorded.single.$1.id, event.id);
        verify(() => draftService.deleteDraft('draft-1')).called(1);
        verify(
          () => inviteService.sendInvites(
            collaboratorPubkeys: {collaborator},
            creatorPubkey: owner,
            videoAddress: '34236:$owner:video-1',
            title: 'Plants',
            thumbnailUrl: 'https://cdn.example.com/thumb.jpg',
            relayHint: 'wss://relay.divine.video',
          ),
        ).called(1);
      }

      final actions = {
        'cancel': () => coordinator.cancel(event.id),
        'reschedule': () => coordinator.reschedule(
          event.id,
          now.add(const Duration(hours: 1)),
        ),
        'publishNow': () => coordinator.publishNow(event.id),
      };

      for (final MapEntry(key: name, value: act) in actions.entries) {
        test('$name cannot replace or retire a direct broadcast', () async {
          await enqueue(event);
          stubAccepted();
          final sweep = coordinator.sweep();
          await started.future;
          final action = act();
          await pumpEventQueue();
          release.complete();
          await sweep;

          expect(await action, ScheduledPostActionOutcome.alreadyPublished);
          expect(signCalls, 0);
          expect(broadcasts.single.id, event.id);
          expect(seriesAppends.single.$1.id, event.id);
          expect(await repository.list(), isEmpty);
          verifyNever(() => client.schedule(any()));
          verifyNever(() => client.cancel(any()));
          verifyPublishedOnce();
        });
      }

      test(
        'cancel leaves only the series retry after a direct broadcast',
        () async {
          await enqueue(event);
          seriesOutcome = SeriesEpisodeOutcome.retryLater;
          final sweep = coordinator.sweep();
          await started.future;
          final cancelling = coordinator.cancel(event.id);
          await pumpEventQueue();
          release.complete();
          await sweep;

          expect(await cancelling, ScheduledPostActionOutcome.alreadyPublished);
          expect(seriesAppends.single.$1.id, event.id);
          expect(
            repository.isAwaitingSeries((await repository.list()).single),
            isTrue,
          );
          seriesOutcome = SeriesEpisodeOutcome.settled;
          await coordinator.sweep();
          expect(await repository.list(), isEmpty);
          verifyPublishedOnce();
        },
      );

      test(
        'cancel withdraws the re-dated row after a failed broadcast',
        () async {
          now = publishAt.subtract(const Duration(seconds: 30));
          await enqueue(event);
          broadcastOutcome = EventPublishOutcome.transientFailure;
          final sweep = coordinator.sweep();
          await started.future;
          expect((await repository.list()).single.eventId, isNot(event.id));
          final cancelling = coordinator.cancel(event.id);
          release.complete();
          await sweep;

          expect(await cancelling, ScheduledPostActionOutcome.done);
          expect(await repository.list(), isEmpty);
          expect(recorded, isEmpty);
          expect(seriesAppends, isEmpty);
          verify(
            () => draftService.updatePublishStatus(
              draftId: 'draft-1',
              status: any(named: 'status'),
            ),
          ).called(1);
        },
      );

      test(
        'cancel sees publication confirmed while planning a broadcast',
        () async {
          await enqueue(event);
          await database.scheduledPostsDao.updateStatus(
            eventId: event.id,
            failureReason: 'timeout',
            attemptedAt: publishAt.subtract(const Duration(hours: 1)),
          );
          when(() => client.list()).thenAnswer((_) async {
            started.complete();
            await release.future;
            return ScheduleListLoaded([
              serverEntry(event, ScheduledPostServerState.published),
            ]);
          });
          final sweep = coordinator.sweep();
          await started.future;
          final cancelling = coordinator.cancel(event.id);
          release.complete();
          await sweep;

          expect(await cancelling, ScheduledPostActionOutcome.alreadyPublished);
          expect(broadcasts, isEmpty);
          expect(await repository.list(), isEmpty);
          expect(seriesAppends.single.$1.id, event.id);
          verifyPublishedOnce();
        },
      );

      test(
        'cancel reports a post this device published after the relay withdrew '
        'its own copy',
        () async {
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          when(
            () => client.cancel(event.id),
          ).thenAnswer((_) async => const ScheduleCancelled());
          final sweep = coordinator.sweep();
          await started.future;
          final cancelling = coordinator.cancel(event.id);
          await pumpEventQueue();
          verify(() => client.cancel(event.id)).called(1);
          expect(
            (await repository.getById(event.id))!.status,
            ScheduledPostStatus.scheduled,
          );
          release.complete();
          await sweep;

          expect(await cancelling, ScheduledPostActionOutcome.alreadyPublished);
          expect(await repository.list(), isEmpty);
          verifyNever(
            () => draftService.updatePublishStatus(
              draftId: any(named: 'draftId'),
              status: any(named: 'status'),
            ),
          );
          verifyPublishedOnce();
        },
      );

      test(
        'a stale menu cannot confirm cancellation of a replaced row',
        () async {
          now = publishAt.subtract(const Duration(seconds: 30));
          await enqueue(event);
          broadcastOutcome = EventPublishOutcome.transientFailure;
          release.complete();
          await coordinator.sweep();
          final replacement = (await repository.list()).single;
          expect(replacement.eventId, isNot(event.id));

          expect(
            await coordinator.cancel(event.id),
            ScheduledPostActionOutcome.failed,
          );
          expect(
            await coordinator.cancel(replacement.eventId),
            ScheduledPostActionOutcome.done,
          );
          expect(await repository.list(), isEmpty);
        },
      );

      for (final move in [false, true]) {
        test(
          '${move ? 'reschedule' : 'cancel'} during signing stops the '
          'replacement before dispatch',
          () async {
            now = publishAt.subtract(const Duration(seconds: 30));
            await enqueue(event);
            stubAccepted();
            duringSign = duringBroadcast;
            duringBroadcast = null;
            final sweep = coordinator.sweep();
            await started.future;
            expect((await repository.list()).single.eventId, event.id);
            duringSign = null;
            final later = publishAt.add(const Duration(days: 1));
            final action = move
                ? coordinator.reschedule(event.id, later)
                : coordinator.cancel(event.id);
            release.complete();
            await sweep;

            expect(broadcasts, isEmpty);
            expect(await action, ScheduledPostActionOutcome.done);
            final remaining = await repository.list();
            if (move) {
              expect(remaining.single.publishAtUtc, later);
              expect(remaining.single.status, ScheduledPostStatus.scheduled);
            } else {
              expect(remaining, isEmpty);
            }
            verifyNever(() => client.cancel(any()));
          },
        );
      }

      for (final status in [
        ScheduledPostStatus.pendingSubmit,
        ScheduledPostStatus.scheduled,
      ]) {
        test(
          'cancel after a local restriction still withdraws $status',
          () async {
            await enqueue(event, status: status);
            if (status == ScheduledPostStatus.pendingSubmit) {
              await database.scheduledPostsDao.updateStatus(
                eventId: event.id,
                failureReason: 'timeout',
                attemptedAt: publishAt.subtract(const Duration(hours: 1)),
              );
            }
            when(() => client.list()).thenAnswer(
              (_) async => const ScheduleListFailure('timeout'),
            );
            when(() => client.cancel(event.id)).thenAnswer(
              (_) async => const ScheduleCancelTransientFailure(
                'timeout',
                unavailable: true,
              ),
            );
            broadcastError = const AccountRestrictedPublishException(
              reason: 'blocked: account suspended',
              source: AccountRestrictionSource.webSocket,
            );
            release.complete();
            await coordinator.sweep();
            expect(started.isCompleted, isTrue);
            clearInteractions(client);

            expect(
              await coordinator.cancel(event.id),
              ScheduledPostActionOutcome.unavailable,
            );
            verify(() => client.cancel(event.id)).called(1);
            final held = (await repository.list()).single;
            expect(held.status, status);
            expect(repository.isClientPublishBackingOff(held, now), isTrue);
            expect(seriesAppends, isEmpty);
            expect(recorded, isEmpty);

            when(() => client.cancel(event.id)).thenAnswer(
              (_) async => const ScheduleCancelled(),
            );
            await coordinator.sweep();
            verify(() => client.cancel(event.id)).called(1);
            expect(await repository.list(), isEmpty);
            expect(broadcasts, isEmpty);
          },
        );
      }

      test(
        'a local restriction cannot cancel an unconfirmed relay hand-off',
        () async {
          await enqueue(event);
          await database.scheduledPostsDao.updateStatus(
            eventId: event.id,
            failureReason: 'timeout',
            attemptedAt: publishAt.subtract(const Duration(hours: 1)),
          );
          now = publishAt.subtract(const Duration(seconds: 30));
          when(() => client.list()).thenAnswer(
            (_) async => const ScheduleListFailure('timeout'),
          );
          when(() => client.cancel(event.id)).thenAnswer(
            (_) async => const ScheduleCancelTransientFailure(
              'timeout',
              unavailable: true,
            ),
          );
          final sweep = coordinator.sweep();
          await started.future;
          final cancelling = coordinator.cancel(event.id);
          await pumpEventQueue();
          broadcastError = const AccountRestrictedPublishException(
            reason: 'blocked: account suspended',
            source: AccountRestrictionSource.webSocket,
          );
          release.complete();
          await sweep;

          expect(await cancelling, ScheduledPostActionOutcome.unavailable);
          verify(() => client.cancel(event.id)).called(1);
          expect(
            (await repository.list()).single.status,
            ScheduledPostStatus.pendingSubmit,
          );
          expect(seriesAppends, isEmpty);
          expect(recorded, isEmpty);

          when(() => client.cancel(event.id)).thenAnswer(
            (_) async => const ScheduleCancelled(),
          );
          await coordinator.sweep();
          verify(() => client.cancel(event.id)).called(1);
          expect(await repository.list(), isEmpty);
        },
      );

      for (final (seconds, listed) in [
        (30, false),
        (30, true),
        (90, false),
        (90, true),
      ]) {
        test(
          'cancel withdraws an unconfirmed hand-off at $seconds seconds when the list ${listed ? 'omits the ID' : 'fails'}',
          () async {
            await enqueue(event);
            await database.scheduledPostsDao.updateStatus(
              eventId: event.id,
              failureReason: 'timeout',
              attemptedAt: publishAt.subtract(const Duration(hours: 1)),
            );
            now = publishAt.subtract(Duration(seconds: seconds));
            duringBroadcast = null;
            when(() => client.list()).thenAnswer((_) async {
              if (!started.isCompleted) started.complete();
              await release.future;
              if (listed) return const ScheduleListLoaded([]);
              return const ScheduleListFailure('timeout');
            });
            when(() => client.cancel(event.id)).thenAnswer(
              (_) async => const ScheduleCancelTransientFailure(
                'timeout',
                unavailable: true,
              ),
            );
            final sweep = coordinator.sweep();
            await started.future;
            final cancelling = coordinator.cancel(event.id);
            release.complete();
            await sweep;

            expect(await cancelling, ScheduledPostActionOutcome.unavailable);
            verify(() => client.cancel(event.id)).called(1);
            expect(await repository.getById(event.id), isNotNull);

            now = publishAt.add(const Duration(minutes: 10));
            when(() => client.cancel(event.id)).thenAnswer(
              (_) async => const ScheduleCancelled(),
            );
            await coordinator.sweep(force: true);
            verify(() => client.cancel(event.id)).called(1);
            verifyNever(() => client.schedule(any()));
            expect(broadcasts, isEmpty);
            expect(await repository.list(), isEmpty);
            expect(seriesAppends, isEmpty);
          },
        );
      }

      test('cancel can withdraw after an unconfirmed broadcast', () async {
        await enqueue(event);
        broadcastOutcome = EventPublishOutcome.transientFailure;
        final sweep = coordinator.sweep();
        await started.future;
        final cancelling = coordinator.cancel(event.id);
        await pumpEventQueue();
        expect(await repository.getById(event.id), isNotNull);
        release.complete();
        await sweep;

        expect(await cancelling, ScheduledPostActionOutcome.done);
        expect(await repository.list(), isEmpty);
        expect(seriesAppends, isEmpty);
        expect(recorded, isEmpty);
      });

      for (final restricted in [false, true]) {
        test(
          'a late ${restricted ? 'restriction' : 'success'} keeps the relay-confirmed series retry',
          () async {
            await enqueue(event, status: ScheduledPostStatus.scheduled);
            seriesOutcome = SeriesEpisodeOutcome.retryLater;
            final sweep = coordinator.sweep();
            await started.future;
            when(() => client.cancel(event.id)).thenAnswer(
              (_) async => const ScheduleCancelConflict('published'),
            );
            when(() => client.list()).thenAnswer(
              (_) async => ScheduleListLoaded([
                serverEntry(event, ScheduledPostServerState.published),
              ]),
            );
            final cancelling = coordinator.cancel(event.id);
            await pumpEventQueue();
            if (restricted) {
              broadcastError = const AccountRestrictedPublishException(
                reason: 'blocked: account suspended',
                source: AccountRestrictionSource.webSocket,
              );
            }
            release.complete();
            await sweep;
            expect(
              await cancelling,
              ScheduledPostActionOutcome.alreadyPublished,
            );

            expect(
              repository.isAwaitingSeries((await repository.list()).single),
              isTrue,
            );
            expect(seriesAppends.single.$1.id, event.id);
            seriesOutcome = SeriesEpisodeOutcome.settled;
            await coordinator.sweep();
            expect(await repository.list(), isEmpty);
            verifyPublishedOnce();
          },
        );
      }
    });

    group('an account restriction after an unconfirmed hand-off', () {
      late Event event;

      setUp(() async {
        event = buildEvent();
        await enqueue(event);
        await database.scheduledPostsDao.updateStatus(
          eventId: event.id,
          failureReason: 'timeout',
          attemptedAt: publishAt.subtract(const Duration(hours: 1)),
        );
        now = publishAt.add(const Duration(minutes: 1));
        broadcastError = const AccountRestrictedPublishException(
          reason: 'blocked: account suspended',
          source: AccountRestrictionSource.rest,
        );
      });

      for (final (answer, state) in [
        (const ScheduleCancelNotFound(), null),
        (const ScheduleCancelled(), ScheduledPostServerState.cancel),
      ]) {
        test('fails the post with the reason and keeps it after a '
            '${answer.runtimeType}', () async {
          when(
            () => client.cancel(event.id),
          ).thenAnswer((_) async => answer);

          await coordinator.sweep();
          verify(() => client.cancel(event.id)).called(1);
          when(() => client.list()).thenAnswer(
            (_) async => ScheduleListLoaded([
              if (state != null) serverEntry(event, state),
            ]),
          );
          await coordinator.sweep(force: true);

          final stored = (await repository.list()).single;
          expect(stored.status, ScheduledPostStatus.failed);
          expect(stored.failureReason, 'blocked: account suspended');
          verifyNever(() => client.cancel(any()));
          verifyNever(
            () => draftService.updatePublishStatus(
              draftId: any(named: 'draftId'),
              status: any(named: 'status'),
            ),
          );
        });
      }

      test('finalizes a post the relay turns out to have published', () async {
        when(() => client.cancel(event.id)).thenAnswer(
          (_) async => const ScheduleCancelConflict('no longer pending'),
        );
        var lists = 0;
        when(() => client.list()).thenAnswer(
          (_) async => ++lists == 1
              ? const ScheduleListLoaded([])
              : ScheduleListLoaded([
                  serverEntry(event, ScheduledPostServerState.published),
                ]),
        );

        await coordinator.sweep();

        expect(recorded.single.$1.id, event.id);
        expect(await repository.list(), isEmpty);
      });

      test('leaves a post the relay holds to the relay', () async {
        await database.scheduledPostsDao.updateStatus(
          eventId: event.id,
          status: ScheduledPostStatus.scheduled,
        );
        now = publishAt.add(const Duration(minutes: 10));

        await coordinator.sweep();

        verifyNever(() => client.cancel(any()));
        final stored = (await repository.list()).single;
        expect(stored.status, ScheduledPostStatus.scheduled);
        expect(repository.isClientPublishBackingOff(stored, now), isTrue);
      });

      test('leaves the post withdrawable while the relay is silent', () async {
        when(() => client.cancel(event.id)).thenAnswer(
          (_) async => const ScheduleCancelTransientFailure(
            'timeout',
            unavailable: true,
          ),
        );

        await coordinator.sweep();

        final stored = (await repository.list()).single;
        expect(stored.status, ScheduledPostStatus.pendingSubmit);
        expect(repository.mayBeHeldByRelay(stored), isTrue);
        expect(repository.isClientPublishBackingOff(stored, now), isTrue);
      });

      test('keeps the row when the account changes during the '
          'withdrawal', () async {
        when(() => client.cancel(event.id)).thenAnswer((_) async {
          currentPubkey = collaborator;
          return const ScheduleCancelNotFound();
        });

        await coordinator.sweep();

        verify(() => client.cancel(event.id)).called(1);
        expect(
          (await repository.getById(event.id))!.status,
          ScheduledPostStatus.pendingSubmit,
        );
      });
    });

    group('an action racing a sweep', () {
      for (final moving in [false, true]) {
        test(
          'a listed cancellation leaves the pending ${moving ? 'move' : 'cancel'} in charge',
          () async {
            final event = buildEvent();
            await enqueue(event, status: ScheduledPostStatus.scheduled);
            stubAccepted();
            final started = Completer<void>();
            final reply = Completer<ScheduleCancelResult>();
            when(() => client.cancel(event.id)).thenAnswer((_) {
              started.complete();
              return reply.future;
            });
            when(() => client.list()).thenAnswer(
              (_) async => ScheduleListLoaded([
                serverEntry(event, ScheduledPostServerState.cancel),
              ]),
            );

            final later = publishAt.add(const Duration(days: 1));
            final action = moving
                ? coordinator.reschedule(event.id, later)
                : coordinator.cancel(event.id);
            await started.future;
            await coordinator.sweep(force: true);
            reply.complete(
              const ScheduleCancelTransientFailure(
                'timeout',
                unavailable: true,
              ),
            );
            expect(await action, ScheduledPostActionOutcome.done);
            final rows = await repository.list();
            if (moving) {
              expect(rows.single.publishAtUtc, later);
              verifyNever(
                () => draftService.updatePublishStatus(
                  draftId: 'draft-1',
                  status: PublishStatus.draft,
                ),
              );
            } else {
              expect(rows, isEmpty);
              verify(
                () => draftService.updatePublishStatus(
                  draftId: 'draft-1',
                  status: PublishStatus.draft,
                ),
              ).called(1);
            }
            expect(broadcasts, isEmpty);
          },
        );
      }

      test('a withdrawal listed during signing returns the draft without a replacement', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        when(() => client.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            serverEntry(event, ScheduledPostServerState.cancel),
          ]),
        );
        duringSign = () => coordinator.sweep(force: true);
        expect(
          await coordinator.publishNow(event.id),
          ScheduledPostActionOutcome.failed,
        );
        expect(broadcasts, isEmpty);
        expect(await repository.list(), isEmpty);
        verify(
          () => draftService.updatePublishStatus(
            draftId: 'draft-1',
            status: PublishStatus.draft,
          ),
        ).called(1);
      });

      group('the last post needs a series retry', () {
        late Event event;

        setUp(() async {
          event = buildEvent(series: 'plants');
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          await coordinator.initialize();
          await pumpEventQueue();
          seriesOutcome = SeriesEpisodeOutcome.retryLater;
          // Let the sweep woken by markPublished finish while the action
          // still holds the row and the series append is in flight.
          duringSeriesAppend = pumpEventQueue;
        });

        Future<void> expectSeriesRetry() async {
          expect(await repository.pending(), isEmpty);
          expect(
            repository.isAwaitingSeries((await repository.list()).single),
            isTrue,
          );
          expect(coordinator.hasTimer, isTrue);
          expect(coordinator.armedDelay, const Duration(minutes: 5));
        }

        test('publishNow arms a retry for the replacement', () async {
          when(
            () => client.cancel(event.id),
          ).thenAnswer((_) async => const ScheduleCancelled());

          final outcome = await coordinator.publishNow(event.id);

          expect(outcome, ScheduledPostActionOutcome.done);
          expect(seriesAppends.single.$1.id, isNot(event.id));
          await expectSeriesRetry();
        });

        test('cancel arms a retry if the relay already published', () async {
          when(
            () => client.cancel(event.id),
          ).thenAnswer((_) async => const ScheduleCancelConflict('published'));
          when(() => client.list()).thenAnswer(
            (_) async => ScheduleListLoaded([
              serverEntry(event, ScheduledPostServerState.published),
            ]),
          );

          final outcome = await coordinator.cancel(event.id);

          expect(outcome, ScheduledPostActionOutcome.alreadyPublished);
          expect(seriesAppends.single.$1.id, event.id);
          await expectSeriesRetry();
        });
      });

      test(
        'post now publishes and finishes once while the coordinator runs',
        () async {
          final event = buildEvent(collab: true);
          await enqueue(event, status: ScheduledPostStatus.scheduled);
          when(
            () => client.cancel(event.id),
          ).thenAnswer((_) async => const ScheduleCancelled());
          await coordinator.initialize();
          await pumpEventQueue();
          // Keeps the live row in the outbox while the sweeps its writes wake
          // look at it.
          final draftDeleted = Completer<void>();
          when(
            () => draftService.deleteDraft(any()),
          ).thenAnswer((_) => draftDeleted.future);

          final publishing = coordinator.publishNow(event.id);
          await pumpEventQueue();
          draftDeleted.complete();

          expect(await publishing, ScheduledPostActionOutcome.done);
          await pumpEventQueue();
          expect(broadcasts, hasLength(1));
          expect(recorded, hasLength(1));
          verify(
            () => inviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          ).called(1);
          verifyNever(
            () => draftService.updatePublishStatus(
              draftId: any(named: 'draftId'),
              status: any(named: 'status'),
            ),
          );
        },
      );

      test('a cancel keeps a late post from going live while the relay '
          'answers', () async {
        final event = buildEvent();
        await enqueue(event, status: ScheduledPostStatus.scheduled);
        final answer = Completer<ScheduleCancelResult>();
        when(() => client.cancel(event.id)).thenAnswer((_) => answer.future);
        now = publishAt.add(const Duration(minutes: 6));

        final cancelling = coordinator.cancel(event.id);
        await pumpEventQueue();
        await coordinator.sweep();
        answer.complete(const ScheduleCancelled());

        expect(await cancelling, ScheduledPostActionOutcome.done);
        expect(broadcasts, isEmpty);
        verify(
          () => draftService.updatePublishStatus(
            draftId: 'draft-1',
            status: PublishStatus.draft,
          ),
        ).called(1);
        expect(await repository.getById(event.id), isNull);
      });
    });

    group('a broadcast no relay confirmed', () {
      setUp(() => broadcastOutcome = EventPublishOutcome.transientFailure);

      test('waits out a backoff before the next attempt', () async {
        await enqueue(buildEvent(), status: ScheduledPostStatus.scheduled);
        now = publishAt.add(const Duration(minutes: 10));

        await coordinator.sweep();
        await coordinator.sweep();
        expect(broadcasts, hasLength(1));

        now = now.add(const Duration(seconds: 30));
        await coordinator.sweep();
        expect(broadcasts, hasLength(2));
      });

      test(
        'holds a post in the direct window without handing it off',
        () async {
          await enqueue(buildEvent());
          now = publishAt.subtract(const Duration(seconds: 90));

          await coordinator.sweep();
          await coordinator.sweep();

          expect(broadcasts, hasLength(1));
          verifyNever(() => client.schedule(any()));
        },
      );

      test('retries at once after a reconnect', () async {
        await enqueue(buildEvent(), status: ScheduledPostStatus.scheduled);
        now = publishAt.add(const Duration(minutes: 10));
        await coordinator.initialize();
        await pumpEventQueue();
        expect(broadcasts, hasLength(1));

        reconnect.add(null);
        await pumpEventQueue();

        expect(broadcasts, hasLength(2));
      });

      test('retries at once when the app comes back', () async {
        await enqueue(buildEvent(), status: ScheduledPostStatus.scheduled);
        now = publishAt.add(const Duration(minutes: 10));
        await coordinator.initialize();
        await pumpEventQueue();
        expect(broadcasts, hasLength(1));

        foreground
          ..add(false)
          ..add(true);
        await pumpEventQueue();

        expect(broadcasts, hasLength(2));
      });
    });
  });
}
