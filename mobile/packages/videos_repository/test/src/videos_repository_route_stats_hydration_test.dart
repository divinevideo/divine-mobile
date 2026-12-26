// ABOUTME: Tests route-lookup bulk-stats hydration from localCache and slow wakes.
// ABOUTME: Verifies stale zeros refresh, >3s responses still hydrate, and caches update.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {
  @override
  bool isDisposed = false;
}

class _MockVideoLocalStorage extends Mock implements VideoLocalStorage {}

const _authorPubkey =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _eventId =
    '2222222222222222222222222222222222222222222222222222222222222222';
const _dTag = 'synthetic-video-dtag';

Event _cachedPublishEvent({List<List<String>> extraTags = const []}) =>
    Event.fromJson({
      'id': _eventId,
      'pubkey': _authorPubkey,
      'created_at': 1765250795,
      'kind': EventKind.videoVertical,
      'content': 'synthetic video',
      'sig': 'a' * 128,
      'tags': [
        ['d', _dTag],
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
      when(
        () => localStorage.getEventsByDTag(any()),
      ).thenAnswer((_) async => const []);
    });

    VideosRepository buildRepo() => VideosRepository(
      nostrClient: nostr,
      funnelcakeApiClient: funnelcake,
      localStorage: localStorage,
      inMemoryFeedCache: feedCache,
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
        final seededVideo = VideoEvent.fromNostrEvent(cachedEvent);
        feedCache.set('latest', HomeFeedResult(videos: [seededVideo]));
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

        // In-memory feed cache entry is updated with refreshed stats.
        final cachedFeedVideo = feedCache.get('latest')!.videos.single;
        expect(cachedFeedVideo.nostrLikeCount, equals(11));
        expect(cachedFeedVideo.rawTags['views'], equals('34'));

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
  });
}
