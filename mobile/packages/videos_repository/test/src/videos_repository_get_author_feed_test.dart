// ABOUTME: Tests for VideosRepository.getAuthorFeed — the composed author/
// ABOUTME: profile feed (REST paging, collaborator guard, relay-seed merge,
// ABOUTME: in-memory cache, REST-unavailable + FunnelcakeException fallback).

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {
  // A live client reports false; an unstubbed mock getter would return null.
  @override
  bool isDisposed = false;
}

const _author = 'author-pubkey';

VideoStats _stats({
  required String id,
  String pubkey = _author,
  String dTag = 'd',
  String videoUrl = 'https://example.com/v.mp4',
  int reactions = 0,
  int comments = 0,
  int reposts = 0,
  Map<String, String> rawTags = const {},
  int signedAt = 1704067200,
}) {
  return VideoStats(
    id: id,
    pubkey: pubkey,
    createdAt: DateTime.fromMillisecondsSinceEpoch(signedAt * 1000),
    eventCreatedAt: signedAt,
    kind: EventKind.videoVertical,
    dTag: dTag,
    title: 'Test',
    thumbnail: 'https://example.com/t.jpg',
    videoUrl: videoUrl,
    reactions: reactions,
    comments: comments,
    reposts: reposts,
    engagementScore: 0,
    rawTags: rawTags,
  );
}

VideoEvent _seed(String id, {String? vineId, int? originalLikes}) => VideoEvent(
  id: id,
  pubkey: _author,
  createdAt: 1704067200,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
  vineId: vineId,
  originalLikes: originalLikes,
);

void main() {
  setUpAll(() => registerFallbackValue(<String>[]));

  group('VideosRepository.getAuthorFeed', () {
    late _MockNostrClient nostrClient;
    late _MockFunnelcakeApiClient funnelcake;
    late InMemoryFeedCache cache;
    late VideosRepository repository;

    void stubAuthor(VideosByAuthorResponse response) {
      when(
        () => funnelcake.getVideosByAuthor(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((_) async => response);
    }

    setUp(() {
      nostrClient = _MockNostrClient();
      funnelcake = _MockFunnelcakeApiClient();
      cache = InMemoryFeedCache();
      repository = VideosRepository(
        nostrClient: nostrClient,
        funnelcakeApiClient: funnelcake,
        inMemoryFeedCache: cache,
      );

      when(() => funnelcake.isAvailable).thenReturn(true);
      when(
        () => funnelcake.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
      when(() => funnelcake.getVideoViewStats(any())).thenAnswer(
        (_) async => const VideoViewStats(views: 0),
      );
    });

    test('surfaces totalCount and hasMore', () async {
      stubAuthor(
        VideosByAuthorResponse(
          videos: [_stats(id: 'a')],
          totalCount: 42,
          hasMore: true,
        ),
      );

      final result = await repository.getAuthorFeed(authorPubkey: _author);

      expect(result.videos, hasLength(1));
      expect(result.totalCount, equals(42));
      expect(result.hasMore, isTrue);
    });

    test('hydrates REST videos with bulk stats (loops + views)', () async {
      when(() => funnelcake.getBulkVideoStats(any())).thenAnswer(
        (_) async => const BulkVideoStatsResponse(
          stats: {
            'a': BulkVideoStatsEntry(
              eventId: 'a',
              reactions: 6,
              comments: 1,
              reposts: 0,
              views: 14,
              uniqueViewers: 8,
              loops: 7,
              embeddedLoops: 142678928,
            ),
          },
        ),
      );
      stubAuthor(VideosByAuthorResponse(videos: [_stats(id: 'a')]));

      final result = await repository.getAuthorFeed(authorPubkey: _author);

      final video = result.videos.single;
      expect(video.originalLoops, equals(142678928));
      expect(video.rawTags['loops'], equals('142678928'));
      // Bulk stats supply both metrics, so the per-video endpoint is skipped.
      expect(video.rawTags['views'], equals('14'));
      expect(video.rawTags['unique_viewers'], equals('8'));
      verifyNever(() => funnelcake.getVideoViewStats(any()));
    });

    test("hydrates REST videos with the backend's answer about the "
        'proof', () async {
      const answer = ProofVerificationSummary(status: 'invalid', version: 1);
      when(() => funnelcake.getBulkVideoStats(any())).thenAnswer(
        (_) async => const BulkVideoStatsResponse(
          stats: {
            'a': BulkVideoStatsEntry(
              eventId: 'a',
              reactions: 0,
              comments: 0,
              reposts: 0,
              views: 1,
              proofSummary: answer,
            ),
          },
        ),
      );
      stubAuthor(VideosByAuthorResponse(videos: [_stats(id: 'a')]));

      final result = await repository.getAuthorFeed(authorPubkey: _author);

      expect(result.videos.single.proofSummary, equals(answer));
    });

    test(
      'hydrates unique viewers without borrowing them as total views',
      () async {
        when(() => funnelcake.getVideoViewStats('a')).thenAnswer(
          (_) async => const VideoViewStats(uniqueViewers: 8),
        );
        stubAuthor(VideosByAuthorResponse(videos: [_stats(id: 'a')]));

        final video = (await repository.getAuthorFeed(
          authorPubkey: _author,
        )).videos.single;

        expect(video.rawTags['views'], isNull);
        expect(video.rawTags['unique_viewers'], equals('8'));
      },
    );

    test('hydrates more than one stats chunk', () async {
      final videos = List.generate(
        13,
        (index) => _stats(id: 'video-$index', dTag: 'video-$index'),
      );
      stubAuthor(VideosByAuthorResponse(videos: videos));

      final result = await repository.getAuthorFeed(authorPubkey: _author);

      expect(result.videos, hasLength(13));
      verify(() => funnelcake.getVideoViewStats(any())).called(13);
    });

    test(
      'live bulk loops never fill the archival originalLoops baseline',
      () async {
        // Bulk stats return a live computed `loops` alongside `views` for
        // native diVine videos. Writing it into originalLoops would both
        // double-count against views in totalLoops and, for classic Vines
        // hydrated from the relay, clobber the multi-million archival count.
        when(() => funnelcake.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(
            stats: {
              'a': BulkVideoStatsEntry(
                eventId: 'a',
                reactions: 6,
                comments: 1,
                reposts: 0,
                views: 14,
                loops: 7,
              ),
            },
          ),
        );
        stubAuthor(VideosByAuthorResponse(videos: [_stats(id: 'a')]));

        final result = await repository.getAuthorFeed(authorPubkey: _author);

        final video = result.videos.single;
        expect(video.originalLoops, isNull);
        expect(video.rawTags['loops'], isNull);
        expect(video.rawTags['views'], equals('14'));
        expect(video.liveLoops, equals(7));
        expect(video.totalLoops, equals(14));
      },
    );

    test(
      'hydrates live loops from bulk stats when loops exceed views',
      () async {
        when(() => funnelcake.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(
            stats: {
              'a': BulkVideoStatsEntry(
                eventId: 'a',
                reactions: 6,
                comments: 1,
                reposts: 0,
                views: 80,
                loops: 119,
                embeddedLoops: 500,
              ),
            },
          ),
        );
        stubAuthor(VideosByAuthorResponse(videos: [_stats(id: 'a')]));

        final video = (await repository.getAuthorFeed(
          authorPubkey: _author,
        )).videos.single;

        expect(video.originalLoops, equals(500));
        expect(video.liveLoops, equals(119));
        expect(video.totalLoops, equals(619));
      },
    );

    test(
      'preserves higher list views when bulk stats report lower views',
      () async {
        when(() => funnelcake.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(
            stats: {
              'a': BulkVideoStatsEntry(
                eventId: 'a',
                reactions: 6,
                comments: 1,
                reposts: 0,
                views: 70,
                loops: 80,
              ),
            },
          ),
        );
        stubAuthor(
          VideosByAuthorResponse(
            videos: [
              VideoStats(
                id: 'a',
                pubkey: _author,
                createdAt: DateTime.fromMillisecondsSinceEpoch(
                  1700000000000,
                  isUtc: true,
                ),
                kind: 34236,
                dTag: 'a',
                title: 'Video a',
                thumbnail: 'https://example.com/thumb.jpg',
                videoUrl: 'https://example.com/video.mp4',
                reactions: 6,
                comments: 1,
                reposts: 0,
                engagementScore: 0,
                views: 119,
                liveLoops: 80,
              ),
            ],
          ),
        );

        final video = (await repository.getAuthorFeed(
          authorPubkey: _author,
        )).videos.single;

        expect(video.rawTags['views'], equals('119'));
        expect(video.liveLoops, equals(80));
        expect(video.totalLoops, equals(119));
      },
    );

    test(
      'keeps live counts in nostr* fields so the display seed cannot '
      'double-count (#3384)',
      () async {
        // A native diVine video carries no archival likes/comments/reposts
        // rawTags, so toVideoEvent leaves original* null and seeds the live
        // nostr*Count from the author endpoint. Bulk stats report the SAME
        // live counts (one backend source). Filling original* from bulk stats
        // here would make the display seed (original* + nostr*) double.
        when(() => funnelcake.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(
            stats: {
              'a': BulkVideoStatsEntry(
                eventId: 'a',
                reactions: 6,
                comments: 3,
                reposts: 2,
                views: 14,
                loops: 7,
              ),
            },
          ),
        );
        stubAuthor(
          VideosByAuthorResponse(
            videos: [_stats(id: 'a', reactions: 6, comments: 3, reposts: 2)],
          ),
        );

        final video = (await repository.getAuthorFeed(
          authorPubkey: _author,
        )).videos.single;

        // Archival baselines stay untouched; live counts land only in nostr*.
        expect(video.originalLikes, isNull);
        expect(video.originalComments, isNull);
        expect(video.originalReposts, isNull);
        expect(video.nostrLikeCount, equals(6));
        expect(video.nostrCommentCount, equals(3));
        expect(video.nostrRepostCount, equals(2));

        // The display seed is archival + live (see liveLikeCountSeed); with the
        // two sources split it equals the single backend count, not 2x.
        int seed(int? archival, int? live) => (archival ?? 0) + (live ?? 0);
        expect(seed(video.originalLikes, video.nostrLikeCount), equals(6));
        expect(
          seed(video.originalComments, video.nostrCommentCount),
          equals(3),
        );
        expect(seed(video.originalReposts, video.nostrRepostCount), equals(2));
      },
    );

    test(
      'treats a fractional view count as present, skipping the views endpoint',
      () async {
        stubAuthor(
          VideosByAuthorResponse(
            videos: [
              _stats(id: 'a', rawTags: {'views': '12.7'}),
            ],
          ),
        );

        final result = await repository.getAuthorFeed(authorPubkey: _author);

        expect(result.videos, hasLength(1));
        expect(result.videos.single.rawTags['views'], equals('12.7'));
        verifyNever(() => funnelcake.getVideoViewStats(any()));
      },
    );

    group('paging by signed time', () {
      late List<VideoStats> listed;

      /// Answers as the server does: the newest signed videos below `before`,
      /// without a total or a word about the next page. Returns each `before`
      /// it was asked for.
      List<int?> serveListed() {
        final asked = <int?>[];
        when(
          () => funnelcake.getVideosByAuthor(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          final before = invocation.namedArguments[#before] as int?;
          asked.add(before);
          final rows =
              (listed.toList()..sort(
                    (a, b) => b.eventCreatedAt!.compareTo(a.eventCreatedAt!),
                  ))
                  .where((v) => before == null || v.eventCreatedAt! < before)
                  .take(invocation.namedArguments[#limit] as int? ?? 50)
                  .toList();
          return VideosByAuthorResponse(
            videos: rows.where((v) => v.videoUrl.isNotEmpty).toList(),
            rowCount: rows.length,
            oldestCreatedAt: rows.isEmpty ? null : rows.last.eventCreatedAt,
          );
        });
        return asked;
      }

      int minutesAgo(int minutes) => 1704067200 - minutes * 60;

      VideoStats row(int number, {int? signedAt, String? videoUrl}) => _stats(
        id: 'v$number',
        dTag: 'v$number',
        signedAt: signedAt ?? minutesAgo(number),
        videoUrl: videoUrl ?? 'https://example.com/v$number.mp4',
      );

      /// Reads page after page to the end of the list, calling [betweenPages]
      /// after each but the last, and returns the ids of all videos read.
      Future<Set<String>> readToTheEnd({
        void Function(int page)? betweenPages,
      }) async {
        final read = <String>{};
        int? before;
        for (var page = 1; page <= 10; page++) {
          final result = await repository.getAuthorFeed(
            authorPubkey: _author,
            before: before,
          );
          read.addAll(result.videos.map((v) => v.id));
          if (result.hasMore != true) return read;
          before = result.nextBefore;
          betweenPages?.call(page);
        }
        fail('the list never ended');
      }

      Set<String> ids(Iterable<int> numbers) => {
        for (final number in numbers) 'v$number',
      };

      Iterable<int> upTo(int count) => Iterable.generate(count);

      test('reads an unchanged list in three pages', () async {
        listed = upTo(120).map(row).toList();
        final asked = serveListed();

        expect(await readToTheEnd(), ids(upTo(120)));
        expect(asked, hasLength(3));
      });

      test('reads every video left when loaded ones are deleted between '
          'two pages', () async {
        listed = upTo(120).map(row).toList();
        serveListed();

        final read = await readToTheEnd(
          betweenPages: (page) => listed.removeWhere(
            (v) => v.id == 'v$page' || v.id == 'v${page + 10}',
          ),
        );

        expect(read, ids(upTo(120)));
      });

      test('reads every video when a page ends between two signed in the '
          'same second', () async {
        // The first page ends with whichever of the three is sorted first.
        listed = [
          for (final number in upTo(120))
            row(
              number,
              signedAt: {49, 50, 51}.contains(number) ? minutesAgo(49) : null,
            ),
        ];
        serveListed();

        expect(await readToTheEnd(), ids(upTo(120)));
      });

      test('goes on below a second that fills a whole page', () async {
        listed = [
          for (final number in upTo(80))
            row(number, signedAt: number < 50 ? minutesAgo(0) : null),
        ];
        serveListed();

        expect(await readToTheEnd(), ids(upTo(80)));
      });

      test('goes on after a page with a video that has no URL', () async {
        listed = [
          for (final number in upTo(120))
            row(number, videoUrl: number == 20 ? '' : null),
        ];
        serveListed();

        expect(await readToTheEnd(), ids(upTo(120))..remove('v20'));
      });

      test('names the newest video the API listed, not a newer one of the '
          'relays', () async {
        listed = [row(3), row(4)];
        serveListed();
        final relayed = [row(1)].toVideoEvents();

        final result = await repository.getAuthorFeed(
          authorPubkey: _author,
          relaySeed: relayed,
        );

        expect(result.videos.map((v) => v.id), ['v1', 'v3', 'v4']);
        expect(result.newestListed, minutesAgo(3));
      });

      test('names no newest video when the API lists none', () async {
        listed = [];
        serveListed();

        final result = await repository.getAuthorFeed(
          authorPubkey: _author,
          relaySeed: [row(1)].toVideoEvents(),
        );

        expect(result.videos, hasLength(1));
        expect(result.newestListed, isNull);
      });

      test('ends after a page with fewer rows than it asked for', () async {
        listed = upTo(49).map(row).toList();
        serveListed();

        final result = await repository.getAuthorFeed(authorPubkey: _author);

        expect(result.hasMore, isFalse);
        expect(result.nextBefore, isNull);
      });

      test(
        'goes on after a short first page when the total is higher',
        () async {
          stubAuthor(
            VideosByAuthorResponse(
              videos: [_stats(id: 'a', signedAt: 5000)],
              rowCount: 1,
              totalCount: 5,
              oldestCreatedAt: 5000,
            ),
          );

          final first = await repository.getAuthorFeed(authorPubkey: _author);
          expect(first.hasMore, isTrue);
          expect(first.nextBefore, 5001);

          final next = await repository.getAuthorFeed(
            authorPubkey: _author,
            before: first.nextBefore,
          );
          expect(next.hasMore, isFalse);
          expect(next.nextBefore, isNull);
        },
      );

      test('ends when the server says so, also when the total is '
          'higher', () async {
        stubAuthor(
          VideosByAuthorResponse(
            videos: [_stats(id: 'a', signedAt: 5000)],
            rowCount: 1,
            totalCount: 5,
            hasMore: false,
            oldestCreatedAt: 5000,
          ),
        );

        final result = await repository.getAuthorFeed(authorPubkey: _author);

        expect(result.hasMore, isFalse);
        expect(result.nextBefore, isNull);
      });

      test('says that more follows, but not from where, when no row has a '
          'signed time', () async {
        stubAuthor(
          VideosByAuthorResponse(videos: [_stats(id: 'a')], rowCount: 50),
        );

        final result = await repository.getAuthorFeed(authorPubkey: _author);

        expect(result.hasMore, isTrue);
        expect(result.nextBefore, isNull);
      });

      test('names no next page when the server ignores the time it was '
          'asked for', () async {
        stubAuthor(
          VideosByAuthorResponse(
            videos: [_stats(id: 'a', signedAt: 5000)],
            rowCount: 50,
            oldestCreatedAt: 5000,
          ),
        );

        final result = await repository.getAuthorFeed(
          authorPubkey: _author,
          before: 4000,
        );

        expect(result.nextBefore, isNull);
      });
    });

    test('drops backend-leaked p-tagged collaborator videos', () async {
      stubAuthor(
        VideosByAuthorResponse(
          videos: [
            _stats(id: 'mine'),
            _stats(id: 'leaked', pubkey: 'someone-else'),
          ],
        ),
      );

      final result = await repository.getAuthorFeed(authorPubkey: _author);

      expect(result.videos, hasLength(1));
      expect(result.videos.single.id, equals('mine'));
      expect(result.videos.single.pubkey, equals(_author));
    });

    test(
      'merges the relay seed with REST, deduping by addressable id',
      () async {
        // REST `toVideoEvent` derives stableId from the d-tag ('d' here); the
        // relay seed shares that addressable id so the two copies dedup — the
        // same identity the production relay snapshot and REST row collapse on.
        stubAuthor(VideosByAuthorResponse(videos: [_stats(id: 'a')]));

        final result = await repository.getAuthorFeed(
          authorPubkey: _author,
          relaySeed: [_seed('a', vineId: 'd', originalLikes: 9)],
        );

        expect(result.videos, hasLength(1));
        // Max-merge keeps the relay's higher engagement count (#3384).
        expect(result.videos.single.originalLikes, equals(9));
      },
    );

    test(
      'caches the initial page and serves it without a second fetch',
      () async {
        stubAuthor(VideosByAuthorResponse(videos: [_stats(id: 'a')]));

        await repository.getAuthorFeed(authorPubkey: _author);
        final second = await repository.getAuthorFeed(authorPubkey: _author);

        expect(second.videos, hasLength(1));
        expect(second.isFromCache, isTrue);
        verify(
          () => funnelcake.getVideosByAuthor(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).called(1);
      },
    );

    test('load-more pages (before != null) bypass the cache', () async {
      stubAuthor(VideosByAuthorResponse(videos: [_stats(id: 'a')]));

      await repository.getAuthorFeed(authorPubkey: _author); // primes cache
      await repository.getAuthorFeed(authorPubkey: _author, before: 1704067200);

      verify(
        () => funnelcake.getVideosByAuthor(
          pubkey: _author,
          limit: any(named: 'limit'),
          before: 1704067200,
        ),
      ).called(1);
    });

    test(
      'returns the relay seed alone when Funnelcake is unavailable',
      () async {
        when(() => funnelcake.isAvailable).thenReturn(false);

        final result = await repository.getAuthorFeed(
          authorPubkey: _author,
          relaySeed: [_seed('a')],
        );

        expect(result.videos.map((v) => v.id).toList(), equals(['a']));
        expect(result.hasMore, isNull);
        verifyNever(
          () => funnelcake.getVideosByAuthor(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        );
      },
    );

    test('falls back to the relay seed on FunnelcakeException', () async {
      when(
        () => funnelcake.getVideosByAuthor(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenThrow(const FunnelcakeException('boom'));

      final result = await repository.getAuthorFeed(
        authorPubkey: _author,
        relaySeed: [_seed('a')],
      );

      expect(result.videos.map((v) => v.id).toList(), equals(['a']));
      expect(result.hasMore, isNull);
    });

    test(
      'rethrows on FunnelcakeException when there is no relay seed to serve',
      () async {
        when(
          () => funnelcake.getVideosByAuthor(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenThrow(const FunnelcakeException('boom'));

        // An empty result here would be indistinguishable from an author who
        // genuinely has no videos, and the profile would claim the account is
        // empty because the network was unreachable.
        await expectLater(
          repository.getAuthorFeed(authorPubkey: _author),
          throwsA(isA<FunnelcakeException>()),
        );
      },
    );
  });
}
