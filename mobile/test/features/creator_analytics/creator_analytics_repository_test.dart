import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/features/creator_analytics/creator_analytics_repository.dart';
import 'package:videos_repository/videos_repository.dart';

class MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

/// A client for a server without the video-stats endpoint, so the videos are
/// paged and their counts fetched separately.
MockFunnelcakeApiClient _pagingApi() {
  final api = MockFunnelcakeApiClient();
  when(
    () => api.getUserVideoStats(pubkey: any(named: 'pubkey')),
  ).thenThrow(FunnelcakeNotFoundException(resource: 'User video stats'));
  return api;
}

RecentVideosResponse _authorPage({
  required List<VideoStats> videos,
  bool? hasMore,
}) => RecentVideosResponse(
  videos: videos,
  serverItemCount: videos.length,
  hasMore: hasMore,
);

UserVideoStats _stats(
  String id, {
  String? title,
  int publishedAt = 1739350000,
  int views = 0,
}) => UserVideoStats(
  id: id,
  title: title ?? id,
  publishedAt: publishedAt,
  views: views,
  uniqueViewers: 7,
  embeddedLikes: 0,
  embeddedComments: 0,
  embeddedReposts: 0,
  reactions: 3,
  comments: 2,
  reposts: 1,
);

VideoEvent _video({
  required String id,
  int? loops,
  Map<String, String> rawTags = const {},
}) {
  return VideoEvent(
    id: id,
    pubkey: 'pubkey',
    createdAt: 1739350000,
    content: 'content',
    timestamp: DateTime.fromMillisecondsSinceEpoch(1739350000 * 1000),
    title: id,
    rawTags: rawTags,
    originalLoops: loops,
    originalLikes: 2,
    originalComments: 1,
    originalReposts: 0,
  );
}

VideoStats _videoStats({
  required String id,
  required String pubkey,
  String? dTag,
  int createdAtSeconds = 1739350000,
  int reactions = 2,
  int comments = 1,
  int reposts = 0,
  int? loops,
  int? views,
  Map<String, String> rawTags = const {},
}) {
  return VideoStats(
    id: id,
    pubkey: pubkey,
    createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtSeconds * 1000),
    kind: 34236,
    dTag: dTag ?? id,
    title: id,
    thumbnail: 'thumb',
    videoUrl: 'videoUrl',
    reactions: reactions,
    comments: comments,
    reposts: reposts,
    engagementScore: reactions + comments + reposts,
    loops: loops,
    views: views,
    rawTags: rawTags,
  );
}

SoundStats _sound(
  String id, {
  required int usageCount,
  int createdAtSeconds = 1780000000,
}) {
  return SoundStats(
    id: id,
    pubkey: 'pubkey',
    title: id,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      createdAtSeconds * 1000,
      isUtc: true,
    ),
    usageCount: usageCount,
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue('');
    registerFallbackValue(<String>[]);
  });

  group('creator analytics metrics', () {
    test('prefers explicit views tag', () {
      final event = _video(id: 'v1', rawTags: const {'views': '55'}, loops: 9);
      expect(extractVideoViews(event), 55);
    });

    test('uses the higher distinct-viewer alias when both are present', () {
      final event = _video(
        id: 'v-alias',
        rawTags: const {'unique_viewers': '5', 'unique_views': '100'},
      );
      expect(extractUniqueViewers(event), 100);
    });

    test('does not treat unique viewers or loops as total views', () {
      final event = _video(
        id: 'v2',
        rawTags: const {'unique_viewers': '11', 'loops': '44'},
        loops: 9,
      );
      expect(extractVideoViews(event), isNull);
      expect(extractUniqueViewers(event), 11);
    });

    test('returns null when no view-like value exists', () {
      final event = _video(id: 'v3');
      expect(extractVideoViews(event), isNull);
    });
  });

  group('FunnelcakeCreatorAnalyticsRepository', () {
    group('video stats', () {
      const pubkey = 'pubkey';
      late MockFunnelcakeApiClient api;

      void stubStats(Future<UserVideoStatsResponse> Function() answer) => when(
        () => api.getUserVideoStats(pubkey: pubkey),
      ).thenAnswer((_) => answer());

      Future<CreatorAnalyticsSnapshot> fetch() =>
          FunnelcakeCreatorAnalyticsRepository(
            api,
          ).fetchCreatorAnalytics(pubkey);

      /// Serves one video through the paged endpoints.
      void stubPagedVideo() {
        when(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: [pubkey],
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenAnswer(
          (_) async => _authorPage(
            videos: [_videoStats(id: 'paged', pubkey: pubkey)],
          ),
        );
        when(() => api.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(
            stats: {
              'paged': BulkVideoStatsEntry(
                eventId: 'paged',
                reactions: 1,
                comments: 0,
                reposts: 0,
                views: 5,
                uniqueViewers: 5,
              ),
            },
          ),
        );
      }

      setUp(() {
        api = MockFunnelcakeApiClient();
        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getSocialCounts(pubkey)).thenAnswer(
          (_) async => const SocialCounts(
            pubkey: pubkey,
            followerCount: 4,
            followingCount: 2,
          ),
        );
      });

      test(
        'uses one request when each video has explicit archive counts',
        () async {
          stubStats(
            () async => UserVideoStatsResponse(
              videos: [
                for (var i = 0; i < 545; i++)
                  _stats('video-$i', publishedAt: 1739350000 - i, views: 2),
              ],
            ),
          );

          final snapshot = await fetch();

          expect(snapshot.videos, hasLength(545));
          expect(
            snapshot.videos.map(extractVideoViews).nonNulls.sum,
            equals(1090),
          );
          final newest = snapshot.videos.first;
          expect(newest.id, equals('video-0'));
          expect(newest.title, equals('video-0'));
          expect(newest.createdAt, equals(1739350000));
          expect(extractUniqueViewers(newest), equals(7));
          expect(liveLikeCountSeed(newest), equals(3));
          expect(liveCommentCountSeed(newest), equals(2));
          expect(liveRepostCountSeed(newest), equals(1));
          expect(snapshot.socialCounts?.followerCount, equals(4));
          expect(snapshot.diagnostics.failedSources, isEmpty);
          expect(snapshot.diagnostics.videoCatalogTruncated, isFalse);
          verifyNever(
            () => api.getVideosByAuthors(
              requireValidPage: true,
              sort: 'published',
              authors: any(named: 'authors'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          );
          verifyNever(() => api.getBulkVideoStats(any()));
          verifyNever(() => api.getVideoViewStats(any()));
        },
      );

      for (final includesArchive in [false, true]) {
        test(
          'preserves archived engagement with compact archive counts: $includesArchive',
          () async {
            final row = UserVideoStats.fromJson({
              'id': 'restored',
              'published_at': 1450000000,
              'views': 100,
              'reactions': 3,
              'comments': 2,
              'reposts': 1,
              if (includesArchive) ...{
                'embedded_likes': 40,
                'embedded_comments': 5,
                'embedded_reposts': 2,
              },
            });
            stubStats(() async => UserVideoStatsResponse(videos: [row]));
            if (!includesArchive) {
              when(() => api.getVideosByIds(['restored'])).thenAnswer(
                (_) async => [
                  _videoStats(
                    id: 'restored',
                    pubkey: pubkey,
                    createdAtSeconds: 1450000000,
                    rawTags: const {
                      'likes': '40',
                      'comments': '5',
                      'reposts': '2',
                    },
                  ),
                ],
              );
            }
            final snapshot = await fetch();
            final video = snapshot.videos.single;
            expect(liveLikeCountSeed(video), 43);
            expect(liveCommentCountSeed(video), 7);
            expect(liveRepostCountSeed(video), 3);
            expect(extractVideoViews(video), 100);
            expect(snapshot.diagnostics.failedSources, isEmpty);
            expect(
              snapshot.diagnostics.sourcesUsed,
              contains(AnalyticsDataSource.videoStats),
            );
            verifyNever(() => api.getBulkVideoStats(any()));
          },
        );
      }

      test(
        'looks up archive counts only for videos from the Vine era',
        () async {
          UserVideoStats row(String id, DateTime publishedAt) =>
              UserVideoStats.fromJson({
                'id': id,
                'published_at': publishedAt.millisecondsSinceEpoch ~/ 1000,
                'reactions': 3,
              });
          stubStats(
            () async => UserVideoStatsResponse(
              videos: [
                for (var i = 0; i < 545; i++)
                  row(
                    'new-$i',
                    DateTime.utc(2026, 12).subtract(Duration(days: i)),
                  ),
                row('vine', DateTime.utc(2017, 1, 17, 23)),
              ],
            ),
          );
          when(() => api.getVideosByIds(any())).thenAnswer(
            (_) async => [
              _videoStats(
                id: 'vine',
                pubkey: pubkey,
                rawTags: const {'likes': '40'},
              ),
            ],
          );

          final snapshot = await fetch();

          expect(
            verify(() => api.getVideosByIds(captureAny())).captured,
            equals([
              ['vine'],
            ]),
          );
          expect(snapshot.videos, hasLength(546));
          expect(liveLikeCountSeed(snapshot.videos.first), equals(3));
          expect(liveLikeCountSeed(snapshot.videos.last), equals(43));
          expect(snapshot.diagnostics.failedSources, isEmpty);
        },
      );

      test(
        'batches missing archive counts without replacing compact views',
        () async {
          stubStats(
            () async => UserVideoStatsResponse(
              videos: [
                _stats('complete', views: 2),
                for (var i = 0; i < 545; i++)
                  UserVideoStats.fromJson({'id': 'video-$i', 'views': 2}),
              ],
            ),
          );
          var active = 0;
          var peak = 0;
          final sizes = <int>[];
          when(() => api.getVideosByIds(any())).thenAnswer((invocation) async {
            final ids = invocation.positionalArguments.single as List<String>;
            sizes.add(ids.length);
            active++;
            if (active > peak) peak = active;
            await Future<void>.value();
            active--;
            return [
              for (final id in ids.reversed)
                _videoStats(
                  id: id,
                  pubkey: pubkey,
                  views: 99,
                  rawTags: {'likes': id.split('-').last},
                ),
            ];
          });
          final snapshot = await fetch();
          expect(peak, 4);
          expect(sizes, [100, 100, 100, 100, 100, 45]);
          expect(snapshot.videos, hasLength(546));
          expect(snapshot.videos.map(extractVideoViews).nonNulls.sum, 1092);
          expect(snapshot.videos.last.originalLikes, 544);
          expect(snapshot.diagnostics.failedSources, isEmpty);
          verifyNever(() => api.getBulkVideoStats(any()));
        },
      );

      for (final fails in [false, true]) {
        test(
          'keeps compact views when bulk archive data is ${fails ? "unavailable" : "incomplete"}',
          () async {
            stubStats(
              () async => UserVideoStatsResponse(
                videos: [
                  UserVideoStats.fromJson({'id': 'video', 'views': 7}),
                ],
              ),
            );
            when(() => api.getVideosByIds(any())).thenAnswer((_) async {
              if (fails) throw const FunnelcakeTimeoutException();
              return [];
            });
            final snapshot = await fetch();
            expect(extractVideoViews(snapshot.videos.single), 7);
            expect(
              snapshot.diagnostics.failedSources,
              contains(AnalyticsDataSource.bulkVideoStats),
            );
            verifyNever(() => api.getBulkVideoStats(any()));
          },
        );
      }

      test('marks the catalog truncated when older videos are left', () async {
        stubStats(
          () async =>
              UserVideoStatsResponse(videos: [_stats('a')], hasMore: true),
        );

        expect((await fetch()).diagnostics.videoCatalogTruncated, isTrue);
      });

      for (final (name, error) in [
        (
          'the server has no such endpoint',
          FunnelcakeNotFoundException(resource: 'User video stats'),
        ),
        (
          'the server cannot answer it',
          const FunnelcakeApiException(message: 'failed', statusCode: 500),
        ),
      ]) {
        test('pages the videos when $name', () async {
          stubStats(() async => throw error);
          stubPagedVideo();

          final snapshot = await fetch();

          expect(snapshot.videos.single.id, equals('paged'));
          expect(extractVideoViews(snapshot.videos.single), equals(5));
          expect(snapshot.diagnostics.failedSources, isEmpty);
        });
      }

      test('reports a timeout without paging a slow server', () async {
        stubStats(() async => throw const FunnelcakeTimeoutException());

        await expectLater(
          fetch(),
          throwsA(
            isA<CreatorAnalyticsLoadException>().having(
              (e) => e.kind,
              'kind',
              CreatorAnalyticsFailureKind.connectionIssue,
            ),
          ),
        );
        verifyNever(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        );
      });
    });

    test('hydrates views and live engagement from bulk stats', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();

      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
      when(() => api.getVideoViewStats(any()))
          .thenAnswer((_) async => const VideoViewStats(views: 0));
      when(() => api.getBulkVideoStats(any())).thenAnswer((invocation) async {
        final ids = invocation.positionalArguments[0] as List<String>;
        if (ids.length == 1 && ids.first == 'a') {
          return const BulkVideoStatsResponse(
            stats: {
              'a': BulkVideoStatsEntry(
                eventId: 'a',
                reactions: 4,
                comments: 2,
                reposts: 1,
                loops: 12,
                views: 15,
                uniqueViewers: 7,
              ),
            },
          );
        }
        return const BulkVideoStatsResponse(stats: {});
      });

      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenAnswer(
        (_) async => _authorPage(
          videos: [
            _videoStats(id: 'a', pubkey: pubkey, reactions: 0, comments: 0),
          ],
        ),
      );

      final repo = FunnelcakeCreatorAnalyticsRepository(api);
      final snapshot = await repo.fetchCreatorAnalytics('pubkey');

      expect(snapshot.diagnostics.totalVideos, 1);
      expect(snapshot.diagnostics.videosHydratedByBulkStats, 1);
      expect(snapshot.diagnostics.videosHydratedByViewsEndpoint, 0);
      expect(snapshot.diagnostics.videosWithAnyViews, 1);
      expect(snapshot.diagnostics.videosMissingViews, 0);
      expect(snapshot.videos.first.rawTags['views'], '15');
      expect(snapshot.videos.first.rawTags['unique_viewers'], '7');
      expect(snapshot.videos.first.originalLikes, isNull);
      expect(snapshot.videos.first.originalComments, isNull);
      expect(snapshot.videos.first.originalReposts, isNull);
      expect(snapshot.videos.first.nostrLikeCount, 4);
      expect(snapshot.videos.first.nostrCommentCount, 2);
      expect(snapshot.videos.first.nostrRepostCount, 1);
    });

    test(
      'hydrates views from /views endpoint when bulk stats missing',
      () async {
        const pubkey = 'pubkey';
        final api = _pagingApi();

        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);

        when(
          () => api.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        when(() => api.getVideoViewStats(any())).thenAnswer((invocation) async {
          final eventId = invocation.positionalArguments[0] as String;
          return VideoViewStats(
            views: eventId == 'b' ? 21 : 0,
            uniqueViewers: eventId == 'b' ? 11 : null,
          );
        });

        when(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: [pubkey],
            limit: 100,
            offset: any(named: 'offset'),
          ),
        ).thenAnswer(
          (_) async => _authorPage(
            videos: [
              _videoStats(
                id: 'b',
                pubkey: pubkey,
                rawTags: const {'unique_viewers': '6'},
              ),
            ],
          ),
        );

        final repo = FunnelcakeCreatorAnalyticsRepository(api);
        final snapshot = await repo.fetchCreatorAnalytics('pubkey');

        expect(snapshot.diagnostics.totalVideos, 1);
        expect(snapshot.diagnostics.videosHydratedByBulkStats, 0);
        expect(snapshot.diagnostics.videosHydratedByViewsEndpoint, 1);
        expect(snapshot.diagnostics.videosWithAnyViews, 1);
        expect(snapshot.diagnostics.videosMissingViews, 0);
        expect(snapshot.videos.first.rawTags['views'], '21');
        // Existing distinct-viewer data remains intact when the endpoint
        // supplies a newer value alongside the total.
        expect(snapshot.videos.first.rawTags['unique_viewers'], '6');
      },
    );

    test(
      'hydrates views from /views endpoint when endpoint returns 0',
      () async {
        const pubkey = 'pubkey';
        final api = _pagingApi();

        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);

        when(
          () => api.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        when(() => api.getVideoViewStats(any())).thenAnswer((invocation) async {
          return const VideoViewStats(views: 0);
        });

        when(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: [pubkey],
            limit: 100,
            offset: any(named: 'offset'),
          ),
        ).thenAnswer(
          (_) async => _authorPage(
            videos: [_videoStats(id: 'c', pubkey: pubkey)],
          ),
        );

        final repo = FunnelcakeCreatorAnalyticsRepository(api);
        final snapshot = await repo.fetchCreatorAnalytics('pubkey');

        expect(snapshot.diagnostics.totalVideos, 1);
        expect(snapshot.diagnostics.videosHydratedByBulkStats, 0);
        expect(snapshot.diagnostics.videosHydratedByViewsEndpoint, 1);
        expect(snapshot.diagnostics.videosWithAnyViews, 1);
        expect(snapshot.diagnostics.videosMissingViews, 0);
        expect(snapshot.videos.first.rawTags['views'], '0');
      },
    );

    test(
      'collapses edit siblings after hydration so higher counts survive',
      () async {
        const pubkey = 'pubkey';
        final api = _pagingApi();

        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
        when(() => api.getVideoViewStats(any()))
            .thenAnswer((_) async => const VideoViewStats(views: 0));
        // Per-event-id stats: the older edit accumulated more views while it
        // was live than the newer edit has since.
        when(() => api.getBulkVideoStats(any())).thenAnswer((invocation) async {
          final ids = invocation.positionalArguments[0] as List<String>;
          return BulkVideoStatsResponse(
            stats: {
              for (final id in ids)
                id: BulkVideoStatsEntry(
                  eventId: id,
                  reactions: 0,
                  comments: 0,
                  reposts: 0,
                  loops: 0,
                  views: id == 'older-event' ? 1000 : 5,
                  uniqueViewers: id == 'older-event' ? 100 : 5,
                ),
            },
          );
        });

        when(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: [pubkey],
            limit: 100,
            offset: any(named: 'offset'),
          ),
        ).thenAnswer(
          (_) async => _authorPage(
            videos: [
              _videoStats(
                id: 'older-event',
                pubkey: pubkey,
                dTag: 'same-video',
              ),
              _videoStats(
                id: 'newer-event',
                pubkey: pubkey,
                dTag: 'same-video',
                createdAtSeconds: 1739350100,
              ),
            ],
          ),
        );

        final repo = FunnelcakeCreatorAnalyticsRepository(api);
        final snapshot = await repo.fetchCreatorAnalytics(pubkey);

        // Both edit siblings collapse to one video keyed on the newest event
        // id, but stats are hydrated for every sibling BEFORE the collapse, so
        // the max-merge keeps the older edit's higher view count.
        expect(snapshot.diagnostics.totalVideos, 1);
        expect(snapshot.videos.single.id, 'newer-event');
        expect(snapshot.videos.single.rawTags['views'], '1000');
        expect(snapshot.videos.single.rawTags['unique_viewers'], '100');
        verify(
          () => api.getBulkVideoStats(['older-event', 'newer-event']),
        ).called(1);
      },
    );

    test('excludes collaborator rows leaked by author endpoint', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();

      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
      when(
        () => api.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
      when(() => api.getVideoViewStats(any()))
          .thenAnswer((_) async => const VideoViewStats(views: 0));

      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenAnswer(
        (_) async => _authorPage(
          videos: [
            _videoStats(id: 'authored', pubkey: pubkey),
            _videoStats(id: 'collaborator-leak', pubkey: 'collaborator-pubkey'),
          ],
        ),
      );

      final repo = FunnelcakeCreatorAnalyticsRepository(api);
      final snapshot = await repo.fetchCreatorAnalytics(pubkey);

      expect(snapshot.diagnostics.totalVideos, 1);
      expect(snapshot.videos.single.id, 'authored');
      // Bulk stats are batched into one call, so a filter regression would
      // surface as ['authored', 'collaborator-leak'] here — assert the exact
      // surviving-id list rather than the (unreachable) single-leak list.
      verify(() => api.getBulkVideoStats(['authored'])).called(1);
      verifyNever(() => api.getVideoViewStats('collaborator-leak'));
    });

    test(
      'continues pagination when a full raw page contains expired videos',
      () async {
        const pubkey = 'pubkey';
        final api = _pagingApi();
        var calls = 0;
        final expiredAt =
            (DateTime.now().millisecondsSinceEpoch ~/ 1000) - 3600;

        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
        when(
          () => api.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        when(() => api.getVideoViewStats(any()))
            .thenAnswer((_) async => const VideoViewStats(views: 0));
        when(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: [pubkey],
            limit: 100,
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((_) async {
          calls++;
          if (calls == 1) {
            return _authorPage(
              videos: [
                for (var i = 0; i < 99; i++)
                  _videoStats(
                    id: 'page-1-$i',
                    pubkey: pubkey,
                    createdAtSeconds: 1739350000 - i,
                    views: 1,
                  ),
                _videoStats(
                  id: 'expired',
                  pubkey: pubkey,
                  createdAtSeconds: 1739349900,
                  views: 1,
                  rawTags: {'expiration': '$expiredAt'},
                ),
              ],
            );
          }
          return _authorPage(
            videos: [_videoStats(id: 'page-2', pubkey: pubkey, views: 1)],
            hasMore: false,
          );
        });

        final repo = FunnelcakeCreatorAnalyticsRepository(api);
        final snapshot = await repo.fetchCreatorAnalytics(pubkey);

        expect(snapshot.diagnostics.totalVideos, 100);
        expect(snapshot.videos.map((video) => video.id), contains('page-2'));
        expect(
          snapshot.videos.map((video) => video.id),
          isNot(contains('expired')),
        );
        expect(snapshot.diagnostics.videoCatalogTruncated, isFalse);
      },
    );

    group('paging', () {
      const pubkey = 'pubkey';
      const pageSize =
          FunnelcakeCreatorAnalyticsRepository.authorVideosPageSize;
      late MockFunnelcakeApiClient api;

      /// Serves [count] videos newest first, `video-0` being the newest.
      void stubCatalog(int count, {Set<int> failingPages = const {}}) {
        when(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: [pubkey],
            limit: pageSize,
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((invocation) async {
          final offset = invocation.namedArguments[#offset] as int;
          if (failingPages.contains(offset ~/ pageSize)) {
            throw const FunnelcakeApiException(
              message: 'page failed',
              statusCode: 500,
            );
          }
          return _authorPage(
            videos: [
              for (var i = offset; i < offset + pageSize && i < count; i++)
                _videoStats(
                  id: 'video-$i',
                  pubkey: pubkey,
                  createdAtSeconds: 1739350000 - i,
                ),
            ],
          );
        });
      }

      /// Answers every video in bulk, with [views] each.
      void stubBulkStats({required int? views}) {
        when(() => api.getBulkVideoStats(any())).thenAnswer((invocation) async {
          final ids = invocation.positionalArguments[0] as List<String>;
          return BulkVideoStatsResponse(
            stats: {
              for (final id in ids)
                id: BulkVideoStatsEntry(
                  eventId: id,
                  reactions: 0,
                  comments: 0,
                  reposts: 0,
                  views: views,
                  uniqueViewers: views,
                ),
            },
          );
        });
      }

      setUp(() {
        api = _pagingApi();
        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
      });

      test('counts every video of a creator with more than 400', () async {
        stubCatalog(545);
        stubBulkStats(views: 2);

        final snapshot = await FunnelcakeCreatorAnalyticsRepository(
          api,
        ).fetchCreatorAnalytics(pubkey);

        expect(snapshot.videos, hasLength(545));
        expect(
          snapshot.videos.map(extractVideoViews).nonNulls.sum,
          equals(1090),
        );
        expect(snapshot.diagnostics.videoCatalogTruncated, isFalse);
        expect(snapshot.diagnostics.failedSources, isEmpty);
      });

      for (final failSlowPage in [false, true]) {
        test(
          'keeps four page slots busy while a slow page is pending '
          '(fails: $failSlowPage)',
          () async {
            final release = Completer<void>();
            final started = <int>[];
            var active = 0;
            var peak = 0;
            when(
              () => api.getVideosByAuthors(
                requireValidPage: true,
                sort: 'published',
                authors: [pubkey],
                limit: pageSize,
                offset: any(named: 'offset'),
              ),
            ).thenAnswer((invocation) async {
              final page =
                  (invocation.namedArguments[#offset] as int) ~/ pageSize;
              started.add(page);
              active++;
              if (active > peak) peak = active;
              try {
                await Future<void>.value();
                if (page == 1) {
                  await release.future;
                  if (failSlowPage) throw const FunnelcakeTimeoutException();
                }
                return _authorPage(
                  videos: [
                    if (page <= 5)
                      _videoStats(
                        id: 'video-$page',
                        pubkey: pubkey,
                        createdAtSeconds: 1739350000 - page,
                      ),
                  ],
                  hasMore: page < 5,
                );
              } finally {
                active--;
              }
            });
            stubBulkStats(views: 2);
            final load = FunnelcakeCreatorAnalyticsRepository(api)
                .fetchCreatorAnalytics(pubkey);
            await pumpEventQueue();
            final startedBeforeRelease = started.toList();
            release.complete();
            final snapshot = await load;
            expect(startedBeforeRelease, contains(5));
            expect(peak, 4);
            expect(started.toSet(), hasLength(started.length));
            expect(
              started.reduce((a, b) => a > b ? a : b),
              lessThanOrEqualTo(8),
            );
            expect(snapshot.diagnostics.videoCatalogTruncated, failSlowPage);
            expect(snapshot.videos.map((v) => v.id), [
              for (var i = 0; i < (failSlowPage ? 1 : 6); i++) 'video-$i',
            ]);
          },
        );
      }

      test(
        'finishes a complete catalog without waiting for unused pages',
        () async {
          final release = Completer<void>();
          var active = 0;
          var peak = 0;
          void start() {
            active++;
            if (active > peak) peak = active;
          }

          when(
            () => api.getVideosByAuthors(
              requireValidPage: true,
              sort: 'published',
              authors: [pubkey],
              limit: pageSize,
              offset: any(named: 'offset'),
            ),
          ).thenAnswer((invocation) async {
            final offset = invocation.namedArguments[#offset] as int;
            start();
            try {
              if (offset > pageSize) {
                await release.future;
                throw const FunnelcakeTimeoutException();
              }
              return _authorPage(
                videos: [
                  for (
                    var i = offset;
                    i < offset + pageSize && i <= pageSize;
                    i++
                  )
                    _videoStats(id: 'video-$i', pubkey: pubkey),
                ],
                hasMore: offset == 0,
              );
            } finally {
              active--;
            }
          });
          when(() => api.getBulkVideoStats(any())).thenAnswer((
            invocation,
          ) async {
            start();
            await Future<void>.value();
            active--;
            final ids = invocation.positionalArguments.single as List<String>;
            return BulkVideoStatsResponse(
              stats: {
                for (final id in ids)
                  id: BulkVideoStatsEntry(
                    eventId: id,
                    reactions: 0,
                    comments: 0,
                    reposts: 0,
                    views: 2,
                    uniqueViewers: 1,
                  ),
              },
            );
          });
          var finished = false;
          final load = FunnelcakeCreatorAnalyticsRepository(api)
              .fetchCreatorAnalytics(pubkey)
              .whenComplete(() => finished = true);
          await pumpEventQueue();
          final finishedBeforeRelease = finished;
          final outstanding = active;
          release.complete();
          final snapshot = await load;
          await pumpEventQueue();
          expect(finishedBeforeRelease, isTrue);
          expect(outstanding, 3);
          expect(peak, 4);
          expect(active, 0);
          expect(snapshot.videos, hasLength(pageSize + 1));
          expect(snapshot.diagnostics.videoCatalogTruncated, isFalse);
          expect(snapshot.diagnostics.failedSources, isEmpty);
        },
      );

      test('requests a single page for a creator with few videos', () async {
        stubCatalog(5);
        stubBulkStats(views: 2);

        final snapshot = await FunnelcakeCreatorAnalyticsRepository(
          api,
        ).fetchCreatorAnalytics(pubkey);

        expect(snapshot.videos, hasLength(5));
        verify(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: [pubkey],
            limit: pageSize,
            offset: any(named: 'offset'),
          ),
        ).called(1);
      });

      test('counts a video once when a shifted page repeats it', () async {
        when(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: [pubkey],
            limit: pageSize,
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((invocation) async {
          // A video published after the first page moves every row by one.
          final offset = invocation.namedArguments[#offset] as int;
          final first = offset == 0 ? 0 : offset - 1;
          return _authorPage(
            videos: [
              for (var i = first; i < first + pageSize && i < 150; i++)
                _videoStats(
                  id: 'video-$i',
                  pubkey: pubkey,
                  createdAtSeconds: 1739350000 - i,
                ),
            ],
          );
        });
        stubBulkStats(views: 2);

        final snapshot = await FunnelcakeCreatorAnalyticsRepository(
          api,
        ).fetchCreatorAnalytics(pubkey);

        expect(snapshot.videos, hasLength(150));
      });

      test('marks the catalog truncated at the page cap', () async {
        const cap =
            pageSize *
            FunnelcakeCreatorAnalyticsRepository.authorVideosMaxPages;
        stubCatalog(cap + 1);
        stubBulkStats(views: 2);

        final snapshot = await FunnelcakeCreatorAnalyticsRepository(
          api,
        ).fetchCreatorAnalytics(pubkey);

        expect(snapshot.videos, hasLength(cap));
        expect(snapshot.diagnostics.videoCatalogTruncated, isTrue);
      });

      test('keeps the newest videos when a later page fails', () async {
        stubCatalog(545, failingPages: {3});
        stubBulkStats(views: 2);

        final snapshot = await FunnelcakeCreatorAnalyticsRepository(
          api,
        ).fetchCreatorAnalytics(pubkey);

        // Page 4 loaded, but counting it would leave a hole in the range.
        expect(
          snapshot.videos.map((video) => video.id),
          equals([for (var i = 0; i < 300; i++) 'video-$i']),
        );
        expect(snapshot.diagnostics.videoCatalogTruncated, isTrue);
        expect(
          snapshot.diagnostics.failedSources,
          equals({AnalyticsDataSource.authorVideos}),
        );
      });

      test('takes unwatched videos as zero without asking for each', () async {
        stubCatalog(5);
        stubBulkStats(views: null);

        final snapshot = await FunnelcakeCreatorAnalyticsRepository(
          api,
        ).fetchCreatorAnalytics(pubkey);

        expect(
          snapshot.videos.map(
            (video) => (extractVideoViews(video), extractUniqueViewers(video)),
          ),
          equals(List.filled(5, (0, 0))),
        );
        verifyNever(() => api.getVideoViewStats(any()));
      });

      test('limits per-video requests when bulk stats are down', () async {
        stubCatalog(545);
        when(() => api.getBulkVideoStats(any())).thenThrow(
          const FunnelcakeApiException(message: 'bulk failed', statusCode: 500),
        );
        when(() => api.getVideoViewStats(any()))
            .thenAnswer((_) async => const VideoViewStats(views: 1));

        final snapshot = await FunnelcakeCreatorAnalyticsRepository(
          api,
        ).fetchCreatorAnalytics(pubkey);

        expect(snapshot.videos, hasLength(545));
        verify(() => api.getVideoViewStats(any())).called(
          FunnelcakeCreatorAnalyticsRepository.videoViewsFallbackLimit,
        );
        expect(
          snapshot.diagnostics.failedSources,
          equals({
            AnalyticsDataSource.bulkVideoStats,
            AnalyticsDataSource.videoViewsEndpoint,
          }),
        );
      });
    });

    test('keeps author videos when bulk stats hydration fails', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();

      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
      when(() => api.getBulkVideoStats(any())).thenThrow(
        const FunnelcakeApiException(
          message: 'bulk failed',
          statusCode: 500,
          url: 'https://api.divine.video/api/videos/stats/bulk',
        ),
      );
      when(() => api.getVideoViewStats(any())).thenThrow(
        const FunnelcakeApiException(message: 'views failed', statusCode: 500),
      );
      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenAnswer(
        (_) async => _authorPage(
          videos: [_videoStats(id: 'bulk-failure-video', pubkey: pubkey)],
        ),
      );

      final repo = FunnelcakeCreatorAnalyticsRepository(api);
      final snapshot = await repo.fetchCreatorAnalytics(pubkey);

      expect(snapshot.videos.single.id, 'bulk-failure-video');
      expect(snapshot.diagnostics.videosWithAnyViews, 0);
      expect(snapshot.diagnostics.videosMissingViews, 1);
      expect(snapshot.diagnostics.videosHydratedByBulkStats, 0);
      expect(snapshot.diagnostics.failedSources, {
        AnalyticsDataSource.bulkVideoStats,
        AnalyticsDataSource.videoViewsEndpoint,
      });
    });

    test('keeps author videos when a video views request fails', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();

      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
      when(
        () => api.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
      when(() => api.getVideoViewStats('views-failure-video')).thenThrow(
        const FunnelcakeApiException(message: 'views failed', statusCode: 500),
      );
      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenAnswer(
        (_) async => _authorPage(
          videos: [_videoStats(id: 'views-failure-video', pubkey: pubkey)],
        ),
      );

      final repo = FunnelcakeCreatorAnalyticsRepository(api);
      final snapshot = await repo.fetchCreatorAnalytics(pubkey);

      expect(snapshot.videos.single.id, 'views-failure-video');
      expect(snapshot.diagnostics.videosWithAnyViews, 0);
      expect(snapshot.diagnostics.videosMissingViews, 1);
      expect(snapshot.diagnostics.videosHydratedByViewsEndpoint, 0);
      expect(snapshot.diagnostics.failedSources, {
        AnalyticsDataSource.videoViewsEndpoint,
      });
    });

    test('hydrates remaining video views when one request fails', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();

      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
      when(
        () => api.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
      when(() => api.getVideoViewStats('bad-video')).thenThrow(
        const FunnelcakeApiException(message: 'views failed', statusCode: 500),
      );
      when(() => api.getVideoViewStats('good-video'))
          .thenAnswer((_) async => const VideoViewStats(views: 33));
      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenAnswer(
        (_) async => _authorPage(
          videos: [
            _videoStats(id: 'bad-video', pubkey: pubkey),
            _videoStats(id: 'good-video', pubkey: pubkey),
          ],
        ),
      );

      final repo = FunnelcakeCreatorAnalyticsRepository(api);
      final snapshot = await repo.fetchCreatorAnalytics(pubkey);

      expect(snapshot.diagnostics.videosHydratedByViewsEndpoint, 1);
      expect(snapshot.diagnostics.videosWithAnyViews, 1);
      expect(snapshot.diagnostics.videosMissingViews, 1);
      expect(
        snapshot.videos
            .singleWhere((video) => video.id == 'good-video')
            .rawTags['views'],
        '33',
      );
      expect(snapshot.diagnostics.failedSources, {
        AnalyticsDataSource.videoViewsEndpoint,
      });
    });

    test(
      'keeps videos and nulls social counts when social counts fail',
      () async {
        const pubkey = 'pubkey';
        final api = _pagingApi();

        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getSocialCounts(pubkey)).thenThrow(
          const FunnelcakeApiException(
            message: 'social failed',
            statusCode: 500,
          ),
        );
        when(
          () => api.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        when(() => api.getVideoViewStats(any()))
            .thenAnswer((_) async => const VideoViewStats(views: 12));
        when(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: [pubkey],
            limit: 100,
            offset: any(named: 'offset'),
          ),
        ).thenAnswer(
          (_) async => _authorPage(
            videos: [_videoStats(id: 'social-failure-video', pubkey: pubkey)],
          ),
        );

        final repo = FunnelcakeCreatorAnalyticsRepository(api);
        final snapshot = await repo.fetchCreatorAnalytics(pubkey);

        expect(snapshot.videos.single.id, 'social-failure-video');
        expect(snapshot.socialCounts, isNull);
        expect(snapshot.diagnostics.failedSources, {
          AnalyticsDataSource.socialCounts,
        });
      },
    );

    test(
      'records social counts as used when the endpoint returns null',
      () async {
        const pubkey = 'pubkey';
        final api = _pagingApi();

        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
        when(
          () => api.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        when(() => api.getVideoViewStats(any()))
            .thenAnswer((_) async => const VideoViewStats(views: 12));
        when(
          () => api.getVideosByAuthors(
            requireValidPage: true,
            sort: 'published',
            authors: [pubkey],
            limit: 100,
            offset: any(named: 'offset'),
          ),
        ).thenAnswer(
          (_) async => _authorPage(
            videos: [_videoStats(id: 'social-null-video', pubkey: pubkey)],
          ),
        );

        final repo = FunnelcakeCreatorAnalyticsRepository(api);
        final snapshot = await repo.fetchCreatorAnalytics(pubkey);

        expect(
          snapshot.diagnostics.sourcesUsed,
          contains(AnalyticsDataSource.socialCounts),
        );
        expect(
          snapshot.diagnostics.failedSources,
          isNot(contains(AnalyticsDataSource.socialCounts)),
        );
      },
    );

    test('does not tolerate invariant failures from bulk hydration', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();

      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
      when(() => api.getBulkVideoStats(any())).thenThrow(
        StateError('bulk stats invariant failed'),
      );
      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenAnswer(
        (_) async => _authorPage(
          videos: [_videoStats(id: 'bulk-invariant-video', pubkey: pubkey)],
        ),
      );

      final repo = FunnelcakeCreatorAnalyticsRepository(api);

      await expectLater(
        repo.fetchCreatorAnalytics(pubkey),
        throwsA(isA<StateError>()),
      );
    });

    test('rethrows author video failures', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();

      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenThrow(
        const FunnelcakeApiException(message: 'author failed', statusCode: 500),
      );

      final repo = FunnelcakeCreatorAnalyticsRepository(api);

      await expectLater(
        repo.fetchCreatorAnalytics(pubkey),
        throwsA(
          isA<CreatorAnalyticsLoadException>().having(
            (error) => error.kind,
            'kind',
            CreatorAnalyticsFailureKind.serverUnavailable,
          ),
        ),
      );
    });

    test('classifies wrapped DNS failures as connection issues', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();

      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenThrow(
        const FunnelcakeException(
          'Failed to fetch author videos',
          cause: SocketException("Failed host lookup: 'api.divine.video'"),
        ),
      );

      final repo = FunnelcakeCreatorAnalyticsRepository(api);

      await expectLater(
        repo.fetchCreatorAnalytics(pubkey),
        throwsA(
          isA<CreatorAnalyticsLoadException>().having(
            (error) => error.kind,
            'kind',
            CreatorAnalyticsFailureKind.connectionIssue,
          ),
        ),
      );
    });

    test('handles social failure when author video fetch also fails', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();
      final unhandledErrors = <Object>[];
      late Completer<SocialCounts?> social;

      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) => social.future);
      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenThrow(
        const FunnelcakeApiException(message: 'author failed', statusCode: 500),
      );

      final repo = FunnelcakeCreatorAnalyticsRepository(api);

      await runZonedGuarded<Future<void>>(
        () async {
          social = Completer<SocialCounts?>();
          await expectLater(
            repo.fetchCreatorAnalytics(pubkey),
            throwsA(isA<CreatorAnalyticsLoadException>()),
          );
          social.completeError(
            const FunnelcakeApiException(
              message: 'social failed',
              statusCode: 500,
            ),
          );
          await pumpEventQueue();
        },
        (error, stackTrace) {
          unhandledErrors.add(error);
        },
      );

      expect(unhandledErrors, isEmpty);
    });

    test('absorbs a social Error racing an author video failure', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();
      final unhandledErrors = <Object>[];
      late Completer<SocialCounts?> social;

      when(() => api.isAvailable).thenReturn(true);
      // The tolerant wrapper only catches Exceptions, so an Error (an
      // invariant) escapes it and would otherwise surface as an unhandled
      // async error when the required load aborts first.
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) => social.future);
      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenThrow(
        const FunnelcakeApiException(message: 'author failed', statusCode: 500),
      );

      final repo = FunnelcakeCreatorAnalyticsRepository(api);

      await runZonedGuarded<Future<void>>(
        () async {
          social = Completer<SocialCounts?>();
          await expectLater(
            repo.fetchCreatorAnalytics(pubkey),
            throwsA(isA<CreatorAnalyticsLoadException>()),
          );
          social.completeError(StateError('social invariant failed'));
          await pumpEventQueue();
        },
        (error, stackTrace) {
          unhandledErrors.add(error);
        },
      );

      expect(unhandledErrors, isEmpty);
    });

    test('keeps earlier bulk-stats chunks when a later chunk fails', () async {
      const pubkey = 'pubkey';
      final api = _pagingApi();
      var authorCalls = 0;

      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getSocialCounts(pubkey)).thenAnswer((_) async => null);
      when(() => api.getVideoViewStats(any()))
          .thenAnswer((_) async => const VideoViewStats(views: 12));
      when(
        () => api.getBulkVideoStats(any()),
      ).thenAnswer((invocation) async {
        final ids = invocation.positionalArguments[0] as List<String>;
        // Second chunk (the video-100 tail) fails; the first chunk succeeds.
        if (ids.contains('video-100')) {
          throw const FunnelcakeApiException(
            message: 'bulk chunk failed',
            statusCode: 500,
          );
        }
        return BulkVideoStatsResponse(
          stats: {
            for (final id in ids)
              id: BulkVideoStatsEntry(
                eventId: id,
                reactions: 4,
                comments: 2,
                reposts: 1,
                views: 15,
                uniqueViewers: 7,
              ),
          },
        );
      });
      when(
        () => api.getVideosByAuthors(
          requireValidPage: true,
          sort: 'published',
          authors: [pubkey],
          limit: 100,
          offset: any(named: 'offset'),
        ),
      ).thenAnswer((_) async {
        final page = authorCalls++;
        if (page == 0) {
          return _authorPage(
            videos: [
              for (var i = 0; i < 100; i++)
                _videoStats(
                  id: 'video-$i',
                  pubkey: pubkey,
                  createdAtSeconds: 1739350000 - i,
                ),
            ],
            hasMore: true,
          );
        }
        return _authorPage(
          videos: [
            _videoStats(
              id: 'video-100',
              pubkey: pubkey,
              createdAtSeconds: 1739349900,
            ),
          ],
          hasMore: false,
        );
      });

      final repo = FunnelcakeCreatorAnalyticsRepository(api);
      final snapshot = await repo.fetchCreatorAnalytics(pubkey);

      expect(snapshot.diagnostics.totalVideos, 101);
      // The first chunk's stats survive the second chunk's failure.
      expect(
        snapshot.videos
            .singleWhere((video) => video.id == 'video-0')
            .rawTags['views'],
        '15',
      );
      expect(snapshot.diagnostics.videosHydratedByBulkStats, 100);
      expect(snapshot.diagnostics.failedSources, {
        AnalyticsDataSource.bulkVideoStats,
      });
      // video-100 still gets views from the per-video endpoint.
      expect(
        snapshot.videos
            .singleWhere((video) => video.id == 'video-100')
            .rawTags['views'],
        '12',
      );
    });

    group('fetchCreatorSounds', () {
      const pubkey = 'pubkey';
      late MockFunnelcakeApiClient api;
      late List<String> countedIds;

      setUp(() {
        api = MockFunnelcakeApiClient();
        countedIds = [];
      });

      void stubPage(int offset, List<SoundStats> sounds) {
        when(
          () => api.getUserSounds(
            pubkey: pubkey,
            limit: FunnelcakeCreatorAnalyticsRepository.creatorSoundsPageSize,
            offset: offset,
          ),
        ).thenAnswer((_) async => sounds);
      }

      /// Counts one video per sound unless [counts] names the sound.
      FunnelcakeCreatorAnalyticsRepository repository({
        Map<String, int?> counts = const {},
        Set<String> Function()? locallyDeletedEventIds,
      }) {
        return FunnelcakeCreatorAnalyticsRepository(
          api,
          locallyDeletedEventIds: locallyDeletedEventIds,
          countVideosUsingSound: (soundId) async {
            countedIds.add(soundId);
            return counts.containsKey(soundId) ? counts[soundId] : 1;
          },
        );
      }

      test('shows the counted videos instead of the usage count', () async {
        stubPage(0, [_sound('republished', usageCount: 8)]);

        final sounds = await repository(
          counts: {'republished': 1},
        ).fetchCreatorSounds(pubkey);

        expect(sounds.single.videoCount, equals(1));
      });

      test('ranks sounds by counted videos, newest first on a tie', () async {
        stubPage(0, [
          _sound('inflated', usageCount: 42),
          _sound('older-tie', usageCount: 7, createdAtSeconds: 1785000000),
          _sound('reused', usageCount: 5),
          _sound('newer-tie', usageCount: 3, createdAtSeconds: 1790000000),
        ]);

        final sounds = await repository(
          counts: {
            'inflated': 1,
            'older-tie': 2,
            'reused': 4,
            'newer-tie': 2,
          },
        ).fetchCreatorSounds(pubkey);

        expect(sounds.map((sound) => sound.id), [
          'reused',
          'newer-tie',
          'older-tie',
          'inflated',
        ]);
      });

      test('counts only the sounds with the highest usage counts', () async {
        stubPage(0, [
          for (var i = 0; i < 12; i++) _sound('sound-$i', usageCount: 20 - i),
        ]);

        final sounds = await repository().fetchCreatorSounds(pubkey);

        expect(
          countedIds,
          unorderedEquals([for (var i = 0; i < 10; i++) 'sound-$i']),
        );
        expect(
          sounds,
          hasLength(
            FunnelcakeCreatorAnalyticsRepository.creatorSoundsRecountLimit,
          ),
        );
      });

      test('ranks an older page ahead of a less used newer one', () async {
        final fullPage = List.generate(
          FunnelcakeCreatorAnalyticsRepository.creatorSoundsPageSize,
          (index) => _sound('recent-$index', usageCount: 1),
        );
        stubPage(0, fullPage);
        stubPage(100, [_sound('old-hit', usageCount: 90)]);

        final sounds = await repository(
          counts: {'old-hit': 30},
        ).fetchCreatorSounds(pubkey);

        expect(sounds.first.id, equals('old-hit'));
      });

      test('counts a sound once when a shifted page repeats it', () async {
        final fullPage = List.generate(
          FunnelcakeCreatorAnalyticsRepository.creatorSoundsPageSize,
          (index) => index == 99
              ? _sound('hit', usageCount: 50)
              : _sound('recent-$index', usageCount: 1),
        );
        stubPage(0, fullPage);
        stubPage(100, [
          _sound('hit', usageCount: 51),
          _sound('older', usageCount: 5),
        ]);

        final sounds = await repository(
          counts: {'hit': 3, 'older': 2},
        ).fetchCreatorSounds(pubkey);

        expect(countedIds.where((id) => id == 'hit'), hasLength(1));
        expect(sounds.where((sound) => sound.id == 'hit'), hasLength(1));
        expect(sounds.first.id, equals('hit'));
        expect(sounds[1].id, equals('older'));
      });

      test(
        'skips entries without an id and still reads the next page',
        () async {
          final fullPage = List.generate(
            FunnelcakeCreatorAnalyticsRepository.creatorSoundsPageSize,
            (index) => _sound(
              index == 0 ? '' : 'recent-$index',
              usageCount: index == 0 ? 99 : 1,
            ),
          );
          stubPage(0, fullPage);
          stubPage(100, [_sound('older', usageCount: 5)]);

          final sounds = await repository(
            counts: {'older': 2},
          ).fetchCreatorSounds(pubkey);

          expect(countedIds, isNot(contains('')));
          expect(sounds.map((sound) => sound.id), isNot(contains('')));
          expect(sounds.first.id, equals('older'));
        },
      );

      test('stops after the maximum number of pages', () async {
        final fullPage = List.generate(
          FunnelcakeCreatorAnalyticsRepository.creatorSoundsPageSize,
          (index) => _sound('sound-$index', usageCount: 1),
        );
        when(
          () => api.getUserSounds(
            pubkey: pubkey,
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((_) async => fullPage);

        await repository().fetchCreatorSounds(pubkey);

        verify(
          () => api.getUserSounds(
            pubkey: pubkey,
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).called(FunnelcakeCreatorAnalyticsRepository.creatorSoundsMaxPages);
      });

      test('drops sounds this device has deleted', () async {
        stubPage(0, [
          _sound('kept', usageCount: 3),
          _sound('deleted', usageCount: 9),
        ]);

        final sounds = await repository(
          locallyDeletedEventIds: () => {'deleted'},
        ).fetchCreatorSounds(pubkey);

        expect(sounds.map((sound) => sound.id), ['kept']);
        expect(countedIds, isNot(contains('deleted')));
      });

      test('reads the deletion record on every call', () async {
        stubPage(0, [_sound('removed-later', usageCount: 3)]);
        var deleted = <String>{};
        final repo = repository(locallyDeletedEventIds: () => deleted);

        final before = await repo.fetchCreatorSounds(pubkey);
        deleted = {'removed-later'};
        final after = await repo.fetchCreatorSounds(pubkey);

        expect(before, hasLength(1));
        expect(after, isEmpty);
      });

      test('returns no sounds for a creator who has none', () async {
        stubPage(0, const []);

        final sounds = await repository().fetchCreatorSounds(pubkey);

        expect(sounds, isEmpty);
        expect(countedIds, isEmpty);
      });

      test('leaves out a sound whose count is unavailable', () async {
        stubPage(0, [
          _sound('counted', usageCount: 3),
          _sound('unknown', usageCount: 9),
        ]);

        final sounds = await repository(
          counts: {'unknown': null},
        ).fetchCreatorSounds(pubkey);

        expect(sounds.map((sound) => sound.id), ['counted']);
      });

      test('leaves out a sound whose count fails', () async {
        stubPage(0, [
          _sound('counted', usageCount: 3),
          _sound('failing', usageCount: 9),
        ]);

        final sounds = await FunnelcakeCreatorAnalyticsRepository(
          api,
          countVideosUsingSound: (soundId) async {
            if (soundId == 'failing') {
              throw const SocketException('relay unreachable');
            }
            return 2;
          },
        ).fetchCreatorSounds(pubkey);

        expect(sounds.map((sound) => sound.id), ['counted']);
      });

      test(
        'classifies a list where no sound could be counted as a '
        'connection issue',
        () async {
          stubPage(0, [
            _sound('first', usageCount: 3),
            _sound('second', usageCount: 1),
          ]);

          await expectLater(
            repository(
              counts: {'first': null, 'second': null},
            ).fetchCreatorSounds(pubkey),
            throwsA(
              isA<CreatorAnalyticsLoadException>().having(
                (error) => error.kind,
                'kind',
                CreatorAnalyticsFailureKind.connectionIssue,
              ),
            ),
          );
        },
      );

      test('classifies server errors as server unavailable', () async {
        when(
          () => api.getUserSounds(
            pubkey: pubkey,
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenThrow(
          const FunnelcakeApiException(
            message: 'Failed to fetch user sounds',
            statusCode: 503,
            url: 'https://api.divine.video/api/users/pubkey/sounds',
          ),
        );

        await expectLater(
          repository().fetchCreatorSounds(pubkey),
          throwsA(
            isA<CreatorAnalyticsLoadException>().having(
              (error) => error.kind,
              'kind',
              CreatorAnalyticsFailureKind.serverUnavailable,
            ),
          ),
        );
      });

      test('classifies timeouts as connection issues', () async {
        when(
          () => api.getUserSounds(
            pubkey: pubkey,
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenThrow(
          const FunnelcakeTimeoutException(
            'https://api.divine.video/api/users/pubkey/sounds',
          ),
        );

        await expectLater(
          repository().fetchCreatorSounds(pubkey),
          throwsA(
            isA<CreatorAnalyticsLoadException>().having(
              (error) => error.kind,
              'kind',
              CreatorAnalyticsFailureKind.connectionIssue,
            ),
          ),
        );
      });
    });

    group('fetchLatestEventId', () {
      final coordinate = '34236:${'a' * 64}:post';

      Future<String?> latestId(LatestPostRevisionReader? reader) =>
          FunnelcakeCreatorAnalyticsRepository(
            MockFunnelcakeApiClient(),
            readLatestRevision: reader,
          ).fetchLatestEventId(coordinate);

      test('returns the id of the newest revision at the address', () async {
        final event = Event('a' * 64, 34236, [
          ['d', 'post'],
        ], '');
        final asked = <String>[];

        final id = await latestId((coordinate) async {
          asked.add(coordinate);
          return LatestVideoRevisionFound(event);
        });

        expect(id, equals(event.id));
        expect(asked, equals([coordinate]));
      });

      test('finds nothing when there is no post there', () async {
        expect(
          await latestId((_) async => const LatestVideoRevisionAbsent()),
          isNull,
        );
      });

      test('fails when nothing could answer', () async {
        await expectLater(
          latestId((_) async => const LatestVideoRevisionUnknown()),
          throwsA(
            isA<CreatorAnalyticsLoadException>().having(
              (error) => error.kind,
              'kind',
              CreatorAnalyticsFailureKind.connectionIssue,
            ),
          ),
        );
      });
    });
  });
}
