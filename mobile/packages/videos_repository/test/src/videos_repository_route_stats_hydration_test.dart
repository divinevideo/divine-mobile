// ABOUTME: Tests route bulk-stats hydration from localCache and slow wakes.
// ABOUTME: Verifies stale zeros refresh, >3s responses hydrate, caches update.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/test_visibility_policy.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {
  @override
  bool isDisposed = false;
}

class _MockVideoLocalStorage extends Mock implements VideoLocalStorage {}

const _authorPubkey =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _eventId =
    '2222222222222222222222222222222222222222222222222222222222222222';
const _otherEventId =
    '3333333333333333333333333333333333333333333333333333333333333333';
const _dTag = 'synthetic-video-dtag';

Event _cachedPublishEvent({
  String id = _eventId,
  String dTag = _dTag,
  List<List<String>> extraTags = const [],
}) => Event.fromJson({
  'id': id,
  'pubkey': _authorPubkey,
  'created_at': 1765250795,
  'kind': EventKind.videoVertical,
  'content': 'synthetic video',
  'sig': 'a' * 128,
  'tags': [
    ['d', dTag],
    ['url', 'https://media.divine.video/synthetic.mp4'],
    ...extraTags,
  ],
});

void main() {
  setUpAll(() => registerFallbackValue(<Filter>[]));

  group('VideosRepository route bulk-stats hydration', () {
    late _MockNostrClient nostr;
    late _MockFunnelcakeApiClient funnelcake;
    late _MockVideoLocalStorage localStorage;
    late InMemoryFeedCache feedCache;

    setUp(() {
      nostr = _MockNostrClient();
      funnelcake = _MockFunnelcakeApiClient();
      localStorage = _MockVideoLocalStorage();
      feedCache = InMemoryFeedCache();

      when(() => nostr.queryEvents(any())).thenAnswer((_) async => const []);
      when(() => funnelcake.isAvailable).thenReturn(true);
      when(() => funnelcake.getVideoEvent(any())).thenAnswer((_) async => null);
      when(
        () => localStorage.getEventsByDTag(any()),
      ).thenAnswer((_) async => const []);
    });

    VideosRepository buildRepo({VideoVisibilityPolicy? visibilityPolicy}) =>
        VideosRepository(
          nostrClient: nostr,
          funnelcakeApiClient: funnelcake,
          localStorage: localStorage,
          inMemoryFeedCache: feedCache,
          visibilityPolicy: visibilityPolicy ?? const VideoVisibilityPolicy(),
        );

    test(
      'localCache hit with stale zero stats still calls getBulkVideoStats and '
      'replaces zeros with live counts',
      () async {
        // Publish-time cached event with explicit zero views tag.
        when(() => localStorage.getEventsByIds([_eventId])).thenAnswer(
          (_) async => [
            _cachedPublishEvent(
              extraTags: const [
                ['views', '0'],
              ],
            ),
          ],
        );

        var statsCalls = 0;
        when(() => funnelcake.getBulkVideoStats([_eventId])).thenAnswer((
          _,
        ) async {
          statsCalls++;
          if (statsCalls == 1) {
            // Simulate an earlier zero snapshot persisted into the cache.
            return const BulkVideoStatsResponse(
              stats: {
                _eventId: BulkVideoStatsEntry(
                  eventId: _eventId,
                  reactions: 0,
                  comments: 0,
                  reposts: 0,
                  loops: 0,
                  views: 0,
                ),
              },
            );
          }
          // Subsequent live counts from api.divine.video.
          return const BulkVideoStatsResponse(
            stats: {
              _eventId: BulkVideoStatsEntry(
                eventId: _eventId,
                reactions: 7,
                comments: 3,
                reposts: 2,
                loops: 19,
                views: 19,
              ),
            },
          );
        });

        final repo = buildRepo();

        // First open seeds non-null 0s into the local hydrated stats cache.
        final first = await repo.lookupVideoForRouteId(_eventId);
        expect(first, isA<VideoRouteFound>());
        final firstVideo = (first as VideoRouteFound).video;
        expect(firstVideo.nostrLikeCount, equals(0));
        expect(firstVideo.rawTags['views'], equals('0'));

        // Second open starts from localCache (now carrying non-null 0s) and
        // MUST still call getBulkVideoStats with replaceInteractionCounts: true
        // rather than skipping on ids.isEmpty.
        final second = await repo.lookupVideoForRouteId(_eventId);
        expect(second, isA<VideoRouteFound>());
        final secondVideo = (second as VideoRouteFound).video;

        expect(secondVideo.nostrLikeCount, equals(7));
        expect(secondVideo.nostrCommentCount, equals(3));
        expect(secondVideo.nostrRepostCount, equals(2));
        expect(secondVideo.liveLoops, equals(19));
        expect(secondVideo.rawTags['views'], equals('19'));
        expect(secondVideo.totalLoops, equals(19));
        verify(() => funnelcake.getBulkVideoStats([_eventId])).called(2);
      },
    );

    test('slow bulk-stats response (>3s) renders cached video immediately via '
        'onPlayable, still hydrates when response arrives, and updates local '
        'cache for subsequent opens', () {
      return fakeAsync((async) {
        final cachedEvent = _cachedPublishEvent();
        final otherEvent = _cachedPublishEvent(
          id: _otherEventId,
          dTag: 'other-synthetic-dtag',
        );
        final seededVideo = VideoEvent.fromNostrEvent(cachedEvent);
        final otherVideo = VideoEvent.fromNostrEvent(otherEvent);
        feedCache
          ..set('latest', HomeFeedResult(videos: [seededVideo, otherVideo]))
          ..setAuthorFeed(
            'author:$_authorPubkey',
            AuthorFeedResult(
              authorPubkey: _authorPubkey,
              videos: [seededVideo, otherVideo],
            ),
          );
        when(
          () => localStorage.getEventsByIds([_eventId]),
        ).thenAnswer((_) async => [cachedEvent]);

        final slowStats = Completer<BulkVideoStatsResponse>();
        when(
          () => funnelcake.getBulkVideoStats([_eventId]),
        ).thenAnswer((_) => slowStats.future);

        final repo = buildRepo();

        VideoEvent? playableVideo;
        VideoRouteLookupResult? initialResult;
        unawaited(
          repo
              .lookupVideoForRouteId(
                _eventId,
                onPlayable: (video) => playableVideo = video,
              )
              .then((result) => initialResult = result),
        );

        // Cached video becomes playable immediately (before the 3s timeout).
        async.flushMicrotasks();
        expect(playableVideo, isNotNull);
        expect(playableVideo!.id, equals(_eventId));
        expect(playableVideo!.nostrLikeCount, isNull);
        expect(initialResult, isNull);

        // Advancing past the 3s initial wait returns the playable video with
        // a live hydration continuation instead of discarding the request.
        async.elapse(const Duration(seconds: 3));
        expect(initialResult, isA<VideoRouteFound>());
        final found = initialResult! as VideoRouteFound;
        expect(found.video.id, equals(_eventId));
        expect(found.hydration, isNotNull);

        VideoRouteLookupResult? hydratedResult;
        unawaited(found.hydration!.then((result) => hydratedResult = result));

        // Bulk-stats completes at 6 seconds (iOS wake socket recovery).
        async.elapse(const Duration(seconds: 3));
        slowStats.complete(
          const BulkVideoStatsResponse(
            stats: {
              _eventId: BulkVideoStatsEntry(
                eventId: _eventId,
                reactions: 11,
                comments: 4,
                reposts: 2,
                loops: 34,
                views: 34,
              ),
            },
          ),
        );
        async.flushMicrotasks();

        expect(hydratedResult, isA<VideoRouteFound>());
        final hydratedVideo = (hydratedResult! as VideoRouteFound).video;
        expect(hydratedVideo.nostrLikeCount, equals(11));
        expect(hydratedVideo.nostrCommentCount, equals(4));
        expect(hydratedVideo.nostrRepostCount, equals(2));
        expect(hydratedVideo.liveLoops, equals(34));
        expect(hydratedVideo.rawTags['views'], equals('34'));

        // Home and author feed caches update only the matching event id.
        final latestVideos = feedCache.get('latest')!.videos;
        expect(latestVideos.first.nostrLikeCount, equals(11));
        expect(latestVideos.first.rawTags['views'], equals('34'));
        expect(latestVideos.last.nostrLikeCount, isNull);
        final authorVideos = feedCache
            .getAuthorFeed('author:$_authorPubkey')!
            .videos;
        expect(authorVideos.first.nostrLikeCount, equals(11));
        expect(authorVideos.first.rawTags['views'], equals('34'));
        expect(authorVideos.last.nostrLikeCount, isNull);

        // Subsequent open from localCache immediately carries refreshed
        // stats via onPlayable (no longer stuck on publish-time zeros).
        final nextStats = Completer<BulkVideoStatsResponse>();
        when(
          () => funnelcake.getBulkVideoStats([_eventId]),
        ).thenAnswer((_) => nextStats.future);

        VideoEvent? secondPlayable;
        unawaited(
          repo.lookupVideoForRouteId(
            _eventId,
            onPlayable: (video) => secondPlayable = video,
          ),
        );
        async.flushMicrotasks();

        expect(secondPlayable, isNotNull);
        expect(secondPlayable!.nostrLikeCount, equals(11));
        expect(secondPlayable!.rawTags['views'], equals('34'));
        expect(secondPlayable!.totalLoops, equals(34));

        // Complete second lookup so no timer stays pending.
        nextStats.complete(const BulkVideoStatsResponse(stats: {}));
        async.flushMicrotasks();
      });
    });

    test('transient bulk-stats timeout retries in the background and delivers '
        'hydrated stats via hydration continuation', () {
      return fakeAsync((async) {
        when(
          () => localStorage.getEventsByIds([_eventId]),
        ).thenAnswer((_) async => [_cachedPublishEvent()]);

        var attempts = 0;
        when(() => funnelcake.getBulkVideoStats([_eventId])).thenAnswer((
          _,
        ) async {
          attempts++;
          if (attempts == 1) {
            throw const FunnelcakeTimeoutException('https://api.example');
          }
          return const BulkVideoStatsResponse(
            stats: {
              _eventId: BulkVideoStatsEntry(
                eventId: _eventId,
                reactions: 5,
                comments: 1,
                reposts: 1,
                loops: 14,
                views: 14,
              ),
            },
          );
        });

        final repo = buildRepo();

        VideoRouteLookupResult? initialResult;
        unawaited(
          repo
              .lookupVideoForRouteId(_eventId)
              .then((result) => initialResult = result),
        );
        async.flushMicrotasks();

        expect(initialResult, isA<VideoRouteFound>());
        final found = initialResult! as VideoRouteFound;
        expect(found.hydration, isNotNull);

        VideoRouteLookupResult? retriedResult;
        unawaited(found.hydration!.then((result) => retriedResult = result));

        async.elapse(const Duration(seconds: 2));
        expect(attempts, equals(2));
        expect(retriedResult, isA<VideoRouteFound>());
        final hydrated = (retriedResult! as VideoRouteFound).video;
        expect(hydrated.nostrLikeCount, equals(5));
        expect(hydrated.rawTags['views'], equals('14'));
      });
    });

    for (final (name, error) in [
      (
        'a dropped connection',
        const FunnelcakeException(
          'Failed to fetch bulk video stats: Connection reset by peer',
        ),
      ),
      (
        'a rate limit',
        const FunnelcakeApiException(message: 'slow down', statusCode: 429),
      ),
    ]) {
      test('$name on the first bulk-stats request is retried once', () {
        fakeAsync((async) {
          when(
            () => localStorage.getEventsByIds([_eventId]),
          ).thenAnswer((_) async => [_cachedPublishEvent()]);
          var attempts = 0;
          when(() => funnelcake.getBulkVideoStats([_eventId])).thenAnswer((
            _,
          ) async {
            attempts++;
            if (attempts == 1) throw error;
            return const BulkVideoStatsResponse(
              stats: {
                _eventId: BulkVideoStatsEntry(
                  eventId: _eventId,
                  reactions: 7,
                  comments: 1,
                  reposts: 1,
                ),
              },
            );
          });

          VideoRouteLookupResult? hydrated;
          unawaited(
            buildRepo()
                .lookupVideoForRouteId(_eventId)
                .then((result) => (result as VideoRouteFound).hydration)
                .then((result) => hydrated = result),
          );
          async.elapse(const Duration(seconds: 2));

          expect(attempts, equals(2));
          expect((hydrated! as VideoRouteFound).video.nostrLikeCount, 7);
        });
      });
    }

    test('a rejected request is not retried', () {
      fakeAsync((async) {
        when(
          () => localStorage.getEventsByIds([_eventId]),
        ).thenAnswer((_) async => [_cachedPublishEvent()]);
        when(() => funnelcake.getBulkVideoStats([_eventId])).thenThrow(
          const FunnelcakeApiException(message: 'bad request', statusCode: 400),
        );

        VideoRouteLookupResult? result;
        unawaited(
          buildRepo()
              .lookupVideoForRouteId(_eventId)
              .then((found) => result = found),
        );
        async.elapse(const Duration(seconds: 2));

        expect((result! as VideoRouteFound).hydration, isNull);
        verify(() => funnelcake.getBulkVideoStats([_eventId])).called(1);
      });
    });

    test(
      'transient 5xx API error retries and stops when client is disposed',
      () {
        return fakeAsync((async) {
          when(
            () => localStorage.getEventsByIds([_eventId]),
          ).thenAnswer((_) async => [_cachedPublishEvent()]);

          var attempts = 0;
          when(() => funnelcake.getBulkVideoStats([_eventId])).thenAnswer((
            _,
          ) async {
            attempts++;
            if (attempts == 1) {
              throw const FunnelcakeApiException(
                message: 'service unavailable',
                statusCode: 503,
              );
            }
            return const BulkVideoStatsResponse(
              stats: {
                _eventId: BulkVideoStatsEntry(
                  eventId: _eventId,
                  reactions: 3,
                  comments: 1,
                  reposts: 0,
                  loops: 9,
                  views: 9,
                ),
              },
            );
          });

          final repo = buildRepo();
          VideoRouteLookupResult? initialResult;
          unawaited(
            repo
                .lookupVideoForRouteId(_eventId)
                .then((result) => initialResult = result),
          );
          async.flushMicrotasks();

          final found = initialResult! as VideoRouteFound;
          VideoRouteLookupResult? retriedResult;
          unawaited(found.hydration!.then((result) => retriedResult = result));

          async.elapse(const Duration(seconds: 2));
          expect(attempts, equals(2));
          expect((retriedResult! as VideoRouteFound).video.nostrLikeCount, 3);

          // Client disposed during retry delay aborts the retry cleanly.
          when(() => funnelcake.getBulkVideoStats([_eventId])).thenThrow(
            const FunnelcakeTimeoutException('https://api.example'),
          );
          VideoRouteLookupResult? midRetryInitial;
          unawaited(
            repo
                .lookupVideoForRouteId(_eventId)
                .then((result) => midRetryInitial = result),
          );
          async.flushMicrotasks();
          final midRetryFound = midRetryInitial! as VideoRouteFound;
          VideoRouteLookupResult? abortedRetry;
          unawaited(
            midRetryFound.hydration!.then((result) => abortedRetry = result),
          );
          clearInteractions(funnelcake);
          funnelcake.isDisposed = true;
          async.elapse(const Duration(seconds: 2));
          expect(abortedRetry, isA<VideoRouteFound>());
          verifyNever(() => funnelcake.getBulkVideoStats([_eventId]));

          // Already-disposed client failure does not schedule a retry.
          VideoRouteLookupResult? disposedResult;
          unawaited(
            repo
                .lookupVideoForRouteId(_eventId)
                .then((result) => disposedResult = result),
          );
          async.flushMicrotasks();
          expect(disposedResult, isA<VideoRouteFound>());
          expect((disposedResult! as VideoRouteFound).hydration, isNull);
        });
      },
    );

    test('verified-only filter throws ProofVerdictUnavailableException on '
        'transient timeout error and >3s stats timeout', () {
      final verifiedOnly = testVisibilityPolicy(
        hidesSource: (video) => !video.hasAcceptedProof,
      );

      // Case 1: transient timeout throws ProofVerdictUnavailableException.
      fakeAsync((async) {
        when(
          () => localStorage.getEventsByIds([_eventId]),
        ).thenAnswer((_) async => [_cachedPublishEvent()]);
        when(() => funnelcake.getBulkVideoStats([_eventId])).thenThrow(
          const FunnelcakeTimeoutException('https://api.example'),
        );

        final repo = buildRepo(visibilityPolicy: verifiedOnly);
        Object? thrown;
        unawaited(
          repo
              .lookupVideoForRouteId(_eventId)
              .then<void>((_) {}, onError: (Object e) => thrown = e),
        );
        async.flushMicrotasks();
        expect(thrown, isA<ProofVerdictUnavailableException>());
        async.elapse(const Duration(seconds: 2));
      });

      // Case 2: >3s stats wait throws ProofVerdictUnavailableException.
      fakeAsync((async) {
        when(
          () => localStorage.getEventsByIds([_eventId]),
        ).thenAnswer((_) async => [_cachedPublishEvent()]);
        final pending = Completer<BulkVideoStatsResponse>();
        when(
          () => funnelcake.getBulkVideoStats([_eventId]),
        ).thenAnswer((_) => pending.future);

        final repo = buildRepo(visibilityPolicy: verifiedOnly);
        Object? thrown;
        unawaited(
          repo
              .lookupVideoForRouteId(_eventId)
              .then<void>((_) {}, onError: (Object e) => thrown = e),
        );
        async.elapse(const Duration(seconds: 3));
        expect(thrown, isA<ProofVerdictUnavailableException>());
      });
    });

    group('a verified video whose next stats answer rejects it', () {
      late BulkVideoStatsResponse rejected;

      BulkVideoStatsResponse statsWithProof(String status, int day) =>
          BulkVideoStatsResponse(
            stats: {
              _eventId: BulkVideoStatsEntry(
                eventId: _eventId,
                reactions: 1,
                comments: 0,
                reposts: 0,
                proofSummary: ProofVerificationSummary(
                  status: status,
                  version: 1,
                  checkedAt: DateTime.utc(2026, 12, day),
                ),
              ),
            },
          );

      // Opens the video once while it is verified, so the next open plays the
      // known verdict before its own stats answer.
      Future<VideosRepository> repoAfterVerifiedOpen() async {
        rejected = statsWithProof('rejected', 2);
        when(
          () => localStorage.getEventsByIds([_eventId]),
        ).thenAnswer((_) async => [_cachedPublishEvent()]);
        when(
          () => funnelcake.getBulkVideoStats([_eventId]),
        ).thenAnswer((_) async => statsWithProof('verified', 1));
        final repo = buildRepo(
          visibilityPolicy: testVisibilityPolicy(
            hidesSource: (video) => !video.hasAcceptedProof,
          ),
        );
        expect(
          await repo.lookupVideoForRouteId(_eventId),
          isA<VideoRouteFound>(),
        );
        return repo;
      }

      test('is hidden even when the REST lookup fails', () async {
        final repo = await repoAfterVerifiedOpen();
        when(
          () => funnelcake.getBulkVideoStats([_eventId]),
        ).thenAnswer((_) async => rejected);
        when(() => funnelcake.getVideoEvent(any())).thenThrow(
          const FunnelcakeApiException(message: 'down', statusCode: 503),
        );

        final played = <VideoEvent>[];
        final result = await repo.lookupVideoForRouteId(
          _eventId,
          onPlayable: played.add,
        );

        expect(played, hasLength(1));
        expect(result, isA<VideoRouteHiddenByFilter>());
      });

      test(
        'is hidden by the late answer once the first wait is over',
        () async {
          final repo = await repoAfterVerifiedOpen();
          fakeAsync((async) {
            final slowStats = Completer<BulkVideoStatsResponse>();
            when(
              () => funnelcake.getBulkVideoStats([_eventId]),
            ).thenAnswer((_) => slowStats.future);

            VideoRouteLookupResult? late;
            unawaited(
              repo
                  .lookupVideoForRouteId(_eventId)
                  .then((result) => (result as VideoRouteFound).hydration)
                  .then((result) => late = result),
            );
            async.elapse(const Duration(seconds: 3));
            expect(late, isNull);

            slowStats.complete(rejected);
            async.flushMicrotasks();

            expect(late, isA<VideoRouteHiddenByFilter>());
          });
        },
      );
    });

    test(
      'evicts oldest entry when hydrated stats cache exceeds capacity',
      () async {
        final events = [
          for (var i = 0; i < 501; i++)
            _cachedPublishEvent(
              id: i.toRadixString(16).padLeft(64, '0'),
              dTag: 'dtag-$i',
            ),
        ];
        when(() => localStorage.getEventsByIds(any())).thenAnswer((
          invocation,
        ) async {
          final requested =
              (invocation.positionalArguments.first as List<String>).toSet();
          return events.where((e) => requested.contains(e.id)).toList();
        });
        when(() => funnelcake.getBulkVideoStats(any())).thenAnswer((
          invocation,
        ) async {
          final ids = invocation.positionalArguments.first as List<String>;
          return BulkVideoStatsResponse(
            stats: {
              for (final id in ids)
                id: BulkVideoStatsEntry(
                  eventId: id,
                  reactions: 2,
                  comments: 0,
                  reposts: 0,
                  views: 5,
                ),
            },
          );
        });

        final repo = buildRepo();
        await repo.getVideosByIds(events.map((e) => e.id).toList());

        // Entry 0 was evicted; entry 500 remains in the hydrated stats cache.
        when(() => funnelcake.isAvailable).thenReturn(false);
        final first = await repo.lookupVideoForRouteId(events.first.id);
        final last = await repo.lookupVideoForRouteId(events.last.id);
        expect((first as VideoRouteFound).video.nostrLikeCount, isNull);
        expect((last as VideoRouteFound).video.nostrLikeCount, equals(2));
      },
    );

    test('clearing the in-memory cache forgets hydrated stats', () async {
      when(
        () => localStorage.getEventsByIds([_eventId]),
      ).thenAnswer((_) async => [_cachedPublishEvent()]);
      when(() => funnelcake.getBulkVideoStats([_eventId])).thenAnswer(
        (_) async => const BulkVideoStatsResponse(
          stats: {
            _eventId: BulkVideoStatsEntry(
              eventId: _eventId,
              reactions: 7,
              comments: 0,
              reposts: 0,
            ),
          },
        ),
      );
      final repo = buildRepo();
      Future<int?> likesOffline() async {
        when(() => funnelcake.isAvailable).thenReturn(false);
        final result = await repo.lookupVideoForRouteId(_eventId);
        return (result as VideoRouteFound).video.nostrLikeCount;
      }

      await repo.lookupVideoForRouteId(_eventId);
      expect(await likesOffline(), equals(7));

      repo.clearInMemoryFeedCache();

      expect(await likesOffline(), isNull);
    });

    test(
      'feed-cache stats write-back preserves REST-only moderation labels, '
      'warn labels, authorName, and textTrackContent on cached rows',
      () async {
        final rawEvent = _cachedPublishEvent();
        final restCachedVideo = VideoEvent.fromNostrEvent(rawEvent).copyWith(
          moderationLabels: const ['graphic-media'],
          warnLabels: const ['graphic-media'],
          authorName: 'Synthetic Creator',
          textTrackContent: 'WEBVTT\n\n00:00.000 --> 00:02.000\nHello',
          nostrLikeCount: 0,
          nostrCommentCount: 0,
          nostrRepostCount: 0,
        );
        feedCache
          ..set('popular', HomeFeedResult(videos: [restCachedVideo]))
          ..setAuthorFeed(
            'author:$_authorPubkey',
            AuthorFeedResult(
              authorPubkey: _authorPubkey,
              videos: [restCachedVideo],
            ),
          );

        // Route lookup resolves from SQLite (no REST-only fields).
        when(
          () => localStorage.getEventsByIds([_eventId]),
        ).thenAnswer((_) async => [rawEvent]);
        when(() => funnelcake.getBulkVideoStats([_eventId])).thenAnswer(
          (_) async => const BulkVideoStatsResponse(
            stats: {
              _eventId: BulkVideoStatsEntry(
                eventId: _eventId,
                reactions: 14,
                comments: 5,
                reposts: 3,
                loops: 42,
                views: 42,
              ),
            },
          ),
        );

        final repo = buildRepo();
        final result = await repo.lookupVideoForRouteId(_eventId);
        expect(result, isA<VideoRouteFound>());

        final popularCached = feedCache.get('popular')!.videos.single;
        expect(popularCached.nostrLikeCount, equals(14));
        expect(popularCached.nostrCommentCount, equals(5));
        expect(popularCached.nostrRepostCount, equals(3));
        expect(popularCached.liveLoops, equals(42));
        expect(popularCached.rawTags['views'], equals('42'));
        expect(popularCached.moderationLabels, equals(['graphic-media']));
        expect(popularCached.warnLabels, equals(['graphic-media']));
        expect(popularCached.authorName, equals('Synthetic Creator'));
        expect(
          popularCached.textTrackContent,
          equals('WEBVTT\n\n00:00.000 --> 00:02.000\nHello'),
        );

        final authorCached = feedCache
            .getAuthorFeed('author:$_authorPubkey')!
            .videos
            .single;
        expect(authorCached.nostrLikeCount, equals(14));
        expect(authorCached.moderationLabels, equals(['graphic-media']));
        expect(authorCached.warnLabels, equals(['graphic-media']));
        expect(authorCached.authorName, equals('Synthetic Creator'));

        // Also cover the bulk-hydration write-back path in getVideosByIds.
        when(() => funnelcake.getBulkVideoStats([_eventId])).thenAnswer(
          (_) async => const BulkVideoStatsResponse(
            stats: {
              _eventId: BulkVideoStatsEntry(
                eventId: _eventId,
                reactions: 21,
                comments: 7,
                reposts: 4,
                loops: 50,
                views: 50,
              ),
            },
          ),
        );
        final byIds = await repo.getVideosByIds([_eventId]);
        expect(byIds.single.nostrLikeCount, equals(21));
        final updatedPopular = feedCache.get('popular')!.videos.single;
        expect(updatedPopular.nostrLikeCount, equals(21));
        expect(updatedPopular.moderationLabels, equals(['graphic-media']));
        expect(updatedPopular.warnLabels, equals(['graphic-media']));
      },
    );
  });
}
