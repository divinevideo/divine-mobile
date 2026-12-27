import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_crosspost/video_crosspost_cubit.dart';
import 'package:openvine/blocs/video_crosspost/video_crosspost_state.dart';
import 'package:openvine/repositories/crossposting_repository.dart';
import 'package:openvine/services/crossposting_api_client.dart';

class _MockCrosspostingApiClient extends Mock
    implements CrosspostingApiClient {}

void main() {
  group(VideoCrosspostCubit, () {
    late _MockCrosspostingApiClient client;

    const eventId =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'
        'bbbbbbbbbbbbbbbbbbbbbbbb';

    const instagramConnection = CrosspostingConnection(
      id: 'conn-1',
      platform: CrosspostingPlatform.instagram,
      status: CrosspostingConnectionStatus.connected,
      externalAccountName: 'divine.creator',
    );
    const disconnectedTiktok = CrosspostingConnection(
      id: 'conn-2',
      platform: CrosspostingPlatform.tiktok,
      status: CrosspostingConnectionStatus.needsReauth,
    );

    const queuedJob = CrosspostJob(
      id: 'job-1',
      platform: 'instagram',
      status: CrosspostJobStatus.queued,
    );
    const postedJob = CrosspostJob(
      id: 'job-1',
      platform: 'instagram',
      status: CrosspostJobStatus.posted,
      externalPostUrl: 'https://www.instagram.com/reel/abc/',
    );

    setUp(() {
      client = _MockCrosspostingApiClient();
    });

    VideoCrosspostCubit buildCubit({
      List<CrosspostingConnection>? initialConnections,
      Duration pollInterval = const Duration(milliseconds: 10),
      Duration pollTimeout = const Duration(milliseconds: 100),
    }) {
      return VideoCrosspostCubit(
        repository: CrosspostingRepository(client),
        eventId: eventId,
        initialConnections: initialConnections,
        pollInterval: pollInterval,
        pollTimeout: pollTimeout,
      );
    }

    test('seeds ready state with connected platforms preselected when '
        'given initial connections', () {
      final cubit = buildCubit(
        initialConnections: [instagramConnection, disconnectedTiktok],
      );
      addTearDown(cubit.close);

      expect(cubit.state.status, equals(VideoCrosspostStatus.ready));
      expect(cubit.state.connectedPlatforms, equals(['instagram']));
      expect(cubit.state.selectedPlatforms, equals({'instagram'}));
    });

    group('loadConnections', () {
      setUp(() {
        when(client.getPlatforms).thenAnswer(
          (_) async => [
            for (final platform in CrosspostingPlatform.values)
              CrosspostingPlatformInfo(
                platform: platform,
                enabled: platform != CrosspostingPlatform.youtube,
                supportsAutomatic: true,
              ),
          ],
        );
      });

      blocTest<VideoCrosspostCubit, VideoCrosspostState>(
        'emits ready with connections and preselects connected platforms',
        build: () {
          when(
            () => client.getConnections(),
          ).thenAnswer((_) async => [instagramConnection, disconnectedTiktok]);
          return buildCubit();
        },
        act: (cubit) => cubit.loadConnections(),
        expect: () => [
          const VideoCrosspostState(
            status: VideoCrosspostStatus.loadingConnections,
          ),
          const VideoCrosspostState(
            status: VideoCrosspostStatus.ready,
            connections: [instagramConnection, disconnectedTiktok],
            selectedPlatforms: {'instagram'},
          ),
        ],
      );

      blocTest<VideoCrosspostCubit, VideoCrosspostState>(
        'emits connectionsFailed when the client throws',
        build: () {
          when(
            () => client.getConnections(),
          ).thenThrow(const CrosspostingApiException('boom', statusCode: 500));
          return buildCubit();
        },
        act: (cubit) => cubit.loadConnections(),
        expect: () => [
          const VideoCrosspostState(
            status: VideoCrosspostStatus.loadingConnections,
          ),
          const VideoCrosspostState(
            status: VideoCrosspostStatus.connectionsFailed,
          ),
        ],
        errors: () => [isA<CrosspostingApiException>()],
      );

      blocTest<VideoCrosspostCubit, VideoCrosspostState>(
        'offers a connected X account alongside Instagram',
        build: () {
          when(client.getConnections).thenAnswer(
            (_) async => const [
              CrosspostingConnection(
                id: 'ig',
                platform: CrosspostingPlatform.instagram,
                status: CrosspostingConnectionStatus.connected,
              ),
              CrosspostingConnection(
                id: 'disabled',
                platform: CrosspostingPlatform.youtube,
                status: CrosspostingConnectionStatus.connected,
              ),
              CrosspostingConnection(
                id: 'x',
                platform: CrosspostingPlatform.x,
                status: CrosspostingConnectionStatus.connected,
              ),
            ],
          );
          return buildCubit();
        },
        act: (cubit) => cubit.loadConnections(),
        verify: (cubit) {
          expect(
            cubit.state.connections.map((c) => c.platform),
            equals([CrosspostingPlatform.instagram, CrosspostingPlatform.x]),
          );
        },
      );
    });

    group('togglePlatform', () {
      test('toggles selection while ready and ignores toggles in other '
          'states', () {
        final cubit = buildCubit(initialConnections: [instagramConnection]);
        addTearDown(cubit.close);

        cubit.togglePlatform('instagram');
        expect(cubit.state.selectedPlatforms, isEmpty);

        cubit.togglePlatform('instagram');
        expect(cubit.state.selectedPlatforms, equals({'instagram'}));
      });
    });

    group('submit', () {
      test('waits for a newly published video to become available', () {
        fakeAsync((async) {
          var attempts = 0;
          when(
            () => client.createCrossposts(
              eventId: eventId,
              platforms: ['instagram'],
              allowUserInteraction: any(named: 'allowUserInteraction'),
            ),
          ).thenAnswer((_) async {
            if (attempts++ == 0) {
              throw const CrosspostingApiException(
                'video event not found',
                statusCode: 404,
                code: 'not_found',
              );
            }
            return [postedJob];
          });
          final cubit = buildCubit(initialConnections: [instagramConnection]);
          unawaited(cubit.submit());
          async.flushMicrotasks();

          expect(cubit.state.status, VideoCrosspostStatus.submitting);
          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();

          expect(cubit.state.status, VideoCrosspostStatus.finished);
          expect(
            cubit.state.jobs.single.externalPostUrl,
            postedJob.externalPostUrl,
          );
          expect(attempts, 2);
          unawaited(cubit.close());
          async.flushMicrotasks();
          expect(async.pendingTimers, isEmpty);
        });
      });

      test('closing the sheet cancels source retries', () {
        fakeAsync((async) {
          when(
            () => client.createCrossposts(
              eventId: eventId,
              platforms: ['instagram'],
            ),
          ).thenThrow(
            const CrosspostingApiException(
              'video event not found',
              statusCode: 404,
              code: 'not_found',
            ),
          );
          final cubit = buildCubit(initialConnections: [instagramConnection]);
          unawaited(cubit.submit());
          async.flushMicrotasks();
          expect(cubit.state.status, VideoCrosspostStatus.submitting);

          unawaited(cubit.close());
          async.flushMicrotasks();
          expect(async.pendingTimers, isEmpty);
          async.elapse(const Duration(minutes: 1));
          verify(
            () => client.createCrossposts(
              eventId: eventId,
              platforms: ['instagram'],
            ),
          ).called(1);
        });
      });

      test('source retries end when the video remains unavailable', () {
        fakeAsync((async) {
          when(
            () => client.createCrossposts(
              eventId: eventId,
              platforms: ['instagram'],
              allowUserInteraction: any(named: 'allowUserInteraction'),
            ),
          ).thenThrow(
            const CrosspostingApiException(
              'video event not found',
              statusCode: 404,
              code: 'not_found',
            ),
          );
          final cubit = buildCubit(initialConnections: [instagramConnection]);
          unawaited(cubit.submit());
          async.flushMicrotasks();
          async.elapse(const Duration(minutes: 1));
          async.flushMicrotasks();

          expect(cubit.state.status, VideoCrosspostStatus.submitFailed);
          expect(async.pendingTimers, isEmpty);
          unawaited(cubit.close());
          async.flushMicrotasks();
        });
      });

      test('a second tap cannot start another submission while waiting', () {
        fakeAsync((async) {
          final response = Completer<List<CrosspostJob>>();
          when(
            () => client.createCrossposts(
              eventId: eventId,
              platforms: ['instagram'],
            ),
          ).thenAnswer((_) => response.future);
          final cubit = buildCubit(initialConnections: [instagramConnection]);
          unawaited(cubit.submit());
          unawaited(cubit.submit());
          async.flushMicrotasks();
          verify(
            () => client.createCrossposts(
              eventId: eventId,
              platforms: ['instagram'],
            ),
          ).called(1);
          response.complete([postedJob]);
          async.flushMicrotasks();
          expect(
            cubit.state.jobs.single.externalPostUrl,
            postedJob.externalPostUrl,
          );
          unawaited(cubit.close());
          async.flushMicrotasks();
          expect(async.pendingTimers, isEmpty);
        });
      });

      test('emits finished immediately when jobs come back '
          'terminal', () async {
        when(
          () => client.createCrossposts(
            eventId: eventId,
            platforms: ['instagram'],
          ),
        ).thenAnswer((_) async => [postedJob]);

        final cubit = buildCubit(initialConnections: [instagramConnection]);
        addTearDown(cubit.close);

        await cubit.submit();

        expect(cubit.state.status, equals(VideoCrosspostStatus.finished));
        expect(cubit.state.jobs, equals([postedJob]));
        verifyNever(() => client.getCrossposts(eventId: eventId));
      });

      test('waits for a slow signer before starting another poll', () {
        when(
          () => client.createCrossposts(
            eventId: any(named: 'eventId'),
            platforms: any(named: 'platforms'),
          ),
        ).thenAnswer((_) async => [queuedJob]);
        fakeAsync((fake) {
          final pending = Completer<List<CrosspostJob>>();
          var requests = 0;
          when(() => client.getCrossposts(eventId: eventId)).thenAnswer((_) {
            requests++;
            return requests == 1 ? pending.future : Future.value([postedJob]);
          });
          final cubit = buildCubit(initialConnections: [instagramConnection]);
          unawaited(cubit.submit());
          fake.flushMicrotasks();
          fake.elapse(const Duration(milliseconds: 40));
          expect(requests, 1);
          pending.complete([queuedJob]);
          fake.flushMicrotasks();
          fake.elapse(const Duration(milliseconds: 10));
          expect(requests, 2);
          expect(cubit.state.status, VideoCrosspostStatus.finished);
          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('polls until jobs reach a terminal state', () {
        when(
          () => client.createCrossposts(
            eventId: eventId,
            platforms: ['instagram'],
          ),
        ).thenAnswer((_) async => [queuedJob]);
        var polls = 0;
        when(() => client.getCrossposts(eventId: eventId)).thenAnswer((
          _,
        ) async {
          polls += 1;
          return polls < 2 ? [queuedJob] : [postedJob];
        });

        fakeAsync((fake) {
          final cubit = buildCubit(initialConnections: [instagramConnection]);

          unawaited(cubit.submit());
          fake.flushMicrotasks();
          expect(cubit.state.status, equals(VideoCrosspostStatus.polling));

          fake
            ..elapse(const Duration(milliseconds: 20))
            ..flushMicrotasks();

          expect(cubit.state.status, equals(VideoCrosspostStatus.finished));
          expect(
            cubit.state.jobs.single.externalPostUrl,
            equals('https://www.instagram.com/reel/abc/'),
          );
          expect(cubit.state.pollTimedOut, isFalse);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('gives up with pollTimedOut when jobs stay pending past the '
          'timeout', () {
        when(
          () => client.createCrossposts(
            eventId: eventId,
            platforms: ['instagram'],
          ),
        ).thenAnswer((_) async => [queuedJob]);
        when(
          () => client.getCrossposts(eventId: eventId),
        ).thenAnswer((_) async => [queuedJob]);

        fakeAsync((fake) {
          final cubit = buildCubit(
            initialConnections: [instagramConnection],
            pollTimeout: const Duration(milliseconds: 30),
          );

          unawaited(cubit.submit());
          fake
            ..flushMicrotasks()
            ..elapse(const Duration(milliseconds: 50))
            ..flushMicrotasks();

          expect(cubit.state.status, equals(VideoCrosspostStatus.finished));
          expect(cubit.state.pollTimedOut, isTrue);
          expect(cubit.state.hasPendingJobs, isTrue);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('stops polling without dropping accepted jobs if signing is unavailable', () {
        when(
          () => client.createCrossposts(
            eventId: eventId,
            platforms: ['instagram'],
          ),
        ).thenAnswer((_) async => [queuedJob]);
        when(() => client.getCrossposts(eventId: eventId))
            .thenThrow(const CrosspostingPassiveSigningUnavailable());
        fakeAsync((fake) {
          final cubit = buildCubit(initialConnections: [instagramConnection]);
          unawaited(cubit.submit());
          fake.flushMicrotasks();
          fake.elapse(const Duration(milliseconds: 40));
          expect(cubit.state.status, VideoCrosspostStatus.finished);
          expect(cubit.state.jobs, [queuedJob]);
          expect(cubit.state.pollTimedOut, isFalse);
          verify(() => client.getCrossposts(eventId: eventId)).called(1);
          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('keeps polling through a transient poll failure', () {
        when(
          () => client.createCrossposts(
            eventId: eventId,
            platforms: ['instagram'],
          ),
        ).thenAnswer((_) async => [queuedJob]);
        var polls = 0;
        when(() => client.getCrossposts(eventId: eventId)).thenAnswer((
          _,
        ) async {
          polls += 1;
          if (polls == 1) {
            throw const CrosspostingApiException('flaky', statusCode: 502);
          }
          return [postedJob];
        });

        fakeAsync((fake) {
          final cubit = buildCubit(initialConnections: [instagramConnection]);

          unawaited(cubit.submit());
          fake
            ..flushMicrotasks()
            ..elapse(const Duration(milliseconds: 20))
            ..flushMicrotasks();

          expect(cubit.state.status, equals(VideoCrosspostStatus.finished));
          expect(cubit.state.pollTimedOut, isFalse);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('resumes polling after a silent remote signature fails', () {
        when(
          () => client.createCrossposts(
            eventId: eventId,
            platforms: ['instagram'],
          ),
        ).thenAnswer((_) async => [queuedJob]);
        var polls = 0;
        when(() => client.getCrossposts(eventId: eventId)).thenAnswer((
          _,
        ) async {
          if (polls++ == 0) {
            throw const CrosspostingPassiveSigningUnavailable(retryable: true);
          }
          return [postedJob];
        });
        fakeAsync((fake) {
          final cubit = buildCubit(initialConnections: [instagramConnection]);
          unawaited(cubit.submit());
          fake.flushMicrotasks();
          fake.elapse(const Duration(milliseconds: 10));
          expect(cubit.state.status, VideoCrosspostStatus.polling);
          fake.elapse(const Duration(milliseconds: 10));
          expect(cubit.state.status, VideoCrosspostStatus.finished);
          expect(cubit.state.jobs, [postedJob]);
          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      for (final (code, expected) in [
        ('not_owner', VideoCrosspostSubmitError.notOwner),
        ('youtube_channel_changed', VideoCrosspostSubmitError.reviewAgain),
        ('tiktok_confirmation_changed', VideoCrosspostSubmitError.reviewAgain),
        ('not_eligible', VideoCrosspostSubmitError.notEligible),
        ('not_connected', VideoCrosspostSubmitError.notConnected),
        ('unauthorized', VideoCrosspostSubmitError.unauthorized),
        (null, VideoCrosspostSubmitError.network),
      ]) {
        test('maps $code submit failure to $expected', () async {
          when(
            () => client.createCrossposts(
              eventId: eventId,
              platforms: ['instagram'],
            ),
          ).thenThrow(
            CrosspostingApiException('nope', statusCode: 403, code: code),
          );

          final cubit = buildCubit(initialConnections: [instagramConnection]);
          addTearDown(cubit.close);

          await cubit.submit();

          expect(cubit.state.status, equals(VideoCrosspostStatus.submitFailed));
          expect(cubit.state.submitError, equals(expected));
        });
      }

      test(
        'emits reviewAgain without calling the API when YouTube confirmation '
        'is missing or stale',
        () async {
          const youtubeConnection = CrosspostingConnection(
            id: 'yt-1',
            platform: CrosspostingPlatform.youtube,
            status: CrosspostingConnectionStatus.connected,
            externalAccountId: 'channel-1',
            externalAccountName: 'My Channel',
          );
          final cubit = buildCubit(initialConnections: [youtubeConnection]);
          addTearDown(cubit.close);

          await cubit.submit();
          expect(cubit.state.status, equals(VideoCrosspostStatus.submitFailed));
          expect(
            cubit.state.submitError,
            equals(VideoCrosspostSubmitError.reviewAgain),
          );

          await cubit.submit(
            youtube: (
              eventId: eventId,
              connectionId: 'yt-other',
              channelId: 'channel-1',
              audience: YouTubeAudience.unlisted,
            ),
          );
          expect(cubit.state.status, equals(VideoCrosspostStatus.submitFailed));
          expect(
            cubit.state.submitError,
            equals(VideoCrosspostSubmitError.reviewAgain),
          );
          verifyNever(
            () => client.createCrossposts(
              eventId: any(named: 'eventId'),
              platforms: any(named: 'platforms'),
              youtube: any(named: 'youtube'),
            ),
          );
        },
      );

      test('does nothing when no platform is selected', () async {
        final cubit = buildCubit(initialConnections: [disconnectedTiktok]);
        addTearDown(cubit.close);

        await cubit.submit();

        expect(cubit.state.status, equals(VideoCrosspostStatus.ready));
        verifyNever(
          () => client.createCrossposts(
            eventId: any(named: 'eventId'),
            platforms: any(named: 'platforms'),
          ),
        );
      });
    });

    test('close cancels polling so no further client calls fire', () {
      fakeAsync((clock) {
        when(
          () => client.createCrossposts(
            eventId: eventId,
            platforms: ['instagram'],
          ),
        ).thenAnswer((_) async => [queuedJob]);
        when(
          () => client.getCrossposts(eventId: eventId),
        ).thenAnswer((_) async => [queuedJob]);

        final cubit = buildCubit(
          initialConnections: [instagramConnection],
          pollInterval: const Duration(milliseconds: 50),
        );
        unawaited(cubit.submit());
        clock.flushMicrotasks();
        expect(clock.periodicTimerCount, equals(1));
        unawaited(cubit.close());
        clock.flushMicrotasks();
        clock.elapse(const Duration(milliseconds: 150));

        verifyNever(() => client.getCrossposts(eventId: eventId));
      });
    });
  });
}
