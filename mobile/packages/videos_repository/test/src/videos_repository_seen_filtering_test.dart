// TDD: client-side seen-video filtering across feeds
// Covers: home (following) drops seen videos, New keeps watched videos
// (including cache hits, relay fallback, refresh, and page boundaries),
// classic drops + deep-fetch, profile untouched, deep-fetch triggers when
// filtering removes most of page.

import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:videos_repository/videos_repository.dart';

class MockNostrClient extends Mock implements NostrClient {}

class MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {
  // A live client reports false; an unstubbed mock getter would return null.
  @override
  bool isDisposed = false;
}

class StubRandom implements Random {
  StubRandom({int? offsetPage}) : _offsetPage = offsetPage;
  int? _offsetPage;
  final Random _inner = Random(0);
  @override
  int nextInt(int max) {
    if (_offsetPage != null) {
      final v = _offsetPage!;
      _offsetPage = null;
      return v % max;
    }
    return _inner.nextInt(max);
  }

  @override
  bool nextBool() => _inner.nextBool();
  @override
  double nextDouble() => _inner.nextDouble();
}

VideoStats _stats(
  String id, {
  String? pubkey,
  int? createdAt,
  String? dTag,
  String? platform,
  String? videoUrl,
}) => VideoStats(
  rawTags: platform != null ? {'platform': platform} : const {},
  isArchiveVerificationUnknown: platform == 'vine',
  id: id,
  pubkey: pubkey ?? 'pubkey-$id',
  createdAt: DateTime.fromMillisecondsSinceEpoch(
    (createdAt ?? 1704067200) * 1000,
  ),
  kind: EventKind.videoVertical,
  dTag: dTag ?? 'dtag-$id',
  title: 'Test',
  thumbnail: 'https://example.com/thumb.jpg',
  videoUrl: videoUrl ?? 'https://example.com/$id.mp4',
  reactions: 0,
  comments: 0,
  reposts: 0,
  engagementScore: 0,
);

Event _event(
  String id, {
  String pubkey = 'author',
  int createdAt = 1704067200,
}) {
  return Event.fromJson({
    'id': id,
    'pubkey': pubkey,
    'created_at': createdAt,
    'kind': EventKind.videoVertical,
    'tags': [
      ['url', 'https://example.com/$id.mp4'],
      ['d', 'd-$id'],
    ],
    'content': '',
    'sig': '',
  });
}

void main() {
  late MockNostrClient mockNostr;
  late MockFunnelcakeApiClient mockFunnelcake;

  setUp(() {
    mockNostr = MockNostrClient();
    mockFunnelcake = MockFunnelcakeApiClient();
    when(() => mockFunnelcake.isAvailable).thenReturn(true);
    when(() => mockNostr.publicKey).thenReturn('');
  });

  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(PopularVideosVariant.classic);
  });

  group('applyHomeFeedPreferences', () {
    test('excludes cached videos that have expired since ingest', () async {
      final repository = VideosRepository(nostrClient: mockNostr);
      final expired = _stats('1' * 64).toVideoEvent().copyWith(
        expirationTimestamp: 1,
      );
      final current = _stats('2' * 64).toVideoEvent();

      expect(
        await repository.applyHomeFeedPreferences([expired, current]),
        [current],
      );
    });

    test(
      'keeps feed-visible replies and excludes thread-only replies',
      () async {
        final repository = VideosRepository(nostrClient: mockNostr);
        final threadOnly = _stats('1' * 64).toVideoEvent().copyWith(
          rawTags: {'E': 'a' * 64, 'e': 'b' * 64},
        );
        final feedVisible = _stats('2' * 64).toVideoEvent().copyWith(
          rawTags: {
            ...threadOnly.rawTags,
            videoReplyVisibilityTagName: videoReplyVisibilityFeedValue,
          },
        );

        expect(
          await repository.applyHomeFeedPreferences([threadOnly, feedVisible]),
          [feedVisible],
        );
      },
    );

    for (final enabled in [false, true]) {
      test(
        'cached Home hydrates history and respects seen policy ($enabled)',
        () async {
          final viewer = 'a' * 64;
          final own = _stats('1' * 64, pubkey: viewer).toVideoEvent();
          final watched = _stats('2' * 64, pubkey: 'b' * 64).toVideoEvent();
          final fresh = _stats('3' * 64, pubkey: 'b' * 64).toVideoEvent();
          final blocked = _stats('4' * 64, pubkey: 'c' * 64).toVideoEvent();
          var historyReady = false;
          when(() => mockNostr.publicKey).thenReturn(viewer);
          final repository = VideosRepository(
            nostrClient: mockNostr,
            blockFilter: (author) => author == 'c' * 64,
            seenVideoLookup: enabled
                ? SeenVideoLookup(
                    initialize: () async {
                      await Future<void>.value();
                      historyReady = true;
                    },
                    wasSeenRecently:
                        (id, {within = seenVideoExclusionWindow}) =>
                            historyReady && (id == own.id || id == watched.id),
                  )
                : null,
          );
          final result = await repository.applyHomeFeedPreferences([
            own,
            watched,
            fresh,
            blocked,
          ]);
          expect(
            result.map((video) => video.id),
            enabled ? [own.id, fresh.id] : [own.id, watched.id, fresh.id],
          );
        },
      );
    }
  });

  group('Own videos stay visible after viewing', () {
    final ownPubkey = 'a' * 64;
    final otherPubkey = 'b' * 64;
    final ownId = '1' * 64;
    final otherId = '2' * 64;
    final freshId = '3' * 64;
    late VideosRepository repository;

    setUp(() {
      when(() => mockNostr.publicKey).thenReturn(ownPubkey);
      final videos = [
        _stats(ownId, pubkey: ownPubkey, createdAt: 1000, platform: 'vine'),
        _stats(otherId, pubkey: otherPubkey, createdAt: 900, platform: 'vine'),
        _stats(freshId, pubkey: otherPubkey, createdAt: 800, platform: 'vine'),
      ];
      when(
        () => mockFunnelcake.getHomeFeed(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer(
        (_) async => HomeFeedResponse(videos: videos, rawBody: '{}'),
      );
      when(
        () => mockFunnelcake.getWatchingVideos(
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((_) async => videos);
      when(
        () => mockFunnelcake.getClassicVines(
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
        ),
      ).thenAnswer((_) async => videos);
      when(
        () => mockFunnelcake.getRecommendations(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          seed: any(named: 'seed'),
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
        ),
      ).thenAnswer(
        (_) async => RecommendationsResponse(
          videos: videos,
          source: 'personalized',
        ),
      );
      when(
        () => mockFunnelcake.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenAnswer(
        (_) async => RecentVideosResponse(
          videos: videos,
          serverItemCount: 3,
          hasMore: false,
        ),
      );
      when(
        () => mockFunnelcake.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
      repository = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        inMemoryFeedCache: InMemoryFeedCache(),
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
              id == ownId || id == otherId,
        ),
        random: StubRandom(offsetPage: 0),
      );
    });

    for (final feed in ['Following', 'Classics', 'For You']) {
      test('$feed keeps watched own videos and hides watched others', () async {
        final result = await switch (feed) {
          'Following' => repository.getHomeFeedVideos(
            authors: [ownPubkey, otherPubkey],
            userPubkey: ownPubkey,
          ),
          'Classics' => repository.getClassicVideos(),
          _ => repository.getRecommendedVideos(userPubkey: ownPubkey),
        };
        expect(
          result.videos.map((video) => video.id),
          containsAll([ownId, freshId]),
        );
        expect(
          result.videos.map((video) => video.id),
          isNot(contains(otherId)),
        );
      });
    }

    test(
      'auth identity keeps own videos visible before the signer is ready',
      () async {
        when(() => mockNostr.publicKey).thenReturn('');
        String? viewerPubkey = ownPubkey;
        final authRepository = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          inMemoryFeedCache: InMemoryFeedCache(),
          viewerPubkey: () => viewerPubkey,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                id == ownId || id == otherId,
          ),
        );
        final initial = await authRepository.getClassicVideos();
        expect(
          initial.videos.map((video) => video.id),
          unorderedEquals([ownId, freshId]),
        );

        // A stale signer key must not grant an exception after auth signs out.
        when(() => mockNostr.publicKey).thenReturn(ownPubkey);
        viewerPubkey = null;
        final signedOut = await authRepository.getClassicVideos();
        expect(signedOut.videos.map((video) => video.id), [freshId]);
      },
    );

    test(
      'For You accepts an all-watched page containing an own video',
      () async {
        when(
          () => mockFunnelcake.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer(
          (_) async => RecommendationsResponse(
            videos: [_stats(ownId, pubkey: ownPubkey)],
            source: 'personalized',
            hasMore: true,
            nextCursor: 'next-page',
          ),
        );
        final result = await repository.getRecommendedVideos(
          userPubkey: ownPubkey,
          limit: 1,
        );
        expect(result.videos.map((video) => video.id), [ownId]);
        expect(result.paginationCursor, 'next-page');
        expect(result.hasMore, isTrue);
      },
    );

    test('New relay fallback keeps watched posts by both authors', () async {
      when(() => mockFunnelcake.isAvailable).thenReturn(false);
      when(
        () => mockNostr.readEvents(any(), preserveAllPageEvents: true),
      ).thenAnswer(
        (_) async => QueryResult(
          events: [
            _event(ownId, pubkey: ownPubkey, createdAt: 1000),
            _event(otherId, pubkey: otherPubkey, createdAt: 900),
            _event(freshId, pubkey: otherPubkey, createdAt: 800),
          ],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );
      final result = await repository.getNewVideos();
      expect(result.videos.map((video) => video.id), [ownId, otherId, freshId]);
    });

    test('Following badge pages also keep watched own videos', () async {
      final pager = repository.createBadgeVideoPager(
        [ownPubkey, otherPubkey],
        hideSeen: true,
      );
      expect((await pager.loadMore()).map((video) => video.id), [
        ownId,
        freshId,
      ]);
    });

    test(
      'Classics cache stops exempting videos from the previous account',
      () async {
        final initial = await repository.getClassicVideos();
        expect(
          initial.videos.map((video) => video.id),
          unorderedEquals([ownId, freshId]),
        );
        when(() => mockNostr.publicKey).thenReturn(otherPubkey);
        final switched = await repository.getClassicVideos();
        expect(switched.videos.map((video) => video.id), [freshId]);
        when(() => mockNostr.publicKey).thenReturn('');
        final signedOut = await repository.getClassicVideos();
        expect(signedOut.videos.map((video) => video.id), [freshId]);
      },
    );
  });

  group('Seen filtering per surface', () {
    test('getHomeFeedVideos drops videos the viewer has seen', () async {
      const seenId = 'seen-home';
      const unseenId = 'unseen-home';
      when(
        () => mockFunnelcake.getHomeFeed(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer(
        (_) async => HomeFeedResponse(
          videos: [_stats(seenId), _stats(unseenId)],
          rawBody: '{}',
        ),
      );

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              id == seenId,
        ),
      );

      final result = await repo.getHomeFeedVideos(
        authors: ['a'],
        userPubkey: 'u',
      );
      expect(result.videos.map((v) => v.id).toList(), [unseenId]);
      expect(result.seenVideosHidden, isTrue);
    });

    test('getHomeFeedVideos keeps seen videos when asked to', () async {
      when(
        () => mockFunnelcake.getHomeFeed(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer(
        (_) async => HomeFeedResponse(
          videos: [_stats('seen-home'), _stats('unseen-home')],
          rawBody: '{}',
        ),
      );

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              id == 'seen-home',
        ),
      );

      final result = await repo.getHomeFeedVideos(
        authors: ['a'],
        userPubkey: 'u',
        hideSeen: false,
      );
      expect(result.videos.map((v) => v.id).toList(), [
        'seen-home',
        'unseen-home',
      ]);
      expect(result.seenVideosHidden, isFalse);
    });

    test('getHomeFeedVideos hides videos seen up to a year ago', () async {
      when(
        () => mockFunnelcake.getHomeFeed(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer(
        (_) async => HomeFeedResponse(
          videos: [_stats('seen-months-ago'), _stats('never-seen')],
          rawBody: '{}',
        ),
      );

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              id == 'seen-months-ago' && within >= const Duration(days: 300),
        ),
      );

      final result = await repo.getHomeFeedVideos(
        authors: ['a'],
        userPubkey: 'u',
      );
      expect(result.videos.map((v) => v.id).toList(), ['never-seen']);
    });

    test(
      'Following yields sparse pages and resumes at the server cursor',
      () async {
        final ids = ['1' * 64, '2' * 64, '3' * 64];
        final seen = 'a' * 64;
        when(
          () => mockFunnelcake.getHomeFeed(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          final before = invocation.namedArguments[#before] as int?;
          final index = [null, 990, 980].indexOf(before);
          return HomeFeedResponse(
            videos: [
              _stats(ids[index], createdAt: 999 - 10 * index),
              _stats(seen, createdAt: 990 - 10 * index),
            ],
            nextCursor: 990 - 10 * index,
            hasMore: index < 2,
            rawBody: '{}',
          );
        });
        when(() => mockFunnelcake.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(stats: {}),
        );
        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                id == seen,
          ),
        );
        Future<HomeFeedResult> load([String? cursor]) => repo.getHomeFeedVideos(
          authors: ['b' * 64],
          userPubkey: 'c' * 64,
          cursor: cursor,
        );

        final first = await load();
        expect(first.videos.map((video) => video.id), ids.take(2));
        expect(first.followingPageCount, 2);
        expect(first.seenVideosHidden, isTrue);
        expect(first.hasMore, isTrue);
        expect(first.paginationCursor, '980');
        final next = await load(first.paginationCursor);
        expect(next.videos.single.id, ids.last);
        expect(next.hasMore, isFalse);
      },
    );

    for (final change in [
      'deleted',
      'broken',
      'both',
      'seen during stats',
      'broken during stats',
    ]) {
      test(
        'Following reads past clips that become $change',
        () async {
          final ids = [
            for (final n in [1, 2, 3, 4]) '$n' * 64,
          ];
          final cursors = <int?>[];
          final hydratedIds = <String>[];
          when(
            () => mockFunnelcake.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            cursors.add(invocation.namedArguments[#before] as int?);
            final page = cursors.length;
            return HomeFeedResponse(
              videos: [
                if (page < 3) _stats(ids[page - 1]),
                if (page == 3) ...[_stats(ids[2]), _stats(ids[3])],
              ],
              hasMore: page < 3,
              nextCursor: 1000 - page,
              rawBody: '{}',
            );
          });
          when(() => mockFunnelcake.getBulkVideoStats(any())).thenAnswer(
            (invocation) async {
              hydratedIds.addAll(
                invocation.positionalArguments.first as List<String>,
              );
              return const BulkVideoStatsResponse(stats: {});
            },
          );
          final repository = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            deletedFilter: (v) =>
                (change == 'deleted' || change == 'both') &&
                cursors.length >= 2 &&
                v.id == ids.first,
            canPlayFollowingVideo: (v) {
              if (change == 'broken during stats' && hydratedIds.isNotEmpty) {
                return !ids.take(2).contains(v.id);
              }
              return !(change == 'broken' || change == 'both') ||
                  v.id != ids[1];
            },
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  change == 'seen during stats' &&
                  hydratedIds.isNotEmpty &&
                  id == ids.first,
            ),
          );
          final result = await repository.getHomeFeedVideos(
            authors: ['b' * 64],
            userPubkey: 'c' * 64,
          );
          expect(cursors, [null, 999, 998]);
          expect(hydratedIds, ids);
          expect(result.videos.map((v) => v.id), containsAll(ids.skip(2)));
          expect(result.hasMore, isFalse);
        },
      );
    }

    for (final firstClip in ['single', 'webm']) {
      test(
        'Following reads past a $firstClip opening for a playable pair',
        () async {
          final firstId = '1' * 64;
          final secondId = '2' * 64;
          var reads = 0;
          when(
            () => mockFunnelcake.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async {
            reads++;
            return HomeFeedResponse(
              videos: [
                if (reads == 1 && firstClip == 'webm')
                  _stats('3' * 64, videoUrl: 'https://example.com/clip.webm'),
                if (reads == 2) _stats(firstId),
                if (reads == 3) _stats(secondId),
              ],
              hasMore: reads < 3,
              nextCursor: 1000 - reads,
              rawBody: '{}',
            );
          });
          when(() => mockFunnelcake.getBulkVideoStats(any())).thenAnswer(
            (_) async => const BulkVideoStatsResponse(stats: {}),
          );
          final repository = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
          );
          final result = await repository.getHomeFeedVideos(
            authors: ['b' * 64],
            userPubkey: 'c' * 64,
          );
          expect(result.videos.where((v) => !v.isWebM).map((v) => v.id), [
            firstId,
            secondId,
          ]);
          expect(result.hasMore, isFalse);
          if (firstClip == 'webm') expect(result.videos.first.isWebM, isTrue);
        },
      );
    }

    test(
      'Following batches relay stats and resumes at the withheld second',
      () async {
        final ids = ['1' * 64, '2' * 64, '3' * 64];
        final seen = 'a' * 64;
        when(
          () => mockFunnelcake.getHomeFeed(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenThrow(const FunnelcakeException('Unavailable'));
        when(() => mockNostr.queryEventsDetailed(any())).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments.first as List<Filter>;
          final top = filters.single.until ?? 1000;
          final index = [1000, 997, 994].indexOf(top);
          return (
            events: [
              _event(ids[index], createdAt: top),
              if (index < 2) ...[
                _event(seen, createdAt: top - 1),
                _event('d' * 64, createdAt: top - 2),
                _event(ids[index + 1], createdAt: top - 3),
              ],
            ],
            noRelays: false,
            timedOut: false,
          );
        });
        when(() => mockFunnelcake.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(stats: {}),
        );
        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                id == seen || id == 'd' * 64,
          ),
        );
        Future<HomeFeedResult> load([String? cursor]) => repo.getHomeFeedVideos(
          authors: ['b' * 64],
          userPubkey: 'c' * 64,
          limit: 3,
          cursor: cursor,
        );

        final first = await load();
        expect(first.videos.map((video) => video.id), ids.take(2));
        expect(first.followingPageCount, 2);
        expect(first.paginationCursor, '995');
        verify(
          () => mockFunnelcake.getBulkVideoStats(ids.take(2).toList()),
        ).called(1);
        final next = await load(first.paginationCursor);
        expect(next.videos.single.id, ids.last);
        expect(next.hasMore, isFalse);
      },
    );

    test(
      'getHomeFeedVideos reads past pages the viewer has fully seen',
      () async {
        when(
          () => mockFunnelcake.getHomeFeed(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          final before = invocation.namedArguments[#before] as int?;
          if (before == null) {
            return HomeFeedResponse(
              videos: [_stats('seen-newest', createdAt: 1000)],
              nextCursor: 1000,
              hasMore: true,
              rawBody: '{}',
            );
          }
          return HomeFeedResponse(
            videos: [_stats('unseen-older', createdAt: 900)],
            rawBody: '{}',
          );
        });

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id == 'seen-newest',
          ),
        );

        final result = await repo.getHomeFeedVideos(
          authors: ['a'],
          userPubkey: 'u',
          limit: 1,
        );
        expect(result.videos.map((v) => v.id).toList(), ['unseen-older']);
        expect(result.hasMore, isFalse);
      },
    );

    test(
      'getHomeFeedVideos ends the feed after a long run of seen pages',
      () async {
        var cursor = 100000;
        when(
          () => mockFunnelcake.getHomeFeed(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async {
          cursor -= 10;
          return HomeFeedResponse(
            videos: [_stats('seen-$cursor', createdAt: cursor)],
            nextCursor: cursor,
            hasMore: true,
            rawBody: '{}',
          );
        });

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (_, {within = const Duration(hours: 24)}) => true,
          ),
        );

        final result = await repo.getHomeFeedVideos(
          authors: ['a'],
          userPubkey: 'u',
        );
        expect(result.videos, isEmpty);
        expect(result.hasMore, isFalse);
        expect(result.paginationCursor, isNull);
        // Empty because every video read was seen, not because none was posted.
        expect(result.seenVideosHidden, isTrue);
        verify(
          () => mockFunnelcake.getHomeFeed(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).called(maxSeenOnlyFeedPages);
      },
    );

    test(
      'getHomeFeedVideos does not reset seen-only budget on empty transformed '
      'pages',
      () async {
        var cursor = 1000;
        var calls = 0;
        when(
          () => mockFunnelcake.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        when(
          () => mockFunnelcake.getHomeFeed(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async {
          calls++;
          cursor -= 10;
          final isEmptyTransformed = calls % 3 == 0;
          return HomeFeedResponse(
            videos: [
              _stats(
                'row-$calls',
                createdAt: cursor,
                videoUrl: isEmptyTransformed ? '' : null,
              ),
            ],
            nextCursor: cursor,
            hasMore: true,
            rawBody: '{}',
          );
        });

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (_, {within = const Duration(hours: 24)}) => true,
          ),
        );

        final result = await repo.getHomeFeedVideos(
          authors: ['a'],
          userPubkey: 'u',
        );
        expect(result.videos, isEmpty);
        expect(result.hasMore, isFalse);
        expect(result.paginationCursor, isNull);
        // Calls 3, 6, and 9 transform to empty pages without resetting the
        // 8-page seen budget, so the 8th seen page lands on call 11.
        expect(calls, equals(maxSeenOnlyFeedPages + 3));
      },
    );

    test('getHomeFeedVideos drops seen videos from relays', () async {
      when(() => mockFunnelcake.isAvailable).thenReturn(false);
      when(() => mockNostr.queryEventsDetailed(any())).thenAnswer(
        (_) async => (
          events: [
            _event('relay-seen', createdAt: 1704067300),
            _event('relay-unseen'),
          ],
          noRelays: false,
          timedOut: false,
        ),
      );

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              id == 'relay-seen',
        ),
      );

      final result = await repo.getHomeFeedVideos(authors: ['author']);
      expect(result.videos.map((v) => v.id).toList(), ['relay-unseen']);
      expect(result.seenVideosHidden, isTrue);
    });

    test('getHomeFeedVideos keeps seen relay videos when asked to', () async {
      when(() => mockFunnelcake.isAvailable).thenReturn(false);
      when(() => mockNostr.queryEventsDetailed(any())).thenAnswer(
        (_) async => (
          events: [
            _event('relay-seen', createdAt: 1704067300),
            _event('relay-unseen'),
          ],
          noRelays: false,
          timedOut: false,
        ),
      );

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              id == 'relay-seen',
        ),
      );

      final result = await repo.getHomeFeedVideos(
        authors: ['author'],
        hideSeen: false,
      );
      expect(result.videos.map((v) => v.id), contains('relay-seen'));
      expect(result.seenVideosHidden, isFalse);
    });

    test(
      'getHomeFeedVideos reads past a relay page the viewer has all seen',
      () async {
        when(() => mockFunnelcake.isAvailable).thenReturn(false);
        var reads = 0;
        when(() => mockNostr.queryEventsDetailed(any())).thenAnswer((_) async {
          reads++;
          return (
            events: reads == 1
                ? [
                    _event('seen-1', createdAt: 300),
                    _event('seen-2', createdAt: 299),
                    _event('seen-3', createdAt: 298),
                  ]
                : [
                    _event('seen-3', createdAt: 298),
                    _event('older-unseen', createdAt: 297),
                  ],
            noRelays: false,
            timedOut: false,
          );
        });

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id.startsWith('seen-'),
          ),
        );

        final result = await repo.getHomeFeedVideos(
          authors: ['author'],
          limit: 2,
        );
        expect(result.videos.map((v) => v.id).toList(), ['older-unseen']);
        expect(result.seenVideosHidden, isTrue);
        expect(reads, equals(2));
      },
    );

    test(
      'getHomeFeedVideos ends the relay feed after a long run of seen pages',
      () async {
        when(() => mockFunnelcake.isAvailable).thenReturn(false);
        when(() => mockNostr.queryEventsDetailed(any())).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments.first as List<Filter>;
          final top = filters.first.until ?? 1000;
          return (
            events: [
              for (var i = 0; i < 3; i++)
                _event('seen-${top - i}', createdAt: top - i),
            ],
            noRelays: false,
            timedOut: false,
          );
        });

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) => true,
          ),
        );

        final result = await repo.getHomeFeedVideos(
          authors: ['author'],
          limit: 2,
        );
        expect(result.videos, isEmpty);
        expect(result.hasMore, isFalse);
        expect(result.seenVideosHidden, isTrue);
        verify(
          () => mockNostr.queryEventsDetailed(any()),
        ).called(maxSeenOnlyFeedPages);
      },
    );

    // The New feed is chronological by contract: the label promises recency.
    // Watching a video must not remove it or change its chronological position.
    test(
      'getNewVideos keeps watched videos in chronological order',
      () async {
        when(
          () => mockFunnelcake.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => RecentVideosResponse(
            videos: [
              _stats('newest', createdAt: 1000),
              _stats('seen-new', createdAt: 900),
              _stats('oldest', createdAt: 800),
            ],
            serverItemCount: 3,
          ),
        );
        when(
          () => mockFunnelcake.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id == 'seen-new',
          ),
        );

        final result = await repo.getNewVideos();
        expect(result.videos.map((v) => v.id).toList(), [
          'newest',
          'seen-new',
          'oldest',
        ]);
      },
    );

    test(
      'getNewVideos keeps a full page without fetching past watched videos',
      () async {
        when(
          () => mockFunnelcake.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          final before = invocation.namedArguments[#before] as int?;
          if (before == null) {
            return RecentVideosResponse(
              videos: [
                _stats('p1-seen-newest', createdAt: 1000),
                _stats('p1-mid', createdAt: 900),
                _stats('p1-tail', createdAt: 800),
              ],
              serverItemCount: 3,
            );
          }
          return RecentVideosResponse(
            videos: [
              _stats('p2-seen-head', createdAt: 700),
              _stats('p2-older', createdAt: 600),
            ],
            serverItemCount: 2,
          );
        });
        when(
          () => mockFunnelcake.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id == 'p1-seen-newest' || id == 'p2-seen-head',
          ),
        );

        final page = await repo.getNewVideos(limit: 3);
        expect(page.videos.map((v) => v.id).toList(), [
          'p1-seen-newest',
          'p1-mid',
          'p1-tail',
        ]);
        verify(
          () => mockFunnelcake.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).called(1);
      },
    );

    test('getNewVideos returns a watched-only page with its cursor', () async {
      var page = 0;
      when(
        () => mockFunnelcake.getRecentVideosPage(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
        ),
      ).thenAnswer((_) async {
        page++;
        return RecentVideosResponse(
          videos: [_stats('seen-$page')],
          serverItemCount: 1,
          hasMore: true,
          nextCursor: 'cursor-$page',
        );
      });
      when(
        () => mockFunnelcake.getRecentVideosPage(
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((_) async {
        page++;
        return RecentVideosResponse(
          videos: [_stats('seen-$page')],
          serverItemCount: 1,
          hasMore: true,
          nextCursor: 'cursor-$page',
        );
      });
      when(
        () => mockFunnelcake.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (_, {within = const Duration(hours: 24)}) => true,
        ),
      );

      final result = await repo.getNewVideos(limit: 1);
      expect(result.videos.map((v) => v.id), ['seen-1']);
      expect(page, equals(1));
      expect(result.hasMore, isTrue);
      expect(result.paginationCursor, endsWith(':cursor-1'));
    });

    test(
      'getNewVideos retains watched rows when continuing with a cursor',
      () async {
        var page = 0;
        when(
          () => mockFunnelcake.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer((invocation) async {
          page++;
          if (invocation.namedArguments[#cursor] == null) {
            return RecentVideosResponse(
              videos: [_stats('unseen-1'), _stats('seen-1')],
              serverItemCount: 2,
              hasMore: true,
              nextCursor: 'cursor-$page',
            );
          }
          return RecentVideosResponse(
            videos: [_stats('seen-${page}a'), _stats('seen-${page}b')],
            serverItemCount: 2,
            hasMore: true,
            nextCursor: 'cursor-$page',
          );
        });
        when(
          () => mockFunnelcake.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id != 'unseen-1',
          ),
        );

        final result = await repo.getNewVideos(limit: 2);
        expect(result.videos.map((v) => v.id), ['unseen-1', 'seen-1']);
        expect(page, equals(1));
        expect(result.hasMore, isTrue);
        expect(result.paginationCursor, endsWith(':cursor-1'));

        final next = await repo.getNewVideos(
          limit: 2,
          cursor: result.paginationCursor,
        );
        expect(next.videos.map((v) => v.id), ['seen-2a', 'seen-2b']);
        expect(next.hasMore, isTrue);
        expect(next.paginationCursor, endsWith(':cursor-2'));
        expect(page, equals(2));
      },
    );

    test('getNewVideos cache retains videos watched since caching', () async {
      final seenIds = <String>{};
      when(
        () => mockFunnelcake.getRecentVideosPage(
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer(
        (_) async => RecentVideosResponse(
          videos: [_stats('cache-a'), _stats('cache-b')],
          serverItemCount: 2,
        ),
      );
      when(
        () => mockFunnelcake.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        inMemoryFeedCache: InMemoryFeedCache(),
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              seenIds.contains(id),
        ),
      );

      final first = await repo.getNewVideos();
      seenIds.add('cache-a');
      final second = await repo.getNewVideos();
      expect(first.videos.map((v) => v.id).toList(), ['cache-a', 'cache-b']);
      expect(second.videos.map((v) => v.id).toList(), ['cache-a', 'cache-b']);
      verify(
        () => mockFunnelcake.getRecentVideosPage(
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).called(1);
    });

    test('getNewVideos retains an entirely watched cached page', () async {
      final seenIds = <String>{};
      var calls = 0;
      when(
        () => mockFunnelcake.getRecentVideosPage(
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((_) async {
        calls++;
        return RecentVideosResponse(
          videos: [_stats(calls == 1 ? 'cached-only' : 'freshly-posted')],
          serverItemCount: 1,
        );
      });
      when(
        () => mockFunnelcake.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        inMemoryFeedCache: InMemoryFeedCache(),
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              seenIds.contains(id),
        ),
      );

      final first = await repo.getNewVideos();
      expect(first.videos.map((v) => v.id), ['cached-only']);
      seenIds.add('cached-only');
      final second = await repo.getNewVideos();
      expect(second.videos.map((v) => v.id).toList(), ['cached-only']);
      expect(calls, equals(1));
    });

    test('getNewVideos still refetches an empty cached page', () async {
      final videoId = '5' * 64;
      var calls = 0;
      when(
        () => mockFunnelcake.getRecentVideosPage(
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((_) async {
        calls++;
        return RecentVideosResponse(
          videos: calls == 1 ? [] : [_stats(videoId, pubkey: 'a' * 64)],
          serverItemCount: calls == 1 ? 0 : 1,
          hasMore: false,
        );
      });
      when(
        () => mockFunnelcake.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        inMemoryFeedCache: InMemoryFeedCache(),
      );

      final initial = await repo.getNewVideos();
      expect(initial.videos, isEmpty);
      final next = await repo.getNewVideos();
      expect(next.videos.map((video) => video.id), [videoId]);
      expect(calls, 2);
    });

    // With Funnelcake down, watched relay results remain chronological too.
    test('getNewVideos relay fallback keeps watched videos', () async {
      final newestSeen = _event('relay-seen-newest', createdAt: 1704067300);
      final middle = _event('relay-mid', createdAt: 1704067250);
      final oldest = _event('relay-oldest');
      when(
        () => mockFunnelcake.getRecentVideosPage(
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenThrow(const FunnelcakeException('stats API down'));
      when(
        () => mockFunnelcake.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
      when(
        () => mockNostr.readEvents(any(), preserveAllPageEvents: true),
      ).thenAnswer(
        (_) async => QueryResult(
          events: [middle, oldest, newestSeen],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              id == 'relay-seen-newest',
        ),
      );

      final result = await repo.getNewVideos(limit: 10);
      expect(result.videos.map((v) => v.id).toList(), [
        'relay-seen-newest',
        'relay-mid',
        'relay-oldest',
      ]);
    });

    for (final manualRefresh in [true, false]) {
      test(
        'getNewVideos ${manualRefresh ? 'refresh' : 'revalidation'} retains '
        'watched posts and replaces the cached page',
        () async {
          final originalId = '1' * 64;
          final newerId = '2' * 64;
          final relayId = '3' * 64;
          final author = 'a' * 64;
          final watched = <String>{};
          var calls = 0;
          when(
            () => mockFunnelcake.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async {
            calls++;
            return RecentVideosResponse(
              videos: [
                if (calls > 1) _stats(newerId, pubkey: author, createdAt: 1000),
                _stats(originalId, pubkey: author, createdAt: 900),
              ],
              serverItemCount: calls > 1 ? 2 : 1,
              hasMore: false,
            );
          });
          when(
            () => mockFunnelcake.getBulkVideoStats(any()),
          ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
          when(
            () => mockNostr.readEvents(
              any(),
              useCache: false,
              preserveAllPageEvents: true,
            ),
          ).thenAnswer(
            (_) async => QueryResult(
              events: [_event(relayId, pubkey: author, createdAt: 1100)],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            ),
          );
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            inMemoryFeedCache: InMemoryFeedCache(),
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  watched.contains(id),
            ),
          );

          final initial = await repo.getNewVideos(limit: 3);
          expect(initial.videos.map((video) => video.id), [originalId]);
          watched.addAll([originalId, newerId, relayId]);

          final refreshed = await repo.getNewVideos(
            limit: 3,
            skipCache: manualRefresh,
            revalidate: !manualRefresh,
          );
          final expectedIds = [
            if (manualRefresh) relayId,
            newerId,
            originalId,
          ];
          expect(refreshed.videos.map((video) => video.id), expectedIds);
          expect(refreshed.hasMore, isFalse);
          final cached = await repo.getNewVideos(limit: 3);
          expect(cached.videos.map((video) => video.id), expectedIds);
          expect(calls, 2);
        },
      );
    }

    test(
      'getNewVideos loads without reading unavailable seen history',
      () async {
        final videoId = '4' * 64;
        when(
          () => mockFunnelcake.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => RecentVideosResponse(
            videos: [_stats(videoId, pubkey: 'a' * 64)],
            serverItemCount: 1,
            hasMore: false,
          ),
        );
        when(
          () => mockFunnelcake.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            initialize: () async =>
                throw StateError('Seen history unavailable'),
            wasSeenRecently: (_, {within = seenVideoExclusionWindow}) =>
                throw StateError('Seen history unavailable'),
          ),
        );

        final result = await repo.getNewVideos();
        expect(result.videos.map((video) => video.id), [videoId]);
      },
    );

    test(
      'getClassicVideos drops recently seen (inventory unlimited)',
      () async {
        final seen = _stats('seen-classic', platform: 'vine');
        final unseen = _stats('unseen-classic', platform: 'vine');
        when(
          () => mockFunnelcake.getClassicVines(
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((_) async => [seen, unseen]);
        when(
          () => mockFunnelcake.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id == 'seen-classic',
          ),
          random: StubRandom(offsetPage: 0),
        );

        final result = await repo.getClassicVideos(limit: 2);
        expect(result.videos.any((v) => v.id == 'seen-classic'), isFalse);
        expect(result.videos.any((v) => v.id == 'unseen-classic'), isTrue);
      },
    );

    test('getProfileVideos is untouched even if seen', () async {
      final seen = _event('seen-profile');
      final unseen = _event('unseen-profile', createdAt: 1704067100);
      when(
        () => mockNostr.queryEvents(any()),
      ).thenAnswer((_) async => [seen, unseen]);

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (_, {within = const Duration(hours: 24)}) => true,
        ),
      );

      final videos = await repo.getProfileVideos(authorPubkey: 'author');
      expect(
        videos.map((v) => v.id),
        containsAll(['seen-profile', 'unseen-profile']),
      );
      expect(videos.length, 2);
    });

    test('without SeenVideoLookup, no filtering occurs', () async {
      final v1 = _stats('v1');
      final v2 = _stats('v2');
      when(
        () => mockFunnelcake.getHomeFeed(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer(
        (_) async => HomeFeedResponse(videos: [v1, v2], rawBody: '{}'),
      );

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
      );
      final result = await repo.getHomeFeedVideos(
        authors: ['a'],
        userPubkey: 'u',
      );
      expect(result.videos.map((v) => v.id).toList(), ['v1', 'v2']);
    });

    test(
      'classics walks past seen pages and only hydrates surviving videos',
      () async {
        final seenPage = List.generate(
          5,
          (i) => _stats('seen-$i', platform: 'vine'),
        );
        final freshPage = [
          _stats('fresh-0', platform: 'vine'),
          _stats('fresh-1', platform: 'vine'),
        ];
        var call = 0;
        when(
          () => mockFunnelcake.getClassicVines(
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((_) async {
          call++;
          if (call == 1) return seenPage;
          if (call == 2) return freshPage;
          return [];
        });
        when(
          () => mockFunnelcake.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id.startsWith('seen-'),
          ),
          random: StubRandom(offsetPage: 0),
        );

        final result = await repo.getClassicVideos(limit: 2);
        expect(result.videos.any((v) => v.id.startsWith('seen-')), isFalse);
        expect(result.videos.any((v) => v.id.startsWith('fresh-')), isTrue);
        expect(call, greaterThan(1));
        expect(
          verify(() => mockFunnelcake.getBulkVideoStats(captureAny())).captured,
          [
            ['fresh-0', 'fresh-1'],
          ],
        );
      },
    );

    test('classic returns a cursor after eight all-seen pages', () async {
      when(
        () => mockFunnelcake.getClassicVines(
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
        ),
      ).thenAnswer((invocation) async {
        final offset = invocation.namedArguments[#offset] as int;
        return [
          _stats('seen-$offset-a', platform: 'vine'),
          _stats('seen-$offset-b', platform: 'vine'),
        ];
      });
      when(
        () => mockFunnelcake.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (_, {within = const Duration(hours: 24)}) => true,
        ),
        random: StubRandom(offsetPage: 0),
      );

      final result = await repo.getClassicVideos(limit: 2);

      expect(result.videos, isEmpty);
      expect(result.paginationCursor, 'classic-offset:16');
      expect(result.hasMore, isTrue);
      verify(
        () => mockFunnelcake.getClassicVines(
          limit: 2,
          offset: any(named: 'offset'),
        ),
      ).called(8);
    });

    test('classic cache drops videos watched after it was populated', () async {
      final seenIds = <String>{};
      when(
        () => mockFunnelcake.getClassicVines(
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
        ),
      ).thenAnswer(
        (_) async => [
          _stats('cached-seen', platform: 'vine'),
          _stats('cached-fresh', platform: 'vine'),
        ],
      );
      when(
        () => mockFunnelcake.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        inMemoryFeedCache: InMemoryFeedCache(),
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              seenIds.contains(id),
        ),
        random: StubRandom(offsetPage: 0),
      );

      final initial = await repo.getClassicVideos(limit: 2);
      seenIds.add('cached-seen');
      final cached = await repo.getClassicVideos(limit: 2);

      expect(initial.videos, hasLength(2));
      expect(cached.videos.map((video) => video.id), ['cached-fresh']);
      verify(
        () => mockFunnelcake.getClassicVines(
          limit: 2,
          offset: any(named: 'offset'),
        ),
      ).called(1);
    });

    test('classic skips its cache once every cached video was seen', () async {
      final seenIds = <String>{};
      var calls = 0;
      when(
        () => mockFunnelcake.getClassicVines(
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
        ),
      ).thenAnswer((_) async {
        calls++;
        return calls == 1
            ? [
                _stats('cached-a', platform: 'vine'),
                _stats('cached-b', platform: 'vine'),
              ]
            : [_stats('fresh-classic', platform: 'vine')];
      });
      when(
        () => mockFunnelcake.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        inMemoryFeedCache: InMemoryFeedCache(),
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              seenIds.contains(id),
        ),
        random: StubRandom(offsetPage: 0),
      );

      await repo.getClassicVideos(limit: 2);
      seenIds.addAll(['cached-a', 'cached-b']);
      final refreshed = await repo.getClassicVideos(limit: 2);

      expect(
        refreshed.videos.map((video) => video.id),
        contains('fresh-classic'),
      );
      expect(
        refreshed.videos.map((video) => video.id),
        isNot(contains('cached-a')),
      );
    });

    test('forYou deep-fetch via getRecommendedVideos', () async {
      final seen = _stats('seen-foyou');
      final fresh = _stats('fresh-foyou');
      when(
        () => mockFunnelcake.getRecommendations(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          seed: any(named: 'seed'),
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
        ),
      ).thenAnswer(
        (_) async => RecommendationsResponse(
          videos: [seen],
          source: 'personalized',
          hasMore: true,
          nextCursor: 'c1',
        ),
      );
      when(
        () => mockFunnelcake.getRecommendations(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          cursor: 'c1',
          seed: any(named: 'seed'),
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
        ),
      ).thenAnswer(
        (_) async =>
            RecommendationsResponse(videos: [fresh], source: 'personalized'),
      );

      final repo = VideosRepository(
        nostrClient: mockNostr,
        funnelcakeApiClient: mockFunnelcake,
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              id == 'seen-foyou',
        ),
      );

      final result = await repo.getRecommendedVideos(
        userPubkey: 'u',
        limit: 10,
      );
      expect(result.videos.map((v) => v.id), contains('fresh-foyou'));
    });

    test(
      'getRecommendedVideos stops after maxSeenOnlyFeedPages and falls back to '
      'unseen popular videos',
      () async {
        var page = 0;
        when(
          () => mockFunnelcake.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((_) async {
          page++;
          return RecommendationsResponse(
            videos: [_stats('seen-rec-$page')],
            source: 'personalized',
            hasMore: true,
            nextCursor: 'cursor-$page',
          );
        });
        when(
          () => mockFunnelcake.getWatchingVideos(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => [_stats('seen-rec-1'), _stats('popular-unseen')],
        );

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id.startsWith('seen-'),
          ),
        );

        final result = await repo.getRecommendedVideos(
          userPubkey: 'u',
          limit: 1,
        );
        expect(page, equals(maxSeenOnlyFeedPages));
        expect(result.videos.map((v) => v.id), equals(['popular-unseen']));
        expect(result.paginationCursor, startsWith('recommended-fallback:'));
        expect(result.hasMore, isTrue);
      },
    );

    test(
      'getRecommendedVideos reads one larger page when most recommendations '
      'of a later page were seen',
      () async {
        final requestedLimits = <int>[];
        when(
          () => mockFunnelcake.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          requestedLimits.add(invocation.namedArguments[#limit] as int);
          if (invocation.namedArguments[#cursor] == 'c0') {
            return RecommendationsResponse(
              videos: [
                for (var i = 0; i < 9; i++) _stats('seen-first-$i'),
                _stats('fresh-first'),
              ],
              source: 'personalized',
              hasMore: true,
              nextCursor: 'c1',
            );
          }
          return RecommendationsResponse(
            videos: [
              for (var i = 0; i < 32; i++) _stats('seen-second-$i'),
              for (var i = 0; i < 8; i++) _stats('fresh-second-$i'),
            ],
            source: 'personalized',
            hasMore: true,
            nextCursor: 'c2',
          );
        });

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                id.startsWith('seen-'),
          ),
        );

        final result = await repo.getRecommendedVideos(
          userPubkey: 'u',
          limit: 10,
          cursor: 'c0',
        );

        // One unseen in ten: four more unseen need a page of forty.
        expect(requestedLimits, equals([10, 40]));
        expect(result.videos, hasLength(9));
        expect(result.videos.first.id, equals('fresh-first'));
        expect(result.paginationCursor, equals('c2'));
        expect(result.recommendationPageCount, equals(2));
      },
    );

    group('getRecommendedVideos first page', () {
      late Map<String?, List<int>> requestedLimits;
      late Map<String?, List<Future<RecommendationsResponse> Function()>>
      responses;
      late Set<String> seenIds;

      setUp(() {
        requestedLimits = {};
        responses = {};
        seenIds = {};
        when(
          () => mockFunnelcake.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) {
          final cursor = invocation.namedArguments[#cursor] as String?;
          requestedLimits
              .putIfAbsent(cursor, () => [])
              .add(invocation.namedArguments[#limit] as int);
          return responses[cursor]!.removeAt(0)();
        });
      });

      VideosRepository buildRepository({InMemoryFeedCache? cache}) =>
          VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            inMemoryFeedCache: cache,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  id.startsWith('seen-') || seenIds.contains(id),
            ),
          );

      RecommendationsResponse response(
        List<VideoStats> videos, {
        required String nextCursor,
      }) => RecommendationsResponse(
        videos: videos,
        source: 'personalized',
        hasMore: true,
        nextCursor: nextCursor,
      );

      // One unseen video in ten.
      Future<RecommendationsResponse> mostlySeenFirstPage() async => response([
        for (var i = 0; i < 9; i++) _stats('seen-first-$i'),
        _stats('fresh-first'),
      ], nextCursor: 'c1');

      RecommendationsResponse restOfPage(int count) => response([
        for (var i = 0; i < count; i++) _stats('fresh-rest-$i'),
      ], nextCursor: 'c2');

      test(
        'returns once it has an unseen video, without waiting for the rest '
        'of the page',
        () async {
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [() => Completer<RecommendationsResponse>().future];
          final repo = buildRepository();

          final result = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
          );

          expect(result.videos.map((v) => v.id), equals(['fresh-first']));
          expect(result.paginationCursor, equals('c1'));
          expect(result.hasMore, isTrue);
          expect(result.recommendationPageCount, equals(1));
          // Half a page of five, at one unseen in ten, needs fifty.
          expect(requestedLimits['c1'], equals([50]));
        },
      );

      test(
        'the request for the next page receives the rest of the page still '
        'being read',
        () async {
          final rest = Completer<RecommendationsResponse>();
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [() => rest.future];
          final repo = buildRepository();

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          final nextPage = repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );
          rest.complete(restOfPage(5));
          final result = await nextPage;

          expect(requestedLimits['c1'], equals([50]));
          expect(result.videos, hasLength(5));
          expect(result.paginationCursor, equals('c2'));
        },
      );

      test(
        'the next page leaves out videos seen since the rest of the page was '
        'read',
        () async {
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [() async => restOfPage(6)];
          final repo = buildRepository();

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          await pumpEventQueue();
          seenIds.add('fresh-rest-0');
          final result = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );

          expect(requestedLimits['c1'], equals([50]));
          expect(
            result.videos.map((v) => v.id),
            equals([for (var i = 1; i < 6; i++) 'fresh-rest-$i']),
          );
        },
      );

      test(
        'keeps a new revision when the previous revision is deleted during '
        'top-up',
        () async {
          final deleted = <String>{};
          final topUp = Completer<RecommendationsResponse>();
          final author = 'a' * 64;
          const coordinate = 'clip';
          responses['c1'] = [
            () async => response([
              for (var i = 0; i < 9; i++) _stats('seen-next-$i'),
              _stats('prior-revision', pubkey: author, dTag: coordinate),
            ], nextCursor: 'c2'),
          ];
          responses['c2'] = [() => topUp.future];
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            deletedFilter: (video) => deleted.contains(video.id),
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  id.startsWith('seen-'),
            ),
          );

          final nextPage = repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );
          await pumpEventQueue();
          expect(requestedLimits['c2'], hasLength(1));
          deleted.add('prior-revision');
          topUp.complete(
            response([
              _stats(
                'new-revision',
                pubkey: author,
                dTag: coordinate,
                createdAt: 1704067201,
              ),
              for (var i = 0; i < 5; i++) _stats('fresh-rest-$i'),
            ], nextCursor: 'c3'),
          );
          final result = await nextPage;

          expect(
            result.videos.map((video) => video.id),
            contains('new-revision'),
          );
          expect(
            result.videos.map((video) => video.id),
            isNot(contains('prior-revision')),
          );
        },
      );

      test(
        'requests the next page again when reading the rest of the page '
        'failed',
        () async {
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [
            () async =>
                throw const FunnelcakeException('recommendations failed'),
            () async => restOfPage(5),
          ];
          final repo = buildRepository();

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          await pumpEventQueue();
          final result = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );

          expect(requestedLimits['c1'], equals([50, 10]));
          expect(result.videos, hasLength(5));
          expect(result.paginationCursor, equals('c2'));
        },
      );

      test(
        'reads the next page again when every video read ahead was seen '
        'since',
        () async {
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [
            () async => restOfPage(2),
            () async => response([
              for (var i = 0; i < 2; i++) _stats('fresh-rest-$i'),
            ], nextCursor: 'c2'),
          ];
          responses['c2'] = [
            () async => response([
              for (var i = 0; i < 5; i++) _stats('fresh-later-$i'),
            ], nextCursor: 'c3'),
          ];
          final repo = buildRepository();

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          await pumpEventQueue();
          seenIds.addAll(['fresh-rest-0', 'fresh-rest-1']);
          final result = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );

          expect(requestedLimits['c1'], equals([50, 10]));
          expect(
            result.videos.map((v) => v.id),
            equals([for (var i = 0; i < 5; i++) 'fresh-later-$i']),
          );
          expect(result.paginationCursor, equals('c3'));
        },
      );

      test(
        'does not read the next page again when the read ahead found nothing',
        () async {
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [
            () async => RecommendationsResponse(
              videos: [for (var i = 0; i < 3; i++) _stats('seen-rest-$i')],
              source: 'personalized',
            ),
          ];
          when(
            () => mockFunnelcake.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [_stats('popular-unseen')]);
          final repo = buildRepository();

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          await pumpEventQueue();
          final result = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );

          expect(requestedLimits['c1'], equals([50]));
          expect(result.videos.map((v) => v.id), equals(['popular-unseen']));
        },
      );

      test(
        'a discovery first page does not join a For You first page that '
        'returns early',
        () async {
          responses[null] = [mostlySeenFirstPage, mostlySeenFirstPage];
          responses['c1'] = [
            () async => restOfPage(5),
            () async => restOfPage(5),
          ];
          final repo = buildRepository();

          final forYou = repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          final discovery = repo.getVideoDiscoveryPage(
            userPubkey: 'u',
            limit: 10,
          );

          expect(
            (await forYou).videos.map((v) => v.id),
            equals(['fresh-first']),
          );
          expect(
            (await discovery).videos.map((v) => v.id),
            equals([
              'fresh-first',
              for (var i = 0; i < 5; i++) 'fresh-rest-$i',
            ]),
          );
          expect(requestedLimits[null], equals([10, 10]));
        },
      );

      test(
        'reads on until half of it is unseen when asked not to read the rest '
        'in the background',
        () async {
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [() async => restOfPage(5)];
          final repo = buildRepository();

          final result = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            readFirstPageRestInBackground: false,
          );

          expect(
            result.videos.map((v) => v.id),
            equals([
              'fresh-first',
              for (var i = 0; i < 5; i++) 'fresh-rest-$i',
            ]),
          );
          expect(result.paginationCursor, equals('c2'));
          expect(result.recommendationPageCount, equals(2));
        },
      );

      test(
        'the cached first page leaves out authors blocked since it was read',
        () async {
          final blocked = <String>{};
          responses[null] = [
            () async => response([
              _stats('kept'),
              _stats('blocked-later'),
            ], nextCursor: 'c1'),
          ];
          responses['c1'] = [() => Completer<RecommendationsResponse>().future];
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            inMemoryFeedCache: InMemoryFeedCache(),
            blockFilter: blocked.contains,
          );

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          blocked.add('pubkey-blocked-later');
          final cached = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
          );

          expect(cached.videos.map((v) => v.id), equals(['kept']));
          expect(cached.paginationCursor, equals('c1'));
          expect(requestedLimits[null], hasLength(1));
        },
      );

      test(
        'the cached first page leaves out videos deleted since it was read',
        () async {
          final deleted = <String>{};
          responses[null] = [
            () async => response([
              _stats('kept'),
              _stats('deleted-later'),
            ], nextCursor: 'c1'),
          ];
          responses['c1'] = [() => Completer<RecommendationsResponse>().future];
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            inMemoryFeedCache: InMemoryFeedCache(),
            deletedFilter: (video) => deleted.contains(video.id),
          );

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          deleted.add('deleted-later');
          final cached = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
          );

          expect(cached.videos.map((v) => v.id), equals(['kept']));
          expect(requestedLimits[null], hasLength(1));
        },
      );

      test(
        'fetches a first page that returned early again for a caller that '
        'reads on',
        () async {
          responses[null] = [mostlySeenFirstPage, mostlySeenFirstPage];
          responses['c1'] = [
            () async => restOfPage(5),
            () async => restOfPage(5),
          ];
          final repo = buildRepository(cache: InMemoryFeedCache());

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          final cachedEarly = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
          );
          final readOn = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            readFirstPageRestInBackground: false,
          );

          expect(cachedEarly.videos.map((v) => v.id), equals(['fresh-first']));
          expect(readOn.videos, hasLength(6));
          expect(requestedLimits[null], equals([10, 10]));
        },
      );

      test(
        'the next page leaves out authors blocked since the rest of the page '
        'was read',
        () async {
          final blocked = <String>{};
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [() async => restOfPage(5)];
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            blockFilter: blocked.contains,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  id.startsWith('seen-'),
            ),
          );

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          await pumpEventQueue();
          blocked.add('pubkey-fresh-rest-0');
          final result = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );

          expect(
            result.videos.map((v) => v.id),
            equals([for (var i = 1; i < 5; i++) 'fresh-rest-$i']),
          );
        },
      );

      test(
        'follows the next cursor when every video read ahead was blocked',
        () async {
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [
            () async => restOfPage(1),
            () async => restOfPage(1),
          ];
          responses['c2'] = [
            () async => response([_stats('fresh-later')], nextCursor: 'c3'),
          ];
          when(
            () => mockFunnelcake.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [_stats('popular-unseen')]);
          final blocked = <String>{};
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            blockFilter: blocked.contains,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  id.startsWith('seen-'),
            ),
          );

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          await pumpEventQueue();
          blocked.add('pubkey-fresh-rest-0');
          final result = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );

          expect(requestedLimits['c1'], equals([50, 10]));
          expect(
            result.videos.map((video) => video.id),
            equals(['fresh-later']),
          );
          expect(result.paginationCursor, equals('c3'));
        },
      );

      test(
        'the next page leaves out videos deleted since the rest of the page '
        'was read',
        () async {
          final deleted = <String>{};
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [() async => restOfPage(5)];
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            deletedFilter: (video) => deleted.contains(video.id),
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  id.startsWith('seen-'),
            ),
          );

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          await pumpEventQueue();
          deleted.add('fresh-rest-0');
          final result = await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );

          expect(
            result.videos.map((v) => v.id),
            equals([for (var i = 1; i < 5; i++) 'fresh-rest-$i']),
          );
        },
      );

      test(
        'a next page reads on to replace a video blocked during top-up',
        () async {
          final blocked = <String>{};
          final topUp = Completer<RecommendationsResponse>();
          responses['c1'] = [
            () async => response([
              for (var i = 0; i < 9; i++) _stats('seen-next-$i'),
              _stats('blocked-mid-read'),
            ], nextCursor: 'c2'),
          ];
          responses['c2'] = [() => topUp.future];
          responses['c3'] = [
            () async => response([_stats('fresh-later')], nextCursor: 'c4'),
          ];
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            blockFilter: blocked.contains,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  id.startsWith('seen-'),
            ),
          );

          final nextPage = repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );
          await pumpEventQueue();
          expect(requestedLimits['c2'], hasLength(1));
          blocked.add('pubkey-blocked-mid-read');
          topUp.complete(
            response([
              for (var i = 0; i < 4; i++) _stats('fresh-rest-$i'),
            ], nextCursor: 'c3'),
          );
          final result = await nextPage;

          expect(
            result.videos.map((v) => v.id),
            equals([
              for (var i = 0; i < 4; i++) 'fresh-rest-$i',
              'fresh-later',
            ]),
          );
          expect(result.paginationCursor, equals('c4'));
        },
      );

      test(
        'requests the next page again when reading the rest of the page '
        'fails after the request took it',
        () async {
          final rest = Completer<RecommendationsResponse>();
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [() => rest.future, () async => restOfPage(5)];
          final repo = buildRepository();

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          final nextPage = repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );
          rest.completeError(
            const FunnelcakeException('recommendations failed'),
          );
          final result = await nextPage;

          expect(requestedLimits['c1'], equals([50, 10]));
          expect(result.videos, hasLength(5));
          expect(result.paginationCursor, equals('c2'));
        },
      );

      test('hands the rest of the page to one request only', () async {
        responses[null] = [mostlySeenFirstPage];
        responses['c1'] = [
          () async => restOfPage(5),
          () async => restOfPage(5),
        ];
        final repo = buildRepository();

        await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
        for (var i = 0; i < 2; i++) {
          await repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );
        }

        expect(requestedLimits['c1'], equals([50, 10]));
      });

      test(
        'leaves out an author blocked while a top-up that then failed was '
        'in flight',
        () async {
          final blocked = <String>{};
          final topUp = Completer<RecommendationsResponse>();
          responses['c1'] = [
            () async => response([
              for (var i = 0; i < 8; i++) _stats('seen-next-$i'),
              _stats('blocked-mid-read'),
              _stats('kept'),
            ], nextCursor: 'c2'),
          ];
          responses['c2'] = [() => topUp.future];
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            blockFilter: blocked.contains,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  id.startsWith('seen-'),
            ),
          );

          final nextPage = repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );
          await pumpEventQueue();
          expect(requestedLimits['c2'], hasLength(1));
          blocked.add('pubkey-blocked-mid-read');
          topUp.completeError(const FunnelcakeException('top-up failed'));
          final result = await nextPage;

          expect(result.videos.map((v) => v.id), equals(['kept']));
        },
      );

      test(
        'reads on when a block during top-up leaves a short page with '
        'nothing seen',
        () async {
          final blocked = <String>{};
          final topUp = Completer<RecommendationsResponse>();
          responses['c1'] = [
            () async => response([
              for (var i = 0; i < 9; i++)
                _stats('seen-next-$i', pubkey: 'pubkey-blocked'),
              _stats('fresh-0'),
            ], nextCursor: 'c2'),
          ];
          responses['c2'] = [() => topUp.future];
          responses['c3'] = [
            () async => response([
              for (var i = 1; i < 5; i++) _stats('fresh-$i'),
            ], nextCursor: 'c4'),
          ];
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            blockFilter: blocked.contains,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  id.startsWith('seen-'),
            ),
          );

          final nextPage = repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );
          await pumpEventQueue();
          expect(requestedLimits['c2'], hasLength(1));
          blocked.add('pubkey-blocked');
          topUp.complete(
            response([_stats('fresh-later')], nextCursor: 'c3'),
          );
          final result = await nextPage;

          expect(
            result.videos.map((v) => v.id),
            unorderedEquals([
              'fresh-0',
              'fresh-later',
              for (var i = 1; i < 5; i++) 'fresh-$i',
            ]),
          );
          expect(result.paginationCursor, equals('c4'));
        },
      );

      test(
        'retries a failed read-ahead top-up when its only unseen video was '
        'blocked',
        () async {
          final topUp = Completer<RecommendationsResponse>();
          final blocked = <String>{};
          responses[null] = [mostlySeenFirstPage];
          responses['c1'] = [
            () async => response([
              for (var i = 0; i < 9; i++) _stats('seen-next-$i'),
              _stats('blocked-mid-read'),
            ], nextCursor: 'c2'),
            () async => response([_stats('fresh-later')], nextCursor: 'c3'),
          ];
          responses['c2'] = [() => topUp.future];
          when(
            () => mockFunnelcake.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [_stats('popular-unseen')]);
          final repo = VideosRepository(
            nostrClient: mockNostr,
            funnelcakeApiClient: mockFunnelcake,
            blockFilter: blocked.contains,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                  id.startsWith('seen-'),
            ),
          );

          await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
          await pumpEventQueue();
          expect(requestedLimits['c2'], hasLength(1));
          final nextPage = repo.getRecommendedVideos(
            userPubkey: 'u',
            limit: 10,
            cursor: 'c1',
          );
          blocked.add('pubkey-blocked-mid-read');
          topUp.completeError(const FunnelcakeException('top-up failed'));
          final result = await nextPage;

          expect(requestedLimits['c1'], equals([50, 10]));
          expect(
            result.videos.map((video) => video.id),
            equals(['fresh-later']),
          );
          expect(result.paginationCursor, equals('c3'));
        },
      );

      test('reads on while nothing on it is unseen', () async {
        responses[null] = [
          () async => response([
            for (var i = 0; i < 10; i++) _stats('seen-first-$i'),
          ], nextCursor: 'c1'),
        ];
        responses['c1'] = [
          () async => response([
            for (var i = 0; i < 9; i++) _stats('seen-second-$i'),
            _stats('fresh-second'),
          ], nextCursor: 'c2'),
        ];
        responses['c2'] = [() => Completer<RecommendationsResponse>().future];
        final repo = buildRepository();

        final result = await repo.getRecommendedVideos(
          userPubkey: 'u',
          limit: 10,
        );

        expect(result.videos.map((v) => v.id), equals(['fresh-second']));
        expect(result.paginationCursor, equals('c2'));
        expect(result.recommendationPageCount, equals(2));
        // The rest is read ahead at one unseen in twenty, within the
        // candidate budget of eight pages.
        expect(
          requestedLimits,
          equals({
            null: [10],
            'c1': [50],
            'c2': [80],
          }),
        );
      });
    });

    test(
      'getRecommendedVideos reads the candidate budget of a caught-up viewer '
      'in three requests',
      () async {
        final requestedLimits = <int>[];
        when(
          () => mockFunnelcake.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          final limit = invocation.namedArguments[#limit] as int;
          final page = requestedLimits.length;
          requestedLimits.add(limit);
          return RecommendationsResponse(
            videos: [for (var i = 0; i < limit; i++) _stats('seen-$page-$i')],
            source: 'personalized',
            hasMore: true,
            nextCursor: 'cursor-$page',
          );
        });
        when(
          () => mockFunnelcake.getWatchingVideos(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async => [_stats('popular-unseen')]);

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                id.startsWith('seen-'),
          ),
        );

        final result = await repo.getRecommendedVideos(userPubkey: 'u');

        // Eight pages of the default 25 candidates, read as 25 + 100 + 75.
        expect(requestedLimits, equals([25, 100, 75]));
        expect(result.videos.map((v) => v.id), equals(['popular-unseen']));
      },
    );

    test(
      'getRecommendedVideos keeps the unseen recommendations when a top-up '
      'page fails',
      () async {
        when(
          () => mockFunnelcake.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#cursor] == 'c1') {
            throw const FunnelcakeException('recommendations failed');
          }
          return RecommendationsResponse(
            videos: [
              for (var i = 0; i < 9; i++) _stats('seen-first-$i'),
              _stats('fresh-first'),
            ],
            source: 'personalized',
            hasMore: true,
            nextCursor: 'c1',
          );
        });

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                id.startsWith('seen-'),
          ),
        );

        final result = await repo.getRecommendedVideos(
          userPubkey: 'u',
          limit: 10,
          cursor: 'c0',
        );

        expect(result.videos.map((v) => v.id), equals(['fresh-first']));
        expect(result.paginationCursor, equals('c1'));
        expect(result.hasMore, isTrue);
        expect(result.recommendationPageCount, equals(1));
      },
    );

    test(
      'getRecommendedVideos falls back to unseen popular videos when a top-up '
      'page fails and nothing unseen was read',
      () async {
        when(
          () => mockFunnelcake.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#cursor] == 'c1') {
            throw const FunnelcakeException('recommendations failed');
          }
          return RecommendationsResponse(
            videos: [for (var i = 0; i < 10; i++) _stats('seen-first-$i')],
            source: 'personalized',
            hasMore: true,
            nextCursor: 'c1',
          );
        });
        when(
          () => mockFunnelcake.getWatchingVideos(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async => [_stats('popular-unseen')]);

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                id.startsWith('seen-'),
          ),
        );

        final result = await repo.getRecommendedVideos(
          userPubkey: 'u',
          limit: 10,
          cursor: 'c0',
        );

        expect(result.videos.map((v) => v.id), equals(['popular-unseen']));
        expect(result.hasMore, isTrue);
        expect(result.paginationCursor, startsWith('recommended-popular:'));
      },
    );

    test(
      'getRecommendedVideos rethrows a failed top-up page when nothing '
      'unseen was read and popular fallback is also empty',
      () async {
        when(
          () => mockFunnelcake.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#cursor] == 'c1') {
            throw const FunnelcakeException('recommendations failed');
          }
          return RecommendationsResponse(
            videos: [for (var i = 0; i < 10; i++) _stats('seen-first-$i')],
            source: 'personalized',
            hasMore: true,
            nextCursor: 'c1',
          );
        });
        when(
          () => mockFunnelcake.getWatchingVideos(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async => const []);
        when(
          () => mockNostr.queryEvents(
            any(),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => const []);

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                id.startsWith('seen-'),
          ),
        );

        await expectLater(
          repo.getRecommendedVideos(userPubkey: 'u', limit: 10, cursor: 'c0'),
          throwsA(isA<FunnelcakeException>()),
        );
      },
    );
  });

  group('filterOutRecentlySeenVideos helper', () {
    test('drops recently seen, keeps unseen', () {
      final vSeen = VideoEvent(
        id: 'seen',
        pubkey: 'p',
        createdAt: 1,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
        videoUrl: 'https://x/1.mp4',
      );
      final vUnseen = VideoEvent(
        id: 'unseen',
        pubkey: 'p',
        createdAt: 1,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
        videoUrl: 'https://x/2.mp4',
      );
      final filtered = filterOutRecentlySeenVideos(
        [vSeen, vUnseen],
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
              id == 'seen',
        ),
      );
      expect(filtered.map((v) => v.id), ['unseen']);
    });

    test('returns original if would empty', () {
      final v1 = VideoEvent(
        id: 'a',
        pubkey: 'p',
        createdAt: 1,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
        videoUrl: 'https://x/1.mp4',
      );
      final filtered = filterOutRecentlySeenVideos(
        [v1],
        seenVideoLookup: SeenVideoLookup(
          wasSeenRecently: (_, {within = const Duration(hours: 24)}) => true,
        ),
      );
      expect(filtered.map((v) => v.id), ['a']);
    });
  });

  group('getVideoDiscoveryPage', () {
    late List<VideoStats> recommendationPage;
    late List<String> requestedSeeds;

    setUp(() {
      recommendationPage = [];
      requestedSeeds = [];
      when(
        () => mockFunnelcake.getRecommendations(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          seed: any(named: 'seed'),
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
        ),
      ).thenAnswer((invocation) async {
        requestedSeeds.add(invocation.namedArguments[#seed] as String);
        return RecommendationsResponse(
          videos: List.of(recommendationPage),
          source: 'personalized',
        );
      });
    });

    VideosRepository buildRepository({Set<String> watched = const {}}) =>
        VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          inMemoryFeedCache: InMemoryFeedCache(),
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                watched.contains(id),
          ),
        );

    test(
      'fetches a new first page instead of replaying the cached For You page',
      () async {
        final repo = buildRepository();
        recommendationPage = [_stats('home-first-page')];
        await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);

        recommendationPage = [_stats('fresh-discovery')];
        final result = await repo.getVideoDiscoveryPage(
          userPubkey: 'u',
          limit: 10,
        );

        expect(result.videos.map((v) => v.id), equals(['fresh-discovery']));
      },
    );

    test('leaves the For You tab cached first page in place', () async {
      final repo = buildRepository();
      recommendationPage = [_stats('home-first-page')];
      await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);

      recommendationPage = [_stats('fresh-discovery')];
      await repo.getVideoDiscoveryPage(userPubkey: 'u', limit: 10);
      final home = await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);

      expect(home.videos.map((v) => v.id), equals(['home-first-page']));
    });

    test('keeps the For You session seed', () async {
      final repo = buildRepository();
      recommendationPage = [_stats('home-first-page')];
      await repo.getRecommendedVideos(userPubkey: 'u', limit: 10);
      await repo.getVideoDiscoveryPage(userPubkey: 'u', limit: 10);

      expect(requestedSeeds, hasLength(2));
      expect(requestedSeeds.last, equals(requestedSeeds.first));
    });

    test(
      'drops videos the viewer has watched instead of replaying them',
      () async {
        final repo = buildRepository(watched: {'watched'});
        recommendationPage = [_stats('watched'), _stats('unwatched')];

        final result = await repo.getVideoDiscoveryPage(
          userPubkey: 'u',
          limit: 10,
        );

        expect(result.videos.map((v) => v.id), equals(['unwatched']));
      },
    );

    test(
      'falls back to unwatched popular videos when every recommendation was '
      'watched',
      () async {
        when(
          () => mockFunnelcake.getWatchingVideos(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async => [_stats('watched'), _stats('popular-new')]);
        final repo = buildRepository(watched: {'watched'});
        recommendationPage = [_stats('watched')];

        final result = await repo.getVideoDiscoveryPage(
          userPubkey: 'u',
          limit: 10,
        );

        expect(result.videos.map((v) => v.id), equals(['popular-new']));
        expect(result.paginationCursor, startsWith('recommended-fallback:'));
        expect(result.hasMore, isTrue);
      },
    );

    test(
      'falls back when a cursor reached while filtering seen videos is '
      'rejected',
      () async {
        when(
          () => mockFunnelcake.getRecommendations(
            pubkey: 'u',
            limit: 10,
            cursor: any(named: 'cursor'),
            seed: any(named: 'seed'),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#cursor] == 'expired') {
            throw const FunnelcakeApiException(
              message: 'Invalid cursor',
              statusCode: 400,
              url: 'https://api.divine.video/api/users/u/recommendations',
            );
          }
          return RecommendationsResponse(
            videos: [_stats('watched')],
            source: 'personalized',
            hasMore: true,
            nextCursor: 'expired',
          );
        });
        when(
          () => mockFunnelcake.getWatchingVideos(limit: 10),
        ).thenAnswer((_) async => [_stats('popular-unwatched')]);
        final repo = buildRepository(watched: {'watched'});

        final result = await repo.getVideoDiscoveryPage(
          userPubkey: 'u',
          limit: 10,
          cursor: 'valid',
        );

        expect(result.videos.map((v) => v.id), ['popular-unwatched']);
        expect(result.hasMore, isTrue);
      },
    );

    test(
      'stops after maxSeenOnlyFeedPages seen recommendation pages and falls '
      'back to unwatched popular videos',
      () async {
        var page = 0;
        when(
          () => mockFunnelcake.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((_) async {
          page++;
          return RecommendationsResponse(
            videos: [_stats('watched-$page')],
            source: 'personalized',
            hasMore: true,
            nextCursor: 'discovery-cursor-$page',
          );
        });
        when(
          () => mockFunnelcake.getWatchingVideos(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => [_stats('watched-1'), _stats('popular-unwatched')],
        );

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          inMemoryFeedCache: InMemoryFeedCache(),
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id.startsWith('watched-'),
          ),
        );

        final result = await repo.getVideoDiscoveryPage(
          userPubkey: 'u',
          limit: 1,
        );

        expect(page, equals(maxSeenOnlyFeedPages));
        expect(result.videos.map((v) => v.id), equals(['popular-unwatched']));
        expect(result.paginationCursor, startsWith('recommended-fallback:'));
        expect(result.hasMore, isTrue);
      },
    );

    test(
      'Following feed filters seen videos before bulk-stats hydration',
      () async {
        final seenId = 's' * 64;
        final unseenId = 'u' * 64;
        var pageCalls = 0;
        when(
          () => mockFunnelcake.getHomeFeed(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async {
          pageCalls++;
          if (pageCalls == 1) {
            return HomeFeedResponse(
              videos: [_stats(seenId, createdAt: 1000)],
              rawBody: '{}',
              hasMore: true,
              nextCursor: 999,
            );
          }
          return HomeFeedResponse(
            videos: [_stats(unseenId, createdAt: 900)],
            rawBody: '{}',
          );
        });
        final hydratedBatches = <List<String>>[];
        when(() => mockFunnelcake.getBulkVideoStats(any())).thenAnswer((
          inv,
        ) async {
          final ids = List<String>.from(inv.positionalArguments.first as List);
          hydratedBatches.add(ids);
          return const BulkVideoStatsResponse(stats: {});
        });

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          inMemoryFeedCache: InMemoryFeedCache(),
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                id == seenId,
          ),
        );

        final result = await repo.getHomeFeedVideos(
          authors: const ['author'],
          userPubkey: 'viewer',
          limit: 1,
        );

        expect(result.videos.map((v) => v.id), equals([unseenId]));
        expect(
          hydratedBatches,
          equals([
            [unseenId],
          ]),
        );
      },
    );

    test(
      'Following feed hydrates every walked page in one bulk-stats request',
      () async {
        final firstId = 'a' * 64;
        final seenId = 's' * 64;
        final secondId = 'b' * 64;
        var pageCalls = 0;
        when(
          () => mockFunnelcake.getHomeFeed(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async {
          pageCalls++;
          if (pageCalls == 1) {
            return HomeFeedResponse(
              videos: [
                _stats(firstId, createdAt: 1000),
                _stats(seenId, createdAt: 990),
              ],
              rawBody: '{}',
              hasMore: true,
              nextCursor: 990,
            );
          }
          return HomeFeedResponse(
            videos: [_stats(secondId, createdAt: 900)],
            rawBody: '{}',
          );
        });
        final hydratedBatches = <List<String>>[];
        when(() => mockFunnelcake.getBulkVideoStats(any())).thenAnswer((
          inv,
        ) async {
          final ids = List<String>.from(inv.positionalArguments.first as List);
          hydratedBatches.add(ids);
          return const BulkVideoStatsResponse(stats: {});
        });

        final repo = VideosRepository(
          nostrClient: mockNostr,
          funnelcakeApiClient: mockFunnelcake,
          inMemoryFeedCache: InMemoryFeedCache(),
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = seenVideoExclusionWindow}) =>
                id == seenId,
          ),
        );

        await repo.getHomeFeedVideos(
          authors: const ['author'],
          userPubkey: 'viewer',
          limit: 2,
        );

        expect(pageCalls, equals(2));
        expect(
          hydratedBatches,
          equals([
            [firstId, secondId],
          ]),
        );
      },
    );
  });
}
