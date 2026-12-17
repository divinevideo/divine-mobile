import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nip19/nip19_tlv.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

class MockNostrClient extends Mock implements NostrClient {}

class MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {
  // A live client reports false; an unstubbed mock getter would return null.
  @override
  bool isDisposed = false;
}

class MockVideoLocalStorage extends Mock implements VideoLocalStorage {}

class _MockRelayManager extends Mock implements RelayManager {}

class _ScriptedReadsNostr extends Mock implements Nostr {
  _ScriptedReadsNostr(this.results);

  final List<QueryResult> results;
  var _calls = 0;

  @override
  Future<QueryResult> readEvents(
    List<Map<String, dynamic>> filters, {
    String? id,
    List<String>? tempRelays,
    List<int> relayTypes = RelayType.all,
    bool sendAfterAuth = false,
    Duration timeout = const Duration(seconds: 5),
    DateTime? deadline,
    bool requireAllRelaysSettled = false,
    Duration? silentRelayTimeout,
    int? maxCollectedEvents,
    int? maxCollectedBytes,
  }) async => results[_calls++];
}

/// [Random] that scripts the Classics archive-offset draws and records the
/// bounds it was asked for.
///
/// A fetch draws its offset first and shuffles its page last, so the armed
/// draw ([expectOffsetDraw]) identifies the offset by position; every other
/// call falls through to a seeded [Random] so shuffles stay deterministic.
/// [recordedMaxima] exposes the bounds, so tests can pin the page count the
/// offset was drawn over.
class _StubRandom implements Random {
  _StubRandom({int firstOffsetDraw = 0}) : _pendingOffsetDraw = firstOffsetDraw;

  final Random _shuffleRandom = Random(0);

  /// Every `max` passed to [nextInt], in call order.
  final List<int> recordedMaxima = [];

  int? _pendingOffsetDraw;

  /// Scripts the archive page the next offset draw lands on.
  ///
  /// A Classics fetch draws its offset before its first archive read, so the
  /// armed draw is consumed by the next `nextInt`. Everything after it — the
  /// page shuffle — falls through to [_shuffleRandom]. Position rather than
  /// `max` identifies the draw, because a shuffle of N items walks
  /// `nextInt(N)` down to `nextInt(2)` and would otherwise collide with the
  /// reachable-page count.
  /// Throws when the previously armed draw was never consumed, so a test that
  /// scripts an offset for a fetch that never draws one fails loudly instead
  /// of leaking the value into a later shuffle.
  void expectOffsetDraw(int page) {
    if (_pendingOffsetDraw != null) {
      throw StateError('Scripted Classics offset draw was never consumed');
    }
    _pendingOffsetDraw = page;
  }

  @override
  int nextInt(int max) {
    recordedMaxima.add(max);

    final offsetDraw = _pendingOffsetDraw;
    if (offsetDraw == null) return _shuffleRandom.nextInt(max);

    _pendingOffsetDraw = null;
    return offsetDraw;
  }

  @override
  bool nextBool() => _shuffleRandom.nextBool();

  @override
  double nextDouble() => _shuffleRandom.nextDouble();
}

/// Test helper that tracks content filter calls.
class TestContentFilter {
  TestContentFilter({this.blockedPubkeys = const {}});

  final Set<String> blockedPubkeys;
  final List<String> calls = [];

  bool call(String pubkey) {
    calls.add(pubkey);
    return blockedPubkeys.contains(pubkey);
  }
}

/// Test helper that tracks video event filter calls.
class TestVideoEventFilter {
  TestVideoEventFilter({this.shouldFilter = false});

  final bool shouldFilter;
  final List<VideoEvent> calls = [];

  bool call(VideoEvent video) {
    calls.add(video);
    return shouldFilter;
  }
}

/// Test helper that filters videos with specific hashtags.
class TestNsfwFilter {
  TestNsfwFilter({this.filterNsfw = true});

  final bool filterNsfw;
  final List<VideoEvent> calls = [];

  bool call(VideoEvent video) {
    calls.add(video);
    if (!filterNsfw) return false;

    // Check for NSFW hashtags
    for (final hashtag in video.hashtags) {
      final lowerHashtag = hashtag.toLowerCase();
      if (lowerHashtag == 'nsfw' || lowerHashtag == 'adult') {
        return true;
      }
    }

    // Check for content-warning tag
    if (video.rawTags.containsKey('content-warning')) {
      return true;
    }

    return false;
  }
}

void main() {
  group('VideosRepository', () {
    late MockNostrClient mockNostrClient;
    late VideosRepository repository;

    setUp(() {
      mockNostrClient = MockNostrClient();
      when(() => mockNostrClient.publicKey).thenReturn('');
      repository = VideosRepository(nostrClient: mockNostrClient);
    });

    test('generates non-empty unique recommendation session seeds', () {
      final first = generateRecommendationSessionSeed();
      final second = generateRecommendationSessionSeed();

      expect(first, isNotEmpty);
      expect(second, isNotEmpty);
      expect(second, isNot(first));
    });

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(<String>[]);
      registerFallbackValue(LeaderboardPeriod.week);
      registerFallbackValue(PopularVideosVariant.classic);
      registerFallbackValue(VideoSearchSort.trending);
      registerFallbackValue(<({int kind, String pubkey, String dTag})>[]);
    });

    test('can be instantiated', () {
      expect(repository, isNotNull);
    });

    group('createBadgeVideoPager', () {
      test('requires an available multi-author API', () {
        expect(
          () => repository.createBadgeVideoPager(['holder']),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );
        final client = MockFunnelcakeApiClient();
        when(() => client.isAvailable).thenReturn(false);
        final withClient = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: client,
        );
        expect(
          () => withClient.createBadgeVideoPager(['holder']),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );
      });

      test('Following badge pages hide videos the viewer has seen', () async {
        final client = MockFunnelcakeApiClient();
        when(() => client.isAvailable).thenReturn(true);
        final seen = _createVideoStats(
          id: '1' * 64,
          pubkey: 'a' * 64,
          dTag: 'seen',
          videoUrl: 'https://example.com/seen.mp4',
          createdAt: 200,
        );
        final fresh = _createVideoStats(
          id: '2' * 64,
          pubkey: 'a' * 64,
          dTag: 'fresh',
          videoUrl: 'https://example.com/fresh.mp4',
          createdAt: 100,
        );
        when(
          () => client.getVideosByAuthors(
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => RecentVideosResponse(
            videos: [seen, fresh],
            serverItemCount: 2,
            hasMore: false,
          ),
        );
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: client,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id == seen.id,
          ),
        );
        final pager = repo.createBadgeVideoPager([
          'a' * 64,
        ], hideSeen: true);
        expect((await pager.loadMore()).map((v) => v.id), [fresh.id]);
      });

      test('factory preserves event-time order across chunk buffers', () async {
        final client = MockFunnelcakeApiClient();
        when(() => client.isAvailable).thenReturn(true);
        VideoStats video(int id, int createdAt, {int? publishedAt}) =>
            _createVideoStats(
              id: id.toRadixString(16).padLeft(64, '0'),
              pubkey: 'a' * 64,
              dTag: 'video-$id',
              videoUrl: 'https://example.com/$id.mp4',
              createdAt: createdAt,
              eventCreatedAt: createdAt,
              publishedAt: publishedAt,
            );
        final edited = video(1, 400, publishedAt: 100);
        final nextInChunk = video(2, 300);
        final otherChunk = video(3, 350);
        when(
          () => client.getVideosByAuthors(
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          final authors = invocation.namedArguments[#authors]! as List<String>;
          final videos = authors.length == 200
              ? [edited, nextInChunk]
              : [otherChunk];
          return RecentVideosResponse(
            videos: videos,
            serverItemCount: videos.length,
            hasMore: false,
          );
        });
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: client,
        );
        final pager = repo.createBadgeVideoPager([
          for (var i = 0; i < 201; i++) i.toRadixString(16).padLeft(64, '0'),
        ]);

        expect((await pager.loadMore(limit: 1)).single.id, edited.id);
        expect((await pager.loadMore()).map((video) => video.id), [
          otherChunk.id,
          nextInChunk.id,
        ]);
        expect(pager.hasMore, isFalse);
      });

      for (final hideBy in ['block', 'delete']) {
        test('factory rechecks $hideBy for buffered videos', () async {
          final client = MockFunnelcakeApiClient();
          when(() => client.isAvailable).thenReturn(true);
          final videos = [
            for (var i = 1; i <= 4; i++)
              _createVideoStats(
                id: i.toRadixString(16).padLeft(64, '0'),
                pubkey: i.toRadixString(16).padLeft(64, 'a'),
                dTag: 'video-$i',
                videoUrl: 'https://example.com/$i.mp4',
                createdAt: 500 - i,
              ),
          ];
          when(
            () => client.getVideosByAuthors(
              authors: any(named: 'authors'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => RecentVideosResponse(
              videos: videos,
              serverItemCount: videos.length,
              hasMore: false,
            ),
          );
          final blocked = <String>{};
          final deleted = <String>{};
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: client,
            blockFilter: blocked.contains,
            deletedFilter: (video) => deleted.contains(video.id),
          );
          final pager = repo.createBadgeVideoPager(videos.map((v) => v.pubkey));

          expect((await pager.loadMore(limit: 1)).single.id, videos.first.id);
          if (hideBy == 'block') {
            blocked.addAll([videos[1].pubkey, videos[2].pubkey]);
          } else {
            deleted.addAll([videos[1].id, videos[2].id]);
          }
          expect((await pager.loadMore()).map((video) => video.id), [
            videos.last.id,
          ]);
          expect(pager.hasMore, isFalse);
          verify(
            () => client.getVideosByAuthors(
              authors: any(named: 'authors'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              before: any(named: 'before'),
            ),
          ).called(1);
        });
      }

      test('sorts unique authors and transforms the returned video', () async {
        final client = MockFunnelcakeApiClient();
        when(() => client.isAvailable).thenReturn(true);
        final stats = _createVideoStats(
          id: 'badge-video',
          pubkey: 'holder-a',
          dTag: 'badge-video',
          videoUrl: 'https://example.com/badge-video.mp4',
        );
        when(
          () => client.getVideosByAuthors(
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => RecentVideosResponse(
            videos: [stats],
            serverItemCount: 1,
            hasMore: false,
          ),
        );
        final withClient = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: client,
        );
        final pager = withClient.createBadgeVideoPager([
          'holder-b',
          'holder-a',
          'holder-a',
        ]);

        final videos = await pager.loadMore(limit: 1);

        expect(videos.single.id, stats.id);
        verify(
          () => client.getVideosByAuthors(
            authors: ['holder-a', 'holder-b'],
            limit: 100,
            before: any(named: 'before'),
          ),
        ).called(1);
      });
    });

    group('isVideoKnownDeleted', () {
      final video = VideoEvent(
        id: 'a' * 64,
        pubkey: 'b' * 64,
        createdAt: 1704067200,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200000),
      );
      test('defaults to visible without a deletion resolver', () {
        expect(repository.isVideoKnownDeleted(video), isFalse);
      });
      test('reads current deletion state without caching it', () {
        var deleted = false;
        final videos = VideosRepository(
          nostrClient: mockNostrClient,
          deletedFilter: (_) => deleted,
        );
        expect(videos.isVideoKnownDeleted(video), isFalse);
        deleted = true;
        expect(videos.isVideoKnownDeleted(video), isTrue);
      });
    });

    group('refreshAudioReusePolicy', () {
      final video = VideoEvent(
        id: 'video-id',
        pubkey: 'a' * 64,
        createdAt: 1704067200,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
        addressableDTag: 'classic-id',
      );
      const policy = AudioReusePolicy(allowAudioReuse: true);

      test('delegates to an available Funnelcake client', () async {
        final client = MockFunnelcakeApiClient();
        when(() => client.isAvailable).thenReturn(true);
        when(
          () => client.refreshAudioReusePolicy(
            kind: 34236,
            pubkey: video.pubkey,
            dTag: 'classic-id',
          ),
        ).thenAnswer((_) async => policy);
        final repositoryWithClient = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: client,
        );

        await expectLater(
          repositoryWithClient.refreshAudioReusePolicy(video),
          completion(same(policy)),
        );
        verify(
          () => client.refreshAudioReusePolicy(
            kind: 34236,
            pubkey: video.pubkey,
            dTag: 'classic-id',
          ),
        ).called(1);
      });

      test('fails closed without an available Funnelcake client', () {
        expect(
          () => repository.refreshAudioReusePolicy(video),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        final client = MockFunnelcakeApiClient();
        when(() => client.isAvailable).thenReturn(false);
        final repositoryWithUnavailableClient = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: client,
        );

        expect(
          () => repositoryWithUnavailableClient.refreshAudioReusePolicy(video),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );
        verifyNever(
          () => client.refreshAudioReusePolicy(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
          ),
        );
      });
    });

    group('refreshAudioReusePolicies', () {
      final pubkey = 'a' * 64;
      final vertical = '34236:$pubkey:first';
      final horizontal = '34235:$pubkey:second';
      const allowed = AudioReusePolicy(allowAudioReuse: true);
      const refused = AudioReusePolicy(allowAudioReuse: false);

      late MockFunnelcakeApiClient client;
      late VideosRepository repositoryWithClient;

      setUp(() {
        client = MockFunnelcakeApiClient();
        when(() => client.isAvailable).thenReturn(true);
        when(
          () => client.refreshAudioReusePolicies(any()),
        ).thenAnswer((_) async => [allowed, refused]);
        repositoryWithClient = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: client,
        );
      });

      test('keys each decision by the id it was asked for', () async {
        final policies = await repositoryWithClient.refreshAudioReusePolicies([
          vertical,
          horizontal,
        ]);

        expect(policies, {vertical: same(allowed), horizontal: same(refused)});
        verify(
          () => client.refreshAudioReusePolicies([
            (kind: 34236, pubkey: pubkey, dTag: 'first'),
            (kind: 34235, pubkey: pubkey, dTag: 'second'),
          ]),
        ).called(1);
      });

      test('leaves out ids that name no addressable short video', () async {
        when(
          () => client.refreshAudioReusePolicies(any()),
        ).thenAnswer((_) async => [allowed]);

        final policies = await repositoryWithClient.refreshAudioReusePolicies([
          vertical,
          '22:$pubkey:short',
          '34236:not-a-pubkey:third',
          'garbage',
        ]);

        expect(policies.keys, [vertical]);
        verify(
          () => client.refreshAudioReusePolicies([
            (kind: 34236, pubkey: pubkey, dTag: 'first'),
          ]),
        ).called(1);
      });

      test('asks nothing when no id names a video', () async {
        expect(
          await repositoryWithClient.refreshAudioReusePolicies(['garbage']),
          isEmpty,
        );
        verifyNever(() => client.refreshAudioReusePolicies(any()));
      });

      test('fails without an available Funnelcake client', () {
        expect(
          () => repository.refreshAudioReusePolicies([vertical]),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );
      });
    });

    group('getNewVideos', () {
      group('Funnelcake API first', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
        });

        test('returns API results when Funnelcake succeeds', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => _recentPage([
              _createVideoStats(
                id: 'event-1',
                pubkey: 'pubkey-1',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/video.mp4',
              ),
            ]),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = (await repositoryWithApi.getNewVideos()).videos;

          expect(result, hasLength(1));
          expect(
            result.first.videoUrl,
            equals('https://example.com/video.mp4'),
          );
          // Should NOT query Nostr relay
          verifyNever(
            () => mockNostrClient.readEvents(
              any(),
              preserveAllPageEvents: any(named: 'preserveAllPageEvents'),
            ),
          );
        });
        test(
          'refresh merges newer relay videos ahead of API results',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-video',
                  pubkey: 'api-pubkey',
                  dTag: 'api-dtag',
                  videoUrl: 'https://example.com/api.mp4',
                ),
              ]),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'relay-video',
                  pubkey: 'relay-pubkey',
                  videoUrl: 'https://example.com/relay.mp4',
                  createdAt: 1704067300,
                ),
              ]),
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = (await repositoryWithApi.getNewVideos(
              skipCache: true,
            )).videos;

            expect(result.map((video) => video.id), [
              'relay-video',
              'api-video',
            ]);
            verify(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).called(1);
          },
        );

        test(
          'refresh keeps the merged tail a cursor-backed page can still reach',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage(
                [
                  _createVideoStats(
                    id: 'api-newer',
                    pubkey: 'api-pubkey',
                    dTag: 'api-newer',
                    videoUrl: 'https://example.com/api-newer.mp4',
                    createdAt: 2000,
                    publishedAt: 2000,
                  ),
                  _createVideoStats(
                    id: 'api-older',
                    pubkey: 'api-pubkey',
                    dTag: 'api-older',
                    videoUrl: 'https://example.com/api-older.mp4',
                    createdAt: 1900,
                    publishedAt: 1900,
                  ),
                ],
                hasMore: true,
                nextCursor: 'p:page-two',
              ),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'relay-newer',
                  pubkey: 'relay-pubkey',
                  videoUrl: 'https://example.com/relay-newer.mp4',
                  createdAt: 2500,
                ),
                _createVideoEvent(
                  id: 'relay-older',
                  pubkey: 'relay-pubkey',
                  videoUrl: 'https://example.com/relay-older.mp4',
                  createdAt: 2400,
                ),
              ]),
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 2,
            );

            // Trimming the merged list to `limit` would drop `api-newer` and
            // `api-older` behind the returned cursor, which already resumes
            // past them.
            expect(
              result.videos.map((video) => video.id),
              equals([
                'relay-newer',
                'relay-older',
                'api-newer',
                'api-older',
              ]),
            );
            expect(result.paginationCursor, equals('p:page-two'));
          },
        );

        test(
          'refresh does not reintroduce an edit older than the API page',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'newer-api-video',
                  pubkey: 'newer-api-pubkey',
                  dTag: 'newer-api-dtag',
                  videoUrl: 'https://example.com/newer-api.mp4',
                  createdAt: 2200,
                  publishedAt: 2200,
                ),
                _createVideoStats(
                  id: 'api-video',
                  pubkey: 'api-pubkey',
                  dTag: 'api-dtag',
                  videoUrl: 'https://example.com/api.mp4',
                  createdAt: 2000,
                  publishedAt: 2000,
                ),
              ]),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'edited-old-video',
                  pubkey: 'old-pubkey',
                  videoUrl: 'https://example.com/edited-old.mp4',
                  createdAt: 3000,
                  extraTags: const [
                    ['published_at', '500'],
                  ],
                ),
                _createVideoEvent(
                  id: 'new-relay-video',
                  pubkey: 'new-pubkey',
                  videoUrl: 'https://example.com/new.mp4',
                  createdAt: 2500,
                ),
              ]),
            );
            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = (await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 3,
            )).videos;

            expect(
              result.map((video) => video.id),
              equals([
                'new-relay-video',
                'newer-api-video',
                'api-video',
              ]),
            );
          },
        );

        test(
          'refresh retains newer cached videos when a subsequent relay '
          'refresh times out',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage(
                [
                  _createVideoStats(
                    id: 'api-video',
                    pubkey: 'api-pubkey',
                    dTag: 'api-dtag',
                    videoUrl: 'https://example.com/api.mp4',
                    createdAt: 2000,
                    publishedAt: 2000,
                  ),
                ],
                hasMore: true,
                nextCursor: 'p:page-two',
              ),
            );

            var relayCall = 0;
            final slowRelay = Completer<QueryResult>();
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) {
              relayCall++;
              if (relayCall == 1) {
                return Future.value(
                  _completedRelayRead([
                    _createVideoEvent(
                      id: 'relay-new',
                      pubkey: 'relay-pubkey',
                      videoUrl: 'https://example.com/relay-new.mp4',
                      createdAt: 2500,
                    ),
                  ]),
                );
              }
              return slowRelay.future;
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              recentRelayRefreshTimeout: const Duration(milliseconds: 20),
            );

            final firstRefresh = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 1,
            );
            expect(
              firstRefresh.videos.map((video) => video.id),
              equals(['relay-new', 'api-video']),
            );

            // Second pull-to-refresh times out talking to relays while the API
            // still serves the older snapshot page: `relay-new` must stay.
            final secondRefresh = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 1,
            );
            expect(
              secondRefresh.videos.map((video) => video.id),
              equals(['relay-new', 'api-video']),
            );
            expect(secondRefresh.paginationCursor, equals('p:page-two'));
          },
        );

        test(
          'refresh retains newer cached videos when relay returns empty, '
          'but drops them if newly blocked or superseded by relay/API',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var apiReturnsCaughtUp = false;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage(
                apiReturnsCaughtUp
                    ? [
                        _createVideoStats(
                          id: 'relay-new-a',
                          pubkey: 'relay-pubkey-a',
                          dTag: 'relay-new-a',
                          videoUrl: 'https://example.com/relay-new-a.mp4',
                          createdAt: 2500,
                          publishedAt: 2500,
                          reactions: 7,
                        ),
                        _createVideoStats(
                          id: 'api-video',
                          pubkey: 'api-pubkey',
                          dTag: 'api-dtag',
                          videoUrl: 'https://example.com/api.mp4',
                          createdAt: 2000,
                          publishedAt: 2000,
                        ),
                      ]
                    : [
                        _createVideoStats(
                          id: 'api-video',
                          pubkey: 'api-pubkey',
                          dTag: 'api-dtag',
                          videoUrl: 'https://example.com/api.mp4',
                          createdAt: 2000,
                          publishedAt: 2000,
                        ),
                      ],
              ),
            );

            final blockedPubkeys = <String>{};
            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((
              _,
            ) async {
              relayCall++;
              if (relayCall == 1) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'relay-new-a',
                    pubkey: 'relay-pubkey-a',
                    videoUrl: 'https://example.com/relay-new-a.mp4',
                    createdAt: 2500,
                  ),
                  _createVideoEvent(
                    id: 'relay-new-b',
                    pubkey: 'relay-pubkey-b',
                    videoUrl: 'https://example.com/relay-new-b.mp4',
                    createdAt: 2400,
                  ),
                ]);
              }
              if (relayCall == 2 || relayCall == 3) {
                // Transient empty relay response (e.g. reconnecting socket).
                return _completedRelayRead([]);
              }
              // Successful live relay response without `relay-new-a`
              // (e.g. author deleted it).
              return _completedRelayRead([
                _createVideoEvent(
                  id: 'relay-live-c',
                  pubkey: 'relay-pubkey-c',
                  videoUrl: 'https://example.com/relay-live-c.mp4',
                  createdAt: 2600,
                ),
              ]);
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              blockFilter: blockedPubkeys.contains,
            );

            final first = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              first.videos.map((v) => v.id),
              equals(['relay-new-a', 'relay-new-b', 'api-video']),
            );

            // Block relay-pubkey-b, then refresh while relay returns empty:
            // relay-new-a is retained, relay-new-b is filtered out.
            blockedPubkeys.add('relay-pubkey-b');
            final second = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              second.videos.map((v) => v.id),
              equals(['relay-new-a', 'api-video']),
            );

            // Once API catches up to t=2500, even on an empty relay response
            // the API row supersedes the cached copy with fresh stats.
            apiReturnsCaughtUp = true;
            final third = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              third.videos.map((v) => v.id),
              equals(['relay-new-a', 'api-video']),
            );
            expect(third.videos.first.nostrLikeCount, equals(7));

            // When API is older again and relay succeeds with a fresh live
            // window omitting `relay-new-a`, the live relay wins.
            apiReturnsCaughtUp = false;
            final fourth = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              fourth.videos.map((v) => v.id),
              equals(['relay-live-c', 'api-video']),
            );
          },
        );

        test(
          'refresh does not resurrect a cached video that the current API '
          'page hid via updated moderation labels',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var apiStage = 0;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((_) async {
              if (apiStage == 0) {
                return _recentPage([
                  _createVideoStats(
                    id: 'api-older',
                    pubkey: 'api-pubkey',
                    dTag: 'api-older',
                    videoUrl: 'https://example.com/api-older.mp4',
                    createdAt: 2000,
                    publishedAt: 2000,
                  ),
                ]);
              }
              if (apiStage == 1) {
                // Server now includes `relay-moderated` with a hidden label
                // alongside `api-older`.
                return _recentPage([
                  _createVideoStats(
                    id: 'relay-moderated',
                    pubkey: 'mod-pubkey',
                    dTag: 'relay-moderated',
                    videoUrl: 'https://example.com/mod.mp4',
                    createdAt: 2500,
                    publishedAt: 2500,
                    moderationLabels: const ['nudity'],
                  ),
                  _createVideoStats(
                    id: 'api-older',
                    pubkey: 'api-pubkey',
                    dTag: 'api-older',
                    videoUrl: 'https://example.com/api-older.mp4',
                    createdAt: 2000,
                    publishedAt: 2000,
                  ),
                ]);
              }
              // Server returns ONLY the newly hidden video, leaving zero
              // visible API rows.
              return _recentPage([
                _createVideoStats(
                  id: 'relay-moderated',
                  pubkey: 'mod-pubkey',
                  dTag: 'relay-moderated',
                  videoUrl: 'https://example.com/mod.mp4',
                  createdAt: 2500,
                  publishedAt: 2500,
                  moderationLabels: const ['nudity'],
                ),
              ]);
            });

            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((
              _,
            ) async {
              relayCall++;
              if (relayCall == 1 || relayCall == 3 || relayCall == 5) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'relay-moderated',
                    pubkey: 'mod-pubkey',
                    videoUrl: 'https://example.com/mod.mp4',
                    createdAt: 2500,
                  ),
                ]);
              }
              return _completedRelayRead([]);
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) =>
                  video.moderationLabels.contains('nudity'),
            );

            // Initial refresh caches `relay-moderated` (no label yet).
            final first = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              first.videos.map((v) => v.id),
              equals(['relay-moderated', 'api-older']),
            );

            // Stage 1: API returns `relay-moderated` with a hidden label plus
            // `api-older`, while relay returns empty. Must NOT resurrect it.
            apiStage = 1;
            final second = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(second.videos.map((v) => v.id), equals(['api-older']));
            final cachedAfterSecond = await repositoryWithApi.getNewVideos(
              limit: 5,
            );
            expect(
              cachedAfterSecond.videos.map((v) => v.id),
              equals(['api-older']),
            );

            // Re-seed cache with `relay-moderated` (stage 0 + relay call 3),
            // then run stage 2 where ALL API rows are filtered out.
            apiStage = 0;
            final reseeded = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              reseeded.videos.map((v) => v.id),
              equals(['relay-moderated', 'api-older']),
            );

            apiStage = 2;
            final third = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(third.videos, isEmpty);
            // Empty page is not replayed; next ordinary read hits API again
            // and still keeps `relay-moderated` out.
            final nextRead = await repositoryWithApi.getNewVideos(limit: 5);
            expect(nextRead.videos, isEmpty);

            final liveRefresh = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(liveRefresh.videos, isEmpty);
          },
        );

        test(
          'an empty relay refresh does not restore a dropped API video',
          () async {
            final older = _createVideoStats(
              id: 'api-older',
              pubkey: 'older-author',
              dTag: 'api-older',
              videoUrl: 'https://example.com/older.mp4',
              createdAt: 2000,
            );
            final removed = _createVideoStats(
              id: 'api-removed',
              pubkey: 'removed-author',
              dTag: 'api-removed',
              videoUrl: 'https://example.com/removed.mp4',
              createdAt: 2500,
            );
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var apiVideos = [removed, older];
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((_) async => _recentPage(apiVideos));
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([]));
            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );

            final first = await repositoryWithApi.getNewVideos(skipCache: true);
            expect(first.videos.map((video) => video.id), [
              'api-removed',
              'api-older',
            ]);

            apiVideos = [older];
            final second = await repositoryWithApi.getNewVideos(
              skipCache: true,
            );
            expect(second.videos.map((video) => video.id), ['api-older']);
          },
        );

        test(
          'an empty relay refresh does not retain a cached edit whose '
          'coordinate the API page hid, even when the edit is newer than '
          'every API row',
          () async {
            // The cached relay edit has no published_at tag, so its source
            // publication time (3000) sits above the API page's newest raw
            // publication (2500). The publication cutoff cannot drop it; only
            // the API page's coordinate exclusion can.
            final older = _createVideoStats(
              id: 'api-older',
              pubkey: 'older-author',
              dTag: 'api-older',
              videoUrl: 'https://example.com/older.mp4',
              createdAt: 2000,
            );
            final hiddenOriginal = _createVideoStats(
              id: 'moderated-original',
              pubkey: 'moderated-author',
              dTag: 'moderated-dtag',
              videoUrl: 'https://example.com/moderated.mp4',
              createdAt: 2500,
              moderationLabels: const ['nudity'],
            );
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var apiVideos = [older];
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((_) async => _recentPage(apiVideos));
            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              relayCall++;
              return _completedRelayRead([
                if (relayCall == 1)
                  _createVideoEventWithDTag(
                    id: 'moderated-edit',
                    pubkey: 'moderated-author',
                    dTag: 'moderated-dtag',
                    videoUrl: 'https://example.com/moderated.mp4',
                    createdAt: 3000,
                  ),
              ]);
            });
            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) =>
                  video.moderationLabels.contains('nudity'),
            );

            final first = await repositoryWithApi.getNewVideos(
              skipCache: true,
            );
            expect(first.videos.map((video) => video.id), [
              'moderated-edit',
              'api-older',
            ]);

            // Retention is active: an empty relay read keeps the edit while
            // the API page has not mentioned its coordinate.
            final retained = await repositoryWithApi.getNewVideos(
              skipCache: true,
            );
            expect(retained.videos.map((video) => video.id), [
              'moderated-edit',
              'api-older',
            ]);

            apiVideos = [hiddenOriginal, older];
            final afterHide = await repositoryWithApi.getNewVideos(
              skipCache: true,
            );
            expect(afterHide.videos.map((video) => video.id), ['api-older']);
          },
        );

        test(
          'a video deleted after it was cached stays out of cache replay '
          'and of an empty relay refresh',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-older',
                  pubkey: 'older-author',
                  dTag: 'api-older',
                  videoUrl: 'https://example.com/older.mp4',
                  createdAt: 2000,
                ),
              ]),
            );
            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              relayCall++;
              return _completedRelayRead([
                if (relayCall == 1)
                  _createVideoEvent(
                    id: 'relay-deleted',
                    pubkey: 'relay-author',
                    videoUrl: 'https://example.com/deleted.mp4',
                    createdAt: 2500,
                  ),
              ]);
            });
            final deletedIds = <String>{};
            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              deletedFilter: (video) => deletedIds.contains(video.id),
            );

            await repositoryWithApi.getNewVideos(skipCache: true);
            // Retention is active before the deletion is known.
            final retained = await repositoryWithApi.getNewVideos(
              skipCache: true,
            );
            expect(retained.videos.map((video) => video.id), [
              'relay-deleted',
              'api-older',
            ]);

            // A NIP-09 deletion becomes known after the video was cached.
            deletedIds.add('relay-deleted');

            final replay = await repositoryWithApi.getNewVideos();
            expect(replay.videos.map((video) => video.id), ['api-older']);

            final refreshed = await repositoryWithApi.getNewVideos(
              skipCache: true,
            );
            expect(refreshed.videos.map((video) => video.id), ['api-older']);
          },
        );

        test(
          'refresh bounds unconfirmed retention lifetime without renewing it '
          'on fallback',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var apiEmpty = false;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage(
                apiEmpty
                    ? const []
                    : [
                        _createVideoStats(
                          id: 'api-older',
                          pubkey: 'api-pubkey',
                          dTag: 'api-older',
                          videoUrl: 'https://example.com/api-older.mp4',
                          createdAt: 2000,
                          publishedAt: 2000,
                        ),
                      ],
              ),
            );

            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((
              _,
            ) async {
              relayCall++;
              if (relayCall == 1) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'relay-new',
                    pubkey: 'relay-pubkey',
                    videoUrl: 'https://example.com/relay-new.mp4',
                    createdAt: 2500,
                  ),
                ]);
              }
              if (relayCall == 2) {
                return QueryResult(
                  events: [
                    _createVideoEvent(
                      id: 'relay-late',
                      pubkey: 'relay-pubkey',
                      videoUrl: 'https://example.com/relay-late.mp4',
                      createdAt: 2400,
                    ),
                  ],
                  endedBy: QueryEnd.deadline,
                );
              }
              return _completedRelayRead([]);
            });

            var clock = DateTime.utc(2026, 12, 17, 10);
            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              now: () => clock,
            );

            // t = 0m: `relay-new` confirmed by live relay, `api-older` by API.
            final first = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              first.videos.map((v) => v.id),
              equals(['relay-new', 'api-older']),
            );

            // Retaining a relay discovery does not renew its expiry.
            clock = clock.add(const Duration(minutes: 6));
            apiEmpty = true;
            final atSixMinutes = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              atSixMinutes.videos.map((v) => v.id),
              equals(['relay-new', 'relay-late']),
            );

            clock = clock.add(const Duration(minutes: 2));
            final atEightMinutes = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(atEightMinutes.videos.map((v) => v.id), [
              'relay-new',
              'relay-late',
            ]);

            // The later observation still has time on both read paths.
            clock = clock.add(const Duration(minutes: 3));
            final navigationReplay = await repositoryWithApi.getNewVideos(
              limit: 5,
            );
            expect(navigationReplay.videos.map((v) => v.id), ['relay-late']);
            final atElevenMinutes = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(atElevenMinutes.videos.map((v) => v.id), ['relay-late']);

            clock = clock.add(const Duration(minutes: 6));
            final expired = await repositoryWithApi.getNewVideos(limit: 5);
            expect(expired.videos, isEmpty);
          },
        );

        test(
          'stale refresh ending after a newer refresh or cache clear does '
          'not repopulate Latest',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var apiVideoId = 'api-initial';
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: apiVideoId,
                  pubkey: 'api-pubkey',
                  dTag: apiVideoId,
                  videoUrl: 'https://example.com/$apiVideoId.mp4',
                  createdAt: 2000,
                  publishedAt: 2000,
                ),
              ]),
            );

            var relayCall = 0;
            final staleReadStarted = Completer<void>();
            final logoutReadStarted = Completer<void>();
            final slowRelayFirst = Completer<QueryResult>();
            final slowRelayLogout = Completer<QueryResult>();
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) {
              relayCall++;
              if (relayCall == 1) {
                return Future.value(
                  _completedRelayRead([
                    _createVideoEvent(
                      id: 'relay-old',
                      pubkey: 'relay-pubkey',
                      videoUrl: 'https://example.com/relay-old.mp4',
                      createdAt: 2500,
                    ),
                  ]),
                );
              }
              if (relayCall == 2) {
                staleReadStarted.complete();
                return slowRelayFirst.future;
              }
              if (relayCall == 3) {
                return Future.value(
                  _completedRelayRead([
                    _createVideoEvent(
                      id: 'relay-fresh',
                      pubkey: 'relay-pubkey-fresh',
                      videoUrl: 'https://example.com/relay-fresh.mp4',
                      createdAt: 2600,
                    ),
                  ]),
                );
              }
              logoutReadStarted.complete();
              return slowRelayLogout.future;
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );

            // Seed cache with `relay-old` + `api-initial`.
            final seeded = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              seeded.videos.map((v) => v.id),
              equals(['relay-old', 'api-initial']),
            );

            // Complete a newer refresh while the first is awaiting relays.
            final staleRefreshFuture = repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            await staleReadStarted.future;

            apiVideoId = 'api-fresh';
            final newerRefresh = await repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              newerRefresh.videos.map((v) => v.id),
              equals(['relay-fresh', 'api-fresh']),
            );

            slowRelayFirst.complete(_completedRelayRead([]));
            final staleResult = await staleRefreshFuture;
            expect(
              staleResult.videos.map((v) => v.id),
              equals(['api-initial']),
            );

            // Ordinary cache read must still see the newer refresh, not the
            // stale timed-out refresh.
            final cachedAfterRace = await repositoryWithApi.getNewVideos(
              limit: 5,
            );
            expect(
              cachedAfterRace.videos.map((v) => v.id),
              equals(['relay-fresh', 'api-fresh']),
            );

            // Clear the cache while a refresh is awaiting relays.
            final preLogoutRefreshFuture = repositoryWithApi.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            await logoutReadStarted.future;
            repositoryWithApi.clearInMemoryFeedCache();

            slowRelayLogout.complete(_completedRelayRead([]));
            final preLogoutResult = await preLogoutRefreshFuture;
            expect(
              preLogoutResult.videos.map((v) => v.id),
              equals(['api-fresh']),
            );

            apiVideoId = 'api-after-logout';
            final afterLogoutRead = await repositoryWithApi.getNewVideos(
              limit: 5,
            );
            expect(
              afterLogoutRead.videos.map((v) => v.id),
              equals(['api-after-logout']),
            );
          },
        );

        test(
          'a partial relay refresh keeps cached and newly read videos',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-video',
                  pubkey: 'api-author',
                  dTag: 'api-video',
                  videoUrl: 'https://example.com/api.mp4',
                  createdAt: 2000,
                ),
              ]),
            );
            var relayAnswer = QueryResult(
              events: [
                _createVideoEvent(
                  id: 'relay-cached',
                  pubkey: 'relay-author',
                  videoUrl: 'https://example.com/cached.mp4',
                  createdAt: 2500,
                ),
              ],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 2,
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => relayAnswer);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) => video.contentWarningLabels.isNotEmpty,
            );

            final first = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(first.videos.map((video) => video.id), [
              'relay-cached',
              'api-video',
            ]);

            relayAnswer = QueryResult(
              events: [
                _createVideoEvent(
                  id: 'relay-new',
                  pubkey: 'relay-author',
                  videoUrl: 'https://example.com/new.mp4',
                  createdAt: 2600,
                ),
              ],
              endedBy: QueryEnd.deadline,
              answeredNetworkRelayCount: 1,
              unansweredRelayCount: 1,
            );
            final second = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(second.videos.map((video) => video.id), [
              'relay-new',
              'relay-cached',
              'api-video',
            ]);

            relayAnswer = QueryResult(
              events: relayAnswer.events,
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 2,
            );
            final third = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(third.videos.map((video) => video.id), [
              'relay-new',
              'api-video',
            ]);

            relayAnswer = QueryResult(
              events: [
                _createVideoEvent(
                  id: 'relay-new',
                  pubkey: 'relay-author',
                  videoUrl: 'https://example.com/new.mp4',
                  createdAt: 2600,
                ),
                _createVideoEventWithDTag(
                  id: 'relay-hidden-revision',
                  pubkey: 'relay-author',
                  dTag: 'relay-new',
                  videoUrl: 'https://example.com/new.mp4',
                  createdAt: 2700,
                  publishedAt: 2600,
                  hasContentWarning: true,
                ),
              ],
              endedBy: QueryEnd.deadline,
            );
            final fourth = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(fourth.videos.map((video) => video.id), ['api-video']);

            relayAnswer = const QueryResult(
              events: [],
              endedBy: QueryEnd.deadline,
            );
            final fifth = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(fifth.videos.map((video) => video.id), ['api-video']);
          },
        );

        test(
          'resolves newest relay revision across batches and equal-timestamp '
          'ties before filtering',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 2),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-video',
                  pubkey: 'api-author',
                  dTag: 'api-video',
                  videoUrl: 'https://example.com/api.mp4',
                  createdAt: 2000,
                ),
              ], hasMore: false),
            );
            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              relayCall++;
              if (relayCall == 1) {
                // Batch 1: newer hidden edit + equal-timestamp tie where
                // lexicographically smaller ID is hidden.
                return _completedRelayRead([
                  _createVideoEventWithDTag(
                    id: 'rev-hidden-newer',
                    pubkey: 'author-a',
                    dTag: 'shared-video',
                    videoUrl: 'https://example.com/a.mp4',
                    createdAt: 2700,
                    publishedAt: 2600,
                    hasContentWarning: true,
                  ),
                  _createVideoEventWithDTag(
                    id: 'tie-z-visible',
                    pubkey: 'author-b',
                    dTag: 'tie-video',
                    videoUrl: 'https://example.com/b.mp4',
                    createdAt: 2650,
                  ),
                  _createVideoEventWithDTag(
                    id: 'tie-a-hidden',
                    pubkey: 'author-b',
                    dTag: 'tie-video',
                    videoUrl: 'https://example.com/b.mp4',
                    createdAt: 2650,
                    hasContentWarning: true,
                  ),
                ]);
              }
              // Batch 2: older visible copy of `shared-video` must not
              // resurrect after Batch 1 already saw the newer hidden edit.
              return _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'rev-visible-older',
                  pubkey: 'author-a',
                  dTag: 'shared-video',
                  videoUrl: 'https://example.com/a.mp4',
                  createdAt: 2600,
                  publishedAt: 2600,
                ),
              ]);
            });
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) => video.contentWarningLabels.isNotEmpty,
            );

            final refreshed = await repo.getNewVideos(
              limit: 2,
              skipCache: true,
            );
            expect(refreshed.videos.map((v) => v.id), equals(['api-video']));
            expect(relayCall, equals(2));
          },
        );

        test(
          'real API decoder preserves exclusions for dropped rows without a '
          'video URL on both empty-relay fallback and live-relay merge',
          () async {
            await HttpOverrides.runZoned(() async {
              var apiPayload = <String, Object?>{};
              final server = await HttpServer.bind(
                InternetAddress.loopbackIPv4,
                0,
              );
              addTearDown(server.close);
              server.listen((request) async {
                final body = request.uri.path.contains('stats')
                    ? <String, Object?>{'stats': <String, Object?>{}}
                    : apiPayload;
                request.response
                  ..statusCode = HttpStatus.ok
                  ..headers.contentType = ContentType.json
                  ..write(jsonEncode(body));
                await request.response.close();
              });

              final realApiClient = FunnelcakeApiClient(
                baseUrl: 'http://${server.address.address}:${server.port}',
              );
              addTearDown(realApiClient.dispose);

              apiPayload = {
                'data': [
                  {
                    'id': 'api-older',
                    'pubkey': 'api-author',
                    'd_tag': 'api-older',
                    'kind': 34236,
                    'created_at': 2000,
                    'published_at': 2000,
                    'video_url': 'https://example.com/api-older.mp4',
                  },
                ],
                'pagination': {'has_more': false},
              };

              var relayRead = _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'relay-initial-copy',
                  pubkey: 'author-hidden',
                  dTag: 'shared-d',
                  videoUrl: 'https://example.com/shared.mp4',
                  createdAt: 2500,
                  publishedAt: 2500,
                ),
                _createVideoEventWithDTag(
                  id: 'relay-between',
                  pubkey: 'author-between',
                  dTag: 'between-d',
                  videoUrl: 'https://example.com/between.mp4',
                  createdAt: 2400,
                  publishedAt: 2400,
                ),
              ]);
              when(
                () => mockNostrClient.readEvents(
                  any(),
                  useCache: false,
                  preserveAllPageEvents: true,
                ),
              ).thenAnswer((_) async => relayRead);

              final repo = VideosRepository(
                nostrClient: mockNostrClient,
                funnelcakeApiClient: realApiClient,
                inMemoryFeedCache: InMemoryFeedCache(),
              );

              // Seed cache with both relay discoveries above `api-older`.
              final seeded = await repo.getNewVideos(limit: 5, skipCache: true);
              expect(
                seeded.videos.map((v) => v.id),
                equals(['relay-initial-copy', 'relay-between', 'api-older']),
              );

              // API now returns `shared-d` at t=2500 without a video URL.
              apiPayload = {
                'data': [
                  {
                    'id': 'api-hidden-no-url',
                    'pubkey': 'author-hidden',
                    'd_tag': 'shared-d',
                    'kind': 34236,
                    'created_at': 2500,
                    'published_at': 2500,
                    'video_url': '',
                  },
                  {
                    'id': 'api-older',
                    'pubkey': 'api-author',
                    'd_tag': 'api-older',
                    'kind': 34236,
                    'created_at': 2000,
                    'published_at': 2000,
                    'video_url': 'https://example.com/api-older.mp4',
                  },
                ],
                'pagination': {'has_more': false},
              };

              // Path 1: empty relay read must not retain `shared-d` or
              // `relay-between` (which sits below the dropped row's boundary).
              relayRead = _completedRelayRead([]);
              final emptyRelay = await repo.getNewVideos(
                limit: 5,
                skipCache: true,
              );
              expect(
                emptyRelay.videos.map((v) => v.id),
                equals(['api-older']),
              );

              // Path 2: live relay read returning a playable copy of `shared-d`
              // must still be excluded by the dropped API row's coordinate.
              relayRead = _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'relay-live-copy',
                  pubkey: 'author-hidden',
                  dTag: 'shared-d',
                  videoUrl: 'https://example.com/shared.mp4',
                  createdAt: 2500,
                  publishedAt: 2500,
                ),
              ]);
              final liveRelay = await repo.getNewVideos(
                limit: 5,
                skipCache: true,
              );
              expect(liveRelay.videos.map((v) => v.id), equals(['api-older']));

              // Path 3: a playable API row missing both created_at and
              // published_at must not poison newestRawApiPublication with the
              // display-clock fallback and drop unrelated cached discoveries.
              relayRead = _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'relay-preserved',
                  pubkey: 'author-preserved',
                  dTag: 'preserved-d',
                  videoUrl: 'https://example.com/preserved.mp4',
                  createdAt: 2500,
                  publishedAt: 2500,
                ),
              ]);
              apiPayload = {
                'data': [
                  {
                    'id': 'api-older',
                    'pubkey': 'api-author',
                    'd_tag': 'api-older',
                    'kind': 34236,
                    'created_at': 2000,
                    'published_at': 2000,
                    'video_url': 'https://example.com/api-older.mp4',
                  },
                ],
                'pagination': {'has_more': false},
              };
              final seededAgain = await repo.getNewVideos(
                limit: 5,
                skipCache: true,
              );
              expect(
                seededAgain.videos.map((v) => v.id),
                equals(['relay-preserved', 'api-older']),
              );

              apiPayload = {
                'data': [
                  {
                    'id': 'api-no-timestamps',
                    'pubkey': 'api-author',
                    'd_tag': 'api-no-timestamps',
                    'kind': 34236,
                    'video_url': 'https://example.com/no-ts.mp4',
                  },
                  {
                    'id': 'api-older',
                    'pubkey': 'api-author',
                    'd_tag': 'api-older',
                    'kind': 34236,
                    'created_at': 2000,
                    'published_at': 2000,
                    'video_url': 'https://example.com/api-older.mp4',
                  },
                ],
                'pagination': {'has_more': false},
              };
              relayRead = _completedRelayRead([]);
              final withTimestamplessApiRow = await repo.getNewVideos(
                limit: 5,
                skipCache: true,
              );
              expect(
                withTimestamplessApiRow.videos.map((v) => v.id),
                contains('relay-preserved'),
              );
            });
          },
        );

        test(
          'hidden relay edits suppress older API revisions on both isolated '
          'and mixed batches without hiding newer API revisions',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var apiRows = [
              _createVideoStats(
                id: 'api-old-rev',
                pubkey: 'author-a',
                dTag: 'shared-d',
                videoUrl: 'https://example.com/shared.mp4',
                createdAt: 2000,
                publishedAt: 2000,
              ),
            ];
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer((_) async => _recentPage(apiRows, hasMore: false));

            var relayEvents = <Event>[
              _createVideoEventWithDTag(
                id: 'relay-hidden-newer',
                pubkey: 'author-a',
                dTag: 'shared-d',
                videoUrl: 'https://example.com/shared.mp4',
                createdAt: 2500,
                publishedAt: 2000,
                hasContentWarning: true,
              ),
            ];
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead(relayEvents));

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) => video.contentWarningLabels.isNotEmpty,
            );

            // Isolated hidden edit suppresses older API revision and does not
            // cache the old API revision.
            final isolated = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(isolated.videos, isEmpty);

            // Mixed batch with unrelated visible video + equal-timestamp tie
            // where smaller ID is hidden.
            apiRows = [
              _createVideoStats(
                id: 'api-old-rev',
                pubkey: 'author-a',
                dTag: 'shared-d',
                videoUrl: 'https://example.com/shared.mp4',
                createdAt: 2000,
                publishedAt: 2000,
              ),
              _createVideoStats(
                id: 'tie-z-api',
                pubkey: 'author-tie',
                dTag: 'tie-d',
                videoUrl: 'https://example.com/tie.mp4',
                createdAt: 2400,
                publishedAt: 2400,
              ),
              _createVideoStats(
                id: 'api-newer-visible',
                pubkey: 'author-newer',
                dTag: 'newer-d',
                videoUrl: 'https://example.com/newer.mp4',
                createdAt: 2600,
                publishedAt: 2100,
              ),
              _createVideoStats(
                id: 'api-unrelated',
                pubkey: 'author-u',
                dTag: 'unrelated-d',
                videoUrl: 'https://example.com/u.mp4',
                createdAt: 1900,
                publishedAt: 1900,
              ),
            ];
            relayEvents = [
              _createVideoEventWithDTag(
                id: 'relay-hidden-newer',
                pubkey: 'author-a',
                dTag: 'shared-d',
                videoUrl: 'https://example.com/shared.mp4',
                createdAt: 2500,
                publishedAt: 2000,
                hasContentWarning: true,
              ),
              _createVideoEventWithDTag(
                id: 'tie-a-hidden',
                pubkey: 'author-tie',
                dTag: 'tie-d',
                videoUrl: 'https://example.com/tie.mp4',
                createdAt: 2400,
                publishedAt: 2400,
                hasContentWarning: true,
              ),
              _createVideoEventWithDTag(
                id: 'relay-stale-hidden',
                pubkey: 'author-newer',
                dTag: 'newer-d',
                videoUrl: 'https://example.com/newer.mp4',
                createdAt: 2300,
                publishedAt: 2100,
                hasContentWarning: true,
              ),
              _createVideoEvent(
                id: 'relay-unrelated-visible',
                pubkey: 'author-rel',
                videoUrl: 'https://example.com/rel.mp4',
                createdAt: 2700,
              ),
            ];
            final mixed = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              mixed.videos.map((v) => v.id),
              equals([
                'relay-unrelated-visible',
                'api-newer-visible',
                'api-unrelated',
              ]),
            );
          },
        );

        test(
          'preserves all equal-timestamp relay candidates across the real '
          'NostrClient boundary in both arrival orders',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 2),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-video',
                  pubkey: 'api-author',
                  dTag: 'api-video',
                  videoUrl: 'https://example.com/api.mp4',
                  createdAt: 2000,
                ),
              ], hasMore: false),
            );

            final newer = _createVideoEvent(
              id: 'relay-newest',
              pubkey: 'author-newest',
              videoUrl: 'https://example.com/newest.mp4',
              createdAt: 2700,
            );
            final tieZVisible = _createVideoEventWithDTag(
              id: 'tie-z-visible',
              pubkey: 'author-tie',
              dTag: 'tie-video',
              videoUrl: 'https://example.com/tie.mp4',
              createdAt: 2650,
            );
            final tieAHidden = _createVideoEventWithDTag(
              id: 'tie-a-hidden',
              pubkey: 'author-tie',
              dTag: 'tie-video',
              videoUrl: 'https://example.com/tie.mp4',
              createdAt: 2650,
              hasContentWarning: true,
            );

            for (final batch in [
              [newer, tieZVisible, tieAHidden],
              [newer, tieAHidden, tieZVisible],
            ]) {
              final relayManager = _MockRelayManager();
              when(
                () => relayManager.connectedRelays,
              ).thenReturn(['wss://relay.example']);
              when(() => relayManager.isRelayAllowed(any())).thenReturn(true);
              when(() => relayManager.diagnosticsSink).thenReturn(null);
              when(relayManager.dispose).thenAnswer((_) async {});
              when(
                relayManager.retryDisconnectedRelays,
              ).thenAnswer((_) async {});

              final nostr = _ScriptedReadsNostr([
                _completedRelayRead(batch),
                _completedRelayRead([]),
              ]);
              final realClient = NostrClient.forTesting(
                nostr: nostr,
                relayManager: relayManager,
              );
              addTearDown(realClient.dispose);

              final repo = VideosRepository(
                nostrClient: realClient,
                funnelcakeApiClient: mockFunnelcakeClient,
                inMemoryFeedCache: InMemoryFeedCache(),
                contentFilter: (video) => video.contentWarningLabels.isNotEmpty,
              );

              final refreshed = await repo.getNewVideos(
                limit: 2,
                skipCache: true,
              );
              expect(
                refreshed.videos.map((v) => v.id),
                equals(['relay-newest', 'api-video']),
              );
            }
          },
        );

        test(
          'keeps first-page API exclusions and retry cursor when a top-up '
          'page fails instead of falling back to unexcluded relays',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 2),
            ).thenAnswer(
              (_) async => _recentPage(
                [
                  _createVideoStats(
                    id: 'api-hidden-on-page-1',
                    pubkey: 'author-hidden',
                    dTag: 'hidden-d',
                    videoUrl: 'https://example.com/hidden.mp4',
                    createdAt: 2500,
                    moderationLabels: const ['nudity'],
                  ),
                  _createVideoStats(
                    id: 'api-visible-on-page-1',
                    pubkey: 'author-ok',
                    dTag: 'ok-d',
                    videoUrl: 'https://example.com/ok.mp4',
                    createdAt: 2000,
                  ),
                ],
                hasMore: true,
                nextCursor: 'p:page-2',
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 2,
                cursor: 'p:page-2',
              ),
            ).thenThrow(const FunnelcakeTimeoutException('page-2'));
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'relay-unlabeled-copy',
                  pubkey: 'author-hidden',
                  dTag: 'hidden-d',
                  videoUrl: 'https://example.com/hidden.mp4',
                  createdAt: 2500,
                ),
              ]),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) => video.moderationLabels.isNotEmpty,
            );

            final result = await repo.getNewVideos(limit: 2, skipCache: true);
            expect(
              result.videos.map((v) => v.id),
              equals(['api-visible-on-page-1']),
            );
            expect(result.hasMore, isTrue);
            expect(result.paginationCursor, equals('p:page-2'));
          },
        );

        test(
          'rechecks blocks, NIP-40 expiry, and retention age after bulk stats '
          'hydration completes without clearing the cache',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-stable',
                  pubkey: 'api-author',
                  dTag: 'api-stable',
                  videoUrl: 'https://example.com/stable.mp4',
                  createdAt: 2000,
                ),
              ]),
            );

            var clock = DateTime.utc(2026, 12, 17, 10);
            final blockedAuthors = <String>{};
            final expiresAt =
                clock.add(const Duration(minutes: 2)).millisecondsSinceEpoch ~/
                1000;
            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              relayCall++;
              if (relayCall == 1) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'relay-blocked-mid-hydration',
                    pubkey: 'blocked-during-stats',
                    videoUrl: 'https://example.com/b.mp4',
                    createdAt: 2600,
                  ),
                  _createVideoEvent(
                    id: 'relay-expired-mid-hydration',
                    pubkey: 'expiring-during-stats',
                    videoUrl: 'https://example.com/e.mp4',
                    createdAt: 2550,
                    extraTags: [
                      ['expiration', '$expiresAt'],
                    ],
                  ),
                  _createVideoEvent(
                    id: 'relay-aged-out-mid-hydration',
                    pubkey: 'aging-during-stats',
                    videoUrl: 'https://example.com/a.mp4',
                    createdAt: 2500,
                  ),
                ]);
              }
              return _completedRelayRead([]);
            });

            var statsCall = 0;
            final hydrationStarted = Completer<void>();
            final hydrationGate = Completer<BulkVideoStatsResponse>();
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) {
              statsCall++;
              if (statsCall == 2) {
                hydrationStarted.complete();
                return hydrationGate.future;
              }
              return Future.value(const BulkVideoStatsResponse(stats: {}));
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              blockFilter: blockedAuthors.contains,
              now: () => clock,
            );

            final seeded = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              seeded.videos.map((v) => v.id),
              equals([
                'relay-blocked-mid-hydration',
                'relay-expired-mid-hydration',
                'relay-aged-out-mid-hydration',
                'api-stable',
              ]),
            );

            // Second refresh retains all three relay discoveries while bulk
            // stats hydration is pending.
            final refreshFuture = repo.getNewVideos(limit: 5, skipCache: true);
            await hydrationStarted.future;

            // Block author and advance clock past both NIP-40 expiry and 10m
            // retention TTL WITHOUT clearing the cache.
            blockedAuthors.add('blocked-during-stats');
            clock = clock.add(const Duration(minutes: 11));
            hydrationGate.complete(const BulkVideoStatsResponse(stats: {}));

            final refreshed = await refreshFuture;
            expect(refreshed.videos.map((v) => v.id), equals(['api-stable']));
            expect(
              (await repo.getNewVideos(limit: 5)).videos.map((v) => v.id),
              equals(['api-stable']),
            );
          },
        );

        test(
          'treats a short relay response with cap evidence as incomplete and '
          'retains cached discoveries',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-older',
                  pubkey: 'api-author',
                  dTag: 'api-older',
                  videoUrl: 'https://example.com/older.mp4',
                  createdAt: 2000,
                ),
              ]),
            );
            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              relayCall++;
              if (relayCall == 1) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'relay-cached',
                    pubkey: 'relay-author',
                    videoUrl: 'https://example.com/cached.mp4',
                    createdAt: 2500,
                  ),
                ]);
              }
              return QueryResult(
                events: [
                  _createVideoEvent(
                    id: 'relay-capped-one',
                    pubkey: 'relay-author-2',
                    videoUrl: 'https://example.com/one.mp4',
                    createdAt: 2600,
                  ),
                ],
                endedBy: QueryEnd.complete,
                answeredNetworkRelayCount: 1,
                hasCapEvidence: true,
              );
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );

            final first = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              first.videos.map((v) => v.id),
              equals(['relay-cached', 'api-older']),
            );

            final second = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              second.videos.map((v) => v.id),
              equals(['relay-capped-one', 'relay-cached', 'api-older']),
            );
          },
        );

        test(
          'drops retained rows when superseded by a newer refresh or cache '
          'clear during bulk stats hydration',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var apiVideoId = 'api-initial';
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: apiVideoId,
                  pubkey: 'api-pubkey',
                  dTag: apiVideoId,
                  videoUrl: 'https://example.com/$apiVideoId.mp4',
                  createdAt: 2000,
                  publishedAt: 2000,
                ),
              ]),
            );

            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              relayCall++;
              if (relayCall == 1) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'relay-old',
                    pubkey: 'relay-pubkey',
                    videoUrl: 'https://example.com/relay-old.mp4',
                    createdAt: 2500,
                  ),
                ]);
              }
              if (relayCall == 3) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'relay-fresh',
                    pubkey: 'relay-pubkey-fresh',
                    videoUrl: 'https://example.com/relay-fresh.mp4',
                    createdAt: 2600,
                  ),
                ]);
              }
              return _completedRelayRead([]);
            });

            var statsCall = 0;
            final overlapStatsStarted = Completer<void>();
            final overlapStatsGate = Completer<BulkVideoStatsResponse>();
            final logoutStatsStarted = Completer<void>();
            final logoutStatsGate = Completer<BulkVideoStatsResponse>();
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) {
              statsCall++;
              if (statsCall == 2) {
                overlapStatsStarted.complete();
                return overlapStatsGate.future;
              }
              if (statsCall == 4) {
                logoutStatsStarted.complete();
                return logoutStatsGate.future;
              }
              return Future.value(const BulkVideoStatsResponse(stats: {}));
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );

            // Seed cache with `relay-old` + `api-initial`.
            final seeded = await repo.getNewVideos(skipCache: true, limit: 5);
            expect(
              seeded.videos.map((v) => v.id),
              equals(['relay-old', 'api-initial']),
            );

            // Start refresh 2 that retains `relay-old` and pauses in hydration.
            final supersededFuture = repo.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            await overlapStatsStarted.future;

            // Complete newer refresh 3 while refresh 2 is awaiting bulk stats.
            apiVideoId = 'api-fresh';
            final newerRefresh = await repo.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            expect(
              newerRefresh.videos.map((v) => v.id),
              equals(['relay-fresh', 'api-fresh']),
            );

            overlapStatsGate.complete(const BulkVideoStatsResponse(stats: {}));
            final supersededResult = await supersededFuture;
            expect(
              supersededResult.videos.map((v) => v.id),
              equals(['api-initial']),
            );
            expect(
              (await repo.getNewVideos(limit: 5)).videos.map((v) => v.id),
              equals(['relay-fresh', 'api-fresh']),
            );

            // Start refresh 4 that retains `relay-fresh`, then logout during
            // bulk stats hydration.
            final preLogoutFuture = repo.getNewVideos(
              skipCache: true,
              limit: 5,
            );
            await logoutStatsStarted.future;
            repo.clearInMemoryFeedCache();

            logoutStatsGate.complete(const BulkVideoStatsResponse(stats: {}));
            final preLogoutResult = await preLogoutFuture;
            expect(
              preLogoutResult.videos.map((v) => v.id),
              equals(['api-fresh']),
            );

            apiVideoId = 'api-after-logout';
            final afterLogoutRead = await repo.getNewVideos(limit: 5);
            expect(
              afterLogoutRead.videos.map((v) => v.id),
              equals(['api-after-logout']),
            );
          },
        );

        test(
          'cache replay applies blocks, NIP-40 expiry, and direct observation '
          'expiry without an intermediate empty refresh',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-stable',
                  pubkey: 'api-author',
                  dTag: 'api-stable',
                  videoUrl: 'https://example.com/stable.mp4',
                  createdAt: 2000,
                ),
              ]),
            );

            var clock = DateTime.utc(2026, 12, 17, 10);
            final blockedAuthors = <String>{};
            final expiresAt =
                clock.add(const Duration(minutes: 2)).millisecondsSinceEpoch ~/
                1000;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'relay-blockable',
                  pubkey: 'blockable-author',
                  videoUrl: 'https://example.com/blockable.mp4',
                  createdAt: 2600,
                ),
                _createVideoEvent(
                  id: 'relay-expiring',
                  pubkey: 'expiring-author',
                  videoUrl: 'https://example.com/expiring.mp4',
                  createdAt: 2550,
                  extraTags: [
                    ['expiration', '$expiresAt'],
                  ],
                ),
                _createVideoEvent(
                  id: 'relay-live-only',
                  pubkey: 'live-author',
                  videoUrl: 'https://example.com/live-only.mp4',
                  createdAt: 2500,
                ),
              ]),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              blockFilter: blockedAuthors.contains,
              now: () => clock,
            );

            final initial = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              initial.videos.map((v) => v.id),
              equals([
                'relay-blockable',
                'relay-expiring',
                'relay-live-only',
                'api-stable',
              ]),
            );

            // Immediate reopen after blocking an author must drop it.
            blockedAuthors.add('blockable-author');
            final afterBlock = await repo.getNewVideos(limit: 5);
            expect(
              afterBlock.videos.map((v) => v.id),
              equals(['relay-expiring', 'relay-live-only', 'api-stable']),
            );

            // Reopen after NIP-40 expiry drops the expired video.
            clock = clock.add(const Duration(minutes: 3));
            final afterNip40Expiry = await repo.getNewVideos(limit: 5);
            expect(
              afterNip40Expiry.videos.map((v) => v.id),
              equals(['relay-live-only', 'api-stable']),
            );

            // Direct reopen after 11 total minutes expires the live relay-only
            // observation even without any intermediate empty refresh.
            clock = clock.add(const Duration(minutes: 8));
            final afterElevenMinutes = await repo.getNewVideos(limit: 5);
            expect(
              afterElevenMinutes.videos.map((v) => v.id),
              equals(['api-stable']),
            );
          },
        );

        test(
          'a disk-cache fallback does not confirm a new relay discovery',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'from-disk',
                  pubkey: 'relay-author',
                  videoUrl: 'https://example.com/cached.mp4',
                  createdAt: 2500,
                ),
              ]),
            );
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );

            final offline = await repo.getNewVideos(limit: 5);
            expect(offline.videos.map((video) => video.id), ['from-disk']);

            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-video',
                  pubkey: 'api-author',
                  dTag: 'api-video',
                  videoUrl: 'https://example.com/api.mp4',
                  createdAt: 2000,
                ),
              ]),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async =>
                  const QueryResult(events: [], endedBy: QueryEnd.noRelay),
            );
            final online = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(online.videos.map((video) => video.id), ['api-video']);
          },
        );

        test('a relay top-up timeout keeps videos already read', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(limit: 2),
          ).thenAnswer(
            (_) async => _recentPage([
              _createVideoStats(
                id: 'api-video',
                pubkey: 'api-author',
                dTag: 'api-video',
                videoUrl: 'https://example.com/api.mp4',
                createdAt: 2000,
              ),
            ], hasMore: false),
          );
          final newest = _createVideoEvent(
            id: 'relay-newest',
            pubkey: 'relay-author',
            videoUrl: 'https://example.com/relay.mp4',
            createdAt: 2500,
          );
          final secondFresh = _createVideoEvent(
            id: 'relay-second-fresh',
            pubkey: 'relay-author',
            videoUrl: 'https://example.com/relay-second.mp4',
            createdAt: 2600,
          );
          final blocked = _createVideoEvent(
            id: 'relay-blocked',
            pubkey: 'blocked-author',
            videoUrl: 'https://example.com/blocked.mp4',
            createdAt: 2400,
          );
          final pendingTopUp = Completer<QueryResult>();
          var relayCalls = 0;
          when(
            () => mockNostrClient.readEvents(
              any(),
              useCache: false,
              preserveAllPageEvents: true,
            ),
          ).thenAnswer((_) async {
            relayCalls++;
            if (relayCalls == 1) return _completedRelayRead([newest]);
            if (relayCalls == 2) {
              return _completedRelayRead([secondFresh, blocked]);
            }
            return pendingTopUp.future;
          });
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
            recentRelayRefreshTimeout: const Duration(milliseconds: 50),
            blockFilter: (author) => author == 'blocked-author',
          );

          final first = await repo.getNewVideos(limit: 2, skipCache: true);
          expect(first.videos.map((video) => video.id), [
            'relay-newest',
            'api-video',
          ]);

          // Second refresh discovers a distinct video in batch 1 before batch 2
          // times out; both the new batch-1 discovery and the retained video
          // stay visible.
          final second = await repo.getNewVideos(limit: 2, skipCache: true);
          expect(second.videos.map((video) => video.id), [
            'relay-second-fresh',
            'relay-newest',
            'api-video',
          ]);
          expect(relayCalls, 3);

          when(
            () => mockNostrClient.readEvents(
              any(),
              useCache: false,
              preserveAllPageEvents: true,
            ),
          ).thenAnswer((_) async => _completedRelayRead([blocked]));
          final third = await repo.getNewVideos(limit: 2, skipCache: true);
          expect(third.videos.map((video) => video.id), ['api-video']);
        });

        test(
          'suppresses undated or d_tag-less API rows by hidden relay ID and '
          'does not use fallback DateTime.now() as oldestApiPublication',
          () async {
            await HttpOverrides.runZoned(() async {
              var apiPayload = <String, Object?>{};
              final server = await HttpServer.bind(
                InternetAddress.loopbackIPv4,
                0,
              );
              addTearDown(server.close);
              server.listen((request) async {
                final body = request.uri.path.contains('stats')
                    ? <String, Object?>{'stats': <String, Object?>{}}
                    : apiPayload;
                request.response
                  ..statusCode = HttpStatus.ok
                  ..headers.contentType = ContentType.json
                  ..write(jsonEncode(body));
                await request.response.close();
              });

              final realApiClient = FunnelcakeApiClient(
                baseUrl: 'http://${server.address.address}:${server.port}',
              );
              addTearDown(realApiClient.dispose);

              apiPayload = {
                'data': [
                  {
                    'id': 'api-undated-no-dtag',
                    'pubkey': 'author-no-dtag',
                    'kind': 34236,
                    'video_url': 'https://example.com/no-dtag.mp4',
                  },
                  {
                    'id': 'api-undated-with-dtag',
                    'pubkey': 'author-with-dtag',
                    'd_tag': 'shared-undated-d',
                    'kind': 34236,
                    'video_url': 'https://example.com/with-dtag.mp4',
                  },
                ],
                'pagination': {'has_more': false},
              };

              when(
                () => mockNostrClient.readEvents(
                  any(),
                  useCache: false,
                  preserveAllPageEvents: true,
                ),
              ).thenAnswer(
                (_) async => _completedRelayRead([
                  _createVideoEventWithDTag(
                    id: 'api-undated-no-dtag',
                    pubkey: 'author-no-dtag',
                    dTag: 'relay-has-dtag',
                    videoUrl: 'https://example.com/no-dtag.mp4',
                    createdAt: 2500,
                    hasContentWarning: true,
                  ),
                  _createVideoEventWithDTag(
                    id: 'relay-hidden-coord',
                    pubkey: 'author-with-dtag',
                    dTag: 'shared-undated-d',
                    videoUrl: 'https://example.com/with-dtag.mp4',
                    createdAt: 2450,
                    hasContentWarning: true,
                  ),
                  _createVideoEvent(
                    id: 'relay-live-discovery',
                    pubkey: 'author-live',
                    videoUrl: 'https://example.com/live.mp4',
                    createdAt: 2400,
                  ),
                ]),
              );

              final repo = VideosRepository(
                nostrClient: mockNostrClient,
                funnelcakeApiClient: realApiClient,
                inMemoryFeedCache: InMemoryFeedCache(),
                contentFilter: (video) => video.contentWarningLabels.isNotEmpty,
              );

              final refreshed = await repo.getNewVideos(
                limit: 5,
                skipCache: true,
              );
              // Both undated API rows are suppressed by their hidden relay
              // copies (one matched by exact ID despite missing d_tag, one by
              // coordinate despite missing timestamps), and the live relay
              // discovery is not dropped by a synthetic DateTime.now() cutoff.
              expect(
                refreshed.videos.map((v) => v.id),
                equals(['relay-live-discovery']),
              );
            });
          },
        );

        test(
          'preserves all equal-timestamp relay candidates on API outage '
          'fallback in both arrival orders',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

            final newer = _createVideoEvent(
              id: 'relay-newest',
              pubkey: 'author-newest',
              videoUrl: 'https://example.com/newest.mp4',
              createdAt: 2700,
            );
            final tieZVisible = _createVideoEventWithDTag(
              id: 'tie-z-visible',
              pubkey: 'author-tie',
              dTag: 'tie-video',
              videoUrl: 'https://example.com/tie.mp4',
              createdAt: 2650,
            );
            final tieAHidden = _createVideoEventWithDTag(
              id: 'tie-a-hidden',
              pubkey: 'author-tie',
              dTag: 'tie-video',
              videoUrl: 'https://example.com/tie.mp4',
              createdAt: 2650,
              hasContentWarning: true,
            );

            for (final batch in [
              [newer, tieZVisible, tieAHidden],
              [newer, tieAHidden, tieZVisible],
            ]) {
              final relayManager = _MockRelayManager();
              when(
                () => relayManager.connectedRelays,
              ).thenReturn(['wss://relay.example']);
              when(() => relayManager.isRelayAllowed(any())).thenReturn(true);
              when(() => relayManager.diagnosticsSink).thenReturn(null);
              when(relayManager.dispose).thenAnswer((_) async {});
              when(
                relayManager.retryDisconnectedRelays,
              ).thenAnswer((_) async {});

              final nostr = _ScriptedReadsNostr([
                _completedRelayRead(batch),
                _completedRelayRead([]),
              ]);
              final realClient = NostrClient.forTesting(
                nostr: nostr,
                relayManager: relayManager,
              );
              addTearDown(realClient.dispose);

              final repo = VideosRepository(
                nostrClient: realClient,
                funnelcakeApiClient: mockFunnelcakeClient,
                inMemoryFeedCache: InMemoryFeedCache(),
                contentFilter: (video) => video.contentWarningLabels.isNotEmpty,
              );

              final fallback = await repo.getNewVideos(limit: 2);
              expect(
                fallback.videos.map((v) => v.id),
                equals(['relay-newest']),
              );
            }
          },
        );

        test(
          'independently rechecks block, NIP-40 expiry, and retention age '
          'after hydration on both API and Nostr fallback paths',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-stable',
                  pubkey: 'api-author',
                  dTag: 'api-stable',
                  videoUrl: 'https://example.com/stable.mp4',
                  createdAt: 2000,
                ),
              ]),
            );

            var clock = DateTime.utc(2026, 12, 17, 10);
            final blockedAuthors = <String>{};
            final expiresAt =
                clock.add(const Duration(minutes: 2)).millisecondsSinceEpoch ~/
                1000;
            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              relayCall++;
              if (relayCall == 1) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'relay-block-only',
                    pubkey: 'block-only-author',
                    videoUrl: 'https://example.com/b.mp4',
                    createdAt: 2600,
                  ),
                  _createVideoEvent(
                    id: 'relay-nip40-only',
                    pubkey: 'nip40-only-author',
                    videoUrl: 'https://example.com/e.mp4',
                    createdAt: 2550,
                    extraTags: [
                      ['expiration', '$expiresAt'],
                    ],
                  ),
                  _createVideoEvent(
                    id: 'relay-age-only',
                    pubkey: 'age-only-author',
                    videoUrl: 'https://example.com/a.mp4',
                    createdAt: 2500,
                  ),
                ]);
              }
              return _completedRelayRead([]);
            });

            var statsCall = 0;
            Completer<void>? statsStarted;
            Completer<BulkVideoStatsResponse>? statsGate;
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) {
              statsCall++;
              if (statsCall >= 2 && statsGate != null) {
                statsStarted!.complete();
                return statsGate.future;
              }
              return Future.value(const BulkVideoStatsResponse(stats: {}));
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              blockFilter: blockedAuthors.contains,
              now: () => clock,
            );

            // Seed all three relay discoveries at t=0.
            await repo.getNewVideos(limit: 5, skipCache: true);

            // 1. Block only at t=+1m (before NIP-40 expiry and 10m TTL).
            statsStarted = Completer<void>();
            statsGate = Completer<BulkVideoStatsResponse>();
            final blockFuture = repo.getNewVideos(limit: 5, skipCache: true);
            await statsStarted.future;
            blockedAuthors.add('block-only-author');
            clock = clock.add(const Duration(minutes: 1));
            statsGate.complete(const BulkVideoStatsResponse(stats: {}));
            expect(
              (await blockFuture).videos.map((v) => v.id),
              equals(['relay-nip40-only', 'relay-age-only', 'api-stable']),
            );

            // 2. NIP-40 expiry only at t=+3m (before 10m TTL).
            statsStarted = Completer<void>();
            statsGate = Completer<BulkVideoStatsResponse>();
            final nip40Future = repo.getNewVideos(limit: 5, skipCache: true);
            await statsStarted.future;
            clock = clock.add(const Duration(minutes: 2));
            statsGate.complete(const BulkVideoStatsResponse(stats: {}));
            expect(
              (await nip40Future).videos.map((v) => v.id),
              equals(['relay-age-only', 'api-stable']),
            );

            // 3. 10m retention age only at t=+11m.
            statsStarted = Completer<void>();
            statsGate = Completer<BulkVideoStatsResponse>();
            final ageFuture = repo.getNewVideos(limit: 5, skipCache: true);
            await statsStarted.future;
            clock = clock.add(const Duration(minutes: 8));
            statsGate.complete(const BulkVideoStatsResponse(stats: {}));
            expect(
              (await ageFuture).videos.map((v) => v.id),
              equals(['api-stable']),
            );

            // 4. API-failure Nostr fallback also rechecks blocks and NIP-40
            // expiry after bulk stats hydration when API client is available.
            final fallbackExpiresAt =
                clock.add(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
                1000;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenThrow(const FunnelcakeTimeoutException('feed down'));
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'fallback-blocked',
                  pubkey: 'fallback-block-author',
                  videoUrl: 'https://example.com/fb.mp4',
                  createdAt: 2700,
                ),
                _createVideoEvent(
                  id: 'fallback-expired',
                  pubkey: 'fallback-expire-author',
                  videoUrl: 'https://example.com/fe.mp4',
                  createdAt: 2650,
                  extraTags: [
                    ['expiration', '$fallbackExpiresAt'],
                  ],
                ),
                _createVideoEvent(
                  id: 'fallback-kept',
                  pubkey: 'fallback-ok-author',
                  videoUrl: 'https://example.com/fk.mp4',
                  createdAt: 2600,
                ),
              ]),
            );

            statsStarted = Completer<void>();
            statsGate = Completer<BulkVideoStatsResponse>();
            final fallbackFuture = repo.getNewVideos(limit: 5, skipCache: true);
            await statsStarted.future;
            blockedAuthors.add('fallback-block-author');
            clock = clock.add(const Duration(minutes: 2));
            statsGate.complete(const BulkVideoStatsResponse(stats: {}));
            expect(
              (await fallbackFuture).videos.map((v) => v.id),
              equals(['fallback-kept']),
            );
          },
        );

        test(
          'keeps newer cached edit over older relay revision during partial '
          'read without renewing expiry and resolves competing revisions by '
          'revision time',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var apiRows = [
              _createVideoStats(
                id: 'api-older',
                pubkey: 'api-author',
                dTag: 'api-older',
                videoUrl: 'https://example.com/api-older.mp4',
                createdAt: 2000,
                publishedAt: 2000,
              ),
            ];
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer((_) async => _recentPage(apiRows));

            var clock = DateTime.utc(2026, 12, 17, 10);
            var relayResult = _completedRelayRead([
              _createVideoEventWithDTag(
                id: 'edit-v2',
                pubkey: 'editor',
                dTag: 'edited-d',
                videoUrl: 'https://example.com/v2.mp4',
                createdAt: 2700,
                publishedAt: 2500,
              ),
            ]);
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => relayResult);

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) => video.contentWarningLabels.isNotEmpty,
              now: () => clock,
            );

            // Seed v2 (eventCreatedAt=2700, publishedAt=2500) at t=0.
            final seeded = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              seeded.videos.map((v) => v.id),
              equals(['edit-v2', 'api-older']),
            );

            // At t=+4m, a partial relay read returns an OLDER visible revision
            // (v1, eventCreatedAt=2600). v2 must win AND keep its t=0 expiry.
            clock = clock.add(const Duration(minutes: 4));
            relayResult = QueryResult(
              events: [
                _createVideoEventWithDTag(
                  id: 'edit-v1',
                  pubkey: 'editor',
                  dTag: 'edited-d',
                  videoUrl: 'https://example.com/v1.mp4',
                  createdAt: 2600,
                  publishedAt: 2500,
                ),
              ],
              endedBy: QueryEnd.deadline,
              answeredNetworkRelayCount: 1,
            );
            final partialVisible = await repo.getNewVideos(
              limit: 5,
              skipCache: true,
            );
            expect(
              partialVisible.videos.map((v) => v.id),
              equals(['edit-v2', 'api-older']),
            );

            // At t=+5m, a partial relay read returns an OLDER hidden revision
            // (eventCreatedAt=2650). Newer cached v2 still survives.
            clock = clock.add(const Duration(minutes: 1));
            relayResult = QueryResult(
              events: [
                _createVideoEventWithDTag(
                  id: 'edit-v1-hidden',
                  pubkey: 'editor',
                  dTag: 'edited-d',
                  videoUrl: 'https://example.com/v1h.mp4',
                  createdAt: 2650,
                  publishedAt: 2500,
                  hasContentWarning: true,
                ),
              ],
              endedBy: QueryEnd.deadline,
              answeredNetworkRelayCount: 1,
            );
            final partialOldHidden = await repo.getNewVideos(
              limit: 5,
              skipCache: true,
            );
            expect(
              partialOldHidden.videos.map((v) => v.id),
              equals(['edit-v2', 'api-older']),
            );

            // At t=+11m (only 7m after v1 arrived at t=+4m), v2 expires
            // because stale v1 did not renew v2's t=0 observation timestamp.
            clock = clock.add(const Duration(minutes: 6));
            relayResult = _completedRelayRead([]);
            final expired = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(expired.videos.map((v) => v.id), equals(['api-older']));

            // Re-seed v2 and confirm a genuinely newer hidden edit suppresses
            // it even on a partial read.
            relayResult = _completedRelayRead([
              _createVideoEventWithDTag(
                id: 'edit-v2',
                pubkey: 'editor',
                dTag: 'edited-d',
                videoUrl: 'https://example.com/v2.mp4',
                createdAt: 2700,
                publishedAt: 2500,
              ),
            ]);
            await repo.getNewVideos(limit: 5, skipCache: true);
            relayResult = QueryResult(
              events: [
                _createVideoEventWithDTag(
                  id: 'edit-v3-hidden',
                  pubkey: 'editor',
                  dTag: 'edited-d',
                  videoUrl: 'https://example.com/v3h.mp4',
                  createdAt: 2800,
                  publishedAt: 2500,
                  hasContentWarning: true,
                ),
              ],
              endedBy: QueryEnd.deadline,
              answeredNetworkRelayCount: 1,
            );
            final suppressed = await repo.getNewVideos(
              limit: 5,
              skipCache: true,
            );
            expect(suppressed.videos.map((v) => v.id), equals(['api-older']));

            // Competing visible revisions (API vs relay) resolve by revision
            // time (and lower ID on tie) rather than publication time.
            apiRows = [
              _createVideoStats(
                id: 'api-newer-rev',
                pubkey: 'comp-author',
                dTag: 'comp-d',
                videoUrl: 'https://example.com/api-newer.mp4',
                createdAt: 2750,
                publishedAt: 2400,
              ),
              _createVideoStats(
                id: 'tie-a-api',
                pubkey: 'tie-author',
                dTag: 'tie-d',
                videoUrl: 'https://example.com/tie-a.mp4',
                createdAt: 2700,
                publishedAt: 2300,
              ),
            ];
            relayResult = _completedRelayRead([
              _createVideoEventWithDTag(
                id: 'relay-older-rev',
                pubkey: 'comp-author',
                dTag: 'comp-d',
                videoUrl: 'https://example.com/relay-older.mp4',
                createdAt: 2600,
                publishedAt: 2500,
              ),
              _createVideoEventWithDTag(
                id: 'tie-z-relay',
                pubkey: 'tie-author',
                dTag: 'tie-d',
                videoUrl: 'https://example.com/tie-z.mp4',
                createdAt: 2700,
                publishedAt: 2600,
              ),
            ]);
            final resolved = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              resolved.videos.map((v) => v.id),
              equals(['api-newer-rev', 'tie-a-api']),
            );
          },
        );

        test(
          'retries an all-filtered API top-up failure once and falls back to '
          'relays with page-1 exclusions when retry also fails',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 2),
            ).thenAnswer(
              (_) async => _recentPage(
                [
                  _createVideoStats(
                    id: 'api-hidden-p1',
                    pubkey: 'author-hidden',
                    dTag: 'hidden-p1-d',
                    videoUrl: 'https://example.com/hidden.mp4',
                    createdAt: 2500,
                    moderationLabels: const ['nudity'],
                  ),
                  _createVideoStats(
                    id: 'api-hidden-p1-b',
                    pubkey: 'author-hidden-b',
                    dTag: 'hidden-p1-b-d',
                    videoUrl: 'https://example.com/hidden-b.mp4',
                    createdAt: 2490,
                    moderationLabels: const ['nudity'],
                  ),
                ],
                hasMore: true,
                nextCursor: 'p:page-2',
              ),
            );

            // Case 1: transient failure on page 2 recovers on the bounded
            // single retry without touching relays.
            var page2Calls = 0;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 2,
                cursor: 'p:page-2',
              ),
            ).thenAnswer((_) async {
              page2Calls++;
              if (page2Calls == 1) {
                throw const FunnelcakeTimeoutException('transient');
              }
              return _recentPage([
                _createVideoStats(
                  id: 'api-page-2-visible',
                  pubkey: 'author-ok',
                  dTag: 'ok-p2-d',
                  videoUrl: 'https://example.com/ok.mp4',
                  createdAt: 2000,
                ),
              ], hasMore: false);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) => video.moderationLabels.isNotEmpty,
            );

            final recovered = await repo.getNewVideos(limit: 2);
            expect(
              recovered.videos.map((v) => v.id),
              equals(['api-page-2-visible']),
            );
            expect(page2Calls, equals(2));

            // Case 2: persistent page-2 failure after an all-filtered page 1
            // falls back to Nostr relays while keeping page-1 exclusions.
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 2,
                cursor: 'p:page-2',
              ),
            ).thenThrow(const FunnelcakeTimeoutException('persistent'));
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'relay-unlabeled-copy',
                  pubkey: 'author-hidden',
                  dTag: 'hidden-p1-d',
                  videoUrl: 'https://example.com/hidden.mp4',
                  createdAt: 2500,
                ),
                _createVideoEvent(
                  id: 'relay-visible-fallback',
                  pubkey: 'author-relay',
                  videoUrl: 'https://example.com/relay.mp4',
                  createdAt: 2400,
                ),
              ]),
            );

            final fallback = await repo.getNewVideos(limit: 2, skipCache: true);
            expect(
              fallback.videos.map((v) => v.id),
              equals(['relay-visible-fallback']),
            );
          },
        );

        test(
          'starts the 10-minute retention window at relay observation time '
          'rather than after bulk stats hydration',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-stable',
                  pubkey: 'api-author',
                  dTag: 'api-stable',
                  videoUrl: 'https://example.com/stable.mp4',
                  createdAt: 2000,
                ),
              ]),
            );

            var clock = DateTime.utc(2026, 12, 17, 10);
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'relay-live',
                  pubkey: 'relay-author',
                  videoUrl: 'https://example.com/live.mp4',
                  createdAt: 2500,
                ),
              ]),
            );

            final statsStarted = Completer<void>();
            final statsGate = Completer<BulkVideoStatsResponse>();
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) {
              statsStarted.complete();
              return statsGate.future;
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              now: () => clock,
            );

            // Relay observes `relay-live` at t=0, then bulk stats takes 4m.
            final initialFuture = repo.getNewVideos(limit: 5, skipCache: true);
            await statsStarted.future;
            clock = clock.add(const Duration(minutes: 4));
            statsGate.complete(const BulkVideoStatsResponse(stats: {}));
            final initial = await initialFuture;
            expect(
              initial.videos.map((v) => v.id),
              equals(['relay-live', 'api-stable']),
            );

            // 6.5m after hydration finishes (10.5m after relay observation),
            // `relay-live` must already be expired.
            clock = clock.add(const Duration(minutes: 6, seconds: 30));
            final replayed = await repo.getNewVideos(limit: 5);
            expect(replayed.videos.map((v) => v.id), equals(['api-stable']));
          },
        );

        test(
          'suppresses d_tag-less API row via multi-revision relay ID alias, '
          'coalesces exact IDs without duplicate, and preserves API moderation '
          'metadata',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-v1-no-dtag',
                  pubkey: 'author-multi',
                  dTag: '',
                  videoUrl: 'https://example.com/multi.mp4',
                  createdAt: 2400,
                ),
                _createVideoStats(
                  id: 'shared-id-moderated',
                  pubkey: 'author-mod',
                  dTag: '',
                  videoUrl: 'https://example.com/mod.mp4',
                  createdAt: 2300,
                  moderationLabels: const ['graphic'],
                ),
                _createVideoStats(
                  id: 'api-always-visible',
                  pubkey: 'author-safe',
                  dTag: 'safe-d',
                  videoUrl: 'https://example.com/safe.mp4',
                  createdAt: 2200,
                ),
              ]),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                // Both revisions share `multi-d`: v1 matches the d_tag-less
                // API row by ID, and v2 is a newer hidden revision.
                _createVideoEventWithDTag(
                  id: 'api-v1-no-dtag',
                  pubkey: 'author-multi',
                  dTag: 'multi-d',
                  videoUrl: 'https://example.com/multi.mp4',
                  createdAt: 2400,
                ),
                _createVideoEventWithDTag(
                  id: 'relay-v2-hidden',
                  pubkey: 'author-multi',
                  dTag: 'multi-d',
                  videoUrl: 'https://example.com/multi.mp4',
                  createdAt: 2500,
                  hasContentWarning: true,
                ),
                // Exact same ID as `shared-id-moderated` WITH a d_tag and NO
                // server moderation labels: must coalesce into one row and
                // preserve the API copy's moderation labels.
                _createVideoEventWithDTag(
                  id: 'shared-id-moderated',
                  pubkey: 'author-mod',
                  dTag: 'mod-d',
                  videoUrl: 'https://example.com/mod.mp4',
                  createdAt: 2300,
                ),
              ]),
            );

            var hideGraphic = false;
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) =>
                  video.contentWarningLabels.isNotEmpty ||
                  (hideGraphic && video.moderationLabels.contains('graphic')),
            );

            final refreshed = await repo.getNewVideos(
              limit: 5,
              skipCache: true,
            );
            expect(
              refreshed.videos.map((v) => v.id),
              equals(['shared-id-moderated', 'api-always-visible']),
            );
            expect(
              refreshed.videos.first.moderationLabels,
              equals(['graphic']),
            );

            // Turning on the graphic-label preference later must still drop
            // the cached API copy on cache replay because its server labels
            // were preserved.
            hideGraphic = true;
            final replayed = await repo.getNewVideos(limit: 5);
            expect(
              replayed.videos.map((v) => v.id),
              equals(['api-always-visible']),
            );
          },
        );

        test(
          'carries first-page API exclusions across relay fallback pagination '
          'cursors',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 2),
            ).thenAnswer(
              (_) async => _recentPage(
                [
                  _createVideoStats(
                    id: 'api-hidden-1',
                    pubkey: 'author-hidden',
                    dTag: 'hidden-across-pages',
                    videoUrl: 'https://example.com/h1.mp4',
                    createdAt: 2600,
                    moderationLabels: const ['nudity'],
                  ),
                  _createVideoStats(
                    id: 'api-hidden-2',
                    pubkey: 'author-hidden-2',
                    dTag: 'hidden-p1-only',
                    videoUrl: 'https://example.com/h2.mp4',
                    createdAt: 2590,
                    moderationLabels: const ['nudity'],
                  ),
                ],
                hasMore: true,
                nextCursor: 'p:page-2',
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 2,
                cursor: 'p:page-2',
              ),
            ).thenThrow(const FunnelcakeTimeoutException('down'));

            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((invocation) async {
              final until =
                  (invocation.positionalArguments.first as List<Filter>)
                      .single
                      .until;
              if (until == null) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'relay-p1-a',
                    pubkey: 'author-a',
                    videoUrl: 'https://example.com/p1a.mp4',
                    createdAt: 2500,
                  ),
                  _createVideoEvent(
                    id: 'relay-p1-b',
                    pubkey: 'author-b',
                    videoUrl: 'https://example.com/p1b.mp4',
                    createdAt: 2400,
                  ),
                ]);
              }
              return _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'relay-unlabeled-hidden-on-p2',
                  pubkey: 'author-hidden',
                  dTag: 'hidden-across-pages',
                  videoUrl: 'https://example.com/h1.mp4',
                  createdAt: 2350,
                ),
                _createVideoEvent(
                  id: 'relay-p2-visible',
                  pubkey: 'author-c',
                  videoUrl: 'https://example.com/p2.mp4',
                  createdAt: 2300,
                ),
              ]);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) => video.moderationLabels.isNotEmpty,
            );

            final page1 = await repo.getNewVideos(limit: 2, skipCache: true);
            expect(
              page1.videos.map((v) => v.id),
              equals(['relay-p1-a', 'relay-p1-b']),
            );
            expect(page1.paginationCursor, startsWith('relay:2400:'));

            final page2 = await repo.getNewVideos(
              limit: 2,
              cursor: page1.paginationCursor,
            );
            expect(
              page2.videos.map((v) => v.id),
              equals(['relay-p2-visible']),
            );
          },
        );

        test(
          'advances relay pagination only through the covered limit window '
          'when disk cache or slower relays add older rows',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            final requestedUntils = <int?>[];
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((invocation) async {
              final until =
                  (invocation.positionalArguments.first as List<Filter>)
                      .single
                      .until;
              requestedUntils.add(until);
              if (until == null) {
                // Network relay returned 300 & 290; sparse disk cache added
                // 100 and a slower relay added 250 & 200.
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'net-300',
                    pubkey: 'a',
                    videoUrl: 'https://example.com/300.mp4',
                    createdAt: 300,
                  ),
                  _createVideoEvent(
                    id: 'net-290',
                    pubkey: 'a',
                    videoUrl: 'https://example.com/290.mp4',
                    createdAt: 290,
                  ),
                  _createVideoEvent(
                    id: 'slow-250',
                    pubkey: 'b',
                    videoUrl: 'https://example.com/250.mp4',
                    createdAt: 250,
                  ),
                  _createVideoEvent(
                    id: 'slow-200',
                    pubkey: 'b',
                    videoUrl: 'https://example.com/200.mp4',
                    createdAt: 200,
                  ),
                  _createVideoEvent(
                    id: 'disk-100',
                    pubkey: 'c',
                    videoUrl: 'https://example.com/100.mp4',
                    createdAt: 100,
                  ),
                ]);
              }
              if (until == 290) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'net-290',
                    pubkey: 'a',
                    videoUrl: 'https://example.com/290.mp4',
                    createdAt: 290,
                  ),
                  _createVideoEvent(
                    id: 'net-280',
                    pubkey: 'a',
                    videoUrl: 'https://example.com/280.mp4',
                    createdAt: 280,
                  ),
                  _createVideoEvent(
                    id: 'net-270',
                    pubkey: 'a',
                    videoUrl: 'https://example.com/270.mp4',
                    createdAt: 270,
                  ),
                ]);
              }
              return _completedRelayRead([]);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );

            final page1 = await repo.getNewVideos(limit: 2);
            expect(
              page1.videos.map((v) => v.id),
              equals(['net-300', 'net-290']),
            );
            expect(page1.paginationCursor, startsWith('relay:290:'));

            final page2 = await repo.getNewVideos(
              limit: 2,
              cursor: page1.paginationCursor,
            );
            expect(
              page2.videos.map((v) => v.id),
              equals(['net-280', 'net-270']),
            );
            expect(requestedUntils, equals([null, 290]));
          },
        );

        test(
          'keeps retained newer edit out of superseded result when superseded '
          'during bulk stats hydration',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-base',
                  pubkey: 'api-author',
                  dTag: 'api-base',
                  videoUrl: 'https://example.com/base.mp4',
                  createdAt: 2000,
                ),
              ]),
            );

            var relayCall = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              relayCall++;
              if (relayCall == 1) {
                return _completedRelayRead([
                  _createVideoEventWithDTag(
                    id: 'edit-v2',
                    pubkey: 'editor',
                    dTag: 'sup-d',
                    videoUrl: 'https://example.com/v2.mp4',
                    createdAt: 2700,
                    publishedAt: 2500,
                  ),
                ]);
              }
              return QueryResult(
                events: [
                  _createVideoEventWithDTag(
                    id: 'edit-v1',
                    pubkey: 'editor',
                    dTag: 'sup-d',
                    videoUrl: 'https://example.com/v1.mp4',
                    createdAt: 2600,
                    publishedAt: 2500,
                  ),
                ],
                endedBy: QueryEnd.deadline,
                answeredNetworkRelayCount: 1,
              );
            });

            var statsCall = 0;
            final statsStarted = Completer<void>();
            final statsGate = Completer<BulkVideoStatsResponse>();
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) {
              statsCall++;
              if (statsCall == 2) {
                statsStarted.complete();
                return statsGate.future;
              }
              return Future.value(const BulkVideoStatsResponse(stats: {}));
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );

            // Seed cache with edit-v2.
            await repo.getNewVideos(limit: 5, skipCache: true);

            // Refresh 2 retains edit-v2 over partial relay edit-v1, then cache
            // is cleared during hydration. The superseded caller must receive
            // edit-v1 (not hydrated edit-v2).
            final supersededFuture = repo.getNewVideos(
              limit: 5,
              skipCache: true,
            );
            await statsStarted.future;
            repo.clearInMemoryFeedCache();
            statsGate.complete(const BulkVideoStatsResponse(stats: {}));

            final superseded = await supersededFuture;
            expect(
              superseded.videos.map((v) => v.id),
              equals(['edit-v1', 'api-base']),
            );
          },
        );

        test(
          'binds observation times to exact winning event ID and enforces '
          'fallback checks during unavailable-API top-up and 10m hydration',
          () async {
            var clock = DateTime.utc(2026, 12, 17, 10);
            final blockedAuthors = <String>{};
            var apiAvailable = true;
            when(
              () => mockFunnelcakeClient.isAvailable,
            ).thenAnswer((_) => apiAvailable);

            var apiRows = [
              _createVideoStats(
                id: 'api-base',
                pubkey: 'api-author',
                dTag: 'api-base',
                videoUrl: 'https://example.com/base.mp4',
                createdAt: 2000,
              ),
              _createVideoStats(
                id: 'api-old-rev',
                pubkey: 'coord-author',
                dTag: 'shared-obs-d',
                videoUrl: 'https://example.com/old.mp4',
                createdAt: 2100,
                publishedAt: 2100,
              ),
            ];
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer((_) async => _recentPage(apiRows));

            var liveRelayResult = _completedRelayRead([
              _createVideoEventWithDTag(
                id: 'relay-new-rev',
                pubkey: 'coord-author',
                dTag: 'shared-obs-d',
                videoUrl: 'https://example.com/new.mp4',
                createdAt: 2600,
                publishedAt: 2500,
              ),
              _createVideoEventWithDTag(
                id: 'relay-v1-live',
                pubkey: 'disk-author',
                dTag: 'disk-d',
                videoUrl: 'https://example.com/v1.mp4',
                createdAt: 2450,
              ),
            ]);
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => liveRelayResult);

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              blockFilter: blockedAuthors.contains,
              now: () => clock,
            );

            // 1. `relay-new-rev` beats older `api-old-rev` at `shared-obs-d`,
            // yet is NOT exempted from its 10m TTL by `api-old-rev`'s coord.
            final first = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              first.videos.map((v) => v.id),
              equals(['relay-new-rev', 'relay-v1-live', 'api-base']),
            );

            // 2. During an outage, a DIFFERENT disk revision `disk-v2` at
            // `disk-d` must NOT inherit `relay-v1-live`'s live observation time
            // and must NOT be retained when API recovers with empty relays.
            apiAvailable = false;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'disk-v2-unconfirmed',
                  pubkey: 'disk-author',
                  dTag: 'disk-d',
                  videoUrl: 'https://example.com/v2.mp4',
                  createdAt: 2700,
                ),
              ]),
            );
            final offline = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              offline.videos.map((v) => v.id),
              equals(['disk-v2-unconfirmed']),
            );

            apiAvailable = true;
            apiRows = [
              _createVideoStats(
                id: 'api-base',
                pubkey: 'api-author',
                dTag: 'api-base',
                videoUrl: 'https://example.com/base.mp4',
                createdAt: 2000,
              ),
            ];
            liveRelayResult = _completedRelayRead([]);
            final recovered = await repo.getNewVideos(
              limit: 5,
              skipCache: true,
            );
            expect(recovered.videos.map((v) => v.id), equals(['api-base']));

            // 3. Re-seed `relay-new-rev` over `api-old-rev` and verify it
            // expires on cache replay after 11 minutes.
            apiRows = [
              _createVideoStats(
                id: 'api-base',
                pubkey: 'api-author',
                dTag: 'api-base',
                videoUrl: 'https://example.com/base.mp4',
                createdAt: 2000,
              ),
              _createVideoStats(
                id: 'api-old-rev',
                pubkey: 'coord-author',
                dTag: 'shared-obs-d',
                videoUrl: 'https://example.com/old.mp4',
                createdAt: 2100,
                publishedAt: 2100,
              ),
            ];
            liveRelayResult = _completedRelayRead([
              _createVideoEventWithDTag(
                id: 'relay-new-rev',
                pubkey: 'coord-author',
                dTag: 'shared-obs-d',
                videoUrl: 'https://example.com/new.mp4',
                createdAt: 2600,
                publishedAt: 2500,
              ),
            ]);
            await repo.getNewVideos(limit: 5, skipCache: true);
            clock = clock.add(const Duration(minutes: 11));
            expect(
              (await repo.getNewVideos(limit: 5)).videos.map((v) => v.id),
              equals(['api-base']),
            );

            // 4. Fallback hydration crossing 10m drops an aged-out live video,
            // and unavailable-API relay top-up still rechecks mid-flight blocks
            // and NIP-40 expiry before returning.
            liveRelayResult = _completedRelayRead([
              _createVideoEvent(
                id: 'live-aged-in-fallback',
                pubkey: 'aged-author',
                videoUrl: 'https://example.com/aged.mp4',
                createdAt: 2800,
              ),
            ]);
            await repo.getNewVideos(limit: 5, skipCache: true);

            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenThrow(const FunnelcakeTimeoutException('api down'));
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'live-aged-in-fallback',
                  pubkey: 'aged-author',
                  videoUrl: 'https://example.com/aged.mp4',
                  createdAt: 2800,
                ),
              ]),
            );
            final fallbackHydrationGate = Completer<BulkVideoStatsResponse>();
            final fallbackHydrationStarted = Completer<void>();
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) {
              fallbackHydrationStarted.complete();
              return fallbackHydrationGate.future;
            });
            final fallbackFuture = repo.getNewVideos(limit: 5, skipCache: true);
            await fallbackHydrationStarted.future;
            clock = clock.add(const Duration(minutes: 11));
            fallbackHydrationGate.complete(
              const BulkVideoStatsResponse(stats: {}),
            );
            expect((await fallbackFuture).videos, isEmpty);

            // Unavailable API: block + NIP-40 expiry occurring during a
            // two-batch relay top-up are enforced before returning.
            apiAvailable = false;
            final expiresAt =
                clock.add(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
                1000;
            var batch = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              batch++;
              if (batch == 1) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'unavail-blocked',
                    pubkey: 'late-block-author',
                    videoUrl: 'https://example.com/ub.mp4',
                    createdAt: 2900,
                  ),
                  _createVideoEvent(
                    id: 'unavail-expiring',
                    pubkey: 'exp-author',
                    videoUrl: 'https://example.com/ue.mp4',
                    createdAt: 2890,
                    extraTags: [
                      ['expiration', '$expiresAt'],
                    ],
                  ),
                  _createVideoEvent(
                    id: 'unavail-reply',
                    pubkey: 'r-author',
                    videoUrl: 'https://example.com/ur.mp4',
                    createdAt: 2880,
                    extraTags: const [
                      ['E', 'root', '', 'p'],
                      ['K', '34236'],
                      ['P', 'p'],
                      ['e', 'root', '', 'p'],
                      ['k', '34236'],
                      ['p', 'p'],
                    ],
                  ),
                ]);
              }
              blockedAuthors.add('late-block-author');
              clock = clock.add(const Duration(minutes: 2));
              return _completedRelayRead([
                _createVideoEvent(
                  id: 'unavail-kept',
                  pubkey: 'ok-author',
                  videoUrl: 'https://example.com/uk.mp4',
                  createdAt: 2870,
                ),
              ]);
            });
            final unavailResult = await repo.getNewVideos(
              limit: 3,
              skipCache: true,
            );
            expect(
              unavailResult.videos.map((v) => v.id),
              equals(['unavail-kept']),
            );
          },
        );

        test(
          'uses last d-tag coordinate consistently when a relay event carries '
          'multiple d-tags',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-base',
                  pubkey: 'api-author',
                  dTag: 'api-base',
                  videoUrl: 'https://example.com/base.mp4',
                  createdAt: 2000,
                ),
              ]),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'multi-d-event',
                  pubkey: 'multi-d-author',
                  videoUrl: 'https://example.com/md.mp4',
                  createdAt: 2500,
                  extraTags: const [
                    ['d', 'first-d'],
                    ['d', 'second-d'],
                  ],
                ),
                // Also cover a relay event with an empty final d-tag falling
                // back to its lowercased event ID as coordinate key.
                _createVideoEvent(
                  id: 'empty-d-event',
                  pubkey: 'empty-d-author',
                  videoUrl: 'https://example.com/ed.mp4',
                  createdAt: 2450,
                  extraTags: const [
                    ['d', ''],
                  ],
                ),
              ]),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );
            final result = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              result.videos.map((v) => v.id),
              equals(['multi-d-event', 'empty-d-event', 'api-base']),
            );
          },
        );

        test(
          'sorts Latest by source publication time placing undated rows last '
          'and drops older API revisions superseded by backdated newer edits',
          () async {
            await HttpOverrides.runZoned(() async {
              final server = await HttpServer.bind(
                InternetAddress.loopbackIPv4,
                0,
              );
              addTearDown(server.close);
              var serverPayload = <String, Object?>{
                'data': [
                  {
                    'id': 'api-undated',
                    'pubkey': 'author-undated',
                    'd_tag': 'undated-d',
                    'kind': 34236,
                    'video_url': 'https://example.com/undated.mp4',
                  },
                  {
                    'id': 'api-older-dated',
                    'pubkey': 'author-old',
                    'd_tag': 'older-d',
                    'kind': 34236,
                    'created_at': 2000,
                    'published_at': 2000,
                    'video_url': 'https://example.com/older.mp4',
                  },
                ],
              };
              server.listen((request) async {
                final body = request.uri.path.contains('stats')
                    ? <String, Object?>{'stats': <String, Object?>{}}
                    : serverPayload;
                request.response
                  ..statusCode = HttpStatus.ok
                  ..headers.contentType = ContentType.json
                  ..write(jsonEncode(body));
                await request.response.close();
              });

              final realApiClient = FunnelcakeApiClient(
                baseUrl: 'http://${server.address.address}:${server.port}',
              );
              addTearDown(realApiClient.dispose);

              when(
                () => mockNostrClient.readEvents(
                  any(),
                  useCache: false,
                  preserveAllPageEvents: true,
                ),
              ).thenAnswer(
                (_) async => _completedRelayRead([
                  _createVideoEvent(
                    id: 'relay-dated',
                    pubkey: 'author-relay',
                    videoUrl: 'https://example.com/relay.mp4',
                    createdAt: 2500,
                  ),
                  // Newer edit whose published_at moved below
                  // oldestApiPublication (2000): must supersede and drop
                  // `api-stale-edit` instead of leaving the stale API copy.
                  _createVideoEventWithDTag(
                    id: 'relay-backdated-newer-edit',
                    pubkey: 'author-edit',
                    dTag: 'backdated-d',
                    videoUrl: 'https://example.com/new-edit.mp4',
                    createdAt: 2600,
                    publishedAt: 1500,
                  ),
                ]),
              );

              final repo = VideosRepository(
                nostrClient: mockNostrClient,
                funnelcakeApiClient: realApiClient,
                inMemoryFeedCache: InMemoryFeedCache(),
              );

              // Bare-list trimmed merge: dated rows rank ahead of the undated
              // API row so the undated row is trimmed off at limit=2.
              final trimmed = await repo.getNewVideos(
                limit: 2,
                skipCache: true,
              );
              expect(
                trimmed.videos.map((v) => v.id),
                equals(['relay-dated', 'api-older-dated']),
              );

              // Cursor-backed merge with an older API revision superseded by
              // a backdated newer relay edit: stale API copy is dropped and
              // the undated row stays sorted last.
              serverPayload = {
                'data': [
                  {
                    'id': 'api-older-dated',
                    'pubkey': 'author-old',
                    'd_tag': 'older-d',
                    'kind': 34236,
                    'created_at': 2000,
                    'published_at': 2000,
                    'video_url': 'https://example.com/older.mp4',
                  },
                  {
                    'id': 'api-undated',
                    'pubkey': 'author-undated',
                    'd_tag': 'undated-d',
                    'kind': 34236,
                    'video_url': 'https://example.com/undated.mp4',
                  },
                  {
                    'id': 'api-stale-edit',
                    'pubkey': 'author-edit',
                    'd_tag': 'backdated-d',
                    'kind': 34236,
                    'created_at': 2400,
                    'published_at': 2400,
                    'video_url': 'https://example.com/old-edit.mp4',
                  },
                  {
                    'id': 'api-undated-tail',
                    'pubkey': 'author-undated-2',
                    'd_tag': 'undated-tail-d',
                    'kind': 34236,
                    'video_url': 'https://example.com/undated-tail.mp4',
                  },
                ],
                'pagination': {'has_more': false},
              };
              final untrimmed = await repo.getNewVideos(
                limit: 5,
                skipCache: true,
              );
              expect(
                untrimmed.videos.map((v) => v.id),
                equals([
                  'relay-dated',
                  'api-older-dated',
                  'api-undated',
                  'api-undated-tail',
                ]),
              );
            });
          },
        );

        test(
          'retains a newer cached edit over a stale visible API revision on '
          'empty relay refresh without renewing observation time',
          () async {
            var fakeNow = DateTime.utc(2026, 12, 17, 12);
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var apiHidden = false;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'stale-api-rev',
                  pubkey: 'author-a',
                  dTag: 'edit-d',
                  videoUrl: 'https://example.com/old.mp4',
                  createdAt: 2100,
                  rawTags: {
                    'd': 'edit-d',
                    'published_at': '2100',
                    if (apiHidden) 'content-warning': 'hidden',
                  },
                ),
                _createVideoStats(
                  id: 'newer-other-api',
                  pubkey: 'author-b',
                  dTag: 'other-d',
                  videoUrl: 'https://example.com/other.mp4',
                  createdAt: 2600,
                ),
              ]),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

            var liveRelayResult = _completedRelayRead([
              _createVideoEventWithDTag(
                id: 'newer-cached-edit',
                pubkey: 'author-a',
                dTag: 'edit-d',
                videoUrl: 'https://example.com/new.mp4',
                createdAt: 2600,
                publishedAt: 2500,
              ),
            ]);
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => liveRelayResult);

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) =>
                  video.rawTags['content-warning'] == 'hidden',
              now: () => fakeNow,
            );

            final pull1 = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              pull1.videos.map((v) => v.id),
              equals(['newer-other-api', 'newer-cached-edit']),
            );

            // Second pull immediately with same stale visible API row and empty
            // relay must keep the newer cached edit (pub 2500) over stale API
            // (pub 2100) even though newestRawApiPublication is 2600.
            liveRelayResult = _completedRelayRead([]);
            fakeNow = fakeNow.add(const Duration(minutes: 6));
            final pull2 = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              pull2.videos.map((v) => v.id),
              equals(['newer-other-api', 'newer-cached-edit']),
            );

            // After 10 minutes from original observation (no renewal on pull2),
            // the unconfirmed cached edit expires and reverts to API.
            fakeNow = fakeNow.add(const Duration(minutes: 5));
            final pull3 = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              pull3.videos.map((v) => v.id),
              equals(['newer-other-api', 'stale-api-rev']),
            );

            // Re-observe fresh edit, then have API hide that coordinate: hidden
            // API refusal still vetoes retaining the cached edit.
            liveRelayResult = _completedRelayRead([
              _createVideoEventWithDTag(
                id: 'newer-cached-edit',
                pubkey: 'author-a',
                dTag: 'edit-d',
                videoUrl: 'https://example.com/new.mp4',
                createdAt: 2600,
                publishedAt: 2500,
              ),
            ]);
            final pull4 = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              pull4.videos.map((v) => v.id),
              equals(['newer-other-api', 'newer-cached-edit']),
            );
            apiHidden = true;
            liveRelayResult = _completedRelayRead([]);
            final pull5 = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              pull5.videos.map((v) => v.id),
              equals(['newer-other-api']),
            );
          },
        );

        test(
          'records below-floor relay revision aliases without leaking '
          'below-floor visible rows onto page one',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                // Tagless API projection of the older original revision.
                _createVideoStats(
                  id: 'orig-below-floor-id',
                  pubkey: 'author-a',
                  dTag: '',
                  videoUrl: 'https://example.com/orig.mp4',
                  createdAt: 200,
                ),
                _createVideoStats(
                  id: 'api-visible-other',
                  pubkey: 'author-z',
                  dTag: 'other-api',
                  videoUrl: 'https://example.com/other.mp4',
                  createdAt: 150,
                ),
              ]),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

            // limit=2 -> coveredFloor=290. `orig-below-floor-id` sits at 200
            // (below floor), while its hidden newer edit sits at 300. Another
            // visible event sits at 250 (below floor) and must NOT leak onto
            // page 1.
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => QueryResult(
                events: [
                  _createVideoEvent(
                    id: 'hidden-edit-top',
                    pubkey: 'author-a',
                    videoUrl: 'https://example.com/hidden.mp4',
                    createdAt: 300,
                    extraTags: const [
                      ['d', 'shared-d'],
                      ['content-warning', 'nsfw'],
                    ],
                  ),
                  _createVideoEvent(
                    id: 'visible-at-floor',
                    pubkey: 'author-b',
                    videoUrl: 'https://example.com/floor.mp4',
                    createdAt: 290,
                  ),
                  _createVideoEvent(
                    id: 'visible-below-floor',
                    pubkey: 'author-c',
                    videoUrl: 'https://example.com/below.mp4',
                    createdAt: 250,
                  ),
                  _createVideoEventWithDTag(
                    id: 'orig-below-floor-id',
                    pubkey: 'author-a',
                    dTag: 'shared-d',
                    videoUrl: 'https://example.com/orig.mp4',
                    createdAt: 200,
                  ),
                ],
                endedBy: QueryEnd.deadline,
              ),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) =>
                  video.rawTags['content-warning'] == 'nsfw',
            );

            final result = await repo.getNewVideos(limit: 2, skipCache: true);
            expect(
              result.videos.map((v) => v.id),
              equals(['visible-at-floor', 'api-visible-other']),
            );
          },
        );

        test(
          'scopes fallback exclusions and hidden relay winners per window '
          'across interleaved readers and rejects cleared cursors',
          () async {
            var apiUp = true;
            var apiCalls = 0;
            when(() => mockFunnelcakeClient.isAvailable).thenAnswer(
              (_) => apiUp,
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
                cursor: any(named: 'cursor'),
              ),
            ).thenAnswer((_) async {
              apiCalls++;
              if (apiCalls == 1) {
                // Page 1 returns a hidden row with hasMore=true, then top-up
                // fails so Explore falls back to relays carrying the exclusion.
                return RecentVideosResponse(
                  videos: [
                    _createVideoStats(
                      id: 'api-hidden-window',
                      pubkey: 'author-h',
                      dTag: 'hidden-coord',
                      videoUrl: 'https://example.com/h.mp4',
                      createdAt: 3000,
                      rawTags: const {
                        'd': 'hidden-coord',
                        'content-warning': 'nsfw',
                      },
                    ),
                  ],
                  serverItemCount: 2,
                  hasMore: true,
                  nextCursor: 'api-p2',
                );
              }
              if (apiCalls <= 3) {
                throw const FunnelcakeException('top-up down');
              }
              // Interleaved Home revalidation succeeds on API.
              return _recentPage([
                _createVideoStats(
                  id: 'home-revalidated',
                  pubkey: 'author-home',
                  dTag: 'home-d',
                  videoUrl: 'https://example.com/home.mp4',
                  createdAt: 3100,
                ),
              ]);
            });
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((invocation) async {
              final until =
                  (invocation.positionalArguments.first as List<Filter>)
                      .single
                      .until;
              if (until == null) {
                return _completedRelayRead([
                  // Hidden newer edit of `split-coord` on page 1.
                  _createVideoEvent(
                    id: 'split-hidden-new',
                    pubkey: 'author-split',
                    videoUrl: 'https://example.com/s-new.mp4',
                    createdAt: 2500,
                    extraTags: const [
                      ['d', 'split-coord'],
                      ['content-warning', 'nsfw'],
                    ],
                  ),
                  _createVideoEvent(
                    id: 'p1-visible',
                    pubkey: 'author-1',
                    videoUrl: 'https://example.com/1.mp4',
                    createdAt: 2400,
                  ),
                ]);
              }
              if (until == 2400) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'p1-visible',
                    pubkey: 'author-1',
                    videoUrl: 'https://example.com/1.mp4',
                    createdAt: 2400,
                  ),
                  _createVideoEvent(
                    id: 'p1-topup-visible',
                    pubkey: 'author-2',
                    videoUrl: 'https://example.com/2.mp4',
                    createdAt: 2300,
                  ),
                  _createVideoEvent(
                    id: 'p2-trigger',
                    pubkey: 'author-3',
                    videoUrl: 'https://example.com/3.mp4',
                    createdAt: 2200,
                  ),
                ]);
              }
              // Page 2 (`until <= 2200`) returns both the API-hidden coord AND
              // the older visible revision of `split-coord`: both must stay
              // hidden even after Home revalidated in between!
              final page2Pool = [
                _createVideoEvent(
                  id: 'p2-trigger',
                  pubkey: 'author-3',
                  videoUrl: 'https://example.com/3.mp4',
                  createdAt: 2200,
                ),
                _createVideoEventWithDTag(
                  id: 'relay-unlabeled-hidden',
                  pubkey: 'author-h',
                  dTag: 'hidden-coord',
                  videoUrl: 'https://example.com/h.mp4',
                  createdAt: 2150,
                ),
                _createVideoEventWithDTag(
                  id: 'split-visible-old',
                  pubkey: 'author-split',
                  dTag: 'split-coord',
                  videoUrl: 'https://example.com/s-old.mp4',
                  createdAt: 2100,
                ),
                _createVideoEvent(
                  id: 'p2-clean',
                  pubkey: 'author-4',
                  videoUrl: 'https://example.com/4.mp4',
                  createdAt: 2050,
                ),
              ];
              return _completedRelayRead([
                for (final event in page2Pool)
                  if (event.createdAt <= until) event,
              ]);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (video) =>
                  video.rawTags['content-warning'] == 'nsfw',
            );

            final page1 = await repo.getNewVideos(limit: 2);
            expect(
              page1.videos.map((v) => v.id),
              equals(['p1-visible', 'p1-topup-visible', 'p2-trigger']),
            );
            expect(page1.paginationCursor, startsWith('relay:2200:'));

            // Interleaved Home revalidation must NOT clobber page 1's window.
            final home = await repo.getNewVideos(limit: 2, revalidate: true);
            expect(home.videos.map((v) => v.id), equals(['home-revalidated']));

            // Explore page 2 keeps API exclusions and hidden relay winners.
            final page2 = await repo.getNewVideos(
              limit: 2,
              cursor: page1.paginationCursor,
            );
            expect(page2.videos.map((v) => v.id), equals(['p2-clean']));

            // Clearing Latest invalidates stored windows; stale windowed cursor
            // and malformed multi-colon cursors throw FormatException, while a
            // legacy plain `relay:<int>` cursor still parses cleanly.
            repo.clearInMemoryFeedCache(key: 'latest');
            await expectLater(
              repo.getNewVideos(limit: 2, cursor: page1.paginationCursor),
              throwsFormatException,
            );
            await expectLater(
              repo.getNewVideos(limit: 2, cursor: 'relay:2200:w1:extra'),
              throwsFormatException,
            );
            apiUp = false;
            final legacy = await repo.getNewVideos(
              limit: 2,
              cursor: 'relay:2200',
            );
            expect(legacy.videos, isNotEmpty);
          },
        );

        test(
          'preserves retry anchor on incomplete reads, overlaps same-second '
          'boundaries, steps past confirmed or capped boundaries, and bounds '
          'stored pagination windows',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

            // 1. Incomplete network read mixed with disk row preserves retry
            // anchor (`relay:head:...`) instead of advancing past 290 to 99.
            var recovered = false;
            final requestedFilters = <Filter>[];
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((invocation) async {
              final filter =
                  (invocation.positionalArguments.first as List<Filter>).single;
              requestedFilters.add(filter);
              if (!recovered) {
                return QueryResult(
                  events: [
                    _createVideoEvent(
                      id: 'net-300',
                      pubkey: 'a',
                      videoUrl: 'https://example.com/300.mp4',
                      createdAt: 300,
                    ),
                    _createVideoEvent(
                      id: 'disk-100',
                      pubkey: 'd',
                      videoUrl: 'https://example.com/100.mp4',
                      createdAt: 100,
                    ),
                  ],
                  endedBy: QueryEnd.deadline,
                );
              }
              if (filter.until == null) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'net-300',
                    pubkey: 'a',
                    videoUrl: 'https://example.com/300.mp4',
                    createdAt: 300,
                  ),
                  _createVideoEvent(
                    id: 'net-290-a',
                    pubkey: 'a',
                    videoUrl: 'https://example.com/290a.mp4',
                    createdAt: 290,
                  ),
                  _createVideoEvent(
                    id: 'net-290-b',
                    pubkey: 'a',
                    videoUrl: 'https://example.com/290b.mp4',
                    createdAt: 290,
                  ),
                  _createVideoEvent(
                    id: 'net-280',
                    pubkey: 'a',
                    videoUrl: 'https://example.com/280.mp4',
                    createdAt: 280,
                  ),
                ]);
              }
              if (filter.until == 280) {
                // Same-second overlap returns 280 again plus a second 280 row
                // and a 270 row, with confirmed boundary completion.
                return QueryResult(
                  events: [
                    _createVideoEvent(
                      id: 'net-280',
                      pubkey: 'a',
                      videoUrl: 'https://example.com/280.mp4',
                      createdAt: 280,
                    ),
                    _createVideoEvent(
                      id: 'net-280-b',
                      pubkey: 'a',
                      videoUrl: 'https://example.com/280b.mp4',
                      createdAt: 280,
                    ),
                    _createVideoEvent(
                      id: 'net-270',
                      pubkey: 'a',
                      videoUrl: 'https://example.com/270.mp4',
                      createdAt: 270,
                    ),
                  ],
                  endedBy: QueryEnd.complete,
                  answeredNetworkRelayCount: 1,
                  relays: const [
                    QueryRelaySummary(
                      url: 'wss://relay.example',
                      oldestCreatedAt: 270,
                      capped: true,
                      boundaryComplete: true,
                    ),
                    QueryRelaySummary(
                      url: 'wss://relay2.example',
                      oldestCreatedAt: 260,
                      capped: false,
                    ),
                  ],
                );
              }
              if (filter.until == 269) {
                // Boundary confirmed at 269 via boundaryComplete: advances to
                // 268 cleanly without looping.
                return QueryResult(
                  events: [
                    _createVideoEvent(
                      id: 'cap-269-a',
                      pubkey: 'a',
                      videoUrl: 'https://example.com/269a.mp4',
                      createdAt: 269,
                    ),
                    _createVideoEvent(
                      id: 'cap-269-b',
                      pubkey: 'a',
                      videoUrl: 'https://example.com/269b.mp4',
                      createdAt: 269,
                    ),
                  ],
                  endedBy: QueryEnd.complete,
                  answeredNetworkRelayCount: 1,
                  hasCapEvidence: true,
                );
              }
              return _completedRelayRead([]);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );

            final partial = await repo.getNewVideos(limit: 2);
            expect(
              partial.videos.map((v) => v.id),
              equals(['net-300', 'disk-100']),
            );
            expect(partial.hasMore, isTrue);
            expect(partial.paginationCursor, startsWith('relay:head:'));

            recovered = true;
            final retried = await repo.getNewVideos(
              limit: 2,
              cursor: partial.paginationCursor,
            );
            expect(
              retried.videos.map((v) => v.id),
              equals(['net-290-a', 'net-290-b', 'net-280']),
            );
            expect(retried.paginationCursor, startsWith('relay:280:'));
            expect(requestedFilters[1].until, isNull);
            expect(requestedFilters[1].limit, equals(4));

            // Boundary-confirmed page steps directly to 269 without overlap.
            final page3 = await repo.getNewVideos(
              limit: 2,
              cursor: retried.paginationCursor,
            );
            expect(
              page3.videos.map((v) => v.id),
              equals(['net-280-b', 'net-270']),
            );
            expect(page3.paginationCursor, startsWith('relay:269:'));

            // Opening > 16 windows evicts the oldest window cleanly.
            final firstCursor = partial.paginationCursor!;
            for (var i = 0; i < 17; i++) {
              await repo.getNewVideos(limit: 2, skipCache: true);
            }
            await expectLater(
              repo.getNewVideos(limit: 2, cursor: firstCursor),
              throwsFormatException,
            );

            // Second batch returning zero new rows at an unconfirmed saturated
            // boundary stops with a retryable stall anchor instead of silently
            // skipping unread events in that second.
            var stuckCalls = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((invocation) async {
              stuckCalls++;
              return QueryResult(
                events: [
                  _createVideoEvent(
                    id: 'blocked-260-a',
                    pubkey: 'blocked-author',
                    videoUrl: 'https://example.com/260a.mp4',
                    createdAt: 260,
                  ),
                  _createVideoEvent(
                    id: 'blocked-260-b',
                    pubkey: 'blocked-author',
                    videoUrl: 'https://example.com/260b.mp4',
                    createdAt: 260,
                  ),
                ],
                endedBy: QueryEnd.complete,
                answeredNetworkRelayCount: 1,
                hasCapEvidence: true,
              );
            });
            final repoWithBlock = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              blockFilter: (pubkey) => pubkey == 'blocked-author',
            );
            final stalled = await repoWithBlock.getNewVideos(limit: 2);
            expect(stalled.videos, isEmpty);
            expect(stalled.hasMore, isTrue);
            expect(stalled.paginationCursor, startsWith('relay:260:'));
            expect(stuckCalls, equals(2));
            await expectLater(
              repoWithBlock.getNewVideos(
                limit: 2,
                cursor: stalled.paginationCursor,
              ),
              throwsA(
                isA<FunnelcakeException>().having(
                  (e) => e.toString(),
                  'message',
                  contains('Relay pagination stalled'),
                ),
              ),
            );
            expect(stuckCalls, equals(3));
          },
        );

        test(
          'rechecks blocks, deletions, and content preferences after an empty '
          'or nonempty relay fallback top-up wait',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            final blockedPubkeys = <String>{};
            final deletedIds = <String>{};
            var hideTagged = false;

            final emptyTopUpCompleter = Completer<QueryResult>();
            var callCount = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) {
              callCount++;
              if (callCount == 1) {
                return Future.value(
                  _completedRelayRead([
                    _createVideoEvent(
                      id: 'to-be-blocked',
                      pubkey: 'author-block',
                      videoUrl: 'https://example.com/b.mp4',
                      createdAt: 300,
                    ),
                    _createVideoEvent(
                      id: 'to-be-deleted',
                      pubkey: 'author-del',
                      videoUrl: 'https://example.com/d.mp4',
                      createdAt: 290,
                    ),
                    _createVideoEvent(
                      id: 'to-be-filtered',
                      pubkey: 'author-cf',
                      videoUrl: 'https://example.com/cf.mp4',
                      createdAt: 280,
                      extraTags: const [
                        ['t', 'flagged'],
                      ],
                    ),
                    _createVideoEvent(
                      id: 'survivor',
                      pubkey: 'author-ok',
                      videoUrl: 'https://example.com/ok.mp4',
                      createdAt: 270,
                    ),
                  ]),
                );
              }
              return emptyTopUpCompleter.future;
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              blockFilter: blockedPubkeys.contains,
              deletedFilter: (video) => deletedIds.contains(video.id),
              contentFilter: (video) =>
                  hideTagged && video.hashtags.contains('flagged'),
            );

            // Request limit=4 with 4 events -> batch 1 has 4 events; to force
            // an empty top-up batch, request limit=5 with 4 events? Wait:
            // use hasCapEvidence so batch 2 runs and returns empty!
            callCount = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) {
              callCount++;
              if (callCount == 1) {
                return Future.value(
                  QueryResult(
                    events: [
                      _createVideoEvent(
                        id: 'to-be-blocked',
                        pubkey: 'author-block',
                        videoUrl: 'https://example.com/b.mp4',
                        createdAt: 300,
                      ),
                      _createVideoEvent(
                        id: 'to-be-deleted',
                        pubkey: 'author-del',
                        videoUrl: 'https://example.com/d.mp4',
                        createdAt: 290,
                      ),
                      _createVideoEvent(
                        id: 'to-be-filtered',
                        pubkey: 'author-cf',
                        videoUrl: 'https://example.com/cf.mp4',
                        createdAt: 280,
                        extraTags: const [
                          ['t', 'flagged'],
                        ],
                      ),
                      _createVideoEvent(
                        id: 'survivor',
                        pubkey: 'author-ok',
                        videoUrl: 'https://example.com/ok.mp4',
                        createdAt: 270,
                      ),
                    ],
                    endedBy: QueryEnd.complete,
                    answeredNetworkRelayCount: 1,
                    hasCapEvidence: true,
                  ),
                );
              }
              return emptyTopUpCompleter.future;
            });

            final pending = repo.getNewVideos(limit: 5);
            await Future<void>.delayed(Duration.zero);
            blockedPubkeys.add('author-block');
            deletedIds.add('to-be-deleted');
            hideTagged = true;
            emptyTopUpCompleter.complete(_completedRelayRead([]));

            final result = await pending;
            expect(result.videos.map((v) => v.id), equals(['survivor']));
            final cached = await repo.getNewVideos(limit: 5);
            expect(cached.videos.map((v) => v.id), equals(['survivor']));
          },
        );

        test(
          'preserves relay NIP-40 expiration alongside API moderation labels '
          'on exact-ID merge across hydration and cache replay',
          () async {
            var fakeNow = DateTime.fromMillisecondsSinceEpoch(
              1000 * 1000,
              isUtc: true,
            );
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'exact-expiring-id',
                  pubkey: 'author-a',
                  dTag: 'exp-d',
                  videoUrl: 'https://example.com/exp.mp4',
                  createdAt: 900,
                  moderationLabels: const ['nudity'],
                ),
                _createVideoStats(
                  id: 'non-expiring-id',
                  pubkey: 'author-b',
                  dTag: 'stay-d',
                  videoUrl: 'https://example.com/stay.mp4',
                  createdAt: 800,
                ),
              ]),
            );

            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'exact-expiring-id',
                  pubkey: 'author-a',
                  videoUrl: 'https://example.com/exp.mp4',
                  createdAt: 900,
                  extraTags: const [
                    ['d', 'exp-d'],
                    ['expiration', '1050'],
                  ],
                ),
              ]),
            );

            // Wait 1: survives hydration with both moderationLabels and
            // expirationTimestamp intact, then expires before cache replay.
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              now: () => fakeNow,
            );

            final live = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              live.videos.map((v) => v.id),
              equals(['exact-expiring-id', 'non-expiring-id']),
            );
            expect(live.videos.first.moderationLabels, equals(['nudity']));
            expect(live.videos.first.expirationTimestamp, equals(1050));

            fakeNow = DateTime.fromMillisecondsSinceEpoch(
              1060 * 1000,
              isUtc: true,
            );
            final replayed = await repo.getNewVideos(limit: 5);
            expect(
              replayed.videos.map((v) => v.id),
              equals(['non-expiring-id']),
            );

            // Wait 2: expires while bulk-stats hydration is pending.
            fakeNow = DateTime.fromMillisecondsSinceEpoch(
              1000 * 1000,
              isUtc: true,
            );
            final hydrationCompleter = Completer<BulkVideoStatsResponse>();
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) => hydrationCompleter.future);

            final pending = repo.getNewVideos(limit: 5, skipCache: true);
            await Future<void>.delayed(Duration.zero);
            fakeNow = DateTime.fromMillisecondsSinceEpoch(
              1060 * 1000,
              isUtc: true,
            );
            hydrationCompleter.complete(
              const BulkVideoStatsResponse(stats: {}),
            );
            final hydratedResult = await pending;
            expect(
              hydratedResult.videos.map((v) => v.id),
              equals(['non-expiring-id']),
            );
          },
        );

        test(
          'keeps expired relay observation dropped across repeated disk-only '
          'fallback reads until confirmed by a fresh network read',
          () async {
            var fakeNow = DateTime.utc(2026, 12, 17, 12);
            var apiUp = true;
            when(() => mockFunnelcakeClient.isAvailable).thenAnswer(
              (_) => apiUp,
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-base',
                  pubkey: 'author-api',
                  dTag: 'api-d',
                  videoUrl: 'https://example.com/api.mp4',
                  createdAt: 1000,
                ),
              ]),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

            final freshRelayEvent = _createVideoEvent(
              id: 'relay-expiring-obs',
              pubkey: 'author-r',
              videoUrl: 'https://example.com/r.mp4',
              createdAt: 2000,
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([freshRelayEvent]));
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => QueryResult(
                events: [freshRelayEvent],
                endedBy: QueryEnd.noRelay,
              ),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              now: () => fakeNow,
            );

            // Minute 0: live network refresh observes `relay-expiring-obs`.
            final initial = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              initial.videos.map((v) => v.id),
              equals(['relay-expiring-obs', 'api-base']),
            );

            // Minute 11 & Minute 12: two successive offline disk-only fallback
            // reads must BOTH reject the expired observation.
            apiUp = false;
            fakeNow = fakeNow.add(const Duration(minutes: 11));
            final offline1 = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(offline1.videos, isEmpty);

            fakeNow = fakeNow.add(const Duration(minutes: 1));
            final offline2 = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(offline2.videos, isEmpty);

            // Minute 13: fresh live network refresh (`useCache: false`) renews
            // the observation so the row is accepted again.
            apiUp = true;
            fakeNow = fakeNow.add(const Duration(minutes: 1));
            final renewed = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              renewed.videos.map((v) => v.id),
              equals(['relay-expiring-obs', 'api-base']),
            );

            // Recording > 500 live relay observations bounds map size cleanly.
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                for (var i = 0; i < 502; i++)
                  _createVideoEvent(
                    id: 'obs-$i',
                    pubkey: 'author-$i',
                    videoUrl: 'https://example.com/$i.mp4',
                    createdAt: 3000 + i,
                  ),
              ]),
            );
            final bounded = await repo.getNewVideos(
              limit: 600,
              skipCache: true,
            );
            expect(bounded.videos.length, greaterThan(500));
          },
        );

        test(
          'clears d-tag coordinate on a final valueless d tag and orders '
          'API-only Latest pages by source publication time',
          () async {
            await HttpOverrides.runZoned(() async {
              final server = await HttpServer.bind(
                InternetAddress.loopbackIPv4,
                0,
              );
              addTearDown(server.close);
              server.listen((request) async {
                final body = request.uri.path.contains('stats')
                    ? <String, Object?>{'stats': <String, Object?>{}}
                    : <String, Object?>{
                        'data': [
                          {
                            'id': 'api-undated-only',
                            'pubkey': 'author-u',
                            'd_tag': 'u-d',
                            'kind': 34236,
                            'video_url': 'https://example.com/u.mp4',
                          },
                          {
                            'id': 'api-dated-only',
                            'pubkey': 'author-d',
                            'd_tag': 'd-d',
                            'kind': 34236,
                            'created_at': 2000,
                            'published_at': 2000,
                            'video_url': 'https://example.com/d.mp4',
                          },
                        ],
                        'pagination': {'has_more': false},
                      };
                request.response
                  ..statusCode = HttpStatus.ok
                  ..headers.contentType = ContentType.json
                  ..write(jsonEncode(body));
                await request.response.close();
              });

              final realApiClient = FunnelcakeApiClient(
                baseUrl: 'http://${server.address.address}:${server.port}',
              );
              addTearDown(realApiClient.dispose);

              // Empty relay refresh + non-skipCache API-only read must both
              // place the undated API row after the dated API row.
              when(
                () => mockNostrClient.readEvents(
                  any(),
                  useCache: false,
                  preserveAllPageEvents: true,
                ),
              ).thenAnswer((_) async => _completedRelayRead([]));

              final repo = VideosRepository(
                nostrClient: mockNostrClient,
                funnelcakeApiClient: realApiClient,
                inMemoryFeedCache: InMemoryFeedCache(),
              );

              final apiOnly = await repo.getNewVideos(limit: 5);
              expect(
                apiOnly.videos.map((v) => v.id),
                equals(['api-dated-only', 'api-undated-only']),
              );

              final emptyRelayRefresh = await repo.getNewVideos(
                limit: 5,
                skipCache: true,
              );
              expect(
                emptyRelayRefresh.videos.map((v) => v.id),
                equals(['api-dated-only', 'api-undated-only']),
              );

              // A final one-element `['d']` clears the earlier `['d', 'd-d']`
              // tag, matching VideoEvent.fromNostrEvent so it does not collide
              // with `api-dated-only`'s coordinate.
              when(
                () => mockNostrClient.readEvents(
                  any(),
                  useCache: false,
                  preserveAllPageEvents: true,
                ),
              ).thenAnswer(
                (_) async => _completedRelayRead([
                  _createVideoEvent(
                    id: 'cleared-d-relay',
                    pubkey: 'author-d',
                    videoUrl: 'https://example.com/cleared.mp4',
                    createdAt: 2500,
                    extraTags: const [
                      ['d', 'd-d'],
                      ['d'],
                    ],
                  ),
                ]),
              );
              final withClearedD = await repo.getNewVideos(
                limit: 5,
                skipCache: true,
              );
              expect(
                withClearedD.videos.map((v) => v.id),
                equals([
                  'cleared-d-relay',
                  'api-dated-only',
                  'api-undated-only',
                ]),
              );
            });
          },
        );

        test(
          'throws retryable error on stalled relay continuation and preserves '
          'retry anchor on empty deadline top-up',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

            // 1. Repeated identical deadline response on continuation throws
            // FunnelcakeException so callers keep their cursor without looping.
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => QueryResult(
                events: [
                  _createVideoEvent(
                    id: 'stalled-300',
                    pubkey: 'author-s',
                    videoUrl: 'https://example.com/s.mp4',
                    createdAt: 300,
                  ),
                ],
                endedBy: QueryEnd.deadline,
              ),
            );
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );
            final page1 = await repo.getNewVideos(limit: 2);
            expect(page1.videos.map((v) => v.id), equals(['stalled-300']));
            expect(page1.hasMore, isTrue);
            expect(page1.paginationCursor, startsWith('relay:head:'));

            await expectLater(
              repo.getNewVideos(limit: 2, cursor: page1.paginationCursor),
              throwsA(isA<FunnelcakeException>()),
            );

            // 2. Batch 1 returns one visible + one filtered row, then batch 2
            // at the overlap returns an empty deadline: must preserve the
            // overlap retry anchor (`hasMore: true`).
            var batchCalls = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              batchCalls++;
              if (batchCalls == 1) {
                return _completedRelayRead([
                  _createVideoEvent(
                    id: 'vis-300',
                    pubkey: 'author-ok',
                    videoUrl: 'https://example.com/ok.mp4',
                    createdAt: 300,
                  ),
                  _createVideoEvent(
                    id: 'filtered-290',
                    pubkey: 'author-blocked',
                    videoUrl: 'https://example.com/blocked.mp4',
                    createdAt: 290,
                  ),
                ]);
              }
              return const QueryResult(events: [], endedBy: QueryEnd.deadline);
            });
            final repoWithBlock = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              blockFilter: (pubkey) => pubkey == 'author-blocked',
            );
            final partial = await repoWithBlock.getNewVideos(limit: 2);
            expect(partial.videos.map((v) => v.id), equals(['vis-300']));
            expect(partial.hasMore, isTrue);
            expect(partial.paginationCursor, startsWith('relay:290:'));
          },
        );

        test(
          'preserves strongest hidden revision across multiple retries '
          'including equal-timestamp ties',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            var step = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              step++;
              if (step == 1) {
                return QueryResult(
                  events: [
                    _createVideoEvent(
                      id: 'aaaa-hidden-300',
                      pubkey: 'author-a',
                      videoUrl: 'https://example.com/h300.mp4',
                      createdAt: 300,
                      extraTags: const [
                        ['d', 'retry-coord'],
                        ['content-warning', 'nsfw'],
                      ],
                    ),
                    _createVideoEvent(
                      id: 'p1-other',
                      pubkey: 'author-b',
                      videoUrl: 'https://example.com/p1.mp4',
                      createdAt: 295,
                    ),
                  ],
                  endedBy: QueryEnd.deadline,
                );
              }
              if (step == 2) {
                // Losing older revision (100) AND losing equal-second tie
                // (`zzzz` > `aaaa`) must NOT overwrite the 300 winner.
                return QueryResult(
                  events: [
                    _createVideoEventWithDTag(
                      id: 'zzzz-tie-300',
                      pubkey: 'author-a',
                      dTag: 'retry-coord',
                      videoUrl: 'https://example.com/tie.mp4',
                      createdAt: 300,
                    ),
                    _createVideoEventWithDTag(
                      id: 'old-100',
                      pubkey: 'author-a',
                      dTag: 'retry-coord',
                      videoUrl: 'https://example.com/100.mp4',
                      createdAt: 100,
                    ),
                    _createVideoEvent(
                      id: 'p2-other',
                      pubkey: 'author-c',
                      videoUrl: 'https://example.com/p2.mp4',
                      createdAt: 250,
                    ),
                  ],
                  endedBy: QueryEnd.deadline,
                );
              }
              return _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'mid-200',
                  pubkey: 'author-a',
                  dTag: 'retry-coord',
                  videoUrl: 'https://example.com/200.mp4',
                  createdAt: 200,
                ),
                _createVideoEvent(
                  id: 'p3-other',
                  pubkey: 'author-d',
                  videoUrl: 'https://example.com/p3.mp4',
                  createdAt: 150,
                ),
              ]);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              contentFilter: (video) =>
                  video.rawTags['content-warning'] == 'nsfw',
            );
            final r1 = await repo.getNewVideos(limit: 2);
            expect(r1.videos.map((v) => v.id), equals(['p1-other']));
            final r2 = await repo.getNewVideos(
              limit: 2,
              cursor: r1.paginationCursor,
            );
            expect(r2.videos.map((v) => v.id), equals(['p2-other']));
            final r3 = await repo.getNewVideos(
              limit: 2,
              cursor: r2.paginationCursor,
            );
            expect(r3.videos.map((v) => v.id), equals(['p3-other']));
          },
        );

        test(
          'bounds display and cursor advancement by the newest unconfirmed '
          'capped relay floor when disk cache adds older rows',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            final requestedUntils = <int?>[];
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((invocation) async {
              final until =
                  (invocation.positionalArguments.first as List<Filter>)
                      .single
                      .until;
              requestedUntils.add(until);
              if (until == null) {
                return QueryResult(
                  events: [
                    _createVideoEvent(
                      id: 'cap-300',
                      pubkey: 'a',
                      videoUrl: 'https://example.com/300.mp4',
                      createdAt: 300,
                    ),
                    _createVideoEvent(
                      id: 'cap-290',
                      pubkey: 'a',
                      videoUrl: 'https://example.com/290.mp4',
                      createdAt: 290,
                    ),
                    _createVideoEvent(
                      id: 'slow-285',
                      pubkey: 'b',
                      videoUrl: 'https://example.com/285.mp4',
                      createdAt: 285,
                    ),
                    _createVideoEvent(
                      id: 'disk-100',
                      pubkey: 'd',
                      videoUrl: 'https://example.com/100.mp4',
                      createdAt: 100,
                    ),
                  ],
                  endedBy: QueryEnd.complete,
                  answeredNetworkRelayCount: 2,
                  relays: const [
                    QueryRelaySummary(
                      url: 'wss://relay-a.example',
                      oldestCreatedAt: 285,
                      capped: true,
                    ),
                    QueryRelaySummary(
                      url: 'wss://relay-b.example',
                      oldestCreatedAt: 290,
                      capped: true,
                    ),
                  ],
                );
              }
              return _completedRelayRead([
                _createVideoEvent(
                  id: 'cap-290',
                  pubkey: 'a',
                  videoUrl: 'https://example.com/290.mp4',
                  createdAt: 290,
                ),
                _createVideoEvent(
                  id: 'cap-280',
                  pubkey: 'a',
                  videoUrl: 'https://example.com/280.mp4',
                  createdAt: 280,
                ),
              ]);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );
            final page1 = await repo.getNewVideos(limit: 3);
            expect(
              page1.videos.map((v) => v.id),
              equals(['cap-300', 'cap-290']),
            );
            expect(page1.paginationCursor, startsWith('relay:290:'));
            final page2 = await repo.getNewVideos(
              limit: 3,
              cursor: page1.paginationCursor,
            );
            expect(page2.videos.map((v) => v.id), equals(['cap-280']));
            expect(requestedUntils, equals([null, 290]));

            // A misbehaving relay ignoring `until` and returning only already-
            // seen events newer than `cursor` stops cleanly instead of looping.
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'ignored-until-500',
                  pubkey: 'blocked-author',
                  videoUrl: 'https://example.com/500.mp4',
                  createdAt: 500,
                ),
                _createVideoEvent(
                  id: 'ignored-until-490',
                  pubkey: 'blocked-author',
                  videoUrl: 'https://example.com/490.mp4',
                  createdAt: 490,
                ),
              ]),
            );
            final blockedRepo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              blockFilter: (pubkey) => pubkey == 'blocked-author',
            );
            final stopped = await blockedRepo.getNewVideos(limit: 2);
            expect(stopped.videos, isEmpty);
            expect(stopped.hasMore, isFalse);
          },
        );

        test(
          'carries learned NIP-40 expiration into subsequent empty-relay '
          'refreshes without losing API moderation labels',
          () async {
            var fakeNow = DateTime.fromMillisecondsSinceEpoch(
              1000 * 1000,
              isUtc: true,
            );
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'exp-across-refreshes',
                  pubkey: 'author-e',
                  dTag: 'exp-ref-d',
                  videoUrl: 'https://example.com/e.mp4',
                  createdAt: 900,
                  moderationLabels: const ['graphic'],
                ),
                _createVideoStats(
                  id: 'durable-api-row',
                  pubkey: 'author-ok',
                  dTag: 'ok-d',
                  videoUrl: 'https://example.com/ok.mp4',
                  createdAt: 800,
                ),
              ]),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

            var relayResult = _completedRelayRead([
              _createVideoEvent(
                id: 'exp-across-refreshes',
                pubkey: 'author-e',
                videoUrl: 'https://example.com/e.mp4',
                createdAt: 900,
                extraTags: const [
                  ['d', 'exp-ref-d'],
                  ['expiration', '1050'],
                ],
              ),
            ]);
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => relayResult);

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              now: () => fakeNow,
            );

            final t1000 = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(
              t1000.videos.map((v) => v.id),
              equals(['exp-across-refreshes', 'durable-api-row']),
            );
            expect(t1000.videos.first.moderationLabels, equals(['graphic']));

            // At t=1060, an empty relay refresh with the same API row lacking
            // `expiration` must still drop the expired video!
            relayResult = _completedRelayRead([]);
            fakeNow = DateTime.fromMillisecondsSinceEpoch(
              1060 * 1000,
              isUtc: true,
            );
            final t1060 = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(t1060.videos.map((v) => v.id), equals(['durable-api-row']));
          },
        );

        test(
          'pins cached first-page relay window across 16+ continuations and '
          'prevents cleared continuations from storing successor windows',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            var counter = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((invocation) async {
              final until =
                  (invocation.positionalArguments.first as List<Filter>)
                      .single
                      .until;
              final base = until ?? 5000;
              counter++;
              return _completedRelayRead([
                _createVideoEvent(
                  id: 'pin-a-$counter',
                  pubkey: 'author-a',
                  videoUrl: 'https://example.com/a$counter.mp4',
                  createdAt: base,
                ),
                _createVideoEvent(
                  id: 'pin-b-$counter',
                  pubkey: 'author-b',
                  videoUrl: 'https://example.com/b$counter.mp4',
                  createdAt: base - 10,
                ),
                _createVideoEvent(
                  id: 'pin-c-$counter',
                  pubkey: 'author-c',
                  videoUrl: 'https://example.com/c$counter.mp4',
                  createdAt: base - 20,
                ),
              ]);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );
            final firstPage = await repo.getNewVideos(limit: 2);
            var cursor = firstPage.paginationCursor!;
            for (var i = 0; i < 18; i++) {
              final next = await repo.getNewVideos(limit: 2, cursor: cursor);
              cursor = next.paginationCursor!;
            }
            // Reopening Latest replays cached page 1 whose window stayed
            // pinned and can still paginate cleanly.
            final reopened = await repo.getNewVideos(limit: 2);
            expect(
              reopened.paginationCursor,
              equals(firstPage.paginationCursor),
            );
            final fromReopened = await repo.getNewVideos(
              limit: 2,
              cursor: reopened.paginationCursor,
            );
            expect(fromReopened.videos, isNotEmpty);

            // Clearing Latest while a continuation is pending prevents storing
            // a successor cursor.
            final pendingCompleter = Completer<QueryResult>();
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) => pendingCompleter.future);
            final pendingCont = repo.getNewVideos(
              limit: 2,
              cursor: fromReopened.paginationCursor,
            );
            await Future<void>.delayed(Duration.zero);
            repo.clearInMemoryFeedCache(key: 'latest');
            pendingCompleter.complete(
              _completedRelayRead([
                _createVideoEvent(
                  id: 'after-clear-1',
                  pubkey: 'author-x',
                  videoUrl: 'https://example.com/x1.mp4',
                  createdAt: 4000,
                ),
                _createVideoEvent(
                  id: 'after-clear-2',
                  pubkey: 'author-y',
                  videoUrl: 'https://example.com/x2.mp4',
                  createdAt: 3990,
                ),
              ]),
            );
            final clearedResult = await pendingCont;
            expect(clearedResult.paginationCursor, isNull);
            expect(clearedResult.hasMore, isFalse);
          },
        );

        test(
          'applies 10-minute expiry only to unconfirmed relay rows, never '
          'API-confirmed rows, and protects cached relay rows from eviction',
          () async {
            var fakeNow = DateTime.utc(2026, 12, 17, 12);
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'api-and-relay-900',
                  pubkey: 'author-1',
                  dTag: 'd-900',
                  videoUrl: 'https://example.com/900.mp4',
                  createdAt: 900,
                ),
                _createVideoStats(
                  id: 'api-only-800',
                  pubkey: 'author-2',
                  dTag: 'd-800',
                  videoUrl: 'https://example.com/800.mp4',
                  createdAt: 800,
                ),
              ]),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

            // Relay returns API-confirmed `900` plus 502 unconfirmed rows.
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'api-and-relay-900',
                  pubkey: 'author-1',
                  videoUrl: 'https://example.com/900.mp4',
                  createdAt: 900,
                  extraTags: const [
                    ['d', 'd-900'],
                  ],
                ),
                for (var i = 0; i < 502; i++)
                  _createVideoEvent(
                    id: 'unconfirmed-$i',
                    pubkey: 'author-u-$i',
                    videoUrl: 'https://example.com/u$i.mp4',
                    createdAt: 2000 + i,
                  ),
              ]),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              now: () => fakeNow,
            );

            final loaded = await repo.getNewVideos(limit: 600, skipCache: true);
            expect(loaded.videos.length, equals(504));

            // Replay after 11 minutes: ALL 502 unconfirmed rows expire (none
            // escaped via map eviction), while BOTH API-confirmed rows (900 &
            // 800) survive!
            fakeNow = fakeNow.add(const Duration(minutes: 11));
            final replayed = await repo.getNewVideos(limit: 600);
            expect(
              replayed.videos.map((v) => v.id),
              equals(['api-and-relay-900', 'api-only-800']),
            );

            // Subsequent small refresh evicts stale non-cached observation
            // entries above the 500 cap cleanly.
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([]));
            final afterTrim = await repo.getNewVideos(
              limit: 10,
              skipCache: true,
            );
            expect(
              afterTrim.videos.map((v) => v.id),
              equals(['api-and-relay-900', 'api-only-800']),
            );
          },
        );

        test(
          'stalled relay continuation preserves newly observed hidden '
          'revisions in the existing window before throwing',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            final hiddenEdit = _createVideoEventWithDTag(
              id: 'edit-hidden-300',
              pubkey: 'author-shared',
              dTag: 'shared-coord',
              videoUrl: 'https://example.com/300.mp4',
              createdAt: 300,
              hasContentWarning: true,
            );
            final olderVisible = _createVideoEventWithDTag(
              id: 'edit-older-200',
              pubkey: 'author-shared',
              dTag: 'shared-coord',
              videoUrl: 'https://example.com/200.mp4',
              createdAt: 200,
            );
            final reads = [
              QueryResult(
                events: [
                  _createVideoEvent(
                    id: 'head-310',
                    pubkey: 'author-head',
                    videoUrl: 'https://example.com/310.mp4',
                    createdAt: 310,
                  ),
                ],
                endedBy: QueryEnd.deadline,
              ),
              QueryResult(
                events: [hiddenEdit],
                endedBy: QueryEnd.deadline,
              ),
              _completedRelayRead([
                olderVisible,
                _createVideoEvent(
                  id: 'tail-100',
                  pubkey: 'author-tail',
                  videoUrl: 'https://example.com/100.mp4',
                  createdAt: 100,
                ),
              ]),
            ];
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => reads.removeAt(0));

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (v) =>
                  v.rawTags['content-warning'] == 'adult content',
            );

            final first = await repo.getNewVideos(limit: 2);
            expect(first.videos.map((v) => v.id), equals(['head-310']));
            expect(first.paginationCursor, isNotNull);

            await expectLater(
              repo.getNewVideos(limit: 2, cursor: first.paginationCursor),
              throwsA(
                isA<FunnelcakeException>().having(
                  (e) => e.toString(),
                  'message',
                  contains('Relay pagination stalled'),
                ),
              ),
            );

            final retry = await repo.getNewVideos(
              limit: 2,
              cursor: first.paginationCursor,
            );
            expect(retry.videos.map((v) => v.id), equals(['tail-100']));
          },
        );

        test(
          'capped network matches filtered before merge use cappedFloor '
          'without failing when batchEvents is empty',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            var calls = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => ++calls == 1
                  ? QueryResult(
                      events: [
                        _createVideoEvent(
                          id: 'sparse-disk-100',
                          pubkey: 'author-disk',
                          videoUrl: 'https://example.com/100.mp4',
                          createdAt: 100,
                        ),
                      ],
                      endedBy: QueryEnd.complete,
                      answeredNetworkRelayCount: 1,
                      hasCapEvidence: true,
                      relays: const [
                        QueryRelaySummary(
                          url: 'wss://relay.example',
                          oldestCreatedAt: 290,
                          capped: true,
                        ),
                      ],
                    )
                  : _completedRelayRead([
                      _createVideoEvent(
                        id: 'recovered-280',
                        pubkey: 'author-280',
                        videoUrl: 'https://example.com/280.mp4',
                        createdAt: 280,
                      ),
                    ]),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );
            final result = await repo.getNewVideos(limit: 2);
            expect(result.videos.map((v) => v.id), contains('recovered-280'));
          },
        );

        test(
          'NIP-40 expiration learned later from an interleaved relay read '
          'applies on cached Latest replay',
          () async {
            var fakeNow = DateTime.utc(2026, 12, 17, 12);
            var apiAvailable = false;
            when(
              () => mockFunnelcakeClient.isAvailable,
            ).thenAnswer((_) => apiAvailable);
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => QueryResult(
                events: [
                  _createVideoEvent(
                    id: 'older-head-310',
                    pubkey: 'author-310',
                    videoUrl: 'https://example.com/310.mp4',
                    createdAt: 310,
                  ),
                ],
                endedBy: QueryEnd.deadline,
              ),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              now: () => fakeNow,
            );

            final olderWindow = await repo.getNewVideos(limit: 5);
            expect(olderWindow.paginationCursor, isNotNull);

            apiAvailable = true;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'api-expiring-300',
                    pubkey: 'author-300',
                    dTag: 'd-300',
                    videoUrl: 'https://example.com/300.mp4',
                    createdAt: 300,
                  ),
                  _createVideoStats(
                    id: 'api-valid-200',
                    pubkey: 'author-200',
                    dTag: 'd-200',
                    videoUrl: 'https://example.com/200.mp4',
                    createdAt: 200,
                  ),
                ],
                serverItemCount: 2,
                hasMore: false,
              ),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([]));

            final initial = await repo.getNewVideos(limit: 5, revalidate: true);
            expect(
              initial.videos.map((v) => v.id),
              equals(['api-expiring-300', 'api-valid-200']),
            );

            apiAvailable = false;
            final expiresAt = fakeNow.millisecondsSinceEpoch ~/ 1000 + 1;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'api-expiring-300',
                  pubkey: 'author-300',
                  videoUrl: 'https://example.com/300.mp4',
                  createdAt: 300,
                  extraTags: [
                    ['expiration', '$expiresAt'],
                  ],
                ),
              ]),
            );
            final interleaved = await repo.getNewVideos(
              limit: 5,
              cursor: olderWindow.paginationCursor,
            );
            expect(
              interleaved.videos.single.expirationTimestamp,
              equals(expiresAt),
            );

            fakeNow = fakeNow.add(const Duration(seconds: 10));
            final replayed = await repo.getNewVideos(limit: 5);
            expect(
              replayed.videos.map((v) => v.id),
              equals(['api-valid-200']),
            );
          },
        );

        test(
          'API confirmation on a continuation page retires relay observation '
          'expiry for cached page-1 replay',
          () async {
            var fakeNow = DateTime.utc(2026, 12, 17, 12);
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 1),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'api-p1-200',
                    pubkey: 'author-200',
                    dTag: 'd-200',
                    videoUrl: 'https://example.com/200.mp4',
                    createdAt: 200,
                  ),
                ],
                serverItemCount: 1,
                hasMore: true,
                nextCursor: 'p:next',
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 1,
                cursor: 'p:next',
              ),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'relay-then-api-201',
                    pubkey: 'author-201',
                    dTag: 'd-201',
                    videoUrl: 'https://example.com/201.mp4',
                    createdAt: 200,
                  ),
                ],
                serverItemCount: 1,
                hasMore: false,
              ),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEvent(
                  id: 'relay-then-api-201',
                  pubkey: 'author-201',
                  videoUrl: 'https://example.com/201.mp4',
                  createdAt: 200,
                ),
              ]),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              now: () => fakeNow,
            );

            final first = await repo.getNewVideos(limit: 1, skipCache: true);
            expect(
              first.videos.map((v) => v.id),
              containsAll(['api-p1-200', 'relay-then-api-201']),
            );

            final second = await repo.getNewVideos(
              limit: 1,
              cursor: first.paginationCursor,
            );
            expect(
              second.videos.map((v) => v.id),
              equals(['relay-then-api-201']),
            );

            fakeNow = fakeNow.add(const Duration(minutes: 11));
            final replayed = await repo.getNewVideos(limit: 1);
            expect(
              replayed.videos.map((v) => v.id),
              contains('relay-then-api-201'),
            );
          },
        );

        test(
          'expired relay observations above 500 cap stay rejected across '
          'repeated offline disk-only reads',
          () async {
            var fakeNow = DateTime.utc(2026, 12, 17, 12);
            var apiAvailable = true;
            when(
              () => mockFunnelcakeClient.isAvailable,
            ).thenAnswer((_) => apiAvailable);
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
            final events = [
              for (var i = 1000; i < 1502; i++)
                _createVideoEvent(
                  id: 'obs-overflow-$i',
                  pubkey: 'author-$i',
                  videoUrl: 'https://example.com/$i.mp4',
                  createdAt: i,
                ),
            ];
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 600),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'api-base-100',
                    pubkey: 'author-100',
                    dTag: 'd-100',
                    videoUrl: 'https://example.com/100.mp4',
                    createdAt: 100,
                  ),
                ],
                serverItemCount: 1,
                hasMore: false,
              ),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead(events));
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => QueryResult(
                events: events,
                endedBy: QueryEnd.noRelay,
              ),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              now: () => fakeNow,
            );

            final first = await repo.getNewVideos(limit: 600, skipCache: true);
            expect(first.videos.length, equals(503));

            apiAvailable = false;
            fakeNow = fakeNow.add(const Duration(minutes: 11));
            final offline1 = await repo.getNewVideos(
              limit: 600,
              skipCache: true,
            );
            final offline2 = await repo.getNewVideos(
              limit: 600,
              skipCache: true,
            );
            expect(offline1.videos, isEmpty);
            expect(offline2.videos, isEmpty);
          },
        );

        test(
          'capped crowded second with >50 additional rows delivers every '
          'event across widened pages without dropping the tail',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            final events = [
              for (var i = 1; i <= 101; i++)
                _createVideoEvent(
                  id: i.toRadixString(16).padLeft(64, '0'),
                  pubkey: i.toRadixString(16).padLeft(64, '0'),
                  videoUrl: 'https://example.com/crowded-$i.mp4',
                  createdAt: 300,
                ),
              _createVideoEvent(
                id: 200.toRadixString(16).padLeft(64, '0'),
                pubkey: 200.toRadixString(16).padLeft(64, '0'),
                videoUrl: 'https://example.com/200.mp4',
                createdAt: 200,
              ),
            ];
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((invocation) async {
              final filter =
                  (invocation.positionalArguments.first as List<Filter>).single;
              final matches = events.where(filter.checkEvent).toList();
              final returned = matches.take(filter.limit!).toList();
              if (returned.length < filter.limit!) {
                return _completedRelayRead(returned);
              }
              return QueryResult(
                events: returned,
                endedBy: QueryEnd.complete,
                answeredNetworkRelayCount: 1,
                hasCapEvidence: true,
                relays: [
                  QueryRelaySummary(
                    url: 'wss://relay.example',
                    oldestCreatedAt: returned.last.createdAt,
                    capped: true,
                  ),
                ],
              );
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );

            final first = await repo.getNewVideos(limit: 50);
            final second = await repo.getNewVideos(
              limit: 50,
              cursor: first.paginationCursor,
            );
            final third = await repo.getNewVideos(
              limit: 50,
              cursor: second.paginationCursor,
            );
            expect(first.videos.length, equals(50));
            expect(second.videos.length, equals(50));
            expect(third.videos.map((v) => v.createdAt), equals([300, 200]));
          },
        );

        test(
          'hidden API continuation removes refused cached copy and never '
          'retires its relay observation',
          () async {
            var fakeNow = DateTime.utc(2026, 12, 17);
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 1),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'api-base-200',
                    pubkey: 'author-200',
                    dTag: 'base-d',
                    videoUrl: 'https://example.com/200.mp4',
                    createdAt: 200,
                  ),
                ],
                serverItemCount: 1,
                hasMore: true,
                nextCursor: 'p:2',
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 1,
                cursor: 'p:2',
              ),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'api-hidden-201',
                    pubkey: 'author-201',
                    dTag: 'hidden-d',
                    videoUrl: 'https://example.com/201.mp4',
                    createdAt: 200,
                    moderationLabels: const ['graphic'],
                  ),
                ],
                serverItemCount: 1,
                hasMore: false,
              ),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'api-hidden-201',
                  pubkey: 'author-201',
                  dTag: 'hidden-d',
                  videoUrl: 'https://example.com/201.mp4',
                  createdAt: 200,
                ),
              ]),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              now: () => fakeNow,
              contentFilter: (v) =>
                  v.moderationLabels.isNotEmpty ||
                  v.contentWarningLabels.isNotEmpty,
            );

            final first = await repo.getNewVideos(limit: 1, skipCache: true);
            expect(first.videos.length, equals(2));

            final next = await repo.getNewVideos(
              limit: 1,
              cursor: first.paginationCursor,
            );
            expect(next.videos, isEmpty);

            // Refused copy is removed immediately AND stays absent past 10m.
            fakeNow = fakeNow.add(const Duration(minutes: 11));
            final replay = await repo.getNewVideos(limit: 1);
            expect(replay.videos.map((v) => v.id), equals(['api-base-200']));
          },
        );

        test(
          'API continuation rejects older revisions superseded by hidden relay '
          'edits observed on refresh and bounds stored cursor revisions',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
            var pageCursorIndex = 0;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 1),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'api-base-200',
                    pubkey: 'author-base',
                    dTag: 'base',
                    videoUrl: 'https://example.com/base.mp4',
                    createdAt: 200,
                  ),
                ],
                serverItemCount: 1,
                hasMore: true,
                nextCursor: 'p:${++pageCursorIndex}',
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 1,
                cursor: 'p:1',
              ),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'older-visible-100',
                    pubkey: 'author-shared',
                    dTag: 'shared-x',
                    videoUrl: 'https://example.com/100.mp4',
                    createdAt: 100,
                  ),
                ],
                serverItemCount: 1,
                hasMore: false,
              ),
            );
            final hiddenEdit = _createVideoEventWithDTag(
              id: 'newer-hidden-300',
              pubkey: 'author-shared',
              dTag: 'shared-x',
              videoUrl: 'https://example.com/300.mp4',
              createdAt: 300,
              publishedAt: 100,
              hasContentWarning: true,
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => QueryResult(
                events: [hiddenEdit],
                endedBy: QueryEnd.complete,
                answeredNetworkRelayCount: 1,
                confirmedExhaustive: true,
              ),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (v) => v.contentWarningLabels.isNotEmpty,
            );

            final first = await repo.getNewVideos(limit: 1, skipCache: true);
            expect(first.videos.map((v) => v.id), equals(['api-base-200']));

            final next = await repo.getNewVideos(
              limit: 1,
              cursor: first.paginationCursor,
            );
            expect(next.videos, isEmpty);

            // Eviction beyond 16 stored API cursor windows runs cleanly.
            for (var i = 0; i < 18; i++) {
              await repo.getNewVideos(limit: 1, skipCache: true);
            }
          },
        );

        test(
          'concurrent stalled continuations preserve the strongest hidden edit '
          'and invalidate older visible cached heads on replay',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            final slow = Completer<QueryResult>();
            final started = Completer<void>();
            var call = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              switch (++call) {
                case 1:
                  return QueryResult(
                    events: [
                      _createVideoEventWithDTag(
                        id: 'v-head-200',
                        pubkey: 'author-shared',
                        dTag: 'shared-coord',
                        videoUrl: 'https://example.com/200.mp4',
                        createdAt: 200,
                      ),
                    ],
                    endedBy: QueryEnd.deadline,
                  );
                case 2:
                  started.complete();
                  return slow.future;
                case 3:
                  return QueryResult(
                    events: [
                      _createVideoEventWithDTag(
                        id: 'v-hidden-300',
                        pubkey: 'author-shared',
                        dTag: 'shared-coord',
                        videoUrl: 'https://example.com/300.mp4',
                        createdAt: 300,
                        hasContentWarning: true,
                      ),
                    ],
                    endedBy: QueryEnd.deadline,
                  );
                default:
                  return _completedRelayRead([
                    _createVideoEventWithDTag(
                      id: 'v-mid-250',
                      pubkey: 'author-shared',
                      dTag: 'shared-coord',
                      videoUrl: 'https://example.com/250.mp4',
                      createdAt: 250,
                    ),
                    _createVideoEventWithDTag(
                      id: 'v-tail-100',
                      pubkey: 'author-tail',
                      dTag: 'tail-d',
                      videoUrl: 'https://example.com/100.mp4',
                      createdAt: 100,
                    ),
                  ]);
              }
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (v) => v.contentWarningLabels.isNotEmpty,
            );

            final first = await repo.getNewVideos(limit: 5);
            expect(first.videos.single.id, equals('v-head-200'));

            Future<HomeFeedResult> loadMore() =>
                repo.getNewVideos(limit: 5, cursor: first.paginationCursor);

            final pending = expectLater(
              loadMore(),
              throwsA(isA<FunnelcakeException>()),
            );
            await started.future;
            await expectLater(
              loadMore(),
              throwsA(isA<FunnelcakeException>()),
            );
            slow.complete(
              QueryResult(
                events: [
                  _createVideoEventWithDTag(
                    id: 'v-older-210',
                    pubkey: 'author-shared',
                    dTag: 'shared-coord',
                    videoUrl: 'https://example.com/210.mp4',
                    createdAt: 210,
                    hasContentWarning: true,
                  ),
                ],
                endedBy: QueryEnd.deadline,
              ),
            );
            await pending;

            // Slower stall (210) must NOT downgrade newer hidden edit (300):
            // retry skips 250 and returns only tail-100.
            final retry = await loadMore();
            expect(retry.videos.map((v) => v.id), equals(['v-tail-100']));

            // Reopening cached Latest drops superseded head-200 instead of
            // replaying it from cache.
            final reopened = await repo.getNewVideos(limit: 5);
            expect(
              reopened.videos.map((v) => v.id),
              isNot(contains('v-head-200')),
            );
          },
        );

        test(
          'empty capped network read advances using cappedFloor and keeps a '
          'retry anchor if floor makes no progress',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            var call = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              call++;
              if (call == 1) {
                return const QueryResult(
                  events: [],
                  endedBy: QueryEnd.complete,
                  answeredNetworkRelayCount: 1,
                  hasCapEvidence: true,
                  relays: [
                    QueryRelaySummary(
                      url: 'wss://relay.example',
                      oldestCreatedAt: 290,
                      capped: true,
                    ),
                  ],
                );
              }
              return _completedRelayRead([
                _createVideoEvent(
                  id: 'after-empty-cap-280',
                  pubkey: 'author-280',
                  videoUrl: 'https://example.com/280.mp4',
                  createdAt: 280,
                ),
              ]);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );
            final recovered = await repo.getNewVideos(limit: 2);
            expect(
              recovered.videos.map((v) => v.id),
              equals(['after-empty-cap-280']),
            );

            // When empty capped floor makes zero progress (290 >= 290), stop
            // without looping and preserve the retry anchor.
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => const QueryResult(
                events: [],
                endedBy: QueryEnd.complete,
                answeredNetworkRelayCount: 1,
                hasCapEvidence: true,
                relays: [
                  QueryRelaySummary(
                    url: 'wss://relay.example',
                    oldestCreatedAt: 290,
                    capped: true,
                  ),
                ],
              ),
            );
            final stalledEmpty = await repo.getNewVideos(
              limit: 2,
              skipCache: true,
            );
            expect(stalledEmpty.videos, isEmpty);
            expect(stalledEmpty.hasMore, isTrue);
            expect(stalledEmpty.paginationCursor, startsWith('relay:290:'));
          },
        );

        test(
          'visible newer relay edit survives a superseded playable API row on '
          'page two without marking the coordinate refused',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 1),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'api-base-200',
                    pubkey: 'author-base',
                    dTag: 'unrelated',
                    videoUrl: 'https://example.com/base.mp4',
                    createdAt: 200,
                    publishedAt: 200,
                  ),
                ],
                serverItemCount: 1,
                hasMore: true,
                nextCursor: 'p2',
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 1,
                cursor: 'p2',
              ),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'old-api-rev',
                    pubkey: 'author-shared',
                    dTag: 'coord',
                    videoUrl: 'https://example.com/old.mp4',
                    createdAt: 200,
                    publishedAt: 200,
                  ),
                ],
                serverItemCount: 1,
                hasMore: false,
              ),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'new-relay-rev',
                  pubkey: 'author-shared',
                  dTag: 'coord',
                  videoUrl: 'https://example.com/new.mp4',
                  createdAt: 300,
                  publishedAt: 200,
                ),
              ]),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );
            final first = await repo.getNewVideos(limit: 1, skipCache: true);
            expect(first.videos.map((v) => v.id), contains('new-relay-rev'));

            final next = await repo.getNewVideos(
              limit: 1,
              cursor: first.paginationCursor,
            );
            expect(next.videos, isEmpty);
            expect(next.removedKeys, isEmpty);

            final replay = await repo.getNewVideos(limit: 1);
            expect(replay.videos.map((v) => v.id), contains('new-relay-rev'));
          },
        );

        test(
          'stale first-page refresh cannot strip newer API moderation metadata '
          'from the cached head',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
            final begun = Completer<void>();
            final slow = Completer<QueryResult>();
            var apiCalls = 0;
            var relayCalls = 0;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 5),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'post-shared',
                    pubkey: 'author-shared',
                    dTag: 'coord',
                    videoUrl: 'https://example.com/post.mp4',
                    createdAt: 200,
                    moderationLabels: ++apiCalls == 1
                        ? const []
                        : const ['warn'],
                  ),
                ],
                serverItemCount: 1,
                hasMore: false,
              ),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              if (++relayCalls == 1) {
                begun.complete();
                return slow.future;
              }
              return _completedRelayRead([]);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );
            final stale = repo.getNewVideos(limit: 5, skipCache: true);
            await begun.future;
            final fresh = await repo.getNewVideos(limit: 5, skipCache: true);
            expect(fresh.videos.single.moderationLabels, contains('warn'));

            slow.complete(_completedRelayRead([]));
            await stale;

            final replayed = await repo.getNewVideos(limit: 5);
            expect(replayed.videos.single.moderationLabels, contains('warn'));
          },
        );

        test(
          'concurrent successful relay continuation rechecks shared window '
          'winners after hydration even on a terminal page',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            final begun = Completer<void>();
            final slow = Completer<QueryResult>();
            var calls = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async {
              switch (++calls) {
                case 1:
                  return QueryResult(
                    events: [
                      _createVideoEvent(
                        id: 'head-400',
                        pubkey: 'author-head',
                        videoUrl: 'https://example.com/400.mp4',
                        createdAt: 400,
                      ),
                    ],
                    endedBy: QueryEnd.deadline,
                  );
                case 2:
                  begun.complete();
                  return slow.future;
                default:
                  return QueryResult(
                    events: [
                      _createVideoEventWithDTag(
                        id: 'hidden-300',
                        pubkey: 'author-shared',
                        dTag: 'coord',
                        videoUrl: 'https://example.com/300.mp4',
                        createdAt: 300,
                        hasContentWarning: true,
                      ),
                    ],
                    endedBy: QueryEnd.deadline,
                  );
              }
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (v) => v.contentWarningLabels.isNotEmpty,
            );
            final first = await repo.getNewVideos(limit: 5);
            final slowPage = repo.getNewVideos(
              limit: 5,
              cursor: first.paginationCursor,
            );
            await begun.future;
            await expectLater(
              repo.getNewVideos(limit: 5, cursor: first.paginationCursor),
              throwsA(isA<FunnelcakeException>()),
            );
            slow.complete(
              _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'old-250',
                  pubkey: 'author-shared',
                  dTag: 'coord',
                  videoUrl: 'https://example.com/250.mp4',
                  createdAt: 250,
                ),
                _createVideoEvent(
                  id: 'tail-100',
                  pubkey: 'author-tail',
                  videoUrl: 'https://example.com/100.mp4',
                  createdAt: 100,
                ),
              ]),
            );
            final result = await slowPage;
            expect(result.videos.map((v) => v.id), equals(['tail-100']));
          },
        );

        test(
          'cached API cursor stays pinned across >16 continuations so '
          'reopening Latest still suppresses superseded revisions',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 1,
                cursor: any(named: 'cursor'),
              ),
            ).thenAnswer((invocation) async {
              final token = invocation.namedArguments[#cursor] as String?;
              final index = token == null ? 0 : int.parse(token.substring(1));
              return RecentVideosResponse(
                videos: [
                  if (index == 1)
                    _createVideoStats(
                      id: 'old-superseded',
                      pubkey: 'author-shared',
                      dTag: 'coord',
                      videoUrl: 'https://example.com/old.mp4',
                      createdAt: 200,
                      publishedAt: 199,
                    )
                  else
                    _createVideoStats(
                      id: 'base-$index',
                      pubkey: 'author-$index',
                      dTag: 'other-$index',
                      videoUrl: 'https://example.com/$index.mp4',
                      createdAt: 200 - index,
                      publishedAt: 200 - index,
                    ),
                ],
                serverItemCount: 1,
                hasMore: true,
                nextCursor: 'p${index + 1}',
              );
            });
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => QueryResult(
                events: [
                  _createVideoEventWithDTag(
                    id: 'hidden-300',
                    pubkey: 'author-shared',
                    dTag: 'coord',
                    videoUrl: 'https://example.com/300.mp4',
                    createdAt: 300,
                    publishedAt: 200,
                    hasContentWarning: true,
                  ),
                ],
                endedBy: QueryEnd.deadline,
              ),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (v) => v.contentWarningLabels.isNotEmpty,
            );
            final first = await repo.getNewVideos(limit: 1, skipCache: true);
            var cursor = first.paginationCursor;
            for (var i = 0; i < 16; i++) {
              final page = await repo.getNewVideos(limit: 1, cursor: cursor);
              expect(
                page.videos.map((v) => v.id),
                isNot(contains('old-superseded')),
              );
              cursor = page.paginationCursor;
            }
            final cached = await repo.getNewVideos(limit: 1);
            expect(cached.paginationCursor, equals(first.paginationCursor));
            final second = await repo.getNewVideos(
              limit: 1,
              cursor: cached.paginationCursor,
            );
            expect(
              second.videos.map((v) => v.id),
              isNot(contains('old-superseded')),
            );
          },
        );

        test(
          'incomplete empty capped read keeps retry anchor instead of '
          'advancing past a silent relay',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            var calls = 0;
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((invocation) async {
              final filter =
                  (invocation.positionalArguments.first as List<Filter>).single;
              if (++calls == 1) {
                return const QueryResult(
                  events: [],
                  endedBy: QueryEnd.deadline,
                  answeredNetworkRelayCount: 1,
                  unansweredRelayCount: 1,
                  hasCapEvidence: true,
                  relays: [
                    QueryRelaySummary(
                      url: 'wss://relay.example',
                      oldestCreatedAt: 290,
                      capped: true,
                    ),
                  ],
                );
              }
              return _completedRelayRead([
                if (filter.until == null || filter.until! >= 300)
                  _createVideoEventWithDTag(
                    id: 'missed-silent-300',
                    pubkey: 'author-silent',
                    dTag: 'coord',
                    videoUrl: 'https://example.com/300.mp4',
                    createdAt: 300,
                  ),
                _createVideoEvent(
                  id: 'tail-280',
                  pubkey: 'author-tail',
                  videoUrl: 'https://example.com/280.mp4',
                  createdAt: 280,
                ),
              ]);
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
            );
            final first = await repo.getNewVideos(limit: 5);
            final videos = [
              ...first.videos,
              if (first.hasMore == true)
                ...(await repo.getNewVideos(
                  limit: 5,
                  cursor: first.paginationCursor,
                )).videos,
            ];
            expect(videos.map((v) => v.id), contains('missed-silent-300'));
          },
        );

        test(
          'API refusal arising during bulk-stats hydration prunes cached '
          'unlabeled relay copy and does not retire observation',
          () async {
            var hide = false;
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 1),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'api-base-200',
                    pubkey: 'author-base',
                    dTag: 'unrelated',
                    videoUrl: 'https://example.com/base.mp4',
                    createdAt: 200,
                  ),
                ],
                serverItemCount: 1,
                hasMore: true,
                nextCursor: 'p2',
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 1,
                cursor: 'p2',
              ),
            ).thenAnswer(
              (_) async => RecentVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'shared-300',
                    pubkey: 'author-shared',
                    dTag: 'coord',
                    videoUrl: 'https://example.com/300.mp4',
                    createdAt: 300,
                    moderationLabels: const ['graphic'],
                  ),
                ],
                serverItemCount: 1,
                hasMore: false,
              ),
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer(
              (_) async => _completedRelayRead([
                _createVideoEventWithDTag(
                  id: 'shared-300',
                  pubkey: 'author-shared',
                  dTag: 'coord',
                  videoUrl: 'https://example.com/300.mp4',
                  createdAt: 300,
                ),
              ]),
            );
            var statsCalls = 0;
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenAnswer((_) async {
              if (++statsCalls == 2) hide = true;
              return const BulkVideoStatsResponse(stats: {});
            });

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              inMemoryFeedCache: InMemoryFeedCache(),
              contentFilter: (v) =>
                  hide && v.moderationLabels.contains('graphic'),
            );
            final first = await repo.getNewVideos(limit: 1, skipCache: true);
            expect(first.videos.map((v) => v.id), contains('shared-300'));

            final next = await repo.getNewVideos(
              limit: 1,
              cursor: first.paginationCursor,
            );
            expect(hide, isTrue);
            expect(next.videos, isEmpty);
            expect(next.removedKeys, contains('shared-300'));

            final replay = await repo.getNewVideos(limit: 1);
            expect(
              replay.videos.map((v) => v.id),
              isNot(contains('shared-300')),
            );
          },
        );

        test(
          'getNewCreatorVideos still propagates FunnelcakeException on '
          'top-up failure',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var calls = 0;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                cursor: any(named: 'cursor'),
                newCreatorsOnly: true,
              ),
            ).thenAnswer((_) async {
              calls++;
              if (calls == 1) {
                return RecentVideosResponse(
                  videos: [
                    _createVideoStats(
                      id: 'nc-1',
                      pubkey: 'author-nc',
                      dTag: 'nc-d',
                      videoUrl: 'https://example.com/nc1.mp4',
                      createdAt: 1000,
                    ),
                  ],
                  serverItemCount: 2,
                  hasMore: true,
                  nextCursor: 'nc-p2',
                );
              }
              throw const FunnelcakeException('top-up failed');
            });
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );
            await expectLater(
              repo.getNewCreatorVideos(limit: 2),
              throwsA(isA<FunnelcakeException>()),
            );
          },
        );

        test('passes limit and before to Funnelcake API', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => _recentPage([
              _createVideoStats(
                id: 'event-1',
                pubkey: 'pubkey-1',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/video.mp4',
              ),
            ]),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getNewVideos(limit: 10, until: 1704067200);

          verify(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: 10,
              before: 1704067200,
            ),
          ).called(1);
        });

        test(
          'paginates API pages with the opaque publication cursor',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            final requestedCursors = <String?>[];
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((invocation) async {
              return _recentPage([
                _createVideoStats(
                  id: 'edited-old-reply',
                  pubkey: 'test-pubkey',
                  dTag: 'edited-old-reply',
                  videoUrl: 'https://example.com/edited.mp4',
                  createdAt: 2000,
                  publishedAt: 1000,
                  rawTags: const {
                    'E': 'root-event-id',
                    'K': '34236',
                    'P': 'root-author',
                    'e': 'root-event-id',
                    'k': '34236',
                    'p': 'root-author',
                  },
                ),
                _createVideoStats(
                  id: 'visible-video',
                  pubkey: 'test-pubkey',
                  dTag: 'visible-video',
                  videoUrl: 'https://example.com/visible.mp4',
                  createdAt: 1900,
                  publishedAt: 1800,
                ),
              ], nextCursor: 'p:equal-timestamp-and-id');
            });
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                cursor: 'p:equal-timestamp-and-id',
              ),
            ).thenAnswer((_) async {
              requestedCursors.add('p:equal-timestamp-and-id');
              return _recentPage(<VideoStats>[], hasMore: false);
            });
            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            await repositoryWithApi.getNewVideos(limit: 2);

            expect(requestedCursors, equals(['p:equal-timestamp-and-id']));
          },
        );

        test(
          'returns the over-fetched tail so the opaque cursor cannot skip it',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            // Page one carries two reply-only rows, so only one visible video
            // survives and the repository tops up from page two. Trimming the
            // result back to `limit` would drop part of page two behind the
            // returned cursor, and those videos would never be reachable.
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage(
                [
                  _createVideoStats(
                    id: 'reply-only-a',
                    pubkey: 'test-pubkey',
                    dTag: 'reply-only-a',
                    videoUrl: 'https://example.com/reply-a.mp4',
                    createdAt: 2200,
                    publishedAt: 2200,
                    rawTags: const {
                      'E': 'root-event-id',
                      'K': '34236',
                      'P': 'root-author',
                      'e': 'root-event-id',
                      'k': '34236',
                      'p': 'root-author',
                    },
                  ),
                  _createVideoStats(
                    id: 'reply-only-b',
                    pubkey: 'test-pubkey',
                    dTag: 'reply-only-b',
                    videoUrl: 'https://example.com/reply-b.mp4',
                    createdAt: 2100,
                    publishedAt: 2100,
                    rawTags: const {
                      'E': 'root-event-id',
                      'K': '34236',
                      'P': 'root-author',
                      'e': 'root-event-id',
                      'k': '34236',
                      'p': 'root-author',
                    },
                  ),
                  _createVideoStats(
                    id: 'first-visible',
                    pubkey: 'test-pubkey',
                    dTag: 'first-visible',
                    videoUrl: 'https://example.com/first.mp4',
                    createdAt: 2000,
                    publishedAt: 2000,
                  ),
                ],
                hasMore: true,
                nextCursor: 'p:page-two',
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                cursor: 'p:page-two',
              ),
            ).thenAnswer(
              (_) async => _recentPage(
                [
                  _createVideoStats(
                    id: 'second-visible',
                    pubkey: 'test-pubkey',
                    dTag: 'second-visible',
                    videoUrl: 'https://example.com/second.mp4',
                    createdAt: 1900,
                    publishedAt: 1900,
                  ),
                  _createVideoStats(
                    id: 'third-visible',
                    pubkey: 'test-pubkey',
                    dTag: 'third-visible',
                    videoUrl: 'https://example.com/third.mp4',
                    createdAt: 1800,
                    publishedAt: 1800,
                  ),
                  _createVideoStats(
                    id: 'fourth-visible',
                    pubkey: 'test-pubkey',
                    dTag: 'fourth-visible',
                    videoUrl: 'https://example.com/fourth.mp4',
                    createdAt: 1700,
                    publishedAt: 1700,
                  ),
                ],
                hasMore: true,
                nextCursor: 'p:page-three',
              ),
            );
            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getNewVideos(limit: 3);

            expect(
              result.videos.map((video) => video.id),
              equals([
                'first-visible',
                'second-visible',
                'third-visible',
                'fourth-visible',
              ]),
            );
            expect(result.paginationCursor, equals('p:page-three'));
            expect(result.hasMore, isTrue);
          },
        );

        test('falls back to Nostr when Funnelcake throws', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenThrow(const FunnelcakeException('Network error'));

          final nostrEvent = _createVideoEvent(
            id: 'nostr-video',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/nostr.mp4',
            createdAt: 1704067200,
          );
          when(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).thenAnswer((_) async => _completedRelayRead([nostrEvent]));

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = (await repositoryWithApi.getNewVideos()).videos;

          expect(result, hasLength(1));
          expect(result.first.id, equals('nostr-video'));
          verify(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).called(1);
        });

        test(
          'preserves a failed cursor page for retry without replaying relays',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            var requests = 0;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                cursor: 'p:next-page',
              ),
            ).thenAnswer((_) async {
              if (requests++ == 0) {
                throw const FunnelcakeException('Network error');
              }
              return _recentPage([
                _createVideoStats(
                  id: 'recovered-video',
                  pubkey: 'test-pubkey',
                  dTag: 'recovered-video',
                  videoUrl: 'https://example.com/recovered.mp4',
                ),
              ], hasMore: false);
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            await expectLater(
              repositoryWithApi.getNewVideos(cursor: 'p:next-page'),
              throwsA(isA<FunnelcakeException>()),
            );
            final result = await repositoryWithApi.getNewVideos(
              cursor: 'p:next-page',
            );
            expect(result.videos.single.id, 'recovered-video');
            expect(result.hasMore, isFalse);
            verifyNever(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: any(named: 'preserveAllPageEvents'),
              ),
            );
          },
        );
        test(
          'does not switch a publication cursor to an unavailable source',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([]));
            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            await expectLater(
              repositoryWithApi.getNewVideos(cursor: 'p:next-page'),
              throwsA(isA<FunnelcakeException>()),
            );
            verifyNever(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: any(named: 'preserveAllPageEvents'),
              ),
            );
          },
        );
        test(
          'retains the terminal cursor-page tail after deduplication',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            final rows = List.generate(
              3,
              (index) => _createVideoStats(
                id: index.toRadixString(16).padLeft(64, '0'),
                pubkey: ''.padLeft(64, 'f'),
                dTag: 'clip-$index',
                videoUrl: 'https://example.com/$index.mp4',
                createdAt: 2000,
                publishedAt: 1000,
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 2,
              ),
            ).thenAnswer(
              (_) async => _recentPage(
                [rows.first, rows.first],
                hasMore: true,
                nextCursor: 'p:terminal',
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: 2,
                cursor: 'p:terminal',
              ),
            ).thenAnswer(
              (_) async => _recentPage(rows.sublist(1), hasMore: false),
            );
            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getNewVideos(limit: 2);

            expect(
              result.videos.map((video) => video.id),
              rows.map((row) => row.id),
            );
            expect(result.hasMore, isFalse);
            expect(result.paginationCursor, isNull);
          },
        );

        test(
          'refresh retains a terminal envelope tail with no next cursor',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            final rows = List.generate(
              2,
              (index) => _createVideoStats(
                id: index.toRadixString(16).padLeft(64, '0'),
                pubkey: ''.padLeft(64, 'f'),
                dTag: 'clip-$index',
                videoUrl: 'https://example.com/$index.mp4',
                createdAt: 2000 - index,
                publishedAt: 2000 - index,
              ),
            );
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(limit: 2),
            ).thenAnswer((_) async => _recentPage(rows, hasMore: false));
            final newest = _createVideoEvent(
              id: ''.padLeft(64, 'a'),
              pubkey: ''.padLeft(64, 'f'),
              videoUrl: 'https://example.com/newest.mp4',
              createdAt: 2100,
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                useCache: false,
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([newest]));
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo.getNewVideos(limit: 2, skipCache: true);

            expect(result.videos.map((v) => v.id), [
              newest.id,
              ...rows.map((v) => v.id),
            ]);
            expect(result.hasMore, isFalse);
            expect(result.paginationCursor, isNull);
          },
        );

        test(
          'trusts empty Funnelcake response without Nostr fallback',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((_) async => _recentPage(<VideoStats>[]));

            final nostrEvent = _createVideoEvent(
              id: 'nostr-video',
              pubkey: 'test-pubkey',
              videoUrl: 'https://example.com/nostr.mp4',
              createdAt: 1704067200,
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([nostrEvent]));

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = (await repositoryWithApi.getNewVideos()).videos;

            expect(result, isEmpty);
            verifyNever(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: any(named: 'preserveAllPageEvents'),
              ),
            );
          },
        );
        test(
          'does not fall back when Funnelcake results are filtered locally',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'blocked-pubkey',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                ),
              ]),
            );

            final nostrEvent = _createVideoEvent(
              id: 'nostr-video',
              pubkey: 'allowed-pubkey',
              videoUrl: 'https://example.com/nostr.mp4',
              createdAt: 1704067200,
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([nostrEvent]));

            final blockFilter = TestContentFilter(
              blockedPubkeys: {'blocked-pubkey'},
            );
            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              blockFilter: blockFilter.call,
            );

            final result = (await repositoryWithApi.getNewVideos()).videos;

            expect(result, isEmpty);
            verifyNever(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: any(named: 'preserveAllPageEvents'),
              ),
            );
          },
        );
        test('skips API when Funnelcake client is null', () async {
          when(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).thenAnswer((_) async => _completedRelayRead(<Event>[]));

          // Default repository has no Funnelcake client
          await repository.getNewVideos();

          verify(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).called(1);
        });

        test('skips API when Funnelcake is not available', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
          when(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).thenAnswer((_) async => _completedRelayRead(<Event>[]));

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getNewVideos();

          verifyNever(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          );
          verify(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).called(1);
        });
        test('applies content filters to API results', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => _recentPage([
              _createVideoStats(
                id: 'event-1',
                pubkey: 'blocked-pubkey',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/blocked.mp4',
              ),
              _createVideoStats(
                id: 'event-2',
                pubkey: 'allowed-pubkey',
                dTag: 'dtag-2',
                videoUrl: 'https://example.com/allowed.mp4',
              ),
            ]),
          );

          final blockFilter = TestContentFilter(
            blockedPubkeys: {'blocked-pubkey'},
          );
          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: blockFilter.call,
          );

          final result = (await repositoryWithApi.getNewVideos()).videos;

          expect(result, hasLength(1));
          expect(
            result.first.videoUrl,
            equals('https://example.com/allowed.mp4'),
          );
        });

        test('continues past a full API page of reply-only videos', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final before = invocation.namedArguments[#before] as int?;
            final limit = invocation.namedArguments[#limit] as int? ?? 5;

            if (before != null) {
              return _recentPage([
                _createVideoStats(
                  id: 'feed-video',
                  pubkey: 'test-pubkey',
                  dTag: 'feed-dtag',
                  videoUrl: 'https://example.com/feed.mp4',
                  createdAt: 1704060000,
                ),
              ]);
            }

            return _recentPage(
              List.generate(
                limit,
                (index) => _createVideoStats(
                  id: 'video-reply-$index',
                  pubkey: 'test-pubkey',
                  dTag: 'reply-dtag-$index',
                  videoUrl: 'https://example.com/reply-$index.mp4',
                  createdAt: 1704070000 - index,
                  rawTags: const {
                    'E': 'root-event-id',
                    'K': '34236',
                    'P': 'root-author',
                    'e': 'root-event-id',
                    'k': '34236',
                    'p': 'root-author',
                  },
                ),
              ),
            );
          });

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = (await repositoryWithApi.getNewVideos()).videos;

          expect(result.map((video) => video.id), equals(['feed-video']));
          verify(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).called(2);
          verifyNever(
            () => mockNostrClient.readEvents(
              any(),
              preserveAllPageEvents: any(named: 'preserveAllPageEvents'),
            ),
          );
        });
        test(
          'accumulates visible API videos across mixed reply-heavy pages',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((invocation) async {
              final before = invocation.namedArguments[#before] as int?;
              if (before == null) {
                return _recentPage([
                  _createVideoStats(
                    id: 'video-reply-1',
                    pubkey: 'test-pubkey',
                    dTag: 'reply-1',
                    videoUrl: 'https://example.com/reply-1.mp4',
                    createdAt: 1704070000,
                    rawTags: const {
                      'E': 'root-event-id',
                      'K': '34236',
                      'P': 'root-author',
                      'e': 'root-event-id',
                      'k': '34236',
                      'p': 'root-author',
                    },
                  ),
                  _createVideoStats(
                    id: 'video-reply-2',
                    pubkey: 'test-pubkey',
                    dTag: 'reply-2',
                    videoUrl: 'https://example.com/reply-2.mp4',
                    createdAt: 1704069999,
                    rawTags: const {
                      'E': 'root-event-id',
                      'K': '34236',
                      'P': 'root-author',
                      'e': 'root-event-id',
                      'k': '34236',
                      'p': 'root-author',
                    },
                  ),
                  _createVideoStats(
                    id: 'video-reply-3',
                    pubkey: 'test-pubkey',
                    dTag: 'reply-3',
                    videoUrl: 'https://example.com/reply-3.mp4',
                    createdAt: 1704069998,
                    rawTags: const {
                      'E': 'root-event-id',
                      'K': '34236',
                      'P': 'root-author',
                      'e': 'root-event-id',
                      'k': '34236',
                      'p': 'root-author',
                    },
                  ),
                  _createVideoStats(
                    id: 'video-reply-4',
                    pubkey: 'test-pubkey',
                    dTag: 'reply-4',
                    videoUrl: 'https://example.com/reply-4.mp4',
                    createdAt: 1704069997,
                    rawTags: const {
                      'E': 'root-event-id',
                      'K': '34236',
                      'P': 'root-author',
                      'e': 'root-event-id',
                      'k': '34236',
                      'p': 'root-author',
                    },
                  ),
                  _createVideoStats(
                    id: 'feed-video-1',
                    pubkey: 'test-pubkey',
                    dTag: 'feed-1',
                    videoUrl: 'https://example.com/feed-1.mp4',
                    createdAt: 1704069996,
                  ),
                ]);
              }

              return _recentPage([
                _createVideoStats(
                  id: 'feed-video-2',
                  pubkey: 'test-pubkey',
                  dTag: 'feed-2',
                  videoUrl: 'https://example.com/feed-2.mp4',
                  createdAt: 1704069000,
                ),
              ]);
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = (await repositoryWithApi.getNewVideos(
              limit: 2,
            )).videos;

            expect(
              result.map((video) => video.id),
              equals(['feed-video-1', 'feed-video-2']),
            );
            verify(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).called(2);
          },
        );
      });

      test('returns empty list when no events found', () async {
        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead(<Event>[]));

        final result = (await repository.getNewVideos()).videos;

        expect(result, isEmpty);
        verify(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).called(1);
      });

      test('queries with correct filter for video kind', () async {
        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead(<Event>[]));

        await repository.getNewVideos(limit: 10);

        final captured = verify(
          () => mockNostrClient.readEvents(
            captureAny(),
            preserveAllPageEvents: true,
          ),
        ).captured;
        final filters = captured.first as List<Filter>;

        expect(filters, hasLength(1));
        expect(filters.first.kinds, contains(EventKind.videoVertical));
        expect(filters.first.limit, equals(10));
      });

      test('passes until parameter for pagination', () async {
        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead(<Event>[]));

        const until = 1704067200; // 2024-01-01 00:00:00 UTC
        await repository.getNewVideos(until: until);

        final captured = verify(
          () => mockNostrClient.readEvents(
            captureAny(),
            preserveAllPageEvents: true,
          ),
        ).captured;
        final filters = captured.first as List<Filter>;

        expect(filters.first.until, equals(until));
      });

      test(
        'relay pagination uses revision time and stays on its source '
        'after recovery',
        () async {
          final api = MockFunnelcakeApiClient();
          when(() => api.isAvailable).thenReturn(false);
          final edited = _createVideoEvent(
            id: ''.padLeft(64, 'a'),
            pubkey: ''.padLeft(64, 'f'),
            videoUrl: 'https://example.com/edited.mp4',
            createdAt: 2000,
            extraTags: const [
              ['published_at', '100'],
            ],
          );
          final recent = _createVideoEvent(
            id: ''.padLeft(64, 'b'),
            pubkey: ''.padLeft(64, 'f'),
            videoUrl: 'https://example.com/recent.mp4',
            createdAt: 1900,
          );
          final next = _createVideoEvent(
            id: ''.padLeft(64, 'c'),
            pubkey: ''.padLeft(64, 'f'),
            videoUrl: 'https://example.com/next.mp4',
            createdAt: 1800,
          );
          final boundaries = <int?>[];
          when(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).thenAnswer((
            call,
          ) async {
            final boundary =
                (call.positionalArguments.first as List<Filter>).single.until;
            boundaries.add(boundary);
            return _completedRelayRead(
              boundary == null
                  ? [edited, recent]
                  : boundary == 1900
                  ? [recent, next]
                  : [],
            );
          });
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: api,
          );

          final first = await repo.getNewVideos(limit: 2);
          expect(first.videos.map((video) => video.createdAt), contains(100));
          expect(first.paginationCursor, startsWith('relay:1900:'));
          when(() => api.isAvailable).thenReturn(true);
          final second = await repo.getNewVideos(
            limit: 2,
            cursor: first.paginationCursor,
          );

          expect(second.videos.single.id, next.id);
          expect(second.hasMore, isFalse);
          expect(second.paginationCursor, isNull);
          expect(boundaries, [null, 1900]);
          verifyNever(
            () => api.getRecentVideosPage(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          );
        },
      );

      test(
        'relay top-up retains rows and orders them by publication',
        () async {
          final events = List.generate(
            3,
            (index) => _createVideoEvent(
              id: index.toRadixString(16).padLeft(64, '0'),
              pubkey: ''.padLeft(64, 'f'),
              videoUrl: 'https://example.com/$index.mp4',
              createdAt: 2000 - index * 100,
              extraTags: index == 0
                  ? const [
                      ['published_at', '100'],
                    ]
                  : const [],
            ),
          );
          when(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).thenAnswer((
            call,
          ) async {
            final boundary =
                (call.positionalArguments.first as List<Filter>).single.until;
            return _completedRelayRead(
              boundary == null ? [events.first, events.first] : events,
            );
          });
          final result = await repository.getNewVideos(limit: 2);

          expect(result.videos.map((video) => video.createdAt), [
            1900,
            1800,
            100,
          ]);
          expect(result.videos.map((video) => video.id), [
            events[1].id,
            events[2].id,
            events[0].id,
          ]);
          expect(result.paginationCursor, startsWith('relay:1800:'));
          expect(result.hasMore, isTrue);
        },
      );

      test('relay top-up stops after an exhausted raw page', () async {
        final event = _createVideoEvent(
          id: ''.padLeft(64, 'a'),
          pubkey: ''.padLeft(64, 'f'),
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 2000,
        );
        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((call) async {
          final boundary =
              (call.positionalArguments.first as List<Filter>).single.until;
          return _completedRelayRead(boundary == null ? [event, event] : []);
        });

        final result = await repository.getNewVideos(limit: 2);

        expect(result.videos.single.id, event.id);
        expect(result.hasMore, isFalse);
        expect(result.paginationCursor, isNull);
      });

      test(
        'rejects a malformed relay cursor without replaying page one',
        () async {
          await expectLater(
            repository.getNewVideos(cursor: 'relay:invalid'),
            throwsFormatException,
          );
          verifyNever(
            () => mockNostrClient.readEvents(
              any(),
              preserveAllPageEvents: any(named: 'preserveAllPageEvents'),
            ),
          );
        },
      );
      test('transforms valid events to VideoEvents', () async {
        final event = _createVideoEvent(
          id: 'test-id-123',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([event]));

        final result = (await repository.getNewVideos()).videos;

        expect(result, hasLength(1));
        expect(result.first.id, equals('test-id-123'));
        expect(result.first.videoUrl, equals('https://example.com/video.mp4'));
      });

      test('filters reply-tagged video events out of normal feeds', () async {
        final feedVideo = _createVideoEvent(
          id: 'feed-video',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/feed.mp4',
          createdAt: 1704067200,
        );
        final videoReply = _createVideoEvent(
          id: 'video-reply',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/reply.mp4',
          createdAt: 1704067201,
          extraTags: const [
            ['E', 'root-event-id', '', 'root-author'],
            ['K', '34236'],
            ['P', 'root-author'],
            ['e', 'root-event-id', '', 'root-author'],
            ['k', '34236'],
            ['p', 'root-author'],
          ],
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([feedVideo, videoReply]));

        final result = (await repository.getNewVideos()).videos;

        expect(result.map((video) => video.id), equals(['feed-video']));
      });

      test('continues past a full relay page of reply-only videos', () async {
        final feedVideo = _createVideoEvent(
          id: 'feed-video',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/feed.mp4',
          createdAt: 1704060000,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments.first as List<Filter>;
          final filter = filters.single;
          final limit = filter.limit ?? 5;

          if (filter.until != null) {
            return _completedRelayRead([feedVideo]);
          }

          return _completedRelayRead(
            List.generate(
              limit,
              (index) => _createVideoEvent(
                id: 'video-reply-$index',
                pubkey: 'test-pubkey',
                videoUrl: 'https://example.com/reply-$index.mp4',
                createdAt: 1704070000 - index,
                extraTags: const [
                  ['E', 'root-event-id', '', 'root-author'],
                  ['K', '34236'],
                  ['P', 'root-author'],
                  ['e', 'root-event-id', '', 'root-author'],
                  ['k', '34236'],
                  ['p', 'root-author'],
                ],
              ),
            ),
          );
        });

        final result = (await repository.getNewVideos()).videos;
        expect(result.map((video) => video.id), equals(['feed-video']));
        verify(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).called(2);
      });

      test(
        'accumulates visible relay videos across mixed reply-heavy pages',
        () async {
          when(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).thenAnswer((
            invocation,
          ) async {
            final filters =
                invocation.positionalArguments.first as List<Filter>;
            final filter = filters.single;

            if (filter.until == null) {
              return _completedRelayRead([
                _createVideoEvent(
                  id: 'video-reply-1',
                  pubkey: 'test-pubkey',
                  videoUrl: 'https://example.com/reply-1.mp4',
                  createdAt: 1704070000,
                  extraTags: const [
                    ['E', 'root-event-id', '', 'root-author'],
                    ['K', '34236'],
                    ['P', 'root-author'],
                    ['e', 'root-event-id', '', 'root-author'],
                    ['k', '34236'],
                    ['p', 'root-author'],
                  ],
                ),
                _createVideoEvent(
                  id: 'video-reply-2',
                  pubkey: 'test-pubkey',
                  videoUrl: 'https://example.com/reply-2.mp4',
                  createdAt: 1704069999,
                  extraTags: const [
                    ['E', 'root-event-id', '', 'root-author'],
                    ['K', '34236'],
                    ['P', 'root-author'],
                    ['e', 'root-event-id', '', 'root-author'],
                    ['k', '34236'],
                    ['p', 'root-author'],
                  ],
                ),
                _createVideoEvent(
                  id: 'video-reply-3',
                  pubkey: 'test-pubkey',
                  videoUrl: 'https://example.com/reply-3.mp4',
                  createdAt: 1704069998,
                  extraTags: const [
                    ['E', 'root-event-id', '', 'root-author'],
                    ['K', '34236'],
                    ['P', 'root-author'],
                    ['e', 'root-event-id', '', 'root-author'],
                    ['k', '34236'],
                    ['p', 'root-author'],
                  ],
                ),
                _createVideoEvent(
                  id: 'video-reply-4',
                  pubkey: 'test-pubkey',
                  videoUrl: 'https://example.com/reply-4.mp4',
                  createdAt: 1704069997,
                  extraTags: const [
                    ['E', 'root-event-id', '', 'root-author'],
                    ['K', '34236'],
                    ['P', 'root-author'],
                    ['e', 'root-event-id', '', 'root-author'],
                    ['k', '34236'],
                    ['p', 'root-author'],
                  ],
                ),
                _createVideoEvent(
                  id: 'feed-video-1',
                  pubkey: 'test-pubkey',
                  videoUrl: 'https://example.com/feed-1.mp4',
                  createdAt: 1704069996,
                ),
              ]);
            }

            return _completedRelayRead([
              _createVideoEvent(
                id: 'feed-video-2',
                pubkey: 'test-pubkey',
                videoUrl: 'https://example.com/feed-2.mp4',
                createdAt: 1704069000,
              ),
            ]);
          });
          final result = (await repository.getNewVideos(limit: 5)).videos;

          expect(
            result.map((video) => video.id),
            equals(['feed-video-1', 'feed-video-2']),
          );
          verify(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).called(2);
        },
      );
      test('keeps reply-tagged videos when marked feed-visible', () async {
        final videoReply = _createVideoEvent(
          id: 'video-reply',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/reply.mp4',
          createdAt: 1704067201,
          extraTags: const [
            ['E', 'root-event-id', '', 'root-author'],
            ['K', '34236'],
            ['P', 'root-author'],
            ['e', 'root-event-id', '', 'root-author'],
            ['k', '34236'],
            ['p', 'root-author'],
            [videoReplyVisibilityTagName, videoReplyVisibilityFeedValue],
          ],
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([videoReply]));

        final result = (await repository.getNewVideos()).videos;

        expect(result.map((video) => video.id), equals(['video-reply']));
      });

      test('filters out videos without valid URL', () async {
        final validEvent = _createVideoEvent(
          id: 'valid-id',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );
        final invalidEvent = _createVideoEvent(
          id: 'invalid-id',
          pubkey: 'test-pubkey',
          videoUrl: null,
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer(
          (_) async => _completedRelayRead([validEvent, invalidEvent]),
        );

        final result = (await repository.getNewVideos()).videos;

        expect(result, hasLength(1));
        expect(result.first.id, equals('valid-id'));
      });

      test('sorts videos by creation time (newest first)', () async {
        final olderEvent = _createVideoEvent(
          id: 'older',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/old.mp4',
          createdAt: 1704067200,
        );
        final newerEvent = _createVideoEvent(
          id: 'newer',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/new.mp4',
          createdAt: 1704153600,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer(
          (_) async => _completedRelayRead([olderEvent, newerEvent]),
        );

        final result = (await repository.getNewVideos()).videos;

        expect(result, hasLength(2));
        expect(result.first.id, equals('newer'));
        expect(result.last.id, equals('older'));
      });

      group('in-memory cache', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;
        late InMemoryFeedCache feedCache;
        late VideosRepository repoWithCache;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          feedCache = InMemoryFeedCache();
          repoWithCache = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: feedCache,
          );
        });

        test('returns cached result without network call', () async {
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => _recentPage([
              _createVideoStats(
                id: 'v1',
                pubkey: 'p1',
                dTag: 'd1',
                videoUrl: 'https://example.com/v1.mp4',
              ),
            ]),
          );

          // First call → network
          await repoWithCache.getNewVideos();
          verify(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).called(1);

          // Second call → served from cache, no new network call
          final cached = (await repoWithCache.getNewVideos()).videos;
          verifyNever(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          );
          expect(cached, hasLength(1));
          expect(cached.first.id, equals('v1'));
        });

        test('skipCache bypasses the in-memory cache', () async {
          when(
            () => mockNostrClient.readEvents(
              any(),
              useCache: false,
              preserveAllPageEvents: true,
            ),
          ).thenAnswer((_) async => _completedRelayRead([]));
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => _recentPage([
              _createVideoStats(
                id: 'v1',
                pubkey: 'p1',
                dTag: 'd1',
                videoUrl: 'https://example.com/v1.mp4',
              ),
            ]),
          );

          // First call populates cache
          await repoWithCache.getNewVideos();

          // skipCache: true → hits network again
          await repoWithCache.getNewVideos(skipCache: true);
          verify(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).called(2); // 1 initial + 1 skip
        });

        // Session-start revalidation bypasses the cache read like skipCache,
        // but must NOT trigger the pull-to-refresh relay merge (#5913) — that
        // extra relay round-trip is reserved for explicit user refreshes.
        test(
          'revalidate bypasses the in-memory cache without the relay merge',
          () async {
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'v1',
                  pubkey: 'p1',
                  dTag: 'd1',
                  videoUrl: 'https://example.com/v1.mp4',
                ),
              ]),
            );

            // First call populates cache
            await repoWithCache.getNewVideos();

            // revalidate: true → hits network again, no relay enrichment
            final revalidated = (await repoWithCache.getNewVideos(
              revalidate: true,
            )).videos;
            verify(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).called(2); // 1 initial + 1 revalidate
            verifyNever(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: any(named: 'preserveAllPageEvents'),
              ),
            );
            expect(revalidated, hasLength(1));
            expect(revalidated.first.id, equals('v1'));
          },
        );

        test('pagination calls bypass cache', () async {
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => _recentPage([
              _createVideoStats(
                id: 'v1',
                pubkey: 'p1',
                dTag: 'd1',
                videoUrl: 'https://example.com/v1.mp4',
              ),
            ]),
          );

          // Populate cache
          await repoWithCache.getNewVideos();

          // Pagination (until != null) always hits network
          await repoWithCache.getNewVideos(until: 1000);
          verify(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).called(2);
        });

        // Warms the cache with a page of 2, then reads it back asking for 5 —
        // the home feed's New mode warming what the Explore New tab then
        // opens.
        Future<HomeFeedResult> warmSmallPageThenReadLarger() async {
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final limit = invocation.namedArguments[#limit] as int;
            return _recentPage([
              for (var i = 0; i < limit; i++)
                _createVideoStats(
                  id: 'v$i',
                  pubkey: 'p$i',
                  dTag: 'd$i',
                  videoUrl: 'https://example.com/v$i.mp4',
                ),
            ]);
          });

          await repoWithCache.getNewVideos(limit: 2);
          return repoWithCache.getNewVideos(limit: 5);
        }

        // Explore must get that smaller page instantly — re-fetching it made
        // opening Explore reload from scratch.
        test('serves a smaller cached page to a larger limit', () async {
          final cached = await warmSmallPageThenReadLarger();

          expect(cached.videos, hasLength(2));
          verify(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).called(1);
        });

        // …and that shorter page must not read as "nothing more to load".
        // Deriving it from the video count is what stopped the Explore grid
        // from paginating on scroll.
        test('reports more content behind a smaller cached page', () async {
          final cached = await warmSmallPageThenReadLarger();

          expect(cached.hasMore, isTrue);
        });

        test('reports no more content when the source ran dry', () async {
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => _recentPage([
              _createVideoStats(
                id: 'v1',
                pubkey: 'p1',
                dTag: 'd1',
                videoUrl: 'https://example.com/v1.mp4',
              ),
            ]),
          );

          final page = await repoWithCache.getNewVideos(limit: 5);

          expect(page.videos, hasLength(1));
          expect(page.hasMore, isFalse);
        });

        // The client drops rows with an empty id or videoUrl before the
        // repository ever sees them, so a full server page can arrive short.
        // Reading that as exhaustion pinned `hasMore: false` into the cache
        // for the rest of the process and killed pagination.
        test('keeps paging when the server filled the page but a row was '
            'dropped', () async {
          var call = 0;
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final limit = invocation.namedArguments[#limit] as int;
            final offset = call++ * limit;
            return _recentPage(
              [
                for (var i = 0; i < limit - 1; i++)
                  _createVideoStats(
                    id: 'v${offset + i}',
                    pubkey: 'p${offset + i}',
                    dTag: 'd${offset + i}',
                    videoUrl: 'https://example.com/v${offset + i}.mp4',
                    createdAt: 1704060000 - offset - i,
                  ),
              ],
              // The server sent a full page; one row was unusable.
              serverItemCount: limit,
            );
          });

          final page = await repoWithCache.getNewVideos(limit: 4);

          expect(page.videos, hasLength(4));
          expect(page.hasMore, isTrue);
        });

        test('prefers the server hasMore flag over the page count', () async {
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final limit = invocation.namedArguments[#limit] as int;
            return _recentPage([
              for (var i = 0; i < limit; i++)
                _createVideoStats(
                  id: 'v$i',
                  pubkey: 'p$i',
                  dTag: 'd$i',
                  videoUrl: 'https://example.com/v$i.mp4',
                  createdAt: 1704060000 - i,
                ),
            ], hasMore: false);
          });

          final page = await repoWithCache.getNewVideos(limit: 3);

          expect(page.videos, hasLength(3));
          expect(page.hasMore, isFalse);
        });
      });

      group('bulk stats hydration', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;
        late VideosRepository repositoryWithApi;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );
        });

        // An account switch disposes the outgoing account's Funnelcake client
        // while its new-videos load can still be hydrating (#10291).
        group('when the bulk-stats request fails', () {
          Future<List<LogEntry>> loadWithFailingStats({
            required bool clientDisposed,
          }) async {
            await LogCaptureService().clearAllLogs();
            mockFunnelcakeClient.isDisposed = clientDisposed;
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'author',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                ),
              ]),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
            ).thenThrow(const FunnelcakeException('Client is already closed'));

            final result = (await repositoryWithApi.getNewVideos()).videos;
            expect(result.single.id, equals('event-1'));
            return LogCaptureService()
                .getRecentLogs()
                .where(
                  (entry) => entry.message.contains(
                    'Failed to hydrate home feed videos with bulk stats',
                  ),
                )
                .toList();
          }

          test('on a disposed client it is logged at debug', () async {
            final logs = await loadWithFailingStats(clientDisposed: true);

            expect(logs.map((entry) => entry.level), [LogLevel.debug]);
          });

          test('on a live client it is logged as an error', () async {
            final logs = await loadWithFailingStats(clientDisposed: false);

            expect(logs.map((entry) => entry.level), [LogLevel.error]);
          });
        });

        test(
          'hydrates Funnelcake videos that lack views with bulk stats',
          () async {
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'author',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                ),
              ]),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
            ).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  'event-1': BulkVideoStatsEntry(
                    eventId: 'event-1',
                    reactions: 6,
                    comments: 1,
                    reposts: 0,
                    views: 14,
                    loops: 7,
                  ),
                },
              ),
            );

            final result = (await repositoryWithApi.getNewVideos()).videos;

            expect(result, hasLength(1));
            expect(result.first.rawTags['views'], equals('14'));
            // Live computed loops (7) must not inflate totalLoops; only
            // views (14) and archival embedded loops count.
            expect(result.first.totalLoops, equals(14));
            verify(
              () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
            ).called(1);
          },
        );

        test(
          'hydrates relay-fallback videos that lack views with bulk stats',
          () async {
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenThrow(const FunnelcakeException('Network error'));

            final relayEvent = _createVideoEvent(
              id: 'relay-event',
              pubkey: 'author',
              videoUrl: 'https://example.com/relay.mp4',
              createdAt: 1704067200,
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([relayEvent]));
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(['relay-event']),
            ).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  'relay-event': BulkVideoStatsEntry(
                    eventId: 'relay-event',
                    reactions: 3,
                    comments: 1,
                    reposts: 0,
                    views: 11,
                  ),
                },
              ),
            );

            final result = (await repositoryWithApi.getNewVideos()).videos;

            expect(result, hasLength(1));
            expect(result.first.rawTags['views'], equals('11'));
            expect(result.first.totalLoops, equals(11));
            verify(
              () => mockFunnelcakeClient.getBulkVideoStats(['relay-event']),
            ).called(1);
          },
        );

        test(
          'keeps relay archival tags separate from bulk live engagement stats',
          () async {
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenThrow(const FunnelcakeException('Network error'));

            final relayEvent = _createVideoEvent(
              id: 'relay-event',
              pubkey: 'author',
              videoUrl: 'https://example.com/relay.mp4',
              createdAt: 1704067200,
              extraTags: const [
                ['likes', '273622'],
                ['comments', '6023'],
                ['reposts', '122059'],
              ],
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([relayEvent]));
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(['relay-event']),
            ).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  'relay-event': BulkVideoStatsEntry(
                    eventId: 'relay-event',
                    reactions: 5,
                    comments: 2,
                    reposts: 3,
                    views: 11,
                  ),
                },
              ),
            );

            final result = (await repositoryWithApi.getNewVideos()).videos;

            expect(result, hasLength(1));
            expect(result.first.originalLikes, equals(273622));
            expect(result.first.nostrLikeCount, equals(5));
            expect(result.first.totalLikes, equals(273627));
            expect(result.first.originalComments, equals(6023));
            expect(result.first.nostrCommentCount, equals(2));
            expect(result.first.originalReposts, equals(122059));
            expect(result.first.nostrRepostCount, equals(3));
          },
        );

        test(
          'does not double count REST stats when bulk hydration also returns '
          'them',
          () async {
            when(
              () => mockFunnelcakeClient.getRecentVideosPage(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => _recentPage([
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'author',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                  reactions: 2,
                  comments: 1,
                ),
              ]),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
            ).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  'event-1': BulkVideoStatsEntry(
                    eventId: 'event-1',
                    reactions: 2,
                    comments: 1,
                    reposts: 0,
                    views: 14,
                  ),
                },
              ),
            );

            final result = (await repositoryWithApi.getNewVideos()).videos;

            expect(result, hasLength(1));
            expect(result.first.originalLikes, isNull);
            expect(result.first.nostrLikeCount, equals(2));
            expect(result.first.totalLikes, equals(2));
            expect(result.first.originalComments, isNull);
            expect(result.first.nostrCommentCount, equals(1));
            expect(
              (result.first.originalComments ?? 0) +
                  (result.first.nostrCommentCount ?? 0),
              equals(1),
            );
            expect(result.first.originalReposts, isNull);
            expect(result.first.nostrRepostCount, equals(0));
            expect(
              (result.first.originalReposts ?? 0) +
                  (result.first.nostrRepostCount ?? 0),
              equals(0),
            );
            verify(
              () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
            ).called(1);
          },
        );

        test('caches the hydrated videos, not the un-hydrated ones', () async {
          final feedCache = InMemoryFeedCache();
          final repoWithCache = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: feedCache,
          );
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => _recentPage([
              _createVideoStats(
                id: 'event-1',
                pubkey: 'author',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/video.mp4',
              ),
            ]),
          );
          when(
            () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
          ).thenAnswer(
            (_) async => const BulkVideoStatsResponse(
              stats: {
                'event-1': BulkVideoStatsEntry(
                  eventId: 'event-1',
                  reactions: 0,
                  comments: 0,
                  reposts: 0,
                  views: 14,
                ),
              },
            ),
          );

          await repoWithCache.getNewVideos();
          final cached = (await repoWithCache.getNewVideos()).videos;

          expect(cached.first.rawTags['views'], equals('14'));
          expect(cached.first.totalLoops, equals(14));
          verify(
            () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
          ).called(1);
        });
      });
    });

    group('getNewCreatorVideos', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;
      late VideosRepository repositoryWithApi;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        repositoryWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );
      });

      void stubNewCreatorsPage(RecentVideosResponse page) {
        when(
          () => mockFunnelcakeClient.getRecentVideosPage(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            newCreatorsOnly: true,
          ),
        ).thenAnswer((_) async => page);
      }

      test('throws when no Funnelcake client is configured', () async {
        await expectLater(
          repository.getNewCreatorVideos(),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('throws instead of falling back to relays when the API is '
          'unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        await expectLater(
          repositoryWithApi.getNewCreatorVideos(),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );
        verifyNever(() => mockNostrClient.queryEvents(any()));
        verifyNever(
          () => mockFunnelcakeClient.getRecentVideosPage(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            newCreatorsOnly: any(named: 'newCreatorsOnly'),
          ),
        );
      });

      test('returns the new-creators page with its cursor', () async {
        stubNewCreatorsPage(
          _recentPage(
            [
              _createVideoStats(
                id: 'debut-video',
                pubkey: 'debut-pubkey',
                dTag: 'debut-dtag',
                videoUrl: 'https://example.com/debut.mp4',
              ),
            ],
            hasMore: true,
            nextCursor: 'p:next',
          ),
        );

        final result = await repositoryWithApi.getNewCreatorVideos(limit: 1);

        expect(result.videos.map((video) => video.id), ['debut-video']);
        expect(result.hasMore, isTrue);
        expect(result.paginationCursor, equals('p:next'));
        verify(
          () => mockFunnelcakeClient.getRecentVideosPage(
            limit: 1,
            newCreatorsOnly: true,
          ),
        ).called(1);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('continues from the given cursor', () async {
        stubNewCreatorsPage(_recentPage(const [], hasMore: false));

        final result = await repositoryWithApi.getNewCreatorVideos(
          cursor: 'p:page-2',
        );

        expect(result.videos, isEmpty);
        expect(result.hasMore, isFalse);
        verify(
          () => mockFunnelcakeClient.getRecentVideosPage(
            limit: any(named: 'limit'),
            cursor: 'p:page-2',
            newCreatorsOnly: true,
          ),
        ).called(1);
      });

      test('stops after one page when the server sends no cursor', () async {
        stubNewCreatorsPage(
          _recentPage([
            _createVideoStats(
              id: 'debut-video',
              pubkey: 'debut-pubkey',
              dTag: 'debut-dtag',
              videoUrl: 'https://example.com/debut.mp4',
            ),
          ]),
        );

        final result = await repositoryWithApi.getNewCreatorVideos(limit: 2);

        expect(result.videos, hasLength(1));
        expect(result.paginationCursor, isNull);
        verify(
          () => mockFunnelcakeClient.getRecentVideosPage(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            newCreatorsOnly: true,
          ),
        ).called(1);
      });

      test('does not overwrite the cached Latest first page', () async {
        stubNewCreatorsPage(
          _recentPage([
            _createVideoStats(
              id: 'debut-video',
              pubkey: 'debut-pubkey',
              dTag: 'debut-dtag',
              videoUrl: 'https://example.com/debut.mp4',
            ),
          ]),
        );
        when(
          () => mockFunnelcakeClient.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => _recentPage([
            _createVideoStats(
              id: 'latest-video',
              pubkey: 'latest-pubkey',
              dTag: 'latest-dtag',
              videoUrl: 'https://example.com/latest.mp4',
            ),
          ]),
        );
        final cachingRepository = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          inMemoryFeedCache: InMemoryFeedCache(),
        );

        final latest = await cachingRepository.getNewVideos();
        await cachingRepository.getNewCreatorVideos();
        final cachedLatest = await cachingRepository.getNewVideos();

        expect(latest.videos.map((video) => video.id), ['latest-video']);
        expect(cachedLatest.videos.map((video) => video.id), [
          'latest-video',
        ]);
      });
    });

    group('getHomeFeedVideos', () {
      setUp(() => _answerDetailedReadsAsFinished(mockNostrClient));

      group('Funnelcake API first', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(
            () => mockFunnelcakeClient.getBulkVideoStats(any()),
          ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        });

        test('returns API results when Funnelcake succeeds', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResponse(
              videos: [
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'followed-user',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                ),
              ],
              hasMore: true,
              nextCursor: 1704067100,
            ),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
            limit: 101,
          );

          expect(result.videos, hasLength(1));
          expect(
            result.videos.first.videoUrl,
            equals('https://example.com/video.mp4'),
          );
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test(
          'preserves the Funnelcake page order for the Following feed',
          () async {
            // The Following feed stays revision-ordered server-side and
            // pages on a revision-time `next_cursor`. Re-sorting the page on
            // publication time would order rows against the clock the cursor
            // walks, so rows on a later page can be newer by publication than
            // rows already rendered above them.
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'revised-recently',
                    pubkey: 'followed-user',
                    dTag: 'dtag-1',
                    videoUrl: 'https://example.com/1.mp4',
                    createdAt: 2000,
                    publishedAt: 1000,
                  ),
                  _createVideoStats(
                    id: 'published-later',
                    pubkey: 'followed-user',
                    dTag: 'dtag-2',
                    videoUrl: 'https://example.com/2.mp4',
                    createdAt: 1900,
                    publishedAt: 1800,
                  ),
                ],
              ),
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
              limit: 10,
            );

            expect(
              result.videos.map((video) => video.id),
              equals(['revised-recently', 'published-later']),
            );
          },
        );

        test(
          "returns the server's revision-time cursor, not the oldest "
          'publication time on the page',
          () async {
            // An edit republished a video first published two months ago,
            // so the server ranks it with today's revisions. Paging from its
            // publication time would skip everything in between.
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'edited-today',
                    pubkey: 'followed-user',
                    dTag: 'dtag-1',
                    videoUrl: 'https://example.com/1.mp4',
                    createdAt: 1792000000,
                    publishedAt: 1786800000,
                  ),
                  _createVideoStats(
                    id: 'posted-today',
                    pubkey: 'followed-user',
                    dTag: 'dtag-2',
                    videoUrl: 'https://example.com/2.mp4',
                    createdAt: 1791990000,
                  ),
                ],
                hasMore: true,
                nextCursor: 1791990000,
              ),
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
              limit: 2,
            );

            expect(result.paginationCursor, equals('1791990000'));
            expect(result.hasMore, isTrue);
          },
        );

        test('returns no cursor once Funnelcake reports no more', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResponse(
              videos: [
                _createVideoStats(
                  id: 'last-video',
                  pubkey: 'followed-user',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/1.mp4',
                ),
              ],
              nextCursor: 1704067200,
            ),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
            cursor: '1704067300',
          );

          expect(
            result.videos.map((video) => video.id),
            equals(['last-video']),
          );
          expect(result.paginationCursor, isNull);
          expect(result.hasMore, isFalse);
        });

        test(
          'keeps the over-fetched tail when topping up a reply-heavy page',
          () async {
            // The returned cursor resumes after the second page, so trimming
            // the page to `limit` would drop `tail-video` for good.
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((invocation) async {
              final before = invocation.namedArguments[#before] as int?;
              if (before == null) {
                return HomeFeedResponse(
                  videos: [
                    _createVideoStats(
                      id: 'reply-video',
                      pubkey: 'followed-user',
                      dTag: 'dtag-reply',
                      videoUrl: 'https://example.com/reply.mp4',
                      createdAt: 3000,
                      rawTags: const {
                        'E': 'root-event-id',
                        'K': '34236',
                        'P': 'root-author',
                        'e': 'root-event-id',
                        'k': '34236',
                        'p': 'root-author',
                      },
                    ),
                    _createVideoStats(
                      id: 'first-video',
                      pubkey: 'followed-user',
                      dTag: 'dtag-1',
                      videoUrl: 'https://example.com/1.mp4',
                      createdAt: 2900,
                    ),
                  ],
                  hasMore: true,
                  nextCursor: 2900,
                );
              }
              return HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'second-video',
                    pubkey: 'followed-user',
                    dTag: 'dtag-2',
                    videoUrl: 'https://example.com/2.mp4',
                    createdAt: 2800,
                  ),
                  _createVideoStats(
                    id: 'tail-video',
                    pubkey: 'followed-user',
                    dTag: 'dtag-3',
                    videoUrl: 'https://example.com/3.mp4',
                    createdAt: 2700,
                  ),
                ],
                hasMore: true,
                nextCursor: 2700,
              );
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
              limit: 2,
            );

            expect(
              result.videos.map((video) => video.id),
              equals(['first-video', 'second-video', 'tail-video']),
            );
            expect(result.paginationCursor, equals('2700'));
          },
        );

        test(
          'keeps walking past a short page while Funnelcake reports more, '
          'and ends without a cursor when it stops',
          () async {
            // The client drops malformed rows, so a page shorter than `limit`
            // is not the end; `has_more: false` is. The cursor of the page
            // before it must not leak out as the next page's start.
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            final requestedBefore = <int?>[];
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((invocation) async {
              final before = invocation.namedArguments[#before] as int?;
              requestedBefore.add(before);
              if (before == null) {
                return HomeFeedResponse(
                  videos: [
                    _createVideoStats(
                      id: 'first-video',
                      pubkey: 'followed-user',
                      dTag: 'dtag-1',
                      videoUrl: 'https://example.com/1.mp4',
                      createdAt: 2900,
                    ),
                  ],
                  hasMore: true,
                  nextCursor: 2900,
                );
              }
              return HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'last-video',
                    pubkey: 'followed-user',
                    dTag: 'dtag-2',
                    videoUrl: 'https://example.com/2.mp4',
                    createdAt: 2800,
                  ),
                ],
                // The flag that ends the walk is the value under test.
                // ignore: avoid_redundant_argument_values
                hasMore: false,
              );
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
              limit: 2,
            );

            expect(requestedBefore, equals([null, 2900]));
            expect(
              result.videos.map((video) => video.id),
              equals(['first-video', 'last-video']),
            );
            expect(result.paginationCursor, isNull);
            expect(result.hasMore, isFalse);
          },
        );

        group('when Funnelcake reports more but stops paging', () {
          // Page one hands out a cursor and the page after it is stuck. The
          // walk must end there, and page one's cursor must not leak out as
          // the next page's start. A third request fails the test instead of
          // hanging it.
          late List<int?> requestedBefore;

          Future<HomeFeedResult> fetchWithSecondPage(
            HomeFeedResponse secondPage,
          ) {
            requestedBefore = [];
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((invocation) async {
              final before = invocation.namedArguments[#before] as int?;
              requestedBefore.add(before);
              if (requestedBefore.length > 2) {
                throw StateError('Funnelcake walk did not stop');
              }
              if (before != null) return secondPage;
              return HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'first-video',
                    pubkey: 'followed-user',
                    dTag: 'dtag-1',
                    videoUrl: 'https://example.com/1.mp4',
                    createdAt: 2900,
                  ),
                ],
                hasMore: true,
                nextCursor: 2900,
              );
            });

            return VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            ).getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
              limit: 2,
            );
          }

          test('ends without a cursor when the next page repeats it', () async {
            final result = await fetchWithSecondPage(
              const HomeFeedResponse(
                videos: [],
                hasMore: true,
                nextCursor: 2900,
              ),
            );

            expect(requestedBefore, equals([null, 2900]));
            expect(
              result.videos.map((video) => video.id),
              equals(['first-video']),
            );
            expect(result.paginationCursor, isNull);
            expect(result.hasMore, isFalse);
          });

          test('ends without a cursor when the next page has none', () async {
            final result = await fetchWithSecondPage(
              const HomeFeedResponse(videos: [], hasMore: true),
            );

            expect(requestedBefore, equals([null, 2900]));
            expect(
              result.videos.map((video) => video.id),
              equals(['first-video']),
            );
            expect(result.paginationCursor, isNull);
            expect(result.hasMore, isFalse);
          });
        });

        test(
          'falls back to the revision-time cursor when the feed omits one',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            final requestedBefore = <int?>[];
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((invocation) async {
              final before = invocation.namedArguments[#before] as int?;
              requestedBefore.add(before);
              if (before != null) {
                return const HomeFeedResponse(videos: []);
              }
              return HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'reply-only',
                    pubkey: 'followed-user',
                    dTag: 'dtag-reply',
                    videoUrl: 'https://example.com/reply.mp4',
                    createdAt: 2000,
                    publishedAt: 1000,
                    rawTags: const {
                      'E': 'root-event-id',
                      'K': '34236',
                      'P': 'root-author',
                      'e': 'root-event-id',
                      'k': '34236',
                      'p': 'root-author',
                    },
                  ),
                  _createVideoStats(
                    id: 'visible',
                    pubkey: 'followed-user',
                    dTag: 'dtag-visible',
                    videoUrl: 'https://example.com/visible.mp4',
                    createdAt: 1900,
                    publishedAt: 500,
                  ),
                ],
                hasMore: true,
              );
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
              limit: 2,
            );

            // The Following route pages on revision time, so the fallback
            // cursor is the oldest `createdAt` (1900), not the oldest
            // `publishedAt` (500). `before` is exclusive, so 1899 would skip
            // every row revised in that second.
            expect(requestedBefore, equals([null, 1900]));
          },
        );

        test('hydrates sparse API results with bulk loop stats', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResponse(
              videos: [
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'followed-user',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                  loops: 0,
                ),
              ],
            ),
          );
          when(
            () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
          ).thenAnswer(
            (_) async => const BulkVideoStatsResponse(
              stats: {
                'event-1': BulkVideoStatsEntry(
                  eventId: 'event-1',
                  reactions: 0,
                  comments: 0,
                  reposts: 0,
                  views: 42,
                ),
              },
            ),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
            limit: 101,
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.first.rawTags['views'], equals('42'));
          expect(result.videos.first.totalLoops, equals(42));
          verify(
            () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
          ).called(1);
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test(
          "hydrates a Vine row's missing archived loops, keeping its views",
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'event-1',
                    pubkey: 'followed-user',
                    dTag: 'dtag-1',
                    videoUrl: 'https://example.com/video.mp4',
                    views: 7,
                    rawTags: const {'platform': 'vine'},
                  ),
                ],
              ),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
            ).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  'event-1': BulkVideoStatsEntry(
                    eventId: 'event-1',
                    reactions: 0,
                    comments: 0,
                    reposts: 0,
                    embeddedLoops: 5,
                    loops: 50,
                    views: 42,
                  ),
                },
              ),
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
            );

            expect(result.videos, hasLength(1));
            expect(result.videos.first.rawTags['views'], equals('7'));
            expect(result.videos.first.totalLoops, equals(12));
            expect(result.videos.first.loopCountSnapshot?.count, 55);
            verify(
              () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
            ).called(1);
            verifyNever(() => mockNostrClient.queryEvents(any()));
          },
        );

        for (final failSecondBatch in [false, true]) {
          test(
            failSecondBatch
                ? 'keeps successful stats when a parallel batch fails'
                : 'hydrates large API results in parallel batches',
            () async {
              final firstBatchDone = Completer<void>();
              addTearDown(() {
                if (!firstBatchDone.isCompleted) firstBatchDone.complete();
              });
              when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
              when(
                () => mockFunnelcakeClient.getHomeFeed(
                  pubkey: any(named: 'pubkey'),
                  limit: any(named: 'limit'),
                  before: any(named: 'before'),
                ),
              ).thenAnswer(
                (_) async => HomeFeedResponse(
                  videos: List.generate(
                    101,
                    (index) => _createVideoStats(
                      id: 'event-$index',
                      pubkey: 'followed-user',
                      dTag: 'dtag-$index',
                      videoUrl: 'https://example.com/video-$index.mp4',
                      loops: 0,
                    ),
                  ),
                ),
              );
              when(
                () => mockFunnelcakeClient.getBulkVideoStats(any()),
              ).thenAnswer((
                invocation,
              ) async {
                final ids =
                    invocation.positionalArguments.single as List<String>;
                if (ids.contains('event-0')) {
                  await firstBatchDone.future;
                } else if (failSecondBatch) {
                  throw const FunnelcakeException('bulk stats unavailable');
                }
                return BulkVideoStatsResponse(
                  stats: {
                    for (final id in ids)
                      id: BulkVideoStatsEntry(
                        eventId: id,
                        reactions: 0,
                        comments: 0,
                        reposts: 0,
                        views: int.parse(id.split('-').last) + 1,
                      ),
                  },
                );
              });

              final repositoryWithApi = VideosRepository(
                nostrClient: mockNostrClient,
                funnelcakeApiClient: mockFunnelcakeClient,
              );

              final load = repositoryWithApi.getHomeFeedVideos(
                authors: ['followed-user'],
                userPubkey: 'my-pubkey',
                limit: 101,
              );
              await pumpEventQueue();
              final captured = verify(
                () => mockFunnelcakeClient.getBulkVideoStats(captureAny()),
              ).captured;
              expect(captured, hasLength(2));
              expect(captured.first as List<String>, hasLength(100));
              expect(captured.last as List<String>, ['event-100']);
              firstBatchDone.complete();

              final result = await load;
              expect(result.videos, hasLength(101));
              final firstVideo = result.videos.firstWhere(
                (video) => video.id == 'event-0',
              );
              final lastVideo = result.videos.firstWhere(
                (video) => video.id == 'event-100',
              );
              expect(firstVideo.totalLoops, equals(1));
              expect(firstVideo.loopCountSnapshot?.count, 1);
              expect(lastVideo.totalLoops, failSecondBatch ? 0 : 101);
              expect(
                captured.expand((ids) => ids as List<String>),
                containsAll(['event-0', 'event-100']),
              );
              verifyNever(() => mockNostrClient.queryEvents(any()));
            },
          );
        }

        test(
          'skips bulk stats when a Vine row already has its archive and views',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'event-1',
                    pubkey: 'followed-user',
                    dTag: 'dtag-1',
                    videoUrl: 'https://example.com/video.mp4',
                    loops: 5,
                    views: 7,
                    rawTags: const {'platform': 'vine'},
                  ),
                ],
              ),
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
            );

            expect(result.videos, hasLength(1));
            expect(result.videos.first.rawTags['views'], equals('7'));
            expect(result.videos.first.totalLoops, equals(12));
            verifyNever(() => mockFunnelcakeClient.getBulkVideoStats(any()));
            verifyNever(() => mockNostrClient.queryEvents(any()));
          },
        );

        test(
          'skips bulk stats for a native video that has views and counts',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'event-1',
                    pubkey: 'followed-user',
                    dTag: 'dtag-1',
                    videoUrl: 'https://example.com/video.mp4',
                    views: 56,
                  ),
                ],
              ),
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
            );

            expect(result.videos.single.originalLoops, isNull);
            expect(result.videos.single.totalLoops, equals(56));
            verifyNever(() => mockFunnelcakeClient.getBulkVideoStats(any()));
          },
        );

        test("treats a Vine row's zero archived loops as missing", () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResponse(
              videos: [
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'followed-user',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                  loops: 0,
                  views: 7,
                  rawTags: const {'platform': 'vine'},
                ),
              ],
            ),
          );
          when(
            () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
          ).thenAnswer(
            (_) async => const BulkVideoStatsResponse(
              stats: {
                'event-1': BulkVideoStatsEntry(
                  eventId: 'event-1',
                  reactions: 0,
                  comments: 0,
                  reposts: 0,
                  embeddedLoops: 5,
                  views: 7,
                ),
              },
            ),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
          );

          expect(result.videos.single.originalLoops, equals(5));
          expect(result.videos.single.totalLoops, equals(12));
        });

        test(
          'leaves videos unchanged when bulk stats omit their event id',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'event-1',
                    pubkey: 'followed-user',
                    dTag: 'dtag-1',
                    videoUrl: 'https://example.com/video-1.mp4',
                    loops: 0,
                  ),
                  _createVideoStats(
                    id: 'event-2',
                    pubkey: 'followed-user',
                    dTag: 'dtag-2',
                    videoUrl: 'https://example.com/video-2.mp4',
                    loops: 0,
                  ),
                ],
              ),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats([
                'event-1',
                'event-2',
              ]),
            ).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  'event-1': BulkVideoStatsEntry(
                    eventId: 'event-1',
                    reactions: 0,
                    comments: 0,
                    reposts: 0,
                    views: 42,
                  ),
                },
              ),
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
            );

            expect(result.videos, hasLength(2));
            expect(result.videos.first.rawTags['views'], equals('42'));
            expect(result.videos.first.totalLoops, equals(42));
            expect(result.videos.last.id, equals('event-2'));
            expect(result.videos.last.rawTags['views'], isNull);
            expect(result.videos.last.totalLoops, equals(0));
            verify(
              () => mockFunnelcakeClient.getBulkVideoStats([
                'event-1',
                'event-2',
              ]),
            ).called(1);
            verifyNever(() => mockNostrClient.queryEvents(any()));
          },
        );

        test('maps REST moderation labels to moderationLabels '
            '(not contentWarningLabels) and does not apply warn', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResponse(
              videos: [
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'followed-user',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                  moderationLabels: ['violence'],
                ),
              ],
            ),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            // ML moderation labels should NOT trigger warn
            warningLabelsResolver: (video) => video.contentWarningLabels
                .where((label) => label == 'violence')
                .toList(),
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
          );

          expect(result.videos, hasLength(1));
          // Moderation labels go to moderationLabels, not contentWarningLabels
          expect(result.videos.first.contentWarningLabels, isEmpty);
          expect(result.videos.first.moderationLabels, equals(['violence']));
          // ML labels should not trigger warn behaviour
          expect(result.videos.first.warnLabels, isEmpty);
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test('clears stale warn labels when resolver returns none', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResponse(
              videos: [
                _VideoStatsWithWarnLabels(
                  base: _createVideoStats(
                    id: 'event-1',
                    pubkey: 'followed-user',
                    dTag: 'dtag-1',
                    videoUrl: 'https://example.com/video.mp4',
                    moderationLabels: ['violence'],
                  ),
                  warnLabels: const ['violence'],
                ),
              ],
            ),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            warningLabelsResolver: (_) => const <String>[],
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
          );

          expect(result.videos, hasLength(1));
          // Moderation labels go to moderationLabels, not contentWarningLabels
          expect(result.videos.first.contentWarningLabels, isEmpty);
          expect(result.videos.first.moderationLabels, equals(['violence']));
          expect(result.videos.first.warnLabels, isEmpty);
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test('applies non-empty warn labels from resolver', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResponse(
              videos: [
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'followed-user',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                ),
              ],
            ),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            warningLabelsResolver: (_) => const ['nudity'],
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.first.warnLabels, equals(['nudity']));
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test('filters hidden labels from REST moderation labels', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResponse(
              videos: [
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'followed-user',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                  moderationLabels: ['nudity'],
                ),
              ],
            ),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            // Moderation labels now go to video.moderationLabels
            contentFilter: (video) => video.moderationLabels.contains('nudity'),
          );
          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
          );

          expect(result.videos, isEmpty);
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test('passes params to Funnelcake API', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => const HomeFeedResponse(videos: []));
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getHomeFeedVideos(
            authors: ['user1'],
            userPubkey: 'my-pubkey',
            limit: 10,
            cursor: '1704067200',
          );

          verify(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: 'my-pubkey',
              limit: 10,
              before: 1704067200,
            ),
          ).called(1);
        });

        test('falls back to Nostr when Funnelcake throws', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenThrow(const FunnelcakeException('Network error'));

          final nostrEvent = _createVideoEvent(
            id: 'nostr-video',
            pubkey: 'followed-user',
            videoUrl: 'https://example.com/nostr.mp4',
            createdAt: 1704067200,
          );
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [nostrEvent]);

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.first.id, equals('nostr-video'));
          verify(() => mockNostrClient.queryEvents(any())).called(1);
        });

        test('hydrates Nostr fallback videos with bulk stats', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenThrow(const FunnelcakeException('Network error'));

          final nostrEvent = _createVideoEvent(
            id: 'nostr-video',
            pubkey: 'followed-user',
            videoUrl: 'https://example.com/nostr.mp4',
            createdAt: 1704067200,
          );
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [nostrEvent]);
          when(
            () => mockFunnelcakeClient.getBulkVideoStats(['nostr-video']),
          ).thenAnswer(
            (_) async => const BulkVideoStatsResponse(
              stats: {
                'nostr-video': BulkVideoStatsEntry(
                  eventId: 'nostr-video',
                  reactions: 3,
                  comments: 1,
                  reposts: 2,
                  views: 11,
                ),
              },
            ),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.first.rawTags['views'], equals('11'));
          expect(result.videos.first.totalLoops, equals(11));
          expect(result.videos.first.nostrLikeCount, equals(3));
          expect(result.videos.first.nostrCommentCount, equals(1));
          expect(result.videos.first.nostrRepostCount, equals(2));
          verify(
            () => mockFunnelcakeClient.getBulkVideoStats(['nostr-video']),
          ).called(1);
        });

        test(
          'returns un-hydrated API videos when bulk stats hydration throws',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'event-1',
                    pubkey: 'followed-user',
                    dTag: 'dtag-1',
                    videoUrl: 'https://example.com/video.mp4',
                  ),
                ],
              ),
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(any()),
            ).thenThrow(const FunnelcakeException('bulk stats down'));

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
            );

            expect(result.videos, hasLength(1));
            expect(result.videos.first.id, equals('event-1'));
            expect(result.videos.first.rawTags['views'], isNull);
            expect(result.videos.first.totalLoops, equals(0));
            verify(
              () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
            ).called(1);
            verifyNever(() => mockNostrClient.queryEvents(any()));
          },
        );

        test('returns un-hydrated Nostr fallback videos when bulk stats '
            'hydration throws', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenThrow(const FunnelcakeException('Network error'));

          final nostrEvent = _createVideoEvent(
            id: 'nostr-video',
            pubkey: 'followed-user',
            videoUrl: 'https://example.com/nostr.mp4',
            createdAt: 1704067200,
          );
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [nostrEvent]);
          when(
            () => mockFunnelcakeClient.getBulkVideoStats(any()),
          ).thenThrow(const FunnelcakeException('bulk stats down'));

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
            userPubkey: 'my-pubkey',
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.first.id, equals('nostr-video'));
          expect(result.videos.first.rawTags['views'], isNull);
          expect(result.videos.first.nostrLikeCount, isNull);
          verify(
            () => mockFunnelcakeClient.getBulkVideoStats(['nostr-video']),
          ).called(1);
        });

        test(
          'trusts empty Funnelcake home feed without Nostr fallback',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((_) async => const HomeFeedResponse(videos: []));

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
            );

            expect(result.videos, isEmpty);
            verifyNever(() => mockNostrClient.queryEvents(any()));
          },
        );

        test('skips API when userPubkey is null', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getHomeFeedVideos(
            authors: ['user1'],
            // No userPubkey
          );

          verifyNever(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          );
          verify(() => mockNostrClient.queryEvents(any())).called(1);
        });

        test('uses NostrClient public key when userPubkey is null', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(() => mockNostrClient.publicKey).thenReturn('my-pubkey');
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResponse(
              videos: [
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'followed-user',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/video.mp4',
                ),
              ],
            ),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['followed-user'],
          );

          expect(result.videos, hasLength(1));
          verify(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: 'my-pubkey',
              limit: 25,
            ),
          ).called(1);
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test('skips API when Funnelcake is not available', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getHomeFeedVideos(
            authors: ['user1'],
            userPubkey: 'my-pubkey',
          );

          verifyNever(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          );
          verify(() => mockNostrClient.queryEvents(any())).called(1);
        });

        test('applies content filters to API results', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getHomeFeed(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResponse(
              videos: [
                _createVideoStats(
                  id: 'event-1',
                  pubkey: 'blocked-pubkey',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/blocked.mp4',
                ),
                _createVideoStats(
                  id: 'event-2',
                  pubkey: 'allowed-pubkey',
                  dTag: 'dtag-2',
                  videoUrl: 'https://example.com/allowed.mp4',
                ),
              ],
            ),
          );

          final blockFilter = TestContentFilter(
            blockedPubkeys: {'blocked-pubkey'},
          );
          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: blockFilter.call,
          );

          final result = await repositoryWithApi.getHomeFeedVideos(
            authors: ['blocked-pubkey', 'allowed-pubkey'],
            userPubkey: 'my-pubkey',
          );

          expect(result.videos, hasLength(1));
          expect(
            result.videos.first.videoUrl,
            equals('https://example.com/allowed.mp4'),
          );
        });

        test(
          'continues past a full API home page of reply-only videos',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((invocation) async {
              final before = invocation.namedArguments[#before] as int?;
              final limit = invocation.namedArguments[#limit] as int? ?? 5;

              if (before != null) {
                return HomeFeedResponse(
                  videos: [
                    _createVideoStats(
                      id: 'feed-video',
                      pubkey: 'followed-user',
                      dTag: 'feed-dtag',
                      videoUrl: 'https://example.com/feed.mp4',
                      createdAt: 1704060000,
                    ),
                  ],
                );
              }

              return HomeFeedResponse(
                videos: List.generate(
                  limit,
                  (index) => _createVideoStats(
                    id: 'video-reply-$index',
                    pubkey: 'followed-user',
                    dTag: 'reply-dtag-$index',
                    videoUrl: 'https://example.com/reply-$index.mp4',
                    createdAt: 1704070000 - index,
                    rawTags: const {
                      'E': 'root-event-id',
                      'K': '34236',
                      'P': 'root-author',
                      'e': 'root-event-id',
                      'k': '34236',
                      'p': 'root-author',
                    },
                  ),
                ),
                hasMore: true,
                nextCursor: 1704069000,
              );
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
            );

            expect(result.videos.map((video) => video.id), ['feed-video']);
            expect(result.followingPageCount, 2);
            verify(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).called(2);
            verifyNever(() => mockNostrClient.queryEvents(any()));
          },
        );

        test(
          'accumulates visible API home videos across mixed reply-heavy pages',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((invocation) async {
              final before = invocation.namedArguments[#before] as int?;
              if (before == null) {
                return HomeFeedResponse(
                  videos: [
                    _createVideoStats(
                      id: 'video-reply-1',
                      pubkey: 'followed-user',
                      dTag: 'reply-1',
                      videoUrl: 'https://example.com/reply-1.mp4',
                      createdAt: 1704070000,
                      rawTags: const {
                        'E': 'root-event-id',
                        'K': '34236',
                        'P': 'root-author',
                        'e': 'root-event-id',
                        'k': '34236',
                        'p': 'root-author',
                      },
                    ),
                    _createVideoStats(
                      id: 'video-reply-2',
                      pubkey: 'followed-user',
                      dTag: 'reply-2',
                      videoUrl: 'https://example.com/reply-2.mp4',
                      createdAt: 1704069999,
                      rawTags: const {
                        'E': 'root-event-id',
                        'K': '34236',
                        'P': 'root-author',
                        'e': 'root-event-id',
                        'k': '34236',
                        'p': 'root-author',
                      },
                    ),
                    _createVideoStats(
                      id: 'feed-video-1',
                      pubkey: 'followed-user',
                      dTag: 'feed-1',
                      videoUrl: 'https://example.com/feed-1.mp4',
                      createdAt: 1704069998,
                    ),
                  ],
                  hasMore: true,
                  nextCursor: 1704069000,
                );
              }

              return HomeFeedResponse(
                videos: [
                  _createVideoStats(
                    id: 'feed-video-2',
                    pubkey: 'followed-user',
                    dTag: 'feed-2',
                    videoUrl: 'https://example.com/feed-2.mp4',
                    createdAt: 1704068000,
                  ),
                ],
              );
            });

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getHomeFeedVideos(
              authors: ['followed-user'],
              userPubkey: 'my-pubkey',
              limit: 2,
            );

            expect(
              result.videos.map((video) => video.id),
              equals(['feed-video-1', 'feed-video-2']),
            );
            verify(
              () => mockFunnelcakeClient.getHomeFeed(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).called(2);
          },
        );
      });

      test('returns empty list when authors is empty '
          'and userPubkey is null', () async {
        final result = await repository.getHomeFeedVideos(authors: []);

        expect(result.videos, isEmpty);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('hits Funnelcake API when authors is empty '
          'but userPubkey is provided', () async {
        final mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getHomeFeed(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResponse(
            videos: [
              _createVideoStats(
                id: 'event-1',
                pubkey: 'followed-user',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/video.mp4',
              ),
            ],
          ),
        );

        final repositoryWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repositoryWithApi.getHomeFeedVideos(
          authors: [],
          userPubkey: 'my-pubkey',
        );

        expect(result.videos, hasLength(1));
        verify(
          () => mockFunnelcakeClient.getHomeFeed(
            pubkey: 'my-pubkey',
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).called(1);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('skips Nostr fallback when authors is empty '
          'and Funnelcake returns empty', () async {
        final mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getHomeFeed(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async => const HomeFeedResponse(videos: []));

        final repositoryWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repositoryWithApi.getHomeFeedVideos(
          authors: [],
          userPubkey: 'my-pubkey',
        );

        expect(result.videos, isEmpty);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('returns empty list when no events found', () async {
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => <Event>[]);

        final result = await repository.getHomeFeedVideos(
          authors: ['pubkey1', 'pubkey2'],
        );

        expect(result.videos, isEmpty);
        verify(() => mockNostrClient.queryEvents(any())).called(1);
      });

      test('queries with correct filter including authors', () async {
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => <Event>[]);

        final authors = ['pubkey1', 'pubkey2'];
        await repository.getHomeFeedVideos(authors: authors, limit: 10);

        final captured = verify(
          () => mockNostrClient.queryEvents(captureAny()),
        ).captured;
        final filters = captured.first as List<Filter>;

        expect(filters, hasLength(1));
        expect(filters.first.kinds, contains(EventKind.videoVertical));
        expect(filters.first.authors, equals(authors));
        // One row past the page: a full read leaves its oldest second for the
        // next one.
        expect(filters.first.limit, equals(11));
      });

      test(
        'passes the exclusive cursor to relays as an inclusive until',
        () async {
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          await repository.getHomeFeedVideos(
            authors: ['pubkey1'],
            cursor: '1704067200',
          );

          final captured = verify(
            () => mockNostrClient.queryEvents(captureAny()),
          ).captured;
          final filters = captured.first as List<Filter>;

          expect(filters.first.until, equals(1704067199));
        },
      );

      test(
        'keeps paging below a short relay page from a read that timed out',
        () async {
          when(() => mockNostrClient.queryEventsDetailed(any())).thenAnswer(
            (_) async => (
              events: [
                _createVideoEvent(
                  id: 'fast-relay-video',
                  pubkey: 'followed-user',
                  videoUrl: 'https://example.com/fast.mp4',
                  createdAt: 1791990000,
                ),
              ],
              timedOut: true,
              noRelays: false,
            ),
          );

          final result = await repository.getHomeFeedVideos(
            authors: ['followed-user'],
            limit: 5,
          );

          expect(result.videos.map((video) => video.id), ['fast-relay-video']);
          expect(result.paginationCursor, equals('1791990000'));
          expect(result.hasMore, isTrue);
        },
      );

      test(
        'asks for the same window again after an empty relay read that '
        'timed out',
        () async {
          when(() => mockNostrClient.queryEventsDetailed(any())).thenAnswer(
            (_) async => (events: <Event>[], timedOut: true, noRelays: false),
          );

          final result = await repository.getHomeFeedVideos(
            authors: ['followed-user'],
            cursor: '1792000000',
          );

          expect(result.videos, isEmpty);
          expect(result.paginationCursor, equals('1792000000'));
          expect(result.hasMore, isTrue);
        },
      );

      test(
        'ends the feed on a short relay page from a read that finished',
        () async {
          when(() => mockNostrClient.queryEvents(any())).thenAnswer(
            (_) async => [
              _createVideoEvent(
                id: 'last-video',
                pubkey: 'followed-user',
                videoUrl: 'https://example.com/last.mp4',
                createdAt: 1704067200,
              ),
            ],
          );

          final result = await repository.getHomeFeedVideos(
            authors: ['followed-user'],
            limit: 5,
          );

          expect(result.videos.map((video) => video.id), ['last-video']);
          expect(result.paginationCursor, isNull);
          expect(result.hasMore, isFalse);
        },
      );

      test(
        'ends a relay page at the newest events of the merged answer',
        () async {
          // A two-video page asks each source for three rows: a dense relay's
          // three newest, plus the newest of a sparse relay that reaches far
          // further back.
          when(() => mockNostrClient.queryEvents(any())).thenAnswer(
            (_) async => [
              _createVideoEvent(
                id: 'sparse-relay-video',
                pubkey: 'followed-user',
                videoUrl: 'https://example.com/sparse.mp4',
                createdAt: 1786800000,
              ),
              _createVideoEvent(
                id: 'dense-relay-video-1',
                pubkey: 'followed-user',
                videoUrl: 'https://example.com/dense-1.mp4',
                createdAt: 1792000000,
              ),
              _createVideoEvent(
                id: 'dense-relay-video-2',
                pubkey: 'followed-user',
                videoUrl: 'https://example.com/dense-2.mp4',
                createdAt: 1791990000,
              ),
              _createVideoEvent(
                id: 'dense-relay-video-3',
                pubkey: 'followed-user',
                videoUrl: 'https://example.com/dense-3.mp4',
                createdAt: 1791980000,
              ),
            ],
          );

          final result = await repository.getHomeFeedVideos(
            authors: ['followed-user'],
            limit: 2,
          );

          // The third row's second may be incomplete too, so the next page
          // starts there.
          expect(
            result.videos.map((video) => video.id),
            equals(['dense-relay-video-1', 'dense-relay-video-2']),
          );
          expect(result.paginationCursor, equals('1791980001'));
        },
      );

      test(
        'pages and orders relay results on event created_at, not '
        'published_at',
        () async {
          when(() => mockNostrClient.queryEvents(any())).thenAnswer(
            (_) async => [
              _createVideoEvent(
                id: 'posted-today',
                pubkey: 'followed-user',
                videoUrl: 'https://example.com/posted.mp4',
                createdAt: 1791990000,
              ),
              // Edited today, first published two months earlier.
              _createVideoEvent(
                id: 'edited-today',
                pubkey: 'followed-user',
                videoUrl: 'https://example.com/edited.mp4',
                createdAt: 1792000000,
                extraTags: const [
                  ['published_at', '1786800000'],
                ],
              ),
              // Posted after the edited video was first published, so paging
              // on publication time would keep it and drop `edited-today`.
              _createVideoEvent(
                id: 'posted-last-month',
                pubkey: 'followed-user',
                videoUrl: 'https://example.com/last-month.mp4',
                createdAt: 1789000000,
              ),
            ],
          );

          final result = await repository.getHomeFeedVideos(
            authors: ['followed-user'],
            limit: 2,
          );

          expect(
            result.videos.map((video) => video.id),
            equals(['edited-today', 'posted-today']),
          );
          expect(result.paginationCursor, equals('1789000001'));
          expect(result.hasMore, isTrue);
        },
      );

      group('relay walk across filtered rows', () {
        // The repository drops `no-url` (no playable URL), so this full first
        // batch, three rows for a two-video page, yields one visible video
        // and the walk reads a second batch. The oldest row's second is left
        // for that second read.
        List<Event> firstBatch() => [
          _createVideoEvent(
            id: 'first-video',
            pubkey: 'followed-user',
            videoUrl: 'https://example.com/1.mp4',
            createdAt: 3000,
          ),
          _createVideoEvent(
            id: 'no-url',
            pubkey: 'followed-user',
            videoUrl: null,
            createdAt: 2950,
          ),
          _createVideoEvent(
            id: 'older-no-url',
            pubkey: 'followed-user',
            videoUrl: null,
            createdAt: 2940,
          ),
        ];

        test(
          'ends without a cursor when a later relay batch comes back short',
          () async {
            // The first batch set a next bound; the short second batch ends
            // the feed, and that earlier bound must not leak out as a cursor.
            when(() => mockNostrClient.queryEvents(any())).thenAnswer((
              invocation,
            ) async {
              final filters =
                  invocation.positionalArguments.first as List<Filter>;
              if (filters.first.until == null) return firstBatch();
              return [
                _createVideoEvent(
                  id: 'last-video',
                  pubkey: 'followed-user',
                  videoUrl: 'https://example.com/2.mp4',
                  createdAt: 2900,
                ),
              ];
            });

            final result = await repository.getHomeFeedVideos(
              authors: ['followed-user'],
              limit: 2,
            );

            expect(
              result.videos.map((video) => video.id),
              equals(['first-video', 'last-video']),
            );
            expect(result.paginationCursor, isNull);
            expect(result.hasMore, isFalse);
          },
        );

        test(
          'ends without a cursor when a later relay read comes back empty',
          () async {
            // A finished empty read is the end. It is also what a relay that
            // ignores `until` produces: NostrClient drops every row at or
            // above the bound before the walk sees it.
            when(() => mockNostrClient.queryEvents(any())).thenAnswer((
              invocation,
            ) async {
              final filters =
                  invocation.positionalArguments.first as List<Filter>;
              return filters.first.until == null ? firstBatch() : [];
            });

            final result = await repository.getHomeFeedVideos(
              authors: ['followed-user'],
              limit: 2,
            );

            verify(() => mockNostrClient.queryEvents(any())).called(2);
            expect(
              result.videos.map((video) => video.id),
              equals(['first-video']),
            );
            expect(result.paginationCursor, isNull);
            expect(result.hasMore, isFalse);
          },
        );

        test(
          'stops when a read returns nothing older than its bound',
          () async {
            // NostrClient drops rows at or above the bound, so no relay can
            // cause this; the guard backstops the walk's own loop. Without it
            // the walk would re-request the same bound forever. A third query
            // fails the test instead of hanging it.
            var queries = 0;
            when(() => mockNostrClient.queryEvents(any())).thenAnswer((
              _,
            ) async {
              if (++queries > 2) throw StateError('relay walk did not stop');
              return firstBatch();
            });

            final result = await repository.getHomeFeedVideos(
              authors: ['followed-user'],
              limit: 2,
            );

            expect(
              result.videos.map((video) => video.id),
              equals(['first-video']),
            );
            expect(result.paginationCursor, isNull);
            expect(queries, equals(2));
          },
        );
      });

      group('relay walk across a shared second', () {
        // Relays and the client cut every read to its `limit`, so a full read
        // can stop partway through the second of its oldest row (#10207).
        Event video(String id, int createdAt, {bool playable = true}) =>
            _createVideoEvent(
              id: id,
              pubkey: 'followed-user',
              videoUrl: playable ? 'https://example.com/$id.mp4' : null,
              createdAt: createdAt,
            );

        Future<List<String>> pageThrough({required int limit}) async {
          final shown = <String>[];
          String? cursor;
          for (var page = 0; page < 10; page++) {
            final result = await repository.getHomeFeedVideos(
              authors: ['followed-user'],
              limit: limit,
              cursor: cursor,
            );
            shown.addAll(result.videos.map((video) => video.id));
            if (result.hasMore != true) return shown;
            cursor = result.paginationCursor;
          }
          fail('the feed did not end within 10 pages');
        }

        test(
          'shows every video when two share the second a page ends on',
          () async {
            _answerReadsFrom(mockNostrClient, [
              video('newest', 3000),
              video('mid', 2990),
              video('boundary-a', 2950),
              video('boundary-b', 2950),
              video('older', 2900),
            ]);

            expect(
              await pageThrough(limit: 3),
              unorderedEquals([
                'newest',
                'mid',
                'boundary-a',
                'boundary-b',
                'older',
              ]),
            );
          },
        );

        test(
          'shows a video that shares its second with a hidden one at the '
          'end of a read',
          () async {
            _answerReadsFrom(mockNostrClient, [
              video('newest', 3000),
              video('boundary-a', 2950, playable: false),
              video('boundary-b', 2950),
              video('older', 2900),
            ]);

            expect(
              await pageThrough(limit: 2),
              unorderedEquals(['newest', 'boundary-b', 'older']),
            );
          },
        );

        test(
          'leaves the second a page stops in for the next page, once',
          () async {
            _answerReadsFrom(mockNostrClient, [
              video('newest', 3000),
              video('mid', 2990),
              video('boundary-a', 2950),
              video('boundary-b', 2950),
              video('older', 2900),
            ]);

            final first = await repository.getHomeFeedVideos(
              authors: ['followed-user'],
              limit: 2,
            );
            final second = await repository.getHomeFeedVideos(
              authors: ['followed-user'],
              limit: 2,
              cursor: first.paginationCursor,
            );

            expect(
              first.videos.map((video) => video.id),
              unorderedEquals(['newest', 'mid']),
            );
            expect(first.paginationCursor, equals('2951'));
            expect(
              second.videos.map((video) => video.id),
              unorderedEquals(['boundary-a', 'boundary-b']),
            );
          },
        );

        test('moves below a second that fills a whole read', () async {
          // Re-reading that second would return the same rows forever, the
          // stall an inclusive bound hit before (#5085).
          _answerReadsFrom(mockNostrClient, [
            video('same-second-a', 2950),
            video('same-second-b', 2950),
            video('same-second-c', 2950),
            video('older', 2900),
          ]);

          expect(
            await pageThrough(limit: 2),
            unorderedEquals([
              'same-second-a',
              'same-second-b',
              'same-second-c',
              'older',
            ]),
          );
        });
      });

      test('transforms and filters events correctly', () async {
        final event = _createVideoEvent(
          id: 'home-video-123',
          pubkey: 'followed-user',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final result = await repository.getHomeFeedVideos(
          authors: ['followed-user'],
        );

        expect(result.videos, hasLength(1));
        expect(result.videos.first.id, equals('home-video-123'));
        expect(result.videos.first.pubkey, equals('followed-user'));
      });

      test(
        'continues past a full relay home page of reply-only videos',
        () async {
          final feedVideo = _createVideoEvent(
            id: 'feed-video',
            pubkey: 'followed-user',
            videoUrl: 'https://example.com/feed.mp4',
            createdAt: 1704060000,
          );

          when(() => mockNostrClient.queryEvents(any())).thenAnswer((
            invocation,
          ) async {
            final filters =
                invocation.positionalArguments.first as List<Filter>;
            final filter = filters.single;
            final limit = filter.limit ?? 5;

            if (filter.until != null) {
              return [feedVideo];
            }

            return List.generate(
              limit,
              (index) => _createVideoEvent(
                id: 'video-reply-$index',
                pubkey: 'followed-user',
                videoUrl: 'https://example.com/reply-$index.mp4',
                createdAt: 1704070000 - index,
                extraTags: const [
                  ['E', 'root-event-id', '', 'root-author'],
                  ['K', '34236'],
                  ['P', 'root-author'],
                  ['e', 'root-event-id', '', 'root-author'],
                  ['k', '34236'],
                  ['p', 'root-author'],
                ],
              ),
            );
          });

          final result = await repository.getHomeFeedVideos(
            authors: ['followed-user'],
          );

          expect(result.videos.map((video) => video.id), ['feed-video']);
          expect(result.followingPageCount, 2);
          verify(() => mockNostrClient.queryEvents(any())).called(2);
        },
      );

      test(
        'accumulates visible relay home videos across mixed reply-heavy pages',
        () async {
          const replyTags = [
            ['E', 'root-event-id', '', 'root-author'],
            ['K', '34236'],
            ['P', 'root-author'],
            ['e', 'root-event-id', '', 'root-author'],
            ['k', '34236'],
            ['p', 'root-author'],
          ];
          final relayHistory = [
            _createVideoEvent(
              id: 'video-reply-1',
              pubkey: 'followed-user',
              videoUrl: 'https://example.com/reply-1.mp4',
              createdAt: 1704070000,
              extraTags: replyTags,
            ),
            _createVideoEvent(
              id: 'video-reply-2',
              pubkey: 'followed-user',
              videoUrl: 'https://example.com/reply-2.mp4',
              createdAt: 1704069999,
              extraTags: replyTags,
            ),
            _createVideoEvent(
              id: 'feed-video-1',
              pubkey: 'followed-user',
              videoUrl: 'https://example.com/feed-1.mp4',
              createdAt: 1704069998,
            ),
            _createVideoEvent(
              id: 'feed-video-2',
              pubkey: 'followed-user',
              videoUrl: 'https://example.com/feed-2.mp4',
              createdAt: 1704068000,
            ),
          ];
          // Answers like a relay: the newest `limit` events at or before
          // `until`.
          when(() => mockNostrClient.queryEvents(any())).thenAnswer((
            invocation,
          ) async {
            final filter =
                (invocation.positionalArguments.first as List<Filter>).single;
            final until = filter.until;
            return relayHistory
                .where((event) => until == null || event.createdAt <= until)
                .take(filter.limit!)
                .toList();
          });

          final result = await repository.getHomeFeedVideos(
            authors: ['followed-user'],
            limit: 2,
          );

          expect(
            result.videos.map((video) => video.id),
            equals(['feed-video-1', 'feed-video-2']),
          );
          verify(() => mockNostrClient.queryEvents(any())).called(2);
        },
      );

      test('sorts videos by creation time (newest first)', () async {
        final olderEvent = _createVideoEvent(
          id: 'older',
          pubkey: 'user1',
          videoUrl: 'https://example.com/old.mp4',
          createdAt: 1704067200,
        );
        final newerEvent = _createVideoEvent(
          id: 'newer',
          pubkey: 'user2',
          videoUrl: 'https://example.com/new.mp4',
          createdAt: 1704153600,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [olderEvent, newerEvent]);

        final result = await repository.getHomeFeedVideos(
          authors: ['user1', 'user2'],
        );

        expect(result.videos, hasLength(2));
        expect(result.videos.first.id, equals('newer'));
        expect(result.videos.last.id, equals('older'));
      });
    });

    group('getHomeFeedVideos with videoRefs', () {
      setUp(() => _answerDetailedReadsAsFinished(mockNostrClient));

      test('empty videoRefs returns only following videos', () async {
        final event = _createVideoEvent(
          id: 'following-video',
          pubkey: 'followed-user',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final result = await repository.getHomeFeedVideos(
          authors: ['followed-user'],
        );

        expect(result.videos, hasLength(1));
        expect(result.videos.first.id, equals('following-video'));
        expect(result.videoListSources, isEmpty);
        expect(result.listOnlyVideoIds, isEmpty);
      });

      test('merges list videos with following videos', () async {
        final followingEvent = _createVideoEvent(
          id: 'following-video',
          pubkey: 'followed-user',
          videoUrl: 'https://example.com/following.mp4',
          createdAt: 1704067200,
        );

        final listEvent = _createVideoEvent(
          id: 'list-video',
          pubkey: 'list-author',
          videoUrl: 'https://example.com/list.mp4',
          createdAt: 1704067300,
        );

        // Following fetch
        when(() => mockNostrClient.queryEvents(any())).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments[0] as List<Filter>;
          if (filters.first.authors != null) {
            return [followingEvent];
          }
          // Event ID fetch for list videos
          return [listEvent];
        });

        final result = await repository.getHomeFeedVideos(
          authors: ['followed-user'],
          videoRefs: {
            'list-a': ['list-video'],
          },
        );

        expect(result.videos, hasLength(2));
        // Sorted by createdAt desc: list-video (300) then following (200)
        expect(result.videos.first.id, equals('list-video'));
        expect(result.videos.last.id, equals('following-video'));
        expect(result.videoListSources, hasLength(1));
        expect(result.videoListSources['list-video'], contains('list-a'));
        expect(result.listOnlyVideoIds, contains('list-video'));
      });

      test('deduplicates video in both following and list', () async {
        final sharedEvent = _createVideoEvent(
          id: 'shared-video',
          pubkey: 'followed-user',
          videoUrl: 'https://example.com/shared.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [sharedEvent]);

        final result = await repository.getHomeFeedVideos(
          authors: ['followed-user'],
          videoRefs: {
            'list-a': ['shared-video'],
          },
        );

        // Video appears only once (from following)
        expect(result.videos, hasLength(1));
        expect(result.videos.first.id, equals('shared-video'));
        // Still tracked in videoListSources (it IS in a list)
        expect(result.videoListSources['shared-video'], contains('list-a'));
        // NOT in listOnlyVideoIds (it's from a followed user)
        expect(result.listOnlyVideoIds, isEmpty);
      });

      test(
        'deduplicates republished addressable video in following and list',
        () async {
          final author = 'a' * 64;
          final followingEvent = _createVideoEventWithDTag(
            id: 'following-event-id',
            pubkey: author,
            dTag: 'shared-d-tag',
            videoUrl: 'https://example.com/following.mp4',
            createdAt: 1704067200,
          );
          final listEvent = _createVideoEventWithDTag(
            id: 'republished-event-id',
            pubkey: author,
            dTag: 'shared-d-tag',
            videoUrl: 'https://example.com/list.mp4',
            createdAt: 1704067300,
          );

          var callCount = 0;
          when(() => mockNostrClient.queryEvents(any())).thenAnswer((_) async {
            callCount++;
            if (callCount == 1) return [followingEvent];
            return [listEvent];
          });

          final result = await repository.getHomeFeedVideos(
            authors: [author],
            videoRefs: {
              'list-a': ['34236:$author:shared-d-tag'],
            },
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.single.id, equals('following-event-id'));
          expect(
            result.videoListSources['following-event-id'],
            contains('list-a'),
          );
          expect(result.videoListSources['republished-event-id'], isNull);
          expect(result.listOnlyVideoIds, isEmpty);
        },
      );

      test('keeps same d-tag list videos from different authors', () async {
        const authorA =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        const authorB =
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
        final videoA = _createVideoEventWithDTag(
          id: 'author-a-event',
          pubkey: authorA,
          dTag: 'shared-d-tag',
          videoUrl: 'https://example.com/a.mp4',
          createdAt: 1704067200,
        );
        final videoB = _createVideoEventWithDTag(
          id: 'author-b-event',
          pubkey: authorB,
          dTag: 'shared-d-tag',
          videoUrl: 'https://example.com/b.mp4',
          createdAt: 1704067300,
        );

        var callCount = 0;
        when(() => mockNostrClient.queryEvents(any())).thenAnswer((_) async {
          callCount++;
          if (callCount == 1) return <Event>[];
          return [videoA, videoB];
        });

        final result = await repository.getHomeFeedVideos(
          authors: [authorA],
          videoRefs: {
            'list-a': [
              '34236:$authorA:shared-d-tag',
              '34236:$authorB:shared-d-tag',
            ],
          },
        );

        expect(
          result.videos.map((v) => v.id),
          containsAll(['author-a-event', 'author-b-event']),
        );
        expect(result.videos, hasLength(2));
        expect(
          result.listOnlyVideoIds,
          containsAll(['author-a-event', 'author-b-event']),
        );
      });

      test('builds correct videoListSources for multi-list refs', () async {
        final event = _createVideoEvent(
          id: 'multi-list-video',
          pubkey: 'some-author',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(() => mockNostrClient.queryEvents(any())).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments[0] as List<Filter>;
          if (filters.first.authors != null) return <Event>[];
          return [event];
        });

        final result = await repository.getHomeFeedVideos(
          authors: ['followed-user'],
          videoRefs: {
            'list-a': ['multi-list-video'],
            'list-b': ['multi-list-video'],
          },
        );

        expect(result.videos, hasLength(1));
        expect(
          result.videoListSources['multi-list-video'],
          containsAll(['list-a', 'list-b']),
        );
        expect(result.listOnlyVideoIds, contains('multi-list-video'));
      });

      test('handles addressable coordinate refs', () async {
        final followingEvent = _createVideoEvent(
          id: 'following-video',
          pubkey: 'followed-user',
          videoUrl: 'https://example.com/following.mp4',
          createdAt: 1704067200,
        );

        final addressableEvent = _createVideoEventWithDTag(
          id: 'addressable-event-id',
          pubkey: 'list-author',
          dTag: 'my-vine',
          videoUrl: 'https://example.com/addressable.mp4',
          createdAt: 1704067300,
        );

        var callCount = 0;
        when(() => mockNostrClient.queryEvents(any())).thenAnswer((_) async {
          callCount++;
          if (callCount == 1) return [followingEvent]; // Following fetch
          return [addressableEvent]; // Addressable fetch
        });

        final result = await repository.getHomeFeedVideos(
          authors: ['followed-user'],
          videoRefs: {
            'list-a': ['34236:list-author:my-vine'],
          },
        );

        expect(result.videos, hasLength(2));
        expect(result.listOnlyVideoIds, contains('addressable-event-id'));
      });

      test('handles mixed event ID and addressable refs', () async {
        final followingEvent = _createVideoEvent(
          id: 'following-video',
          pubkey: 'followed-user',
          videoUrl: 'https://example.com/following.mp4',
          createdAt: 1704067100,
        );

        final eventIdVideo = _createVideoEvent(
          id: 'event-id-video',
          pubkey: 'author-a',
          videoUrl: 'https://example.com/event.mp4',
          createdAt: 1704067200,
        );

        final addressableVideo = _createVideoEventWithDTag(
          id: 'addressable-id',
          pubkey: 'author-b',
          dTag: 'vine-dtag',
          videoUrl: 'https://example.com/addressable.mp4',
          createdAt: 1704067300,
        );

        var callCount = 0;
        when(() => mockNostrClient.queryEvents(any())).thenAnswer((_) async {
          callCount++;
          if (callCount == 1) return [followingEvent]; // Following
          if (callCount == 2) return [eventIdVideo]; // Event IDs
          return [addressableVideo]; // Addressable
        });

        final result = await repository.getHomeFeedVideos(
          authors: ['followed-user'],
          videoRefs: {
            'list-a': ['event-id-video', '34236:author-b:vine-dtag'],
          },
        );

        expect(result.videos, hasLength(3));
        expect(result.listOnlyVideoIds, hasLength(2));
        expect(
          result.listOnlyVideoIds,
          containsAll(['event-id-video', 'addressable-id']),
        );
      });

      test('empty following + non-empty videoRefs', () async {
        final listEvent = _createVideoEvent(
          id: 'list-only-video',
          pubkey: 'list-author',
          videoUrl: 'https://example.com/list.mp4',
          createdAt: 1704067200,
        );

        var callCount = 0;
        when(() => mockNostrClient.queryEvents(any())).thenAnswer((_) async {
          callCount++;
          if (callCount == 1) return <Event>[]; // Following (empty)
          return [listEvent]; // List video fetch
        });

        final result = await repository.getHomeFeedVideos(
          authors: ['followed-user'],
          videoRefs: {
            'list-a': ['list-only-video'],
          },
        );

        expect(result.videos, hasLength(1));
        expect(result.videos.first.id, equals('list-only-video'));
        expect(result.listOnlyVideoIds, contains('list-only-video'));
      });

      test('sorted by createdAt descending after merge', () async {
        final old = _createVideoEvent(
          id: 'old-following',
          pubkey: 'followed-user',
          videoUrl: 'https://example.com/old.mp4',
          createdAt: 1000,
        );

        final mid = _createVideoEvent(
          id: 'mid-list',
          pubkey: 'list-author',
          videoUrl: 'https://example.com/mid.mp4',
          createdAt: 2000,
        );

        final newest = _createVideoEvent(
          id: 'new-following',
          pubkey: 'followed-user',
          videoUrl: 'https://example.com/new.mp4',
          createdAt: 3000,
        );

        var callCount = 0;
        when(() => mockNostrClient.queryEvents(any())).thenAnswer((_) async {
          callCount++;
          if (callCount == 1) return [old, newest]; // Following
          return [mid]; // List videos
        });

        final result = await repository.getHomeFeedVideos(
          authors: ['followed-user'],
          videoRefs: {
            'list-a': ['mid-list'],
          },
        );

        expect(result.videos, hasLength(3));
        expect(result.videos[0].id, equals('new-following'));
        expect(result.videos[1].id, equals('mid-list'));
        expect(result.videos[2].id, equals('old-following'));
      });

      test('case-insensitive dedup between following and list', () async {
        final followingEvent = _createVideoEvent(
          id: 'AbCdEf',
          pubkey: 'followed-user',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(() => mockNostrClient.queryEvents(any())).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments[0] as List<Filter>;
          if (filters.first.authors != null) return [followingEvent];
          return [followingEvent]; // Same video from list fetch
        });

        final result = await repository.getHomeFeedVideos(
          authors: ['followed-user'],
          videoRefs: {
            'list-a': ['AbCdEf'],
          },
        );

        // Video appears only once despite being in both
        expect(result.videos, hasLength(1));
        expect(result.listOnlyVideoIds, isEmpty);
      });
    });

    group('getVideosForList', () {
      test('returns empty list when videoRefs is empty', () async {
        final result = await repository.getVideosForList([]);

        expect(result, isEmpty);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('fetches event ID refs correctly', () async {
        final event = _createVideoEvent(
          id: 'event-1',
          pubkey: 'author-1',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final result = await repository.getVideosForList(['event-1']);

        expect(result, hasLength(1));
        expect(result.first.id, equals('event-1'));
      });

      test('fetches addressable refs correctly', () async {
        final event = _createVideoEventWithDTag(
          id: 'addr-event-id',
          pubkey: 'author-1',
          dTag: 'my-vine',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final result = await repository.getVideosForList([
          '34236:author-1:my-vine',
        ]);

        expect(result, hasLength(1));
        expect(result.first.vineId, equals('my-vine'));
      });

      test(
        'keeps addressable refs with same d-tag from different authors',
        () async {
          final authorA = 'a' * 64;
          final authorB = 'b' * 64;
          final videoA = _createVideoEventWithDTag(
            id: 'author-a-event',
            pubkey: authorA,
            dTag: 'same-d-tag',
            videoUrl: 'https://example.com/a.mp4',
            createdAt: 1704067200,
          );
          final videoB = _createVideoEventWithDTag(
            id: 'author-b-event',
            pubkey: authorB,
            dTag: 'same-d-tag',
            videoUrl: 'https://example.com/b.mp4',
            createdAt: 1704067300,
          );

          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [videoA, videoB]);

          final result = await repository.getVideosForList([
            '34236:$authorA:same-d-tag',
            '34236:$authorB:same-d-tag',
          ]);

          expect(
            result.map((video) => video.id),
            equals(['author-a-event', 'author-b-event']),
          );
        },
      );

      test(
        'deduplicates relay revisions in favor of the newer event',
        () async {
          final author = 'a' * 64;
          final firstCopy = _createVideoEventWithDTag(
            id: 'first-event-id',
            pubkey: author,
            dTag: 'same-d-tag',
            videoUrl: 'https://example.com/first.mp4',
            createdAt: 1704067200,
          );
          final secondCopy = _createVideoEventWithDTag(
            id: 'second-event-id',
            pubkey: author,
            dTag: 'same-d-tag',
            videoUrl: 'https://example.com/second.mp4',
            createdAt: 1704067300,
          );

          _answerQueriesFrom(mockNostrClient, [firstCopy, secondCopy]);

          final result = await repository.getVideosForList([
            'first-event-id',
            '34236:$author:same-d-tag',
          ]);

          expect(result, hasLength(1));
          expect(result.single.id, equals('second-event-id'));
        },
      );

      test('fetches mixed ref types in parallel', () async {
        final eventIdVideo = _createVideoEvent(
          id: 'event-video',
          pubkey: 'author-a',
          videoUrl: 'https://example.com/event.mp4',
          createdAt: 1704067200,
        );

        final addressableVideo = _createVideoEventWithDTag(
          id: 'addr-video',
          pubkey: 'author-b',
          dTag: 'vine-dtag',
          videoUrl: 'https://example.com/addressable.mp4',
          createdAt: 1704067300,
        );

        var callCount = 0;
        when(() => mockNostrClient.queryEvents(any())).thenAnswer((_) async {
          callCount++;
          if (callCount == 1) return [eventIdVideo];
          return [addressableVideo];
        });

        final result = await repository.getVideosForList([
          'event-video',
          '34236:author-b:vine-dtag',
        ]);

        expect(result, hasLength(2));
        expect(result[0].id, equals('event-video'));
        expect(result[1].vineId, equals('vine-dtag'));
      });

      test('preserves ref order in result', () async {
        final video1 = _createVideoEvent(
          id: 'video-1',
          pubkey: 'author',
          videoUrl: 'https://example.com/1.mp4',
          createdAt: 1000,
        );

        final video2 = _createVideoEvent(
          id: 'video-2',
          pubkey: 'author',
          videoUrl: 'https://example.com/2.mp4',
          createdAt: 3000,
        );

        final video3 = _createVideoEvent(
          id: 'video-3',
          pubkey: 'author',
          videoUrl: 'https://example.com/3.mp4',
          createdAt: 2000,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [video1, video2, video3]);

        // Request in specific order regardless of createdAt
        final result = await repository.getVideosForList([
          'video-3',
          'video-1',
          'video-2',
        ]);

        expect(result, hasLength(3));
        expect(result[0].id, equals('video-3'));
        expect(result[1].id, equals('video-1'));
        expect(result[2].id, equals('video-2'));
      });

      test('omits unresolved refs from result', () async {
        final video = _createVideoEvent(
          id: 'found-video',
          pubkey: 'author',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [video]);

        final result = await repository.getVideosForList([
          'found-video',
          'missing-video',
        ]);

        expect(result, hasLength(1));
        expect(result.first.id, equals('found-video'));
      });

      test(
        'reports filtered relay event IDs separately from missing refs',
        () async {
          final hidden = _createVideoEvent(
            id: 'hidden-video',
            pubkey: 'author',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1704067200,
          );
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [hidden]);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            contentFilter: (video) => video.id == hidden.id,
          );
          final filteredIds = <String>[];

          final result = await repo.getVideosForList(
            ['hidden-video', 'missing-video'],
            onContentFiltered: filteredIds.add,
          );

          expect(result, isEmpty);
          expect(filteredIds, ['hidden-video']);
        },
      );

      group('from Funnelcake', () {
        String videoIdFor(int index) =>
            (1000 + index).toRadixString(16).padLeft(64, '0');
        String authorFor(int index) => index.toRadixString(16).padLeft(64, '0');

        VideoStats statsFor(int index) => _createVideoStats(
          id: videoIdFor(index),
          pubkey: authorFor(index),
          dTag: 'd-$index',
          videoUrl: 'https://example.com/$index.mp4',
        );

        Event relayVideo(int index) => _createVideoEvent(
          id: videoIdFor(index),
          pubkey: authorFor(index),
          videoUrl: 'https://example.com/relay-$index.mp4',
          createdAt: 1704067200,
        );

        MockFunnelcakeApiClient availableApi() {
          final api = MockFunnelcakeApiClient();
          when(() => api.isAvailable).thenReturn(true);
          when(
            () => api.getVideosByCoordinates(any()),
          ).thenAnswer((_) async => []);
          when(
            () => api.getVideosByAuthor(pubkey: any(named: 'pubkey')),
          ).thenAnswer((_) async => const VideosByAuthorResponse(videos: []));
          return api;
        }

        void answerApi(
          MockFunnelcakeApiClient api,
          Future<List<VideoStats>> Function(List<String> ids) answer,
        ) {
          when(() => api.getVideosByIds(any())).thenAnswer(
            (invocation) =>
                answer(invocation.positionalArguments.first as List<String>),
          );
        }

        VideosRepository repositoryWith(
          MockFunnelcakeApiClient api, {
          BlockedVideoFilter? blockFilter,
          VideoContentFilter? feedShapeFilter,
          VideoContentFilter? contentFilter,
          DeletedVideoFilter? deletedFilter,
          VideoWarningLabelsResolver? warningLabelsResolver,
        }) => VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: api,
          blockFilter: blockFilter,
          feedShapeFilter: feedShapeFilter,
          contentFilter: contentFilter,
          deletedFilter: deletedFilter,
          warningLabelsResolver: warningLabelsResolver,
        );

        test(
          'resolves a 55-video public list in one coordinate request',
          () async {
            final api = availableApi();
            final rows = [for (var i = 0; i < 55; i++) statsFor(i)];
            when(
              () => api.getVideosByCoordinates(any()),
            ).thenAnswer((_) async => rows.reversed.toList());
            final coordinates = [
              for (final row in rows) '${row.kind}:${row.pubkey}:${row.dTag}',
            ];
            final result = await repositoryWith(
              api,
              blockFilter: (pubkey) => pubkey == rows.last.pubkey,
            ).getVideosForList(coordinates);
            expect(
              result.map((video) => video.id),
              rows.take(54).map((row) => row.id),
            );
            final batch =
                verify(
                      () => api.getVideosByCoordinates(captureAny()),
                    ).captured.single
                    as List<AId>;
            expect(batch.map((address) => address.toAString()), coordinates);
            verifyNever(() => mockNostrClient.queryEvents(any()));
          },
        );

        group('list feedback regressions', () {
          test(
            'normalizes a coordinate pubkey without changing its d-tag',
            () async {
              final api = availableApi();
              final author = authorFor(10);
              final row = _createVideoStats(
                id: videoIdFor(10),
                pubkey: author,
                dTag: 'Mixed:Tag',
                videoUrl: 'https://example.com/10.mp4',
              );
              when(
                () => api.getVideosByCoordinates(any()),
              ).thenAnswer((_) async => [row]);
              _answerQueriesFrom(mockNostrClient, []);
              final result = await repositoryWith(api).getVideosForList([
                '34236:${author.toUpperCase()}:Mixed:Tag',
              ]);
              expect(result.map((video) => video.id), [row.id]);
              final addresses =
                  verify(
                        () => api.getVideosByCoordinates(captureAny()),
                      ).captured.single
                      as List<AId>;
              expect(addresses.single.toAString(), '34236:$author:Mixed:Tag');
              verifyNever(() => mockNostrClient.queryEvents(any()));
            },
          );

          test(
            'reads the relay copy when a coordinate row has no playable media',
            () async {
              final api = availableApi();
              final row = _createVideoStats(
                id: videoIdFor(1),
                pubkey: authorFor(1),
                dTag: 'd-1',
                videoUrl: '',
              );
              when(
                () => api.getVideosByCoordinates(any()),
              ).thenAnswer((_) async => [row]);
              _answerQueriesFrom(mockNostrClient, [
                _createVideoEventWithDTag(
                  id: row.id,
                  pubkey: row.pubkey,
                  dTag: row.dTag,
                  videoUrl: 'https://example.com/relay.mp4',
                  createdAt: 1704067200,
                ),
              ]);
              final result = await repositoryWith(
                api,
              ).getVideosForList(['34236:${row.pubkey}:${row.dTag}']);
              expect(result.single.videoUrl, 'https://example.com/relay.mp4');
              verify(() => mockNostrClient.queryEvents(any())).called(1);
            },
          );

          test(
            'keeps hidden content refused when API media is absent',
            () async {
              final api = availableApi();
              final row = _createVideoStats(
                id: videoIdFor(1),
                pubkey: authorFor(1),
                dTag: 'd-1',
                videoUrl: '',
                moderationLabels: ['adult'],
              );
              when(
                () => api.getVideosByCoordinates(any()),
              ).thenAnswer((_) async => [row]);
              _answerQueriesFrom(mockNostrClient, [
                _createVideoEventWithDTag(
                  id: row.id,
                  pubkey: row.pubkey,
                  dTag: row.dTag,
                  videoUrl: 'https://example.com/relay.mp4',
                  createdAt: 1704067200,
                ),
              ]);
              var checks = 0;
              final result = await repositoryWith(
                api,
                contentFilter: (video) {
                  checks++;
                  return video.moderationLabels.contains('adult');
                },
              ).getVideosForList(['34236:${row.pubkey}:${row.dTag}']);
              expect(result, isEmpty);
              expect(checks, 1);
              verifyNever(() => mockNostrClient.queryEvents(any()));
            },
          );

          for (final restLabels in [true, false]) {
            test('retains missing-media warnings before relay fallback '
                '(REST labels $restLabels)', () async {
              final api = availableApi();
              final row = _createVideoStats(
                id: videoIdFor(1),
                pubkey: authorFor(1),
                dTag: 'd-1',
                videoUrl: '',
                moderationLabels: restLabels ? ['adult'] : [],
              );
              when(
                () => api.getVideosByCoordinates(any()),
              ).thenAnswer((_) async => [row]);
              _answerQueriesFrom(mockNostrClient, [
                _createVideoEventWithDTag(
                  id: row.id,
                  pubkey: row.pubkey,
                  dTag: row.dTag,
                  videoUrl: 'https://example.com/relay.mp4',
                  createdAt: 1704067200,
                ),
              ]);
              var checks = 0;
              final result = await repositoryWith(
                api,
                warningLabelsResolver: (_) {
                  checks++;
                  return ['adult'];
                },
              ).getVideosForList(['34236:${row.pubkey}:d-1']);
              expect(result, isEmpty);
              expect(checks, 1);
              verifyNever(() => mockNostrClient.queryEvents(any()));
            });
          }

          test(
            'reports a playable event ID the content filter hides',
            () async {
              final api = availableApi();
              final row = _createVideoStats(
                id: videoIdFor(1),
                pubkey: authorFor(1),
                dTag: 'filtered',
                videoUrl: 'https://example.com/filtered.mp4',
              );
              when(
                () => api.getVideosByIds([row.id]),
              ).thenAnswer((_) async => [row]);
              final filteredIds = <String>[];

              final result = await repositoryWith(
                api,
                contentFilter: (video) => video.id == row.id,
              ).getVideosForList([row.id], onContentFiltered: filteredIds.add);

              expect(result, isEmpty);
              expect(filteredIds, [row.id]);
            },
          );

          test(
            'reports an event ID the content filter hides with missing media',
            () async {
              final api = availableApi();
              final row = _createVideoStats(
                id: videoIdFor(1),
                pubkey: authorFor(1),
                dTag: 'filtered',
                videoUrl: '',
              );
              when(
                () => api.getVideosByIds([row.id]),
              ).thenAnswer((_) async => [row]);
              final filteredIds = <String>[];

              final result = await repositoryWith(
                api,
                contentFilter: (video) => video.id == row.id,
              ).getVideosForList([row.id], onContentFiltered: filteredIds.add);

              expect(result, isEmpty);
              expect(filteredIds, [row.id]);
              verifyNever(() => mockNostrClient.queryEvents(any()));
            },
          );

          test(
            'reports an event ID with known warnings and missing media',
            () async {
              final api = availableApi();
              final row = _createVideoStats(
                id: videoIdFor(1),
                pubkey: authorFor(1),
                dTag: 'warned',
                videoUrl: '',
              );
              when(
                () => api.getVideosByIds([row.id]),
              ).thenAnswer((_) async => [row]);
              final filteredIds = <String>[];
              final result = await repositoryWith(
                api,
                warningLabelsResolver: (_) => ['adult'],
              ).getVideosForList([row.id], onContentFiltered: filteredIds.add);

              expect(result, isEmpty);
              expect(filteredIds, [row.id]);
              verifyNever(() => mockNostrClient.queryEvents(any()));
            },
          );

          for (final refusal in [
            'blocked',
            'deleted',
            'expired',
            'reply',
            'shape',
          ]) {
            test('keeps a missing-media $refusal refusal answered', () async {
              final api = availableApi();
              final row = _createVideoStats(
                id: videoIdFor(1),
                pubkey: authorFor(1),
                dTag: 'd-1',
                videoUrl: '',
                rawTags: {
                  if (refusal == 'expired') 'expiration': '1',
                  if (refusal == 'reply') ...{
                    'E': videoIdFor(2),
                    'e': videoIdFor(2),
                  },
                },
              );
              when(
                () => api.getVideosByCoordinates(any()),
              ).thenAnswer((_) async => [row]);
              var checks = 0;
              bool refuse() {
                checks++;
                return true;
              }

              final repo = repositoryWith(
                api,
                blockFilter: refusal == 'blocked' ? (_) => refuse() : null,
                deletedFilter: refusal == 'deleted' ? (_) => refuse() : null,
                feedShapeFilter: refusal == 'shape' ? (_) => refuse() : null,
              );
              final result = await repo.getVideosForList([
                '34236:${row.pubkey}:d-1',
              ]);
              expect(result, isEmpty);
              if (['blocked', 'deleted', 'shape'].contains(refusal)) {
                expect(checks, 1);
              }
              verifyNever(() => mockNostrClient.queryEvents(any()));
            });
          }

          test(
            'chunks 101 coordinates without exceeding the server limit',
            () async {
              final api = availableApi();
              final rows = [for (var i = 0; i < 101; i++) statsFor(i)];
              final requests = <List<String>>[];
              when(() => api.getVideosByCoordinates(any())).thenAnswer((
                call,
              ) async {
                final addresses = call.positionalArguments.single as List<AId>;
                requests.add([for (final a in addresses) a.toAString()]);
                return [
                  for (final r in rows)
                    if (addresses.any(
                      (a) => a.pubkey == r.pubkey && a.dTag == r.dTag,
                    ))
                      r,
                ];
              });
              final coordinates = [
                for (final r in rows) '${r.kind}:${r.pubkey}:${r.dTag}',
              ];
              final result = await repositoryWith(
                api,
              ).getVideosForList(coordinates);
              expect(result.map((r) => r.id), rows.map((r) => r.id));
              expect(requests, [
                coordinates.take(100).toList(),
                coordinates.skip(100).toList(),
              ]);
              verifyNever(() => mockNostrClient.queryEvents(any()));
            },
          );

          test(
            'propagates a later programming error after parallel reads start',
            () async {
              final api = availableApi();
              final rows = [for (var i = 0; i < 16; i++) statsFor(i)];
              final started = Completer<void>();
              final first = Completer<List<VideoStats>>();
              var reads = 0;
              when(() => api.getVideosByCoordinates(any())).thenAnswer((call) {
                if (++reads == 1) {
                  started.complete();
                  return first.future;
                }
                throw StateError('synthetic programming error');
              });
              final result = repositoryWith(api).watchVideosForList(
                [for (final r in rows) '${r.kind}:${r.pubkey}:${r.dTag}'],
                prioritizeFirstPage: true,
              ).toList();
              final expectation = expectLater(
                result,
                throwsA(
                  isA<ParallelWaitError<Object?, Object?>>().having(
                    (error) => error.toString(),
                    'original cause',
                    contains('synthetic programming error'),
                  ),
                ),
              );
              await started.future;
              try {
                expect(reads, 2);
              } finally {
                first.complete(rows.take(8).toList());
              }
              await expectation;
            },
          );

          test(
            'starts both pages before the first response completes',
            () async {
              final api = availableApi();
              final rows = [for (var i = 0; i < 16; i++) statsFor(i)];
              final firstStarted = Completer<void>();
              final first = Completer<List<VideoStats>>();
              final rest = Completer<List<VideoStats>>();
              final requests = <List<String>>[];
              when(() => api.getVideosByCoordinates(any())).thenAnswer((call) {
                final addresses = call.positionalArguments.single as List<AId>;
                requests.add([for (final a in addresses) a.toAString()]);
                if (requests.length == 1) {
                  firstStarted.complete();
                  return first.future;
                }
                return rest.future;
              });
              final coordinates = [
                for (final r in rows) '${r.kind}:${r.pubkey}:${r.dTag}',
              ];
              final done = repositoryWith(api)
                  .watchVideosForList(coordinates, prioritizeFirstPage: true)
                  .toList();
              await firstStarted.future;
              try {
                expect(requests, [
                  coordinates.take(8).toList(),
                  coordinates.skip(8).toList(),
                ]);
              } finally {
                first.complete(rows.take(8).toList());
                rest.complete(rows.skip(8).toList());
                await done;
              }
            },
          );

          test(
            'keeps whole-list reads in one bulk request by default',
            () async {
              final api = availableApi();
              final rows = [for (var i = 0; i < 16; i++) statsFor(i)];
              when(
                () => api.getVideosByCoordinates(any()),
              ).thenAnswer((_) async => rows);
              final coordinates = [
                for (final r in rows) '${r.kind}:${r.pubkey}:${r.dTag}',
              ];
              final result = await repositoryWith(
                api,
              ).watchVideosForList(coordinates).last;
              expect(result.map((r) => r.id), rows.map((r) => r.id));
              final requests = verify(
                () => api.getVideosByCoordinates(captureAny()),
              ).captured.cast<List<AId>>();
              expect(
                requests
                    .map((a) => a.map((r) => r.toAString()).toList())
                    .toList(),
                [coordinates],
              );
            },
          );

          test(
            'reads only a missing coordinate after a partial bulk answer',
            () async {
              final api = availableApi();
              when(
                () => api.getVideosByCoordinates(any()),
              ).thenAnswer((_) async => [statsFor(1)]);
              _answerQueriesFrom(mockNostrClient, [
                _createVideoEventWithDTag(
                  id: videoIdFor(2),
                  pubkey: authorFor(2),
                  dTag: 'd-2',
                  videoUrl: 'https://example.com/relay-2.mp4',
                  createdAt: 1704067200,
                ),
              ]);
              final result = await repositoryWith(api).getVideosForList([
                '34236:${authorFor(2)}:d-2',
                '34236:${authorFor(1)}:d-1',
              ]);
              expect(result.map((r) => r.id), [videoIdFor(2), videoIdFor(1)]);
              final filters =
                  verify(
                        () => mockNostrClient.queryEvents(captureAny()),
                      ).captured.single
                      as List<Filter>;
              expect(filters.single.authors, [authorFor(2)]);
              expect(filters.single.t, isNull);
              expect(filters.single.d, ['d-2']);
            },
          );

          test(
            'falls back to relays after a failed coordinate batch',
            () async {
              final api = availableApi();
              when(
                () => api.getVideosByCoordinates(any()),
              ).thenThrow(const FunnelcakeTimeoutException('bulk'));
              _answerQueriesFrom(mockNostrClient, [
                _createVideoEventWithDTag(
                  id: videoIdFor(1),
                  pubkey: authorFor(1),
                  dTag: 'd-1',
                  videoUrl: 'https://example.com/relay-1.mp4',
                  createdAt: 1704067200,
                ),
              ]);
              final result = await repositoryWith(
                api,
              ).getVideosForList(['34236:${authorFor(1)}:d-1']);
              expect(result.single.id, videoIdFor(1));
              verify(() => mockNostrClient.queryEvents(any())).called(1);
            },
          );

          test(
            'deduplicates an event id and its returned coordinate revision',
            () async {
              final api = availableApi();
              answerApi(api, (_) async => [statsFor(1)]);
              final newest = _createVideoStats(
                id: videoIdFor(3),
                pubkey: authorFor(1),
                dTag: 'd-1',
                videoUrl: 'https://example.com/3.mp4',
                createdAt: 1704067201,
              );
              when(
                () => api.getVideosByCoordinates(any()),
              ).thenAnswer((_) async => [newest]);
              final result = await repositoryWith(
                api,
              ).getVideosForList([videoIdFor(1), '34236:${authorFor(1)}:d-1']);
              expect(result.map((r) => r.id), [newest.id]);
              verifyNever(() => mockNostrClient.queryEvents(any()));
            },
          );

          for (final count in [15, 16]) {
            test(
              'splits exactly at sixteen references when opted in: $count',
              () async {
                final api = availableApi();
                final rows = [for (var i = 0; i < count; i++) statsFor(i)];
                final coordinates = [
                  for (final r in rows) '${r.kind}:${r.pubkey}:${r.dTag}',
                ];
                final requests = <List<String>>[];
                when(() => api.getVideosByCoordinates(any())).thenAnswer((
                  call,
                ) async {
                  final addresses =
                      call.positionalArguments.single as List<AId>;
                  requests.add([for (final a in addresses) a.toAString()]);
                  return [
                    for (final r in rows)
                      if (addresses.any(
                        (a) => a.pubkey == r.pubkey && a.dTag == r.dTag,
                      ))
                        r,
                  ];
                });
                final result = await repositoryWith(api)
                    .watchVideosForList(coordinates, prioritizeFirstPage: true)
                    .last;
                expect(result.map((r) => r.id), rows.map((r) => r.id));
                expect(
                  requests,
                  count == 15
                      ? [coordinates]
                      : [
                          coordinates.take(8).toList(),
                          coordinates.skip(8).toList(),
                        ],
                );
              },
            );
          }

          test(
            'sends only valid coordinates and bounds d-tags by UTF-8 bytes',
            () async {
              final api = availableApi();
              final ascii = 'x' * 4096;
              final unicode = 'é' * 2048;
              final rows = [
                statsFor(1),
                _createVideoStats(
                  id: videoIdFor(2),
                  pubkey: authorFor(2),
                  dTag: ascii,
                  videoUrl: 'https://example.com/2.mp4',
                ),
                _createVideoStats(
                  id: videoIdFor(3),
                  pubkey: authorFor(3),
                  dTag: unicode,
                  videoUrl: 'https://example.com/3.mp4',
                ),
              ];
              when(
                () => api.getVideosByCoordinates(any()),
              ).thenAnswer((_) async => rows);
              _answerQueriesFrom(mockNostrClient, []);
              final valid = [
                for (final r in rows) '${r.kind}:${r.pubkey}:${r.dTag}',
              ];
              await repositoryWith(api).getVideosForList([
                ...valid,
                '34236:${authorFor(1)}:',
                '34236:not-a-pubkey:clip',
                '34236:${authorFor(1)}:${'x' * 4097}',
                '34236:${authorFor(1)}:${'é' * 2049}',
                '1:${authorFor(1)}:clip',
              ]);
              final requests = verify(
                () => api.getVideosByCoordinates(captureAny()),
              ).captured.cast<List<AId>>();
              expect(requests.single.map((a) => a.toAString()), valid);
              verifyNever(() => api.getVideosByIds(any()));
            },
          );
        });

        test('answers event ids in list order and skips the relays', () async {
          final api = availableApi();
          answerApi(api, (_) async => [statsFor(1), statsFor(2)]);

          final result = await repositoryWith(api).getVideosForList([
            videoIdFor(2),
            videoIdFor(1),
          ]);

          expect(
            result.map((video) => video.id),
            equals([videoIdFor(2), videoIdFor(1)]),
          );
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test('keeps the engagement counts Funnelcake sends', () async {
          final api = availableApi();
          answerApi(
            api,
            (_) async => [
              _createVideoStats(
                id: videoIdFor(1),
                pubkey: authorFor(1),
                dTag: 'd-1',
                videoUrl: 'https://example.com/1.mp4',
                reactions: 6,
                comments: 2,
                reposts: 1,
              ),
            ],
          );

          final videos = await repositoryWith(
            api,
          ).getVideosForList([videoIdFor(1)]);

          expect(videos.single.nostrLikeCount, 6);
          expect(videos.single.nostrCommentCount, 2);
          expect(videos.single.nostrRepostCount, 1);
          verifyNever(() => api.getBulkVideoStats(any()));
        });

        test('asks for a hundred ids per request', () async {
          final api = availableApi();
          answerApi(api, (_) async => const []);
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          await repositoryWith(api).getVideosForList([
            for (var i = 0; i < 150; i++) videoIdFor(i),
          ]);

          final requests = verify(
            () => api.getVideosByIds(captureAny()),
          ).captured.cast<List<String>>();
          expect(
            requests,
            equals([
              [for (var i = 0; i < 100; i++) videoIdFor(i)],
              [for (var i = 100; i < 150; i++) videoIdFor(i)],
            ]),
          );
        });

        test(
          'reads the relays only for ids Funnelcake did not return',
          () async {
            final api = availableApi();
            answerApi(api, (_) async => [statsFor(1)]);
            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [relayVideo(2)]);

            final result = await repositoryWith(api).getVideosForList([
              videoIdFor(2),
              videoIdFor(1),
            ]);

            expect(
              result.map((video) => video.id),
              equals([videoIdFor(2), videoIdFor(1)]),
            );
            final filters =
                verify(
                      () => mockNostrClient.queryEvents(captureAny()),
                    ).captured.single
                    as List<Filter>;
            expect(filters.single.ids, equals([videoIdFor(2)]));
          },
        );

        test('reads the relays for the ids of a request that failed', () async {
          final api = availableApi();
          answerApi(api, (ids) async {
            if (ids.length == 100) return [statsFor(0)];
            throw const FunnelcakeTimeoutException('bulk');
          });
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [relayVideo(100)]);

          final result = await repositoryWith(api).getVideosForList([
            for (var i = 0; i < 101; i++) videoIdFor(i),
          ]);

          expect(
            result.map((video) => video.id),
            equals([videoIdFor(0), videoIdFor(100)]),
          );
          final filters =
              verify(
                    () => mockNostrClient.queryEvents(captureAny()),
                  ).captured.single
                  as List<Filter>;
          expect(filters.single.ids, contains(videoIdFor(100)));
          expect(filters.single.ids, isNot(contains(videoIdFor(0))));
        });

        test(
          'trusts an answer whose videos the viewer filters all out',
          () async {
            final api = availableApi();
            answerApi(api, (_) async => [statsFor(1)]);

            final result = await repositoryWith(
              api,
              blockFilter: (pubkey) => pubkey == authorFor(1),
            ).getVideosForList([videoIdFor(1)]);

            expect(result, isEmpty);
            verifyNever(() => mockNostrClient.queryEvents(any()));
          },
        );

        test('asks for event ids in lowercase, and nothing else', () async {
          final api = availableApi();
          answerApi(api, (_) async => [statsFor(1)]);
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          final result = await repositoryWith(api).getVideosForList([
            'not-an-event-id',
            videoIdFor(1).toUpperCase(),
          ]);

          expect(
            result.map((video) => video.id),
            equals([videoIdFor(1)]),
          );
          verify(() => api.getVideosByIds([videoIdFor(1)])).called(1);
        });

        test(
          'resolves external video kinds by event id on the relays',
          () async {
            final api = availableApi();
            answerApi(api, (_) async => const []);
            final events = [
              for (final (index, kind) in [
                (1, NIP71VideoKinds.normalVideo),
                (2, NIP71VideoKinds.shortVideo),
                (3, NIP71VideoKinds.addressableNormalVideo),
              ])
                _createVideoEventWithDTag(
                  id: videoIdFor(index),
                  pubkey: authorFor(index),
                  dTag: 'd-$index',
                  videoUrl: 'https://example.com/$index.mp4',
                  createdAt: 1704067200,
                  kind: kind,
                ),
            ];
            when(() => mockNostrClient.queryEvents(any())).thenAnswer((
              invocation,
            ) async {
              final filters =
                  invocation.positionalArguments.single as List<Filter>;
              return events.where(filters.single.checkEvent).toList();
            });

            final result = await repositoryWith(api).watchVideosForList([
              videoIdFor(1).toUpperCase(),
              videoIdFor(2),
              videoIdFor(3),
            ], includeFeedShape: false).last;

            expect(result.map((video) => video.id), [
              videoIdFor(1),
              videoIdFor(2),
              videoIdFor(3),
            ]);
          },
        );

        test('reads coordinates from the relays', () async {
          final api = availableApi();
          answerApi(api, (_) async => [statsFor(1)]);
          final author = authorFor(9);
          when(() => mockNostrClient.queryEvents(any())).thenAnswer(
            (_) async => [
              _createVideoEventWithDTag(
                id: videoIdFor(9),
                pubkey: author,
                dTag: 'vine-9',
                videoUrl: 'https://example.com/9.mp4',
                createdAt: 1704067200,
              ),
            ],
          );

          final result = await repositoryWith(api).getVideosForList([
            '34236:$author:vine-9',
            videoIdFor(1),
          ]);

          expect(
            result.map((video) => video.id),
            equals([videoIdFor(9), videoIdFor(1)]),
          );
          verify(() => api.getVideosByIds([videoIdFor(1)])).called(1);
        });

        test('skips the feed-shape filter only when asked', () async {
          final api = availableApi();
          answerApi(api, (_) async => [statsFor(1)]);
          final repo = repositoryWith(api, feedShapeFilter: (_) => true);

          final filtered = await repo.getVideosForList([videoIdFor(1)]);
          final kept = await repo.getVideosForList(
            [videoIdFor(1)],
            includeFeedShape: false,
          );

          expect(filtered, isEmpty);
          expect(kept.map((video) => video.id), equals([videoIdFor(1)]));
        });

        group('watchVideosForList', () {
          test(
            'shows eight videos before the rest of a public list arrives',
            () async {
              final api = availableApi();
              final rows = [for (var i = 0; i < 55; i++) statsFor(i)];
              final rest = Completer<List<VideoStats>>();
              final requests = <int>[];
              when(() => api.getVideosByCoordinates(any())).thenAnswer((
                call,
              ) async {
                final addresses = call.positionalArguments.single as List<AId>;
                requests.add(addresses.length);
                if (requests.length == 1) {
                  return rows.take(addresses.length).toList();
                }
                return rest.future;
              });
              final pages = StreamIterator(
                repositoryWith(api).watchVideosForList([
                  for (final r in rows) '${r.kind}:${r.pubkey}:${r.dTag}',
                ], prioritizeFirstPage: true),
              );
              addTearDown(pages.cancel);
              expect(await pages.moveNext(), isTrue);
              expect(
                pages.current.map((v) => v.id),
                rows.take(8).map((r) => r.id),
              );
              rest.complete(rows.skip(8).toList());
              expect(await pages.moveNext(), isTrue);
              expect(pages.current.map((v) => v.id), rows.map((r) => r.id));
              expect(await pages.moveNext(), isFalse);
              expect(requests, [8, 47]);
            },
          );

          test(
            'replaces an older event ID with the resolved revision',
            () async {
              final api = availableApi();
              answerApi(api, (_) async => [statsFor(1), statsFor(2)]);
              _answerQueriesFrom(mockNostrClient, [
                _createVideoEventWithDTag(
                  id: videoIdFor(3),
                  pubkey: authorFor(1),
                  dTag: 'd-1',
                  videoUrl: 'https://example.com/edited.mp4',
                  createdAt: 1704067201,
                  publishedAt: 1704067200,
                ),
              ]);

              final emissions = await repositoryWith(api).watchVideosForList([
                videoIdFor(1),
                videoIdFor(2),
                '34236:${authorFor(1)}:d-1',
              ]).toList();

              expect(emissions.map((videos) => videos.map((v) => v.id)), [
                [videoIdFor(1), videoIdFor(2)],
                [videoIdFor(3), videoIdFor(2)],
              ]);
            },
          );

          test('emits Funnelcake videos before the relays answer', () async {
            final api = availableApi();
            answerApi(api, (_) async => [statsFor(1)]);
            final relays = Completer<List<Event>>();
            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) => relays.future);

            final emissions = <List<String>>[];
            final done = repositoryWith(api)
                .watchVideosForList([videoIdFor(1), videoIdFor(2)])
                .forEach(
                  (videos) => emissions.add([
                    for (final video in videos) video.id,
                  ]),
                );
            await pumpEventQueue();

            expect(
              emissions,
              equals([
                [videoIdFor(1)],
              ]),
            );

            relays.complete([relayVideo(2)]);
            await done;

            expect(
              emissions,
              equals([
                [videoIdFor(1)],
                [videoIdFor(1), videoIdFor(2)],
              ]),
            );
          });

          test('emits once when Funnelcake answers every ref', () async {
            final api = availableApi();
            answerApi(api, (_) async => [statsFor(1)]);

            final emissions = await repositoryWith(
              api,
            ).watchVideosForList([videoIdFor(1)]).toList();

            expect(emissions, hasLength(1));
            expect(
              emissions.single.map((video) => video.id),
              equals([videoIdFor(1)]),
            );
          });

          test('waits for the relays when Funnelcake returns none', () async {
            final api = availableApi();
            answerApi(api, (_) async => const []);
            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [relayVideo(1)]);

            final emissions = await repositoryWith(
              api,
            ).watchVideosForList([videoIdFor(1)]).toList();

            expect(emissions, hasLength(1));
            expect(
              emissions.single.map((video) => video.id),
              equals([videoIdFor(1)]),
            );
          });

          test('keeps a relay-only list away from Funnelcake', () async {
            final api = availableApi();
            final author = authorFor(9);
            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [relayVideo(1)]);
            when(() => mockNostrClient.readEvents(any())).thenAnswer(
              (_) async => QueryResult(
                events: [
                  _createVideoEventWithDTag(
                    id: videoIdFor(9),
                    pubkey: author,
                    dTag: 'vine-9',
                    videoUrl: 'https://example.com/9.mp4',
                    createdAt: 1704067200,
                  ),
                ],
                endedBy: QueryEnd.complete,
              ),
            );

            final emissions = await repositoryWith(api).watchVideosForList(
              ['34236:$author:vine-9', videoIdFor(1)],
              relayOnly: true,
            ).toList();

            expect(emissions, hasLength(1));
            expect(
              emissions.single.map((video) => video.id),
              equals([videoIdFor(9), videoIdFor(1)]),
            );
            verifyZeroInteractions(api);
          });
        });
      });
    });
    group('getProfileVideos', () {
      test('returns empty list when no events found', () async {
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => <Event>[]);

        final result = await repository.getProfileVideos(
          authorPubkey: 'test-pubkey',
        );

        expect(result, isEmpty);
        verify(() => mockNostrClient.queryEvents(any())).called(1);
      });

      test('queries with correct filter for single author', () async {
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => <Event>[]);

        const authorPubkey = 'user-pubkey-123';
        await repository.getProfileVideos(
          authorPubkey: authorPubkey,
          limit: 10,
        );

        final captured = verify(
          () => mockNostrClient.queryEvents(captureAny()),
        ).captured;
        final filters = captured.first as List<Filter>;

        expect(filters, hasLength(1));
        expect(filters.first.kinds, contains(EventKind.videoVertical));
        expect(filters.first.authors, equals([authorPubkey]));
        expect(filters.first.limit, equals(10));
      });

      test('passes until parameter for pagination', () async {
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => <Event>[]);

        const until = 1704067200;
        await repository.getProfileVideos(
          authorPubkey: 'test-pubkey',
          until: until,
        );

        final captured = verify(
          () => mockNostrClient.queryEvents(captureAny()),
        ).captured;
        final filters = captured.first as List<Filter>;

        expect(filters.first.until, equals(until));
      });

      test('transforms and filters events correctly', () async {
        final event = _createVideoEvent(
          id: 'profile-video-123',
          pubkey: 'user-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final result = await repository.getProfileVideos(
          authorPubkey: 'user-pubkey',
        );

        expect(result, hasLength(1));
        expect(result.first.id, equals('profile-video-123'));
        expect(result.first.pubkey, equals('user-pubkey'));
      });

      test('filters out videos without valid URL', () async {
        final validEvent = _createVideoEvent(
          id: 'valid-id',
          pubkey: 'user-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );
        final invalidEvent = _createVideoEvent(
          id: 'invalid-id',
          pubkey: 'user-pubkey',
          videoUrl: null,
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [validEvent, invalidEvent]);

        final result = await repository.getProfileVideos(
          authorPubkey: 'user-pubkey',
        );

        expect(result, hasLength(1));
        expect(result.first.id, equals('valid-id'));
      });

      test('sorts videos by creation time (newest first)', () async {
        final olderEvent = _createVideoEvent(
          id: 'older',
          pubkey: 'user-pubkey',
          videoUrl: 'https://example.com/old.mp4',
          createdAt: 1704067200,
        );
        final newerEvent = _createVideoEvent(
          id: 'newer',
          pubkey: 'user-pubkey',
          videoUrl: 'https://example.com/new.mp4',
          createdAt: 1704153600,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [olderEvent, newerEvent]);

        final result = await repository.getProfileVideos(
          authorPubkey: 'user-pubkey',
        );

        expect(result, hasLength(2));
        expect(result.first.id, equals('newer'));
        expect(result.last.id, equals('older'));
      });

      test('uses default limit of 5 when not specified', () async {
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => <Event>[]);

        await repository.getProfileVideos(authorPubkey: 'test-pubkey');

        final captured = verify(
          () => mockNostrClient.queryEvents(captureAny()),
        ).captured;
        final filters = captured.first as List<Filter>;

        expect(filters.first.limit, equals(25));
      });
    });

    group('getPopularVideosPage', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(
          () => mockFunnelcakeClient.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        when(
          () => mockFunnelcakeClient.getV2PopularVideosPage(
            variant: any(named: 'variant'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            before: any(named: 'before'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          final stats = await mockFunnelcakeClient.getV2PopularVideos(
            variant:
                invocation.namedArguments[#variant] as PopularVideosVariant,
            limit: invocation.namedArguments[#limit] as int? ?? 25,
            before: invocation.namedArguments[#before] as int?,
          );
          return V2PopularVideosResponse(videos: stats);
        });
      });

      test(
        'passes viewer language and country hints to v2 popular API',
        () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((_) async => const []);

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getPopularVideosPage(
            variant: PopularVideosVariant.native,
            preferredLanguages: const ['pt'],
            viewerCountry: 'BR',
          );

          verify(
            () => mockFunnelcakeClient.getV2PopularVideosPage(
              variant: PopularVideosVariant.native,
              limit: 25,
              preferredLanguages: const ['pt'],
              viewerCountry: 'BR',
            ),
          ).called(1);
        },
      );

      test(
        'reuses the cached page when only the country hint changes',
        () async {
          // The country hint comes from a 250ms-timeout geo lookup that
          // yields null on a slow network. If it forked the cache key,
          // this second call would miss the cache and hit the API again.
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'native-1',
                pubkey: 'pubkey-1',
                dTag: 'native-dtag-1',
                videoUrl: 'https://example.com/native-1.mp4',
              ),
            ],
          );

          final feedCache = InMemoryFeedCache();
          final repositoryWithCache = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: feedCache,
          );

          final first = await repositoryWithCache.getPopularVideosPage(
            variant: PopularVideosVariant.native,
            preferredLanguages: const ['pt'],
          );
          final second = await repositoryWithCache.getPopularVideosPage(
            variant: PopularVideosVariant.native,
            preferredLanguages: const ['pt'],
            viewerCountry: 'BR',
          );

          expect(
            second.videos.map((video) => video.id),
            equals(first.videos.map((video) => video.id)),
          );
          verify(
            () => mockFunnelcakeClient.getV2PopularVideosPage(
              variant: PopularVideosVariant.native,
              limit: 25,
              preferredLanguages: const ['pt'],
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).called(1);
        },
      );

      test(
        'native variant continues paging until it fills a native-only page',
        () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final before = invocation.namedArguments[#before] as int?;
            if (before == null) {
              return [
                _createVideoStats(
                  id: 'vine-1',
                  pubkey: 'pubkey-1',
                  dTag: 'vine-1',
                  videoUrl: 'https://example.com/vine-1.mp4',
                  rawTags: const {'platform': 'vine'},
                ),
                _createVideoStats(
                  id: 'vine-2',
                  pubkey: 'pubkey-2',
                  dTag: 'vine-2',
                  videoUrl: 'https://example.com/vine-2.mp4',
                  createdAt: 1_704_067_199,
                  rawTags: const {'platform': 'vine'},
                ),
              ];
            }
            expect(before, equals(1_704_067_198));
            return [
              _createVideoStats(
                id: 'native-popular-1',
                pubkey: 'pubkey-3',
                dTag: 'native-dtag-1',
                videoUrl: 'https://example.com/native1.mp4',
                createdAt: 1_704_067_198,
              ),
              _createVideoStats(
                id: 'native-popular-2',
                pubkey: 'pubkey-4',
                dTag: 'native-dtag-2',
                videoUrl: 'https://example.com/native2.mp4',
                createdAt: 1_704_067_197,
              ),
            ];
          });

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getPopularVideosPage(
            variant: PopularVideosVariant.native,
            limit: 2,
          );

          expect(result.videos.map((video) => video.id), [
            'native-popular-1',
            'native-popular-2',
          ]);
          expect(result.nextCursor, equals('before:1704067196'));
          expect(result.hasMore, isTrue);
          verify(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: PopularVideosVariant.native,
              limit: 2,
              before: any(named: 'before'),
            ),
          ).called(2);
          verifyNever(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          );
        },
      );

      test(
        'native variant reports source exhaustion after client-side filtering',
        () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'vine-only',
                pubkey: 'pubkey-1',
                dTag: 'vine-only',
                videoUrl: 'https://example.com/vine-only.mp4',
                rawTags: const {'platform': 'vine'},
              ),
            ],
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getPopularVideosPage(
            variant: PopularVideosVariant.native,
            limit: 2,
          );

          expect(result.videos, isEmpty);
          expect(result.nextCursor, isNull);
          expect(result.hasMore, isFalse);
        },
      );

      test('classic variant filters out stray native rows', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getV2PopularVideos(
            variant: any(named: 'variant'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => [
            _createVideoStats(
              id: 'classic-visible',
              pubkey: 'pubkey-1',
              dTag: 'classic-visible',
              videoUrl: 'https://example.com/classic.mp4',
              rawTags: const {'platform': 'vine'},
            ),
            _createVideoStats(
              id: 'native-stray',
              pubkey: 'pubkey-2',
              dTag: 'native-stray',
              videoUrl: 'https://example.com/native.mp4',
            ),
          ],
        );

        final repositoryWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repositoryWithApi.getPopularVideosPage(
          variant: PopularVideosVariant.classic,
          limit: 2,
        );

        expect(result.videos.map((video) => video.id), ['classic-visible']);
      });

      test(
        'caches the first v2 popular page with its cursor metadata',
        () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          var callCount = 0;
          when(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async {
            callCount += 1;
            return [
              _createVideoStats(
                id: 'native-popular-call-$callCount',
                pubkey: 'pubkey-$callCount',
                dTag: 'native-dtag-$callCount',
                videoUrl: 'https://example.com/native-$callCount.mp4',
              ),
            ];
          });

          final feedCache = InMemoryFeedCache();
          final repositoryWithCache = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: feedCache,
          );

          final skipped = await repositoryWithCache.getPopularVideosPage(
            variant: PopularVideosVariant.native,
            skipCache: true,
          );
          final fresh = await repositoryWithCache.getPopularVideosPage(
            variant: PopularVideosVariant.native,
          );
          final cached = await repositoryWithCache.getPopularVideosPage(
            variant: PopularVideosVariant.native,
          );

          expect(skipped.videos.first.id, equals('native-popular-call-1'));
          expect(fresh.videos.first.id, equals('native-popular-call-2'));
          expect(cached.videos.first.id, equals('native-popular-call-2'));
          expect(cached.nextCursor, equals(fresh.nextCursor));
          expect(cached.hasMore, equals(fresh.hasMore));
          verify(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: PopularVideosVariant.native,
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).called(2);
        },
      );

      test('caches an empty v2 popular page so it is not refetched', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getV2PopularVideos(
            variant: any(named: 'variant'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async => const <VideoStats>[]);

        final feedCache = InMemoryFeedCache();
        final repositoryWithCache = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          inMemoryFeedCache: feedCache,
        );

        final fresh = await repositoryWithCache.getPopularVideosPage(
          variant: PopularVideosVariant.native,
        );
        final cached = await repositoryWithCache.getPopularVideosPage(
          variant: PopularVideosVariant.native,
        );

        expect(fresh.videos, isEmpty);
        expect(fresh.hasMore, isFalse);
        expect(cached.videos, isEmpty);
        expect(cached.hasMore, isFalse);
        verify(
          () => mockFunnelcakeClient.getV2PopularVideos(
            variant: PopularVideosVariant.native,
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).called(1);
      });

      test('caches a full v2 popular page that still has more', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getV2PopularVideos(
            variant: any(named: 'variant'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => [
            _createVideoStats(
              id: 'native-1',
              pubkey: 'pubkey-1',
              dTag: 'native-dtag-1',
              videoUrl: 'https://example.com/native-1.mp4',
            ),
            _createVideoStats(
              id: 'native-2',
              pubkey: 'pubkey-2',
              dTag: 'native-dtag-2',
              videoUrl: 'https://example.com/native-2.mp4',
              createdAt: 1_704_067_199,
            ),
          ],
        );

        final feedCache = InMemoryFeedCache();
        final repositoryWithCache = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          inMemoryFeedCache: feedCache,
        );

        final fresh = await repositoryWithCache.getPopularVideosPage(
          variant: PopularVideosVariant.native,
          limit: 2,
        );
        final cached = await repositoryWithCache.getPopularVideosPage(
          variant: PopularVideosVariant.native,
          limit: 2,
        );

        expect(fresh.videos.map((video) => video.id), ['native-1', 'native-2']);
        expect(fresh.hasMore, isTrue);
        expect(fresh.nextCursor, equals('before:1704067198'));
        expect(cached.videos.map((video) => video.id), [
          'native-1',
          'native-2',
        ]);
        expect(cached.hasMore, isTrue);
        expect(cached.nextCursor, equals(fresh.nextCursor));
        verify(
          () => mockFunnelcakeClient.getV2PopularVideos(
            variant: PopularVideosVariant.native,
            limit: 2,
            before: any(named: 'before'),
          ),
        ).called(1);
      });

      test(
        'restores legacy cached timestamp cursors as before cursors',
        () async {
          final feedCache = InMemoryFeedCache()
            ..set(
              'popular:v2:${PopularVideosVariant.native.name}',
              HomeFeedResult(
                videos: [
                  VideoEvent(
                    id: 'cached-native',
                    pubkey: 'cached-pubkey',
                    createdAt: 1_704_067_200,
                    content: '',
                    timestamp: DateTime.fromMillisecondsSinceEpoch(
                      1_704_067_200 * 1000,
                    ),
                  ),
                ],
                nextCursor: 1_704_067_198,
                hasMore: true,
              ),
            );
          final repositoryWithCache = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: feedCache,
          );

          final cached = await repositoryWithCache.getPopularVideosPage(
            variant: PopularVideosVariant.native,
            limit: 1,
          );

          expect(cached.videos.map((video) => video.id), ['cached-native']);
          expect(cached.nextCursor, equals('before:1704067198'));
          expect(cached.hasMore, isTrue);
          verifyNever(
            () => mockFunnelcakeClient.getV2PopularVideosPage(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              before: any(named: 'before'),
            ),
          );
        },
      );

      test('continues v2 popular pagination with the server cursor', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getV2PopularVideosPage(
            variant: any(named: 'variant'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          expect(invocation.namedArguments[#before], isNull);
          if (cursor == null) {
            return V2PopularVideosResponse(
              videos: [
                _createVideoStats(
                  id: 'native-1',
                  pubkey: 'pubkey-1',
                  dTag: 'native-dtag-1',
                  videoUrl: 'https://example.com/native-1.mp4',
                ),
                _createVideoStats(
                  id: 'native-2',
                  pubkey: 'pubkey-2',
                  dTag: 'native-dtag-2',
                  videoUrl: 'https://example.com/native-2.mp4',
                  createdAt: 1_704_067_199,
                ),
              ],
              hasMore: true,
              nextCursor: 'o:2',
            );
          }
          expect(cursor, equals('o:2'));
          return V2PopularVideosResponse(
            videos: [
              _createVideoStats(
                id: 'native-3',
                pubkey: 'pubkey-3',
                dTag: 'native-dtag-3',
                videoUrl: 'https://example.com/native-3.mp4',
                createdAt: 1_704_067_300,
              ),
            ],
            hasMore: false,
          );
        });

        final repositoryWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final first = await repositoryWithApi.getPopularVideosPage(
          variant: PopularVideosVariant.native,
          limit: 2,
        );
        final second = await repositoryWithApi.getPopularVideosPage(
          variant: PopularVideosVariant.native,
          limit: 2,
          cursor: first.nextCursor,
        );

        expect(first.nextCursor, equals('o:2'));
        expect(first.hasMore, isTrue);
        expect(second.videos.map((video) => video.id), ['native-3']);
        expect(second.hasMore, isFalse);
        verify(
          () => mockFunnelcakeClient.getV2PopularVideosPage(
            variant: PopularVideosVariant.native,
            limit: 2,
            cursor: any(named: 'cursor'),
            before: any(named: 'before'),
          ),
        ).called(2);
      });

      test('stops paging when the server repeats an opaque cursor', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getV2PopularVideosPage(
            variant: any(named: 'variant'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          expect(invocation.namedArguments[#cursor], equals('o:same'));
          expect(invocation.namedArguments[#before], isNull);
          return V2PopularVideosResponse(
            videos: [
              _createVideoStats(
                id: 'native-1',
                pubkey: 'pubkey-1',
                dTag: 'native-dtag-1',
                videoUrl: 'https://example.com/native-1.mp4',
              ),
              _createVideoStats(
                id: 'native-2',
                pubkey: 'pubkey-2',
                dTag: 'native-dtag-2',
                videoUrl: 'https://example.com/native-2.mp4',
                createdAt: 1_704_067_199,
              ),
            ],
            hasMore: true,
            nextCursor: 'o:same',
          );
        });

        final repositoryWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repositoryWithApi.getPopularVideosPage(
          variant: PopularVideosVariant.native,
          limit: 2,
          cursor: 'o:same',
        );

        expect(result.videos.map((video) => video.id), [
          'native-1',
          'native-2',
        ]);
        expect(result.nextCursor, isNull);
        expect(result.hasMore, isFalse);
        verify(
          () => mockFunnelcakeClient.getV2PopularVideosPage(
            variant: PopularVideosVariant.native,
            limit: 2,
            cursor: 'o:same',
            before: any(named: 'before'),
          ),
        ).called(1);
      });

      test(
        'continues fallback timestamp pagination with before parameter',
        () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getV2PopularVideosPage(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            final before = invocation.namedArguments[#before] as int?;
            expect(cursor, isNull);

            if (before == null) {
              return V2PopularVideosResponse(
                videos: [
                  _createVideoStats(
                    id: 'native-1',
                    pubkey: 'pubkey-1',
                    dTag: 'native-dtag-1',
                    videoUrl: 'https://example.com/native-1.mp4',
                  ),
                  _createVideoStats(
                    id: 'native-2',
                    pubkey: 'pubkey-2',
                    dTag: 'native-dtag-2',
                    videoUrl: 'https://example.com/native-2.mp4',
                    createdAt: 1_704_067_199,
                  ),
                ],
              );
            }

            expect(before, equals(1_704_067_198));
            return V2PopularVideosResponse(
              videos: [
                _createVideoStats(
                  id: 'native-3',
                  pubkey: 'pubkey-3',
                  dTag: 'native-dtag-3',
                  videoUrl: 'https://example.com/native-3.mp4',
                  createdAt: 1_704_067_198,
                ),
              ],
              hasMore: false,
            );
          });

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final first = await repositoryWithApi.getPopularVideosPage(
            variant: PopularVideosVariant.native,
            limit: 2,
          );
          final second = await repositoryWithApi.getPopularVideosPage(
            variant: PopularVideosVariant.native,
            limit: 2,
            cursor: first.nextCursor,
          );

          expect(first.nextCursor, equals('before:1704067198'));
          expect(first.hasMore, isTrue);
          expect(second.videos.map((video) => video.id), ['native-3']);
          expect(second.hasMore, isFalse);
          verify(
            () => mockFunnelcakeClient.getV2PopularVideosPage(
              variant: PopularVideosVariant.native,
              limit: 2,
              cursor: any(named: 'cursor'),
              before: any(named: 'before'),
            ),
          ).called(2);
        },
      );

      test('honors server hasMore when a v2 page is underfilled', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getV2PopularVideosPage(
            variant: any(named: 'variant'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          if (cursor == null) {
            return V2PopularVideosResponse(
              videos: [
                _createVideoStats(
                  id: 'native-1',
                  pubkey: 'pubkey-1',
                  dTag: 'native-dtag-1',
                  videoUrl: 'https://example.com/native-1.mp4',
                ),
              ],
              hasMore: true,
              nextCursor: 'o:1',
            );
          }
          expect(cursor, equals('o:1'));
          return V2PopularVideosResponse(
            videos: [
              _createVideoStats(
                id: 'native-2',
                pubkey: 'pubkey-2',
                dTag: 'native-dtag-2',
                videoUrl: 'https://example.com/native-2.mp4',
              ),
            ],
            hasMore: false,
          );
        });

        final repositoryWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repositoryWithApi.getPopularVideosPage(
          variant: PopularVideosVariant.native,
          limit: 2,
        );

        expect(result.videos.map((video) => video.id), [
          'native-1',
          'native-2',
        ]);
        expect(result.hasMore, isFalse);
        verify(
          () => mockFunnelcakeClient.getV2PopularVideosPage(
            variant: PopularVideosVariant.native,
            limit: 2,
            cursor: any(named: 'cursor'),
            before: any(named: 'before'),
          ),
        ).called(2);
      });
    });

    group('getClassicVideos', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      /// Archive page large enough that a shuffle is observable.
      ///
      /// [startIndex] keeps successive pages distinct, so a topped-up fetch
      /// is not silently deduplicated down to one page's worth of rows.
      List<VideoStats> archivePage(int count, {int startIndex = 0}) => [
        for (var i = startIndex; i < startIndex + count; i++)
          _createVideoStats(
            id: 'vine-$i',
            pubkey: 'pubkey-$i',
            dTag: 'vine-$i',
            videoUrl: 'https://example.com/vine-$i.mp4',
            rawTags: const {'platform': 'vine'},
          ),
      ];

      /// Full-length archive page whose rows are all filtered out of Classics
      /// because they are not original vines.
      List<VideoStats> nonVinePage(int count) => [
        for (var i = 0; i < count; i++)
          _createVideoStats(
            id: 'divine-$i',
            pubkey: 'pubkey-$i',
            dTag: 'divine-$i',
            videoUrl: 'https://example.com/divine-$i.mp4',
          ),
      ];

      void stubArchive(List<VideoStats> page) {
        when(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async => page);
      }

      /// Serves a different page per archive offset, so top-up behaviour can
      /// be driven page by page.
      void stubArchiveByOffset(
        List<VideoStats> Function(int offset) pageForOffset,
      ) {
        when(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (invocation) async =>
              pageForOffset(invocation.namedArguments[#offset] as int),
        );
      }

      /// Repository wired to a live cache, so the cache guards are load-bearing
      /// in every test rather than only in the ones that name the cache.
      VideosRepository buildRepository({
        Random? random,
        InMemoryFeedCache? feedCache,
      }) => VideosRepository(
        nostrClient: mockNostrClient,
        funnelcakeApiClient: mockFunnelcakeClient,
        inMemoryFeedCache: feedCache ?? InMemoryFeedCache(),
        random: random,
      );

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
      });

      test('reads the archive at a page-aligned random start offset', () async {
        stubArchive(archivePage(20));

        // Random.nextInt is called once, over the number of reachable pages.
        final random = _StubRandom(firstOffsetDraw: 7);
        await buildRepository(random: random).getClassicVideos(limit: 20);

        // The offset is drawn over the reachable page count, not a raw index.
        expect(random.recordedMaxima.first, 101); // (2000 ~/ 20) + 1
        verify(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: 20,
            offset: 140, // 7 * 20
            before: any(named: 'before'),
          ),
        ).called(1);
      });

      test(
        'aligns the offset grid to the page size the feed asks for',
        () async {
          // The home feed passes no limit, so the grid is the default page size
          // rather than the 20 the rest of this group uses.
          stubArchive(archivePage(25));

          final random = _StubRandom(firstOffsetDraw: 7);
          await buildRepository(random: random).getClassicVideos();

          expect(random.recordedMaxima.first, 81); // (2000 ~/ 25) + 1
          verify(
            () => mockFunnelcakeClient.getClassicVines(
              sort: any(named: 'sort'),
              limit: 25,
              offset: 175, // 7 * 25
              before: any(named: 'before'),
            ),
          ).called(1);
        },
      );

      test('reads the loops-sorted archive, like Explore → Classics', () async {
        stubArchive(archivePage(20));

        await buildRepository(
          random: _StubRandom(),
        ).getClassicVideos(limit: 20);

        // The shared window only lines up with the Explore tab while both
        // read the same sort; 'trending' or 'recent' would be a different
        // feed wearing the same name.
        final captured = verify(
          () => mockFunnelcakeClient.getClassicVines(
            sort: captureAny(named: 'sort'),
            limit: captureAny(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).captured;
        expect(captured, ['loops', 20]);
      });

      test('tops up when a page filters down to nothing', () async {
        // The archive answers at full length, but nothing on the first page
        // survives the Classics filter.
        stubArchiveByOffset(
          (offset) => offset == 0 ? nonVinePage(20) : archivePage(20),
        );

        final result = await buildRepository(
          random: _StubRandom(),
        ).getClassicVideos(limit: 20);

        expect(result.videos, hasLength(20));
        expect(result.paginationCursor, 'classic-offset:40');
        expect(result.hasMore, isTrue);
      });

      test('stops topping up after a bounded number of pages', () async {
        stubArchive(nonVinePage(20));

        final result = await buildRepository(
          random: _StubRandom(),
        ).getClassicVideos(limit: 20);

        expect(result.videos, isEmpty);
        // The cursor still advances past every page that was read, so a
        // retry resumes beyond the filtered-out run instead of repeating it.
        expect(result.paginationCursor, 'classic-offset:60');
        verify(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).called(3);
      });

      test('shuffles the page rather than preserving archive order', () async {
        stubArchive(archivePage(20));

        final result = await buildRepository(
          random: Random(7),
        ).getClassicVideos(limit: 20);

        final archiveOrder = [for (var i = 0; i < 20; i++) 'vine-$i'];
        expect(result.videos.map((v) => v.id), isNot(archiveOrder));
        expect(result.videos.map((v) => v.id), unorderedEquals(archiveOrder));
      });

      test(
        'replaces archive interaction counts with bulk stats and shuffles '
        'the hydrated page',
        () async {
          stubArchive(archivePage(20));
          when(() => mockFunnelcakeClient.getBulkVideoStats(any())).thenAnswer(
            (invocation) async {
              final ids = invocation.positionalArguments.single as List<String>;
              return BulkVideoStatsResponse(
                stats: {
                  for (final id in ids)
                    id: BulkVideoStatsEntry(
                      eventId: id,
                      reactions: 100 + int.parse(id.split('-').last),
                      comments: 7,
                      reposts: 3,
                    ),
                },
              );
            },
          );

          final result = await buildRepository(
            random: Random(7),
          ).getClassicVideos(limit: 20);

          final archiveOrder = [for (var i = 0; i < 20; i++) 'vine-$i'];
          expect(result.videos.map((v) => v.id), isNot(archiveOrder));
          expect(
            result.videos.map((v) => v.id),
            unorderedEquals(archiveOrder),
          );
          for (final video in result.videos) {
            expect(
              video.nostrLikeCount,
              equals(100 + int.parse(video.id.split('-').last)),
            );
            expect(video.nostrCommentCount, equals(7));
            expect(video.nostrRepostCount, equals(3));
          }
        },
      );

      test('draws a different slice on each cache-missing fetch', () async {
        stubArchive(archivePage(20));

        final random = _StubRandom(firstOffsetDraw: 7);
        final repository = buildRepository(random: random);
        await repository.getClassicVideos(limit: 20);

        // skipCache is what makes the second fetch redraw: without it the
        // repository serves the slice it just pinned.
        random.expectOffsetDraw(3);
        await repository.getClassicVideos(limit: 20, skipCache: true);

        final offsets = verify(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: captureAny(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).captured;
        expect(offsets, [140, 60]); // 7 * 20, then 3 * 20
      });

      test('advances the cursor by a page and resumes from it', () async {
        stubArchive(archivePage(20));

        final repository = buildRepository(random: _StubRandom());
        final first = await repository.getClassicVideos(limit: 20);
        expect(first.paginationCursor, 'classic-offset:20');
        expect(first.hasMore, isTrue);

        await repository.getClassicVideos(
          limit: 20,
          cursor: first.paginationCursor,
        );

        verify(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: 20,
            before: any(named: 'before'),
          ),
        ).called(1);
      });

      test('ends pagination when the archive runs out', () async {
        stubArchiveByOffset(
          (offset) => offset == 0 ? archivePage(3) : const [],
        );

        final result = await buildRepository(
          random: _StubRandom(),
        ).getClassicVideos(limit: 20);

        expect(result.videos, hasLength(3));
        expect(result.paginationCursor, isNull);
        expect(result.hasMore, isFalse);
      });

      test(
        'keeps paginating when a short page is not the archive end',
        () async {
          // The client drops rows with a missing id or URL before the
          // repository sees them, so a short page cannot be read as exhaustion:
          // one dropped row would end the feed mid-archive.
          stubArchiveByOffset(
            (offset) =>
                offset == 0 ? archivePage(19) : archivePage(20, startIndex: 19),
          );

          final result = await buildRepository(
            random: _StubRandom(),
          ).getClassicVideos(limit: 20);

          expect(result.videos, hasLength(19));
          expect(result.hasMore, isTrue);
          expect(result.paginationCursor, 'classic-offset:20');
        },
      );

      test('stops reading pages once half the page is filled', () async {
        // Each archive page is a sequential round trip of several seconds on
        // a CDN miss, so a page the filters only halved must not wait for
        // another one before the first screen can render.
        stubArchiveByOffset(
          (offset) => offset == 0
              ? [...archivePage(10), ...nonVinePage(10)]
              : archivePage(20, startIndex: 10),
        );

        final result = await buildRepository(
          random: _StubRandom(),
        ).getClassicVideos(limit: 20);

        expect(result.videos, hasLength(10));
        expect(result.paginationCursor, 'classic-offset:20');
        verify(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).called(1);
      });

      test('tops up a page filtered below half, without trimming', () async {
        stubArchiveByOffset(
          (offset) => offset == 0
              ? [...archivePage(4), ...nonVinePage(16)]
              : archivePage(20, startIndex: 4),
        );

        final result = await buildRepository(
          random: _StubRandom(),
        ).getClassicVideos(limit: 20);

        expect(result.paginationCursor, 'classic-offset:40');
        // Both pages are handed back rather than trimmed to `limit`: the
        // cursor has already advanced past them, so trimming would drop
        // those videos instead of deferring them to the next page.
        expect(result.videos, hasLength(24));
      });

      test('keeps the slice stable across cache-eligible fetches', () async {
        stubArchive(archivePage(20));

        final repository = buildRepository(random: _StubRandom());

        final first = await repository.getClassicVideos(limit: 20);
        final second = await repository.getClassicVideos(limit: 20);

        expect(second.videos.map((v) => v.id), first.videos.map((v) => v.id));
        verify(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).called(1);
      });

      test('redraws the cached first page after its TTL expires', () async {
        stubArchiveByOffset(
          (offset) =>
              offset == 0 ? archivePage(20) : archivePage(20, startIndex: 20),
        );
        var now = DateTime(2026, 8, 11, 12);
        final random = _StubRandom();
        final repository = buildRepository(
          random: random,
          feedCache: InMemoryFeedCache(now: () => now),
        );

        final first = await repository.getClassicVideos(limit: 20);
        random.expectOffsetDraw(1);
        now = now.add(const Duration(minutes: 15));
        final reentry = await repository.getClassicVideos(limit: 20);

        expect(
          reentry.videos.map((v) => v.id),
          isNot(first.videos.map((v) => v.id)),
        );
        verify(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).called(2);
      });

      test(
        'does not let a later page overwrite the cached first page',
        () async {
          stubArchiveByOffset(
            (offset) =>
                offset == 0 ? archivePage(20) : archivePage(20, startIndex: 20),
          );

          final random = _StubRandom();
          final repository = buildRepository(random: random);

          final first = await repository.getClassicVideos(limit: 20);
          await repository.getClassicVideos(
            limit: 20,
            cursor: first.paginationCursor,
          );
          final reentry = await repository.getClassicVideos(limit: 20);

          expect(
            reentry.videos.map((v) => v.id),
            first.videos.map((v) => v.id),
          );
        },
      );

      test('does not pin an empty page for the rest of the session', () async {
        // Three full pages that filter down to nothing: the feed cannot
        // paginate out of an empty list, so caching this would keep serving
        // nothing until a manual refresh.
        stubArchiveByOffset(
          (offset) => offset < 200 ? nonVinePage(20) : archivePage(20),
        );

        final random = _StubRandom();
        final repository = buildRepository(random: random);

        final empty = await repository.getClassicVideos(limit: 20);
        expect(empty.videos, isEmpty);

        random.expectOffsetDraw(10); // 10 * 20 = offset 200
        final reentry = await repository.getClassicVideos(limit: 20);

        expect(reentry.videos, hasLength(20));
      });

      test('drops archive rows that are not original vines', () async {
        stubArchive([
          _createVideoStats(
            id: 'vine-1',
            pubkey: 'pubkey-1',
            dTag: 'vine-1',
            videoUrl: 'https://example.com/vine-1.mp4',
            rawTags: const {'platform': 'vine'},
          ),
          _createVideoStats(
            id: 'divine-1',
            pubkey: 'pubkey-2',
            dTag: 'divine-1',
            videoUrl: 'https://example.com/divine-1.mp4',
          ),
        ]);

        final result = await buildRepository(
          random: _StubRandom(),
        ).getClassicVideos(limit: 20);

        expect(result.videos.map((v) => v.id), ['vine-1']);
      });

      test('returns an empty result when Funnelcake is unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final result = await buildRepository().getClassicVideos();

        expect(result.videos, isEmpty);
        expect(result.hasMore, isFalse);
      });

      test('returns an empty result when the archive request fails', () async {
        when(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenThrow(const FunnelcakeNotConfiguredException());

        final result = await buildRepository(
          random: _StubRandom(),
        ).getClassicVideos();

        expect(result.videos, isEmpty);
        expect(result.hasMore, isFalse);
      });

      test('serves the pages that succeeded when a top-up fails', () async {
        // The first page filters below half, so the fetch tops up — and the
        // top-up is what fails.
        stubArchiveByOffset((offset) {
          if (offset == 0) {
            return [...archivePage(6), ...nonVinePage(14)];
          }
          throw const FunnelcakeNotConfiguredException();
        });

        final random = _StubRandom();
        final repository = buildRepository(random: random);

        final result = await repository.getClassicVideos(limit: 20);

        expect(result.videos, hasLength(6));
        expect(result.hasMore, isFalse);
        expect(result.paginationCursor, isNull);

        // A partial page is not worth pinning: the next entry redraws
        // instead of replaying what the failure left behind.
        stubArchive(archivePage(20));
        random.expectOffsetDraw(2);
        final reentry = await repository.getClassicVideos(limit: 20);

        expect(reentry.videos, hasLength(20));
      });
    });

    group('getPopularVideos', () {
      group('Funnelcake API first', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(
            () => mockFunnelcakeClient.getBulkVideoStats(any()),
          ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        });

        test('returns API results when Funnelcake succeeds', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'event-1',
                pubkey: 'pubkey-1',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/trending.mp4',
              ),
            ],
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getPopularVideos();

          expect(result, hasLength(1));
          expect(
            result.first.videoUrl,
            equals('https://example.com/trending.mp4'),
          );
          // Should NOT query Nostr relay at all
          verifyNever(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          );
        });

        test('preserves API trending order (no re-sort)', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'event-trending-1',
                pubkey: 'pubkey-1',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/video1.mp4',
              ),
              _createVideoStats(
                id: 'event-trending-2',
                pubkey: 'pubkey-2',
                dTag: 'dtag-2',
                videoUrl: 'https://example.com/video2.mp4',
              ),
            ],
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getPopularVideos(limit: 2);

          expect(result, hasLength(2));
          // Order should match API response, not sorted by createdAt
          expect(result[0].vineId, equals('dtag-1'));
          expect(result[1].vineId, equals('dtag-2'));
        });

        test('passes limit and before to Funnelcake API', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'event-1',
                pubkey: 'pubkey-1',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/video.mp4',
              ),
            ],
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getPopularVideos(
            limit: 10,
            until: 1704067200,
          );

          verify(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: 10,
              before: 1704067200,
            ),
          ).called(1);
        });

        test('falls back to NIP-50 when Funnelcake throws', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenThrow(const FunnelcakeException('Network error'));

          final nip50Event = _createVideoEvent(
            id: 'nip50-video',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/nip50.mp4',
            createdAt: 1704067200,
          );
          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => [nip50Event]);

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getPopularVideos();

          expect(result, hasLength(1));
          expect(result.first.id, equals('nip50-video'));
          verify(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).called(1);
        });

        test(
          'trusts empty Funnelcake popular feed without NIP-50 fallback',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getWatchingVideos(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((_) async => <VideoStats>[]);

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getPopularVideos();

            expect(result, isEmpty);
            verifyNever(
              () => mockNostrClient.queryEvents(
                any(),
                useCache: any(named: 'useCache'),
              ),
            );
          },
        );

        test('skips API when Funnelcake client is null', () async {
          // getPopularVideos without Funnelcake goes straight to NIP-50
          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          await repository.getPopularVideos();

          verify(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).called(greaterThanOrEqualTo(1));
        });

        test('skips API when Funnelcake is not available', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getPopularVideos();

          verifyNever(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          );
        });

        test('applies content filters to API results', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'event-1',
                pubkey: 'blocked-pubkey',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/blocked.mp4',
              ),
              _createVideoStats(
                id: 'event-2',
                pubkey: 'allowed-pubkey',
                dTag: 'dtag-2',
                videoUrl: 'https://example.com/allowed.mp4',
              ),
            ],
          );

          final blockFilter = TestContentFilter(
            blockedPubkeys: {'blocked-pubkey'},
          );
          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: blockFilter.call,
          );

          final result = await repositoryWithApi.getPopularVideos();

          expect(result, hasLength(1));
          expect(
            result.first.videoUrl,
            equals('https://example.com/allowed.mp4'),
          );
        });
      });

      group('NIP-50 server-side sorting', () {
        test('tries NIP-50 query first with sort:hot', () async {
          final event = _createVideoEvent(
            id: 'popular-video',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1704067200,
          );

          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => [event]);

          final result = await repository.getPopularVideos();

          final captured = verify(
            () => mockNostrClient.queryEvents(
              captureAny(),
              useCache: captureAny(named: 'useCache'),
            ),
          ).captured;
          final filters = captured[0] as List<Filter>;
          final useCache = captured[1] as bool;

          expect(filters.first.search, equals('sort:hot'));
          expect(
            filters.first.limit,
            equals(25),
          ); // Default limit, not multiplied
          expect(useCache, isFalse);
          expect(result, hasLength(1));
        });

        test('uses exact limit for NIP-50 query (no multiplier)', () async {
          final event = _createVideoEvent(
            id: 'video-1',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1704067200,
          );

          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => [event]);

          await repository.getPopularVideos(limit: 10);

          final captured = verify(
            () => mockNostrClient.queryEvents(
              captureAny(),
              useCache: any(named: 'useCache'),
            ),
          ).captured;
          final filters = captured.first as List<Filter>;

          expect(filters.first.limit, equals(10));
        });

        test('passes until parameter to NIP-50 query', () async {
          final event = _createVideoEvent(
            id: 'video-1',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1704067200,
          );

          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => [event]);

          const until = 1704067200;
          await repository.getPopularVideos(until: until);

          final captured = verify(
            () => mockNostrClient.queryEvents(
              captureAny(),
              useCache: any(named: 'useCache'),
            ),
          ).captured;
          final filters = captured.first as List<Filter>;

          expect(filters.first.until, equals(until));
        });

        test('returns NIP-50 results without client-side sorting', () async {
          // NIP-50 results come pre-sorted from relay
          final events = [
            _createVideoEvent(
              id: 'relay-sorted-1',
              pubkey: 'test-pubkey',
              videoUrl: 'https://example.com/video1.mp4',
              createdAt: 1704067200,
              loops: 10, // Lower loops but relay says it's #1
            ),
            _createVideoEvent(
              id: 'relay-sorted-2',
              pubkey: 'test-pubkey',
              videoUrl: 'https://example.com/video2.mp4',
              createdAt: 1704067201,
              loops: 1000, // Higher loops but relay says it's #2
            ),
          ];

          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => events);

          final result = await repository.getPopularVideos(limit: 2);

          // Should preserve relay order, not re-sort by loops
          expect(result, hasLength(2));
          expect(result.first.id, equals('relay-sorted-1'));
          expect(result.last.id, equals('relay-sorted-2'));

          // Only one query should be made (no fallback)
          verify(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).called(1);
        });
      });

      group('fallback to client-side sorting', () {
        test('falls back when NIP-50 returns empty', () async {
          // First call (NIP-50) returns empty
          // Second call (fallback) returns events
          var callCount = 0;
          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async {
            callCount++;
            if (callCount == 1) return <Event>[]; // NIP-50 empty
            return [
              _createVideoEvent(
                id: 'fallback-video',
                pubkey: 'test-pubkey',
                videoUrl: 'https://example.com/video.mp4',
                createdAt: 1704067200,
              ),
            ];
          });

          final result = await repository.getPopularVideos();

          expect(result, hasLength(1));
          expect(result.first.id, equals('fallback-video'));
          verify(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).called(2);
        });

        test('fallback fetches more events than limit for sorting', () async {
          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          await repository.getPopularVideos();

          final captured = verify(
            () => mockNostrClient.queryEvents(
              captureAny(),
              useCache: any(named: 'useCache'),
            ),
          ).captured;

          // First call: NIP-50 with exact limit
          final nip50Filters = captured[0] as List<Filter>;
          expect(nip50Filters.first.limit, equals(25));
          expect(nip50Filters.first.search, equals('sort:hot'));

          // Second call: fallback with multiplied limit
          // captured[1] contains filters from second call
          // (only filters are captured)
          final fallbackFilters = captured[1] as List<Filter>;
          expect(fallbackFilters.first.limit, equals(100)); // 25 * 4
          expect(fallbackFilters.first.search, isNull);
        });

        test('fallback respects custom fetch multiplier', () async {
          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          await repository.getPopularVideos(fetchMultiplier: 2);

          final captured = verify(
            () => mockNostrClient.queryEvents(
              captureAny(),
              useCache: any(named: 'useCache'),
            ),
          ).captured;

          // Second call: fallback with multiplied limit
          // captured[1] contains filters from second call
          // (only filters are captured)
          final fallbackFilters = captured[1] as List<Filter>;
          expect(fallbackFilters.first.limit, equals(50)); // 25 * 2
        });

        test('fallback sorts by engagement score (highest first)', () async {
          final lowEngagement = _createVideoEvent(
            id: 'low',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/low.mp4',
            createdAt: 1704067200,
            loops: 10,
          );
          final highEngagement = _createVideoEvent(
            id: 'high',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/high.mp4',
            createdAt: 1704067201,
            loops: 1000,
          );

          var callCount = 0;
          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async {
            callCount++;
            if (callCount == 1) return <Event>[]; // NIP-50 empty
            return [lowEngagement, highEngagement];
          });

          final result = await repository.getPopularVideos(limit: 2);

          expect(result, hasLength(2));
          expect(result.first.id, equals('high'));
          expect(result.last.id, equals('low'));
        });

        test('fallback returns only requested limit after sorting', () async {
          final events = List.generate(
            10,
            (i) => _createVideoEvent(
              id: 'video-$i',
              pubkey: 'test-pubkey',
              videoUrl: 'https://example.com/video$i.mp4',
              createdAt: 1704067200 + i,
              loops: i * 100,
            ),
          );

          var callCount = 0;
          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async {
            callCount++;
            if (callCount == 1) return <Event>[]; // NIP-50 empty
            return events;
          });

          final result = await repository.getPopularVideos(limit: 3);

          expect(result, hasLength(3));
        });
      });

      test(
        'returns empty list when both NIP-50 and fallback return empty',
        () async {
          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => <Event>[]);

          final result = await repository.getPopularVideos();

          expect(result, isEmpty);
        },
      );

      group('in-memory cache', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;
        late InMemoryFeedCache feedCache;
        late VideosRepository repoWithCache;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          feedCache = InMemoryFeedCache();
          repoWithCache = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: feedCache,
          );
        });

        test('returns cached result without network call', () async {
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'pop1',
                pubkey: 'p1',
                dTag: 'd1',
                videoUrl: 'https://example.com/pop1.mp4',
              ),
            ],
          );

          await repoWithCache.getPopularVideos();
          final cached = await repoWithCache.getPopularVideos();

          verify(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).called(1);
          expect(cached, hasLength(1));
          expect(cached.first.id, equals('pop1'));
        });
      });

      group('with period (leaderboard path)', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(
            () => mockFunnelcakeClient.getBulkVideoStats(any()),
          ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        });

        test('calls getLeaderboardVideos when period is set', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getLeaderboardVideos(
              period: any(named: 'period'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'lb-1',
                pubkey: 'pubkey-1',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/leaderboard.mp4',
              ),
            ],
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final videos = await repositoryWithApi.getPopularVideos(
            limit: 10,
            period: LeaderboardPeriod.week,
          );

          expect(videos, hasLength(1));
          expect(videos.first.id, equals('lb-1'));
          final captured = verify(
            () => mockFunnelcakeClient.getLeaderboardVideos(
              period: captureAny(named: 'period'),
              limit: captureAny(named: 'limit'),
              offset: captureAny(named: 'offset'),
            ),
          ).captured;
          expect(captured, equals([LeaderboardPeriod.week, 10, null]));
          verifyNever(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          );
        });

        test(
          'hydrates period leaderboard interaction counts before returning',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getLeaderboardVideos(
                period: any(named: 'period'),
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
              ),
            ).thenAnswer(
              (_) async => [
                _createVideoStats(
                  id: 'leaderboard-1',
                  pubkey: 'pubkey-1',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/leaderboard-1.mp4',
                  loops: 500,
                  views: 600,
                ),
              ],
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats(['leaderboard-1']),
            ).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  'leaderboard-1': BulkVideoStatsEntry(
                    eventId: 'leaderboard-1',
                    reactions: 21,
                    comments: 5,
                    reposts: 8,
                    loops: 501,
                    views: 601,
                  ),
                },
              ),
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final videos = await repositoryWithApi.getPopularVideos(
              limit: 1,
              period: LeaderboardPeriod.week,
            );

            expect(videos, hasLength(1));
            expect(videos.single.originalLikes, isNull);
            expect(videos.single.originalComments, isNull);
            expect(videos.single.originalReposts, isNull);
            expect(videos.single.nostrLikeCount, equals(21));
            expect(videos.single.nostrCommentCount, equals(5));
            expect(videos.single.nostrRepostCount, equals(8));
            expect(videos.single.totalLikes, equals(21));
            verify(
              () => mockFunnelcakeClient.getBulkVideoStats(['leaderboard-1']),
            ).called(1);
          },
        );

        test('passes offset when provided (period path)', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getLeaderboardVideos(
              period: any(named: 'period'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer((_) async => <VideoStats>[]);

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getPopularVideos(
            period: LeaderboardPeriod.month,
            offset: 100,
          );

          verify(
            () => mockFunnelcakeClient.getLeaderboardVideos(
              period: LeaderboardPeriod.month,
              limit: 25,
              offset: 100,
            ),
          ).called(1);
        });

        test(
          'returns empty list (no NIP-50 fallback) when leaderboard throws',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getLeaderboardVideos(
                period: any(named: 'period'),
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
              ),
            ).thenThrow(const FunnelcakeException('down'));

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final videos = await repositoryWithApi.getPopularVideos(
              limit: 10,
              period: LeaderboardPeriod.day,
            );

            expect(videos, isEmpty);
            verifyNever(
              () => mockNostrClient.queryEvents(
                any(),
                useCache: any(named: 'useCache'),
              ),
            );
          },
        );

        test('uses period-specific cache key '
            '(different periods do not share cache)', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getLeaderboardVideos(
              period: LeaderboardPeriod.week,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'week-1',
                pubkey: 'p1',
                dTag: 'd1',
                videoUrl: 'https://example.com/week.mp4',
              ),
            ],
          );
          when(
            () => mockFunnelcakeClient.getLeaderboardVideos(
              period: LeaderboardPeriod.month,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'month-1',
                pubkey: 'p1',
                dTag: 'd1',
                videoUrl: 'https://example.com/month.mp4',
              ),
            ],
          );

          final feedCache = InMemoryFeedCache();
          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: feedCache,
          );

          await repositoryWithApi.getPopularVideos(
            period: LeaderboardPeriod.week,
          );
          await repositoryWithApi.getPopularVideos(
            period: LeaderboardPeriod.month,
          );
          // Both calls hit the network — cache is keyed by period.
          verify(
            () => mockFunnelcakeClient.getLeaderboardVideos(
              period: LeaderboardPeriod.week,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).called(1);
          verify(
            () => mockFunnelcakeClient.getLeaderboardVideos(
              period: LeaderboardPeriod.month,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).called(1);
        });

        test(
          'null period preserves existing watching path (no regression)',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getWatchingVideos(
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => [
                _createVideoStats(
                  id: 'watching-1',
                  pubkey: 'p1',
                  dTag: 'd1',
                  videoUrl: 'https://example.com/watching.mp4',
                ),
              ],
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final videos = await repositoryWithApi.getPopularVideos();

            expect(videos.first.id, equals('watching-1'));
            verifyNever(
              () => mockFunnelcakeClient.getLeaderboardVideos(
                period: any(named: 'period'),
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
              ),
            );
          },
        );
      });

      group('with v2 popular variant', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(
            () => mockFunnelcakeClient.getV2PopularVideosPage(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final stats = await mockFunnelcakeClient.getV2PopularVideos(
              variant:
                  invocation.namedArguments[#variant] as PopularVideosVariant,
              limit: invocation.namedArguments[#limit] as int? ?? 25,
              before: invocation.namedArguments[#before] as int?,
            );
            return V2PopularVideosResponse(videos: stats);
          });
        });

        test('calls v2 API for classic popular videos', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'classic-popular',
                pubkey: 'classic-pubkey',
                dTag: 'classic-dtag',
                videoUrl: 'https://example.com/classic.mp4',
                rawTags: const {'platform': 'vine'},
              ),
            ],
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getPopularVideos(
            variant: PopularVideosVariant.classic,
          );

          expect(result.single.id, equals('classic-popular'));
          verify(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: PopularVideosVariant.classic,
              limit: 25,
            ),
          ).called(1);
          verifyNever(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          );
        });

        test('calls v2 API for native popular videos', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => <VideoStats>[]);

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getPopularVideos(
            variant: PopularVideosVariant.native,
            limit: 10,
            until: 1704067200,
          );

          verify(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: PopularVideosVariant.native,
              limit: 10,
              before: 1704067200,
            ),
          ).called(1);
        });

        test(
          'hydrates v2 native popular interaction counts before returning',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getV2PopularVideos(
                variant: any(named: 'variant'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => [
                _createVideoStats(
                  id: 'v2-native-popular-1',
                  pubkey: 'pubkey-1',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/v2-native-1.mp4',
                  loops: 200,
                  views: 300,
                ),
              ],
            );
            when(
              () => mockFunnelcakeClient.getBulkVideoStats([
                'v2-native-popular-1',
              ]),
            ).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  'v2-native-popular-1': BulkVideoStatsEntry(
                    eventId: 'v2-native-popular-1',
                    reactions: 12,
                    comments: 3,
                    reposts: 4,
                    loops: 201,
                    views: 301,
                  ),
                },
              ),
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getPopularVideos(
              variant: PopularVideosVariant.native,
              limit: 1,
            );

            expect(result, hasLength(1));
            expect(result.single.originalLikes, isNull);
            expect(result.single.originalComments, isNull);
            expect(result.single.originalReposts, isNull);
            expect(result.single.nostrLikeCount, equals(12));
            expect(result.single.nostrCommentCount, equals(3));
            expect(result.single.nostrRepostCount, equals(4));
            expect(result.single.totalLikes, equals(12));
            verify(
              () => mockFunnelcakeClient.getBulkVideoStats([
                'v2-native-popular-1',
              ]),
            ).called(1);
          },
        );

        test('returns empty list when v2 API throws', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getV2PopularVideos(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenThrow(const FunnelcakeException('Network error'));

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getPopularVideos(
            variant: PopularVideosVariant.native,
          );

          expect(result, isEmpty);
        });
      });
    });

    group('content filtering', () {
      test('filters out videos from blocked pubkeys', () async {
        const blockedPubkey = 'blocked-user-pubkey';
        const allowedPubkey = 'allowed-user-pubkey';

        final filter = TestContentFilter(blockedPubkeys: {blockedPubkey});
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: filter.call,
        );

        final blockedEvent = _createVideoEvent(
          id: 'blocked-video',
          pubkey: blockedPubkey,
          videoUrl: 'https://example.com/blocked.mp4',
          createdAt: 1704067200,
        );
        final allowedEvent = _createVideoEvent(
          id: 'allowed-video',
          pubkey: allowedPubkey,
          videoUrl: 'https://example.com/allowed.mp4',
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer(
          (_) async => _completedRelayRead([blockedEvent, allowedEvent]),
        );

        final result = (await repositoryWithFilter.getNewVideos()).videos;

        expect(result, hasLength(1));
        expect(result.first.id, equals('allowed-video'));
        expect(result.first.pubkey, equals(allowedPubkey));

        // Verify filter was called for both pubkeys
        expect(filter.calls, contains(blockedPubkey));
        expect(filter.calls, contains(allowedPubkey));
      });

      test('filters deleted videos from event-id lookups', () async {
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          deletedFilter: (video) => video.id == 'deleted-video',
        );

        final deletedEvent = _createVideoEvent(
          id: 'deleted-video',
          pubkey: 'author-1',
          videoUrl: 'https://example.com/deleted.mp4',
          createdAt: 1704067200,
        );
        final visibleEvent = _createVideoEvent(
          id: 'visible-video',
          pubkey: 'author-1',
          videoUrl: 'https://example.com/visible.mp4',
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [deletedEvent, visibleEvent]);

        final result = await repositoryWithFilter.getVideosByIds([
          'deleted-video',
          'visible-video',
        ]);

        expect(result.map((video) => video.id), ['visible-video']);
      });

      test('filters deleted videos from addressable lookups', () async {
        const authorPubkey = 'addressable-author';
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          deletedFilter: (video) => video.addressableDTag == 'deleted-d',
        );

        final deletedEvent = _createVideoEventWithDTag(
          id: 'deleted-event-id',
          pubkey: authorPubkey,
          dTag: 'deleted-d',
          videoUrl: 'https://example.com/deleted.mp4',
          createdAt: 1704067200,
        );
        final visibleEvent = _createVideoEventWithDTag(
          id: 'visible-event-id',
          pubkey: authorPubkey,
          dTag: 'visible-d',
          videoUrl: 'https://example.com/visible.mp4',
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [deletedEvent, visibleEvent]);

        final result = await repositoryWithFilter.getVideosByAddressableIds([
          '${EventKind.videoVertical}:$authorPubkey:deleted-d',
          '${EventKind.videoVertical}:$authorPubkey:visible-d',
        ]);

        expect(result.map((video) => video.addressableDTag), ['visible-d']);
      });

      test('filters blocked pubkeys in home feed', () async {
        const blockedPubkey = 'blocked-followed-user';
        const allowedPubkey = 'allowed-followed-user';

        final filter = TestContentFilter(blockedPubkeys: {blockedPubkey});
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: filter.call,
        );

        final blockedEvent = _createVideoEvent(
          id: 'blocked-video',
          pubkey: blockedPubkey,
          videoUrl: 'https://example.com/blocked.mp4',
          createdAt: 1704067200,
        );
        final allowedEvent = _createVideoEvent(
          id: 'allowed-video',
          pubkey: allowedPubkey,
          videoUrl: 'https://example.com/allowed.mp4',
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [blockedEvent, allowedEvent]);
        _answerDetailedReadsAsFinished(mockNostrClient);

        final result = await repositoryWithFilter.getHomeFeedVideos(
          authors: [blockedPubkey, allowedPubkey],
        );

        expect(result.videos, hasLength(1));
        expect(result.videos.first.pubkey, equals(allowedPubkey));
      });

      test('filters blocked pubkeys in popular feed', () async {
        const blockedPubkey = 'blocked-popular-user';
        const allowedPubkey = 'allowed-popular-user';

        final filter = TestContentFilter(blockedPubkeys: {blockedPubkey});
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: filter.call,
        );

        final blockedEvent = _createVideoEvent(
          id: 'blocked-video',
          pubkey: blockedPubkey,
          videoUrl: 'https://example.com/blocked.mp4',
          createdAt: 1704067200,
          loops: 1000,
        );
        final allowedEvent = _createVideoEvent(
          id: 'allowed-video',
          pubkey: allowedPubkey,
          videoUrl: 'https://example.com/allowed.mp4',
          createdAt: 1704067201,
          loops: 500,
        );

        when(
          () => mockNostrClient.queryEvents(
            any(),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => [blockedEvent, allowedEvent]);

        final result = await repositoryWithFilter.getPopularVideos();

        expect(result, hasLength(1));
        expect(result.first.pubkey, equals(allowedPubkey));
      });

      test('works correctly without content filter (null)', () async {
        // Use the default repository without filter
        final event = _createVideoEvent(
          id: 'video-1',
          pubkey: 'any-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([event]));

        final result = (await repository.getNewVideos()).videos;

        expect(result, hasLength(1));
        expect(result.first.id, equals('video-1'));
      });

      test('filters all videos if all pubkeys are blocked', () async {
        final filter = TestContentFilter(blockedPubkeys: {'user-1', 'user-2'});
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: filter.call,
        );

        final events = [
          _createVideoEvent(
            id: 'video-1',
            pubkey: 'user-1',
            videoUrl: 'https://example.com/video1.mp4',
            createdAt: 1704067200,
          ),
          _createVideoEvent(
            id: 'video-2',
            pubkey: 'user-2',
            videoUrl: 'https://example.com/video2.mp4',
            createdAt: 1704067201,
          ),
        ];

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead(events));

        final result = (await repositoryWithFilter.getNewVideos()).videos;

        expect(result, isEmpty);
      });

      test('checks filter before parsing event to VideoEvent', () async {
        // This test verifies that filtering happens before the potentially
        // expensive VideoEvent.fromNostrEvent() call
        const blockedPubkey = 'blocked-user';

        final filter = TestContentFilter(blockedPubkeys: {blockedPubkey});
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: filter.call,
        );

        final blockedEvent = _createVideoEvent(
          id: 'blocked-video',
          pubkey: blockedPubkey,
          videoUrl: 'https://example.com/blocked.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([blockedEvent]));

        final result = (await repositoryWithFilter.getNewVideos()).videos;

        expect(result, isEmpty);
        // Filter was called with the raw event pubkey
        expect(filter.calls, contains(blockedPubkey));
      });
    });

    group('getVideosByIds', () {
      test('returns empty list when eventIds is empty', () async {
        final result = await repository.getVideosByIds([]);

        expect(result, isEmpty);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('queries with correct filter for event IDs', () async {
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => <Event>[]);

        final eventIds = ['id-1', 'id-2', 'id-3'];
        await repository.getVideosByIds(eventIds);

        final captured = verify(
          () => mockNostrClient.queryEvents(captureAny()),
        ).captured;
        final filters = captured.first as List<Filter>;

        expect(filters, hasLength(1));
        expect(filters.first.ids, equals(eventIds));
        expect(filters.first.kinds, equals(NIP71VideoKinds.getAllVideoKinds()));
      });

      test('transforms valid events to VideoEvents', () async {
        final event = _createVideoEvent(
          id: 'test-id-123',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final result = await repository.getVideosByIds(['test-id-123']);

        expect(result, hasLength(1));
        expect(result.first.id, equals('test-id-123'));
        expect(result.first.videoUrl, equals('https://example.com/video.mp4'));
      });

      test('preserves input order of event IDs', () async {
        final event1 = _createVideoEvent(
          id: 'id-1',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video1.mp4',
          createdAt: 1704067200,
        );
        final event2 = _createVideoEvent(
          id: 'id-2',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video2.mp4',
          createdAt: 1704067201,
        );
        final event3 = _createVideoEvent(
          id: 'id-3',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video3.mp4',
          createdAt: 1704067202,
        );

        // Return events in different order than requested
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event3, event1, event2]);

        final result = await repository.getVideosByIds([
          'id-1',
          'id-2',
          'id-3',
        ]);

        expect(result, hasLength(3));
        expect(result[0].id, equals('id-1'));
        expect(result[1].id, equals('id-2'));
        expect(result[2].id, equals('id-3'));
      });

      test('filters out videos without valid URL', () async {
        final validEvent = _createVideoEvent(
          id: 'valid-id',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );
        final invalidEvent = _createVideoEvent(
          id: 'invalid-id',
          pubkey: 'test-pubkey',
          videoUrl: null,
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [validEvent, invalidEvent]);

        final result = await repository.getVideosByIds([
          'valid-id',
          'invalid-id',
        ]);

        expect(result, hasLength(1));
        expect(result.first.id, equals('valid-id'));
      });

      test('handles missing events gracefully', () async {
        final event = _createVideoEvent(
          id: 'found-id',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final result = await repository.getVideosByIds([
          'found-id',
          'missing-id-1',
          'missing-id-2',
        ]);

        expect(result, hasLength(1));
        expect(result.first.id, equals('found-id'));
      });

      test('filters out videos from blocked pubkeys', () async {
        const blockedPubkey = 'blocked-user-pubkey';
        const allowedPubkey = 'allowed-user-pubkey';

        final filter = TestContentFilter(blockedPubkeys: {blockedPubkey});
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: filter.call,
        );

        final blockedEvent = _createVideoEvent(
          id: 'blocked-video',
          pubkey: blockedPubkey,
          videoUrl: 'https://example.com/blocked.mp4',
          createdAt: 1704067200,
        );
        final allowedEvent = _createVideoEvent(
          id: 'allowed-video',
          pubkey: allowedPubkey,
          videoUrl: 'https://example.com/allowed.mp4',
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [blockedEvent, allowedEvent]);

        final result = await repositoryWithFilter.getVideosByIds([
          'blocked-video',
          'allowed-video',
        ]);

        expect(result, hasLength(1));
        expect(result.first.id, equals('allowed-video'));
      });

      test('filters videos with NSFW hashtag when filter is active', () async {
        final nsfwFilter = TestNsfwFilter();
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          contentFilter: nsfwFilter.call,
        );

        final nsfwEvent = _createVideoEvent(
          id: 'nsfw-video',
          pubkey: 'user-1',
          videoUrl: 'https://example.com/nsfw.mp4',
          createdAt: 1704067200,
          hashtags: ['nsfw'],
        );
        final safeEvent = _createVideoEvent(
          id: 'safe-video',
          pubkey: 'user-2',
          videoUrl: 'https://example.com/safe.mp4',
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [nsfwEvent, safeEvent]);

        final result = await repositoryWithFilter.getVideosByIds([
          'nsfw-video',
          'safe-video',
        ]);

        expect(result, hasLength(1));
        expect(result.first.id, equals('safe-video'));
      });

      group('with Funnelcake bulk-stats hydration', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        });

        test(
          'fills loop counts from bulk stats when relay event has loops: 0',
          () async {
            const eventId = 'liked-tab-video-id';
            final event = _createVideoEvent(
              id: eventId,
              pubkey: 'author-pubkey',
              videoUrl: 'https://example.com/video.mp4',
              createdAt: 1704067200,
              loops: 0,
            );

            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [event]);
            when(
              () => mockFunnelcakeClient.getBulkVideoStats([eventId]),
            ).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  eventId: BulkVideoStatsEntry(
                    eventId: eventId,
                    reactions: 1,
                    comments: 2,
                    reposts: 3,
                    embeddedLoops: 42,
                  ),
                },
              ),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo.getVideosByIds([eventId]);

            expect(result, hasLength(1));
            expect(result.single.originalLoops, equals(42));
            verify(
              () => mockFunnelcakeClient.getBulkVideoStats([eventId]),
            ).called(1);
          },
        );
      });
    });

    group('getVideosByAddressableIds', () {
      for (final sameTimestamp in [true, false]) {
        for (final newestFirst in [true, false]) {
          test(
            'selects newest signed revision: newestFirst=$newestFirst '
            'tied=$sameTimestamp',
            () async {
              final older = _createVideoEventWithDTag(
                id: 'a' * 64,
                pubkey: 'b' * 64,
                dTag: 'clip',
                videoUrl: 'https://example.com/older.mp4',
                createdAt: 1704067200,
              );
              final newer = _createVideoEventWithDTag(
                id: 'c' * 64,
                pubkey: 'b' * 64,
                dTag: 'clip',
                videoUrl: 'https://example.com/newer.mp4',
                createdAt: sameTimestamp ? 1704067200 : 1704067201,
              );
              when(() => mockNostrClient.queryEvents(any())).thenAnswer(
                (_) async => newestFirst ? [newer, older] : [older, newer],
              );
              final result = await repository.getVideosByAddressableIds([
                '${EventKind.videoVertical}:${'b' * 64}:clip',
              ]);
              expect(result.single.id, sameTimestamp ? older.id : newer.id);
            },
          );
        }
      }

      test('returns empty list when addressableIds is empty', () async {
        final result = await repository.getVideosByAddressableIds([]);

        expect(result, isEmpty);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('returns empty list when all addressableIds are invalid', () async {
        final result = await repository.getVideosByAddressableIds([
          'invalid-format',
          'also:invalid', // missing d-tag
        ]);

        expect(result, isEmpty);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('asks for every address in one filter', () async {
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => <Event>[]);

        await repository.getVideosByAddressableIds([
          '${EventKind.videoVertical}:pubkey1:dtag1',
          '${EventKind.videoVertical}:pubkey2:dtag2',
          '${EventKind.videoVertical}:pubkey1:dtag3',
        ]);

        final filter =
            (verify(
                      () => mockNostrClient.queryEvents(captureAny()),
                    ).captured.single
                    as List<Filter>)
                .single;
        expect(filter.kinds, equals([EventKind.videoVertical]));
        expect(filter.authors, equals(['pubkey1', 'pubkey2']));
        expect(filter.d, equals(['dtag1', 'dtag2', 'dtag3']));
        // No limit: one may apply to the whole filter.
        expect(filter.limit, isNull);
      });

      test('splits a long list into requests of fifty addresses', () async {
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => <Event>[]);

        await repository.getVideosByAddressableIds([
          for (var i = 0; i < 60; i++)
            '${EventKind.videoVertical}:pubkey$i:dtag$i',
        ]);

        final captured = verify(
          () => mockNostrClient.queryEvents(captureAny()),
        ).captured;
        expect(
          captured.map((filters) => (filters as List<Filter>).single.d!.length),
          [50, 10],
        );
      });

      test('drops a video the combined filter matched by accident', () async {
        // pubkey1's video under pubkey2's d-tag matches authors x d-tags but
        // is not an address anyone asked for.
        final asked = _createVideoEvent(
          id: 'dtag1',
          pubkey: 'pubkey1',
          videoUrl: 'https://example.com/asked.mp4',
          createdAt: 1704067200,
        );
        final accidental = _createVideoEvent(
          id: 'dtag2',
          pubkey: 'pubkey1',
          videoUrl: 'https://example.com/accidental.mp4',
          createdAt: 1704067200,
        );
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [asked, accidental]);

        final result = await repository.getVideosByAddressableIds([
          '${EventKind.videoVertical}:pubkey1:dtag1',
          '${EventKind.videoVertical}:pubkey2:dtag2',
        ]);

        expect(result.map((video) => video.videoUrl), [
          'https://example.com/asked.mp4',
        ]);
      });

      test('transforms valid events to VideoEvents', () async {
        final event = _createVideoEvent(
          id: 'test-id-123',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final result = await repository.getVideosByAddressableIds([
          '${EventKind.videoVertical}:test-pubkey:test-id-123',
        ]);

        expect(result, hasLength(1));
        expect(result.first.id, equals('test-id-123'));
        expect(result.first.videoUrl, equals('https://example.com/video.mp4'));
      });

      test('preserves input order of addressable IDs', () async {
        final event1 = _createVideoEvent(
          id: 'dtag-1',
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/video1.mp4',
          createdAt: 1704067200,
        );
        final event2 = _createVideoEvent(
          id: 'dtag-2',
          pubkey: 'pubkey-2',
          videoUrl: 'https://example.com/video2.mp4',
          createdAt: 1704067201,
        );
        final event3 = _createVideoEvent(
          id: 'dtag-3',
          pubkey: 'pubkey-3',
          videoUrl: 'https://example.com/video3.mp4',
          createdAt: 1704067202,
        );

        // Return events in different order than requested
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event3, event1, event2]);

        final result = await repository.getVideosByAddressableIds([
          '${EventKind.videoVertical}:pubkey-1:dtag-1',
          '${EventKind.videoVertical}:pubkey-2:dtag-2',
          '${EventKind.videoVertical}:pubkey-3:dtag-3',
        ]);

        expect(result, hasLength(3));
        expect(result[0].vineId, equals('dtag-1'));
        expect(result[1].vineId, equals('dtag-2'));
        expect(result[2].vineId, equals('dtag-3'));
      });

      test('handles d-tags with colons', () async {
        final event = _createVideoEventWithDTag(
          id: 'test-id',
          pubkey: 'test-pubkey',
          dTag: 'dtag:with:colons',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final result = await repository.getVideosByAddressableIds([
          '${EventKind.videoVertical}:test-pubkey:dtag:with:colons',
        ]);

        expect(result, hasLength(1));
        expect(result.first.vineId, equals('dtag:with:colons'));
      });

      test('filters out videos without valid URL', () async {
        final validEvent = _createVideoEvent(
          id: 'valid-dtag',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );
        final invalidEvent = _createVideoEvent(
          id: 'invalid-dtag',
          pubkey: 'test-pubkey',
          videoUrl: null,
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [validEvent, invalidEvent]);

        final result = await repository.getVideosByAddressableIds([
          '${EventKind.videoVertical}:test-pubkey:valid-dtag',
          '${EventKind.videoVertical}:test-pubkey:invalid-dtag',
        ]);

        expect(result, hasLength(1));
        expect(result.first.vineId, equals('valid-dtag'));
      });

      test('handles missing events gracefully', () async {
        final event = _createVideoEvent(
          id: 'found-dtag',
          pubkey: 'test-pubkey',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final result = await repository.getVideosByAddressableIds([
          '${EventKind.videoVertical}:test-pubkey:found-dtag',
          '${EventKind.videoVertical}:other-pubkey:missing-dtag-1',
          '${EventKind.videoVertical}:another-pubkey:missing-dtag-2',
        ]);

        expect(result, hasLength(1));
        expect(result.first.vineId, equals('found-dtag'));
      });

      test('filters out non-video kinds', () async {
        // Should skip filters for non-video kinds
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => <Event>[]);

        final result = await repository.getVideosByAddressableIds([
          '1:pubkey:dtag', // kind 1 is not a video kind
          '30023:pubkey:dtag', // kind 30023 is not a video kind
        ]);

        expect(result, isEmpty);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('filters out videos from blocked pubkeys', () async {
        const blockedPubkey = 'blocked-user-pubkey';
        const allowedPubkey = 'allowed-user-pubkey';

        final filter = TestContentFilter(blockedPubkeys: {blockedPubkey});
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: filter.call,
        );

        final blockedEvent = _createVideoEvent(
          id: 'blocked-dtag',
          pubkey: blockedPubkey,
          videoUrl: 'https://example.com/blocked.mp4',
          createdAt: 1704067200,
        );
        final allowedEvent = _createVideoEvent(
          id: 'allowed-dtag',
          pubkey: allowedPubkey,
          videoUrl: 'https://example.com/allowed.mp4',
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [blockedEvent, allowedEvent]);

        final result = await repositoryWithFilter.getVideosByAddressableIds([
          '${EventKind.videoVertical}:$blockedPubkey:blocked-dtag',
          '${EventKind.videoVertical}:$allowedPubkey:allowed-dtag',
        ]);

        expect(result, hasLength(1));
        expect(result.first.vineId, equals('allowed-dtag'));
      });

      test('filters videos with NSFW hashtag when filter is active', () async {
        final nsfwFilter = TestNsfwFilter();
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          contentFilter: nsfwFilter.call,
        );

        final nsfwEvent = _createVideoEvent(
          id: 'nsfw-dtag',
          pubkey: 'user-1',
          videoUrl: 'https://example.com/nsfw.mp4',
          createdAt: 1704067200,
          hashtags: ['nsfw'],
        );
        final safeEvent = _createVideoEvent(
          id: 'safe-dtag',
          pubkey: 'user-2',
          videoUrl: 'https://example.com/safe.mp4',
          createdAt: 1704067201,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [nsfwEvent, safeEvent]);

        final result = await repositoryWithFilter.getVideosByAddressableIds([
          '${EventKind.videoVertical}:user-1:nsfw-dtag',
          '${EventKind.videoVertical}:user-2:safe-dtag',
        ]);

        expect(result, hasLength(1));
        expect(result.first.vineId, equals('safe-dtag'));
      });

      group('with Funnelcake bulk-stats hydration', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        });

        test(
          'fills loop counts from bulk stats when relay event has loops: 0',
          () async {
            const author =
                '4bf0c63fcb93463407af97a5e5ee64fa'
                '883d107ef9e558472c4eb9aaaefa459d';
            const dTag = 'reposted-vine';
            const eventId =
                'b695f6b60119d9521934a691347d9f78'
                'e8770b56da16bb255ee77ac112b4c1f6';
            const addressableId = '${EventKind.videoVertical}:$author:$dTag';
            final event = _createVideoEventWithDTag(
              id: eventId,
              pubkey: author,
              dTag: dTag,
              videoUrl: 'https://example.com/video.mp4',
              createdAt: 1704067200,
              loops: 0,
            );

            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [event]);
            when(
              () => mockFunnelcakeClient.getBulkVideoStats([eventId]),
            ).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  eventId: BulkVideoStatsEntry(
                    eventId: eventId,
                    reactions: 0,
                    comments: 0,
                    reposts: 0,
                    embeddedLoops: 99,
                  ),
                },
              ),
            );

            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo.getVideosByAddressableIds([
              addressableId,
            ]);

            expect(result, hasLength(1));
            expect(result.single.originalLoops, equals(99));
            verify(
              () => mockFunnelcakeClient.getBulkVideoStats([eventId]),
            ).called(1);
          },
        );
      });

      group('Funnelcake API fallback', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
        });

        test('does not call Funnelcake API when client is null', () async {
          // Repository without Funnelcake client
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          final result = await repository.getVideosByAddressableIds([
            '${EventKind.videoVertical}:pubkey1:dtag1',
          ]);

          expect(result, isEmpty);
          // No FunnelcakeApiClient calls since none was provided
        });

        test(
          'does not call Funnelcake API when isAvailable is false',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

            final repositoryWithFunnelcake = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => <Event>[]);

            final result = await repositoryWithFunnelcake
                .getVideosByAddressableIds([
                  '${EventKind.videoVertical}:pubkey1:dtag1',
                ]);

            expect(result, isEmpty);
            verifyNever(
              () => mockFunnelcakeClient.getVideosByAuthor(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            );
          },
        );

        test(
          'does not call Funnelcake API when all videos found on Nostr',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);

            final repositoryWithFunnelcake = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final event = _createVideoEvent(
              id: 'dtag1',
              pubkey: 'pubkey1',
              videoUrl: 'https://example.com/video.mp4',
              createdAt: 1704067200,
            );

            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [event]);

            final result = await repositoryWithFunnelcake
                .getVideosByAddressableIds([
                  '${EventKind.videoVertical}:pubkey1:dtag1',
                ]);

            expect(result, hasLength(1));
            verifyNever(
              () => mockFunnelcakeClient.getVideosByAuthor(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            );
          },
        );

        test(
          'uses Funnelcake API fallback when Nostr returns no videos',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);

            final repositoryWithFunnelcake = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            // Nostr returns nothing
            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => <Event>[]);

            // Funnelcake returns the video
            final videoStats = _createVideoStats(
              id: 'event-id-1',
              pubkey: 'pubkey1',
              dTag: 'dtag1',
              videoUrl: 'https://example.com/video.mp4',
            );

            when(
              () => mockFunnelcakeClient.getVideosByAuthor(
                pubkey: 'pubkey1',
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => VideosByAuthorResponse(videos: [videoStats]),
            );

            final result = await repositoryWithFunnelcake
                .getVideosByAddressableIds([
                  '${EventKind.videoVertical}:pubkey1:dtag1',
                ]);

            expect(result, hasLength(1));
            expect(result.first.vineId, equals('dtag1'));
            verify(
              () => mockFunnelcakeClient.getVideosByAuthor(
                pubkey: 'pubkey1',
                limit: any(named: 'limit', that: equals(50)),
                before: any(named: 'before'),
              ),
            ).called(1);
          },
        );

        test(
          'combines Nostr results with Funnelcake fallback results',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);

            final repositoryWithFunnelcake = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            // Nostr returns only one video
            final nostrEvent = _createVideoEvent(
              id: 'dtag1',
              pubkey: 'pubkey1',
              videoUrl: 'https://example.com/video1.mp4',
              createdAt: 1704067200,
            );

            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [nostrEvent]);

            // Funnelcake returns the second video
            final videoStats = _createVideoStats(
              id: 'event-id-2',
              pubkey: 'pubkey2',
              dTag: 'dtag2',
              videoUrl: 'https://example.com/video2.mp4',
            );

            when(
              () => mockFunnelcakeClient.getVideosByAuthor(
                pubkey: 'pubkey2',
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => VideosByAuthorResponse(videos: [videoStats]),
            );

            final result = await repositoryWithFunnelcake
                .getVideosByAddressableIds([
                  '${EventKind.videoVertical}:pubkey1:dtag1',
                  '${EventKind.videoVertical}:pubkey2:dtag2',
                ]);

            expect(result, hasLength(2));
            expect(result[0].vineId, equals('dtag1'));
            expect(result[1].vineId, equals('dtag2'));
          },
        );

        test('preserves original addressable ID order with fallback', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);

          final repositoryWithFunnelcake = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          // Nostr returns video 2 (not video 1 or 3)
          final nostrEvent = _createVideoEvent(
            id: 'dtag2',
            pubkey: 'pubkey2',
            videoUrl: 'https://example.com/video2.mp4',
            createdAt: 1704067200,
          );

          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [nostrEvent]);

          // Funnelcake returns videos 1 and 3
          final videoStats1 = _createVideoStats(
            id: 'event-id-1',
            pubkey: 'pubkey1',
            dTag: 'dtag1',
            videoUrl: 'https://example.com/video1.mp4',
          );
          final videoStats3 = _createVideoStats(
            id: 'event-id-3',
            pubkey: 'pubkey3',
            dTag: 'dtag3',
            videoUrl: 'https://example.com/video3.mp4',
          );

          when(
            () => mockFunnelcakeClient.getVideosByAuthor(
              pubkey: 'pubkey1',
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => VideosByAuthorResponse(videos: [videoStats1]),
          );

          when(
            () => mockFunnelcakeClient.getVideosByAuthor(
              pubkey: 'pubkey3',
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => VideosByAuthorResponse(videos: [videoStats3]),
          );

          final result = await repositoryWithFunnelcake
              .getVideosByAddressableIds([
                '${EventKind.videoVertical}:pubkey1:dtag1',
                '${EventKind.videoVertical}:pubkey2:dtag2',
                '${EventKind.videoVertical}:pubkey3:dtag3',
              ]);

          expect(result, hasLength(3));
          // Order should match input addressable IDs
          expect(result[0].vineId, equals('dtag1'));
          expect(result[1].vineId, equals('dtag2'));
          expect(result[2].vineId, equals('dtag3'));
        });

        test('handles Funnelcake API failure gracefully', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);

          final repositoryWithFunnelcake = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          // Nostr returns one video
          final nostrEvent = _createVideoEvent(
            id: 'dtag1',
            pubkey: 'pubkey1',
            videoUrl: 'https://example.com/video1.mp4',
            createdAt: 1704067200,
          );

          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [nostrEvent]);

          // Funnelcake throws an exception
          when(
            () => mockFunnelcakeClient.getVideosByAuthor(
              pubkey: 'pubkey2',
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenThrow(const FunnelcakeException('Network error'));

          // Should not throw, just return what Nostr found
          final result = await repositoryWithFunnelcake
              .getVideosByAddressableIds([
                '${EventKind.videoVertical}:pubkey1:dtag1',
                '${EventKind.videoVertical}:pubkey2:dtag2',
              ]);

          expect(result, hasLength(1));
          expect(result.first.vineId, equals('dtag1'));
        });

        test('applies block filter to Funnelcake API results', () async {
          const blockedPubkey = 'blocked-pubkey';

          final filter = TestContentFilter(blockedPubkeys: {blockedPubkey});
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);

          final repositoryWithFilter = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: filter.call,
          );

          // Nostr returns nothing
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          // Funnelcake returns a video from blocked pubkey
          final videoStats = _createVideoStats(
            id: 'event-id-1',
            pubkey: blockedPubkey,
            dTag: 'dtag1',
            videoUrl: 'https://example.com/video.mp4',
          );

          when(
            () => mockFunnelcakeClient.getVideosByAuthor(
              pubkey: blockedPubkey,
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => VideosByAuthorResponse(videos: [videoStats]),
          );

          final result = await repositoryWithFilter.getVideosByAddressableIds([
            '${EventKind.videoVertical}:$blockedPubkey:dtag1',
          ]);

          // Should be filtered out
          expect(result, isEmpty);
        });

        test('filters out Funnelcake results without video URL', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);

          final repositoryWithFunnelcake = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          // Nostr returns nothing
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          // Funnelcake returns a video without URL
          final videoStats = _createVideoStats(
            id: 'event-id-1',
            pubkey: 'pubkey1',
            dTag: 'dtag1',
            videoUrl: '', // No video URL
          );

          when(
            () => mockFunnelcakeClient.getVideosByAuthor(
              pubkey: 'pubkey1',
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => VideosByAuthorResponse(videos: [videoStats]),
          );

          final result = await repositoryWithFunnelcake
              .getVideosByAddressableIds([
                '${EventKind.videoVertical}:pubkey1:dtag1',
              ]);

          expect(result, isEmpty);
        });

        test('batches Funnelcake requests by pubkey', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);

          final repositoryWithFunnelcake = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          // Nostr returns nothing
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          // Funnelcake returns both videos from the same author
          final videoStats1 = _createVideoStats(
            id: 'event-id-1',
            pubkey: 'same-pubkey',
            dTag: 'dtag1',
            videoUrl: 'https://example.com/video1.mp4',
          );
          final videoStats2 = _createVideoStats(
            id: 'event-id-2',
            pubkey: 'same-pubkey',
            dTag: 'dtag2',
            videoUrl: 'https://example.com/video2.mp4',
          );

          when(
            () => mockFunnelcakeClient.getVideosByAuthor(
              pubkey: 'same-pubkey',
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async =>
                VideosByAuthorResponse(videos: [videoStats1, videoStats2]),
          );

          final result = await repositoryWithFunnelcake
              .getVideosByAddressableIds([
                '${EventKind.videoVertical}:same-pubkey:dtag1',
                '${EventKind.videoVertical}:same-pubkey:dtag2',
              ]);

          expect(result, hasLength(2));
          // Should only make one API call for the same pubkey
          verify(
            () => mockFunnelcakeClient.getVideosByAuthor(
              pubkey: 'same-pubkey',
              limit: any(named: 'limit', that: equals(50)),
              before: any(named: 'before'),
            ),
          ).called(1);
        });
      });

      group('a Kind 34235 video (#10776)', () {
        final author = 'd' * 64;
        final normalAddress = '${EventKind.videoHorizontal}:$author:clip';
        // The key Divine stored reposts and pins of this video under.
        final legacyAddress = '${EventKind.videoVertical}:$author:clip';
        late MockFunnelcakeApiClient funnelcake;
        late VideosRepository withFunnelcake;

        VideoStats stats({required int kind, required String id}) =>
            _createVideoStats(
              id: id,
              pubkey: author,
              dTag: 'clip',
              videoUrl: 'https://example.com/$id.mp4',
              kind: kind,
            );

        void stubAuthorVideos(List<VideoStats> videos) => when(
          () => funnelcake.getVideosByAuthor(
            pubkey: author,
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async => VideosByAuthorResponse(videos: videos));

        setUp(() {
          funnelcake = MockFunnelcakeApiClient();
          when(() => funnelcake.isAvailable).thenReturn(true);
          when(
            () => funnelcake.getVideosByCoordinates(any()),
          ).thenAnswer((_) async => []);
          withFunnelcake = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: funnelcake,
          );
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);
        });

        test('answers its own coordinate from the relays', () async {
          final event = _createVideoEventWithDTag(
            id: 'e' * 64,
            pubkey: author,
            dTag: 'clip',
            videoUrl: 'https://example.com/normal.mp4',
            createdAt: 1704067200,
            kind: EventKind.videoHorizontal,
          );
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [event]);

          final result = await repository.getVideosByAddressableIds([
            normalAddress,
          ]);

          expect(result.single.id, event.id);
          expect(result.single.eventKind, EventKind.videoHorizontal);
          final filter =
              (verify(
                        () => mockNostrClient.queryEvents(captureAny()),
                      ).captured.single
                      as List<Filter>)
                  .single;
          expect(filter.kinds, [EventKind.videoHorizontal]);
        });

        test('answers its own coordinate through Funnelcake when the relays '
            'hold none', () async {
          stubAuthorVideos([stats(kind: EventKind.videoHorizontal, id: 'n')]);

          final result = await withFunnelcake.getVideosByAddressableIds([
            normalAddress,
          ]);

          expect(result.single.id, 'n');
        });

        test('still answers the old 34236 key through Funnelcake', () async {
          stubAuthorVideos([stats(kind: EventKind.videoHorizontal, id: 'n')]);

          final result = await withFunnelcake.getVideosByAddressableIds([
            legacyAddress,
          ]);

          expect(result.single.id, 'n');
          expect(result.single.eventKind, EventKind.videoHorizontal);
        });

        test('keeps a legacy coordinate in a curated list', () async {
          stubAuthorVideos([stats(kind: EventKind.videoHorizontal, id: 'n')]);

          final result = await withFunnelcake.getVideosForList([legacyAddress]);

          expect(result.map((video) => video.id), ['n']);
        });

        test('keeps a legacy coordinate and its list attribution in the home '
            'feed', () async {
          _answerDetailedReadsAsFinished(mockNostrClient);
          stubAuthorVideos([stats(kind: EventKind.videoHorizontal, id: 'n')]);

          final result = await withFunnelcake.getHomeFeedVideos(
            authors: ['a' * 64],
            videoRefs: {
              'list-a': [legacyAddress],
            },
          );

          expect(result.videos.map((video) => video.id), ['n']);
          expect(result.videoListSources, {
            'n': {'list-a'},
          });
          expect(result.listOnlyVideoIds, {'n'});
        });

        test('keeps a real 34236 coordinate ahead of a list alias', () async {
          stubAuthorVideos([
            stats(kind: EventKind.videoVertical, id: 'vertical'),
            stats(kind: EventKind.videoHorizontal, id: 'horizontal'),
          ]);

          final result = await withFunnelcake.getVideosForList([
            legacyAddress,
            normalAddress,
          ]);

          expect(result.map((video) => video.id), ['vertical', 'horizontal']);
        });

        test(
          'attributes a real 34236 list coordinate to its own video',
          () async {
            _answerDetailedReadsAsFinished(mockNostrClient);
            stubAuthorVideos([
              stats(kind: EventKind.videoVertical, id: 'vertical'),
              stats(kind: EventKind.videoHorizontal, id: 'horizontal'),
            ]);

            final result = await withFunnelcake.getHomeFeedVideos(
              authors: ['a' * 64],
              videoRefs: {
                'short-list': [legacyAddress],
                'normal-list': [normalAddress],
              },
            );

            expect(result.videoListSources, {
              'vertical': {'short-list'},
              'horizontal': {'normal-list'},
            });
            expect(result.listOnlyVideoIds, {'vertical', 'horizontal'});
          },
        );

        test('leaves the old 34236 key to a real Kind 34236 video under the '
            'same d', () async {
          stubAuthorVideos([
            stats(kind: EventKind.videoVertical, id: 'vertical'),
            stats(kind: EventKind.videoHorizontal, id: 'horizontal'),
          ]);

          final result = await withFunnelcake.getVideosByAddressableIds([
            legacyAddress,
            normalAddress,
          ]);

          expect(result.map((video) => video.id), ['vertical', 'horizontal']);
        });
      });
    });

    group('resolveVideosByAddressableIds', () {
      const asked = '${EventKind.videoVertical}:pubkey1:dtag1';
      const missing = '${EventKind.videoVertical}:pubkey2:dtag2';
      final found = _createVideoEvent(
        id: 'dtag1',
        pubkey: 'pubkey1',
        videoUrl: 'https://example.com/video.mp4',
        createdAt: 1704067200,
      );

      void stubRead(
        QueryEnd endedBy, {
        int answered = 1,
        int unsent = 0,
      }) {
        when(() => mockNostrClient.readEvents(any())).thenAnswer(
          (_) async => QueryResult(
            events: [found],
            endedBy: endedBy,
            answeredNetworkRelayCount: answered,
            unsentNetworkRelayCount: unsent,
          ),
        );
      }

      test('is not complete when a relay could not take the request', () async {
        stubRead(QueryEnd.complete, unsent: 1);

        final result = await repository.resolveVideosByAddressableIds([
          asked,
          missing,
        ]);

        expect(result.videos.map((video) => video.vineId), ['dtag1']);
        expect(result.complete, isFalse);
      });

      test('is not complete when only the cache answered', () async {
        stubRead(QueryEnd.complete, answered: 0);

        final result = await repository.resolveVideosByAddressableIds([
          asked,
          missing,
        ]);

        expect(result.complete, isFalse);
      });

      test('is complete when every relay answered in full', () async {
        stubRead(QueryEnd.complete);

        final result = await repository.resolveVideosByAddressableIds([
          asked,
          missing,
        ]);

        expect(result.videos.map((video) => video.vineId), ['dtag1']);
        expect(result.complete, isTrue);
      });

      test('is not complete when a relay hinted it held more', () async {
        when(() => mockNostrClient.readEvents(any())).thenAnswer(
          (_) async => QueryResult(
            events: [found],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            hasCapEvidence: true,
          ),
        );

        final result = await repository.resolveVideosByAddressableIds([
          asked,
          missing,
        ]);

        expect(result.videos.map((video) => video.vineId), ['dtag1']);
        expect(result.complete, isFalse);
      });

      test('is not complete when a relay did not answer in time', () async {
        stubRead(QueryEnd.deadline);

        final result = await repository.resolveVideosByAddressableIds([
          asked,
          missing,
        ]);

        // What did arrive still counts; the missing one is only not found.
        expect(result.videos.map((video) => video.vineId), ['dtag1']);
        expect(result.complete, isFalse);
      });

      test('asks Funnelcake for what the relays did not return', () async {
        final funnelcake = MockFunnelcakeApiClient();
        when(() => funnelcake.isAvailable).thenReturn(true);
        when(
          () => funnelcake.getVideosByAuthor(
            pubkey: 'pubkey2',
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => VideosByAuthorResponse(
            videos: [
              _createVideoStats(
                id: 'event-id-2',
                pubkey: 'pubkey2',
                dTag: 'dtag2',
                videoUrl: 'https://example.com/video2.mp4',
              ),
            ],
          ),
        );
        stubRead(QueryEnd.settledEarly);

        final result = await VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: funnelcake,
        ).resolveVideosByAddressableIds([asked, missing]);

        expect(result.videos.map((video) => video.vineId), ['dtag1', 'dtag2']);
        // The relays still did not all answer.
        expect(result.complete, isFalse);
      });

      test('is complete without asking when nothing is a video', () async {
        final result = await repository.resolveVideosByAddressableIds([
          'not-an-address',
          '${EventKind.textNote}:pubkey1:dtag1',
        ]);

        expect(result.videos, isEmpty);
        expect(result.complete, isTrue);
        verifyNever(() => mockNostrClient.readEvents(any()));
      });
    });

    group('getVideosFromRelaysByAddressableIds', () {
      const asked = '${EventKind.videoVertical}:pubkey1:dtag1';
      const missing = '${EventKind.videoVertical}:pubkey2:missing';
      final found = _createVideoEvent(
        id: 'dtag1',
        pubkey: 'pubkey1',
        videoUrl: 'https://example.com/video.mp4',
        createdAt: 1704067200,
      );

      void stubRead(QueryEnd endedBy) {
        when(() => mockNostrClient.readEvents(any())).thenAnswer(
          (_) async => QueryResult(events: [found], endedBy: endedBy),
        );
      }

      test('asks only the relays', () async {
        final funnelcake = MockFunnelcakeApiClient();
        when(() => funnelcake.isAvailable).thenReturn(true);
        stubRead(QueryEnd.complete);

        final result = await VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: funnelcake,
        ).getVideosFromRelaysByAddressableIds([asked, missing]);

        expect(result.videos.map((video) => video.vineId), ['dtag1']);
        expect(result.complete, isTrue);
        final filter =
            (verify(
                      () => mockNostrClient.readEvents(captureAny()),
                    ).captured.single
                    as List<Filter>)
                .single;
        expect(filter.authors, ['pubkey1', 'pubkey2']);
        expect(filter.d, ['dtag1', 'missing']);
        verifyNever(
          () => funnelcake.getVideosByAuthor(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        );
        verifyNever(() => funnelcake.getBulkVideoStats(any()));
      });

      test('is not complete when a relay did not finish', () async {
        stubRead(QueryEnd.settledEarly);

        final result = await repository.getVideosFromRelaysByAddressableIds([
          asked,
          missing,
        ]);

        // What did arrive still counts.
        expect(result.videos.map((video) => video.vineId), ['dtag1']);
        expect(result.complete, isFalse);
      });

      test('is complete without asking when nothing is a video', () async {
        final result = await repository.getVideosFromRelaysByAddressableIds([
          'not-an-address',
          '${EventKind.textNote}:pubkey1:dtag1',
        ]);

        expect(result.videos, isEmpty);
        expect(result.complete, isTrue);
        verifyNever(() => mockNostrClient.readEvents(any()));
      });

      test('answers a Kind 34235 coordinate (#10776)', () async {
        final normal = _createVideoEventWithDTag(
          id: 'f' * 64,
          pubkey: 'pubkey1',
          dTag: 'normal',
          videoUrl: 'https://example.com/normal.mp4',
          createdAt: 1704067200,
          kind: EventKind.videoHorizontal,
        );
        when(() => mockNostrClient.readEvents(any())).thenAnswer(
          (_) async =>
              QueryResult(events: [normal], endedBy: QueryEnd.complete),
        );

        final result = await repository.getVideosFromRelaysByAddressableIds([
          '${EventKind.videoHorizontal}:pubkey1:normal',
        ]);

        expect(result.videos.single.id, normal.id);
        expect(result.complete, isTrue);
      });
    });

    group('visibleVideoFromEvent', () {
      final event = _createVideoEvent(
        id: 'dtag1',
        pubkey: 'pubkey1',
        videoUrl: 'https://example.com/video.mp4',
        createdAt: 1704067200,
      );

      test('returns the video this viewer may see', () {
        final video = repository.visibleVideoFromEvent(event);

        expect(video?.id, equals(event.id));
        expect(video?.vineId, equals('dtag1'));
        verifyNever(() => mockNostrClient.readEvents(any()));
      });

      test('leaves out a video whose author the viewer blocked', () {
        final blocking = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: (pubkey) => pubkey == 'pubkey1',
        );

        expect(blocking.visibleVideoFromEvent(event), isNull);
      });

      test('leaves out an event that is no video', () {
        final note = Event.fromJson({
          'id': 'a' * 64,
          'pubkey': 'pubkey1',
          'created_at': 1704067200,
          'kind': EventKind.textNote,
          'tags': const <List<String>>[],
          'content': 'hello',
          'sig': '',
        });

        expect(repository.visibleVideoFromEvent(note), isNull);
      });
    });

    group('video event filtering (stage 2)', () {
      test('filters videos with NSFW hashtag when filter is active', () async {
        final nsfwFilter = TestNsfwFilter();
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          contentFilter: nsfwFilter.call,
        );

        final nsfwEvent = _createVideoEvent(
          id: 'nsfw-video',
          pubkey: 'user-1',
          videoUrl: 'https://example.com/nsfw.mp4',
          createdAt: 1704067200,
          hashtags: ['nsfw', 'other'],
        );
        final safeEvent = _createVideoEvent(
          id: 'safe-video',
          pubkey: 'user-2',
          videoUrl: 'https://example.com/safe.mp4',
          createdAt: 1704067201,
          hashtags: ['funny', 'cat'],
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([nsfwEvent, safeEvent]));

        final result = (await repositoryWithFilter.getNewVideos()).videos;

        expect(result, hasLength(1));
        expect(result.first.id, equals('safe-video'));
        expect(nsfwFilter.calls, hasLength(2));
      });

      test('filters videos with adult hashtag', () async {
        final nsfwFilter = TestNsfwFilter();
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          contentFilter: nsfwFilter.call,
        );

        final adultEvent = _createVideoEvent(
          id: 'adult-video',
          pubkey: 'user-1',
          videoUrl: 'https://example.com/adult.mp4',
          createdAt: 1704067200,
          hashtags: ['adult'],
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([adultEvent]));

        final result = (await repositoryWithFilter.getNewVideos()).videos;

        expect(result, isEmpty);
      });

      test('filters videos with content-warning tag', () async {
        final nsfwFilter = TestNsfwFilter();
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          contentFilter: nsfwFilter.call,
        );

        final cwEvent = _createVideoEvent(
          id: 'cw-video',
          pubkey: 'user-1',
          videoUrl: 'https://example.com/cw.mp4',
          createdAt: 1704067200,
          hasContentWarning: true,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([cwEvent]));

        final result = (await repositoryWithFilter.getNewVideos()).videos;

        expect(result, isEmpty);
      });

      test('does not filter when videoEventFilter is null', () async {
        // Use default repository without filter
        final nsfwEvent = _createVideoEvent(
          id: 'nsfw-video',
          pubkey: 'user-1',
          videoUrl: 'https://example.com/nsfw.mp4',
          createdAt: 1704067200,
          hashtags: ['nsfw'],
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([nsfwEvent]));

        final result = (await repository.getNewVideos()).videos;

        expect(result, hasLength(1));
        expect(result.first.id, equals('nsfw-video'));
      });

      test('does not filter NSFW when filter returns false', () async {
        final nsfwFilter = TestNsfwFilter(filterNsfw: false);
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          contentFilter: nsfwFilter.call,
        );

        final nsfwEvent = _createVideoEvent(
          id: 'nsfw-video',
          pubkey: 'user-1',
          videoUrl: 'https://example.com/nsfw.mp4',
          createdAt: 1704067200,
          hashtags: ['nsfw'],
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([nsfwEvent]));

        final result = (await repositoryWithFilter.getNewVideos()).videos;

        expect(result, hasLength(1));
        expect(nsfwFilter.calls, hasLength(1));
      });

      test('applies both content filter and video event filter', () async {
        const blockedPubkey = 'blocked-user';
        final contentFilter = TestContentFilter(
          blockedPubkeys: {blockedPubkey},
        );
        final nsfwFilter = TestNsfwFilter();

        final repositoryWithBothFilters = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: contentFilter.call,
          contentFilter: nsfwFilter.call,
        );

        final blockedEvent = _createVideoEvent(
          id: 'blocked-video',
          pubkey: blockedPubkey,
          videoUrl: 'https://example.com/blocked.mp4',
          createdAt: 1704067200,
        );
        final nsfwEvent = _createVideoEvent(
          id: 'nsfw-video',
          pubkey: 'user-1',
          videoUrl: 'https://example.com/nsfw.mp4',
          createdAt: 1704067201,
          hashtags: ['nsfw'],
        );
        final safeEvent = _createVideoEvent(
          id: 'safe-video',
          pubkey: 'user-2',
          videoUrl: 'https://example.com/safe.mp4',
          createdAt: 1704067202,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer(
          (_) async =>
              _completedRelayRead([blockedEvent, nsfwEvent, safeEvent]),
        );

        final result = (await repositoryWithBothFilters.getNewVideos()).videos;

        expect(result, hasLength(1));
        expect(result.first.id, equals('safe-video'));

        // Content filter was called for all events
        expect(contentFilter.calls, hasLength(3));

        // Video event filter was only called for non-blocked events
        // (blocked event filtered in stage 1, so stage 2 only sees 2 events)
        expect(nsfwFilter.calls, hasLength(2));
      });

      test('video event filter is called after parsing', () async {
        final filter = TestVideoEventFilter();
        final repositoryWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          contentFilter: filter.call,
        );

        final event = _createVideoEvent(
          id: 'video-1',
          pubkey: 'user-1',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([event]));

        await repositoryWithFilter.getNewVideos();

        // Filter received a parsed VideoEvent, not raw Event
        expect(filter.calls, hasLength(1));
        expect(filter.calls.first.id, equals('video-1'));
        expect(filter.calls.first.pubkey, equals('user-1'));
      });

      test('applies warn labels from relay content-warning tags', () async {
        final event = _createVideoEvent(
          id: 'cw-video',
          pubkey: 'user-1',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
          hasContentWarning: true,
        );

        when(
          () => mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async => _completedRelayRead([event]));

        final repositoryWithResolver = VideosRepository(
          nostrClient: mockNostrClient,
          warningLabelsResolver: (video) => video.contentWarningLabels,
        );

        final result = (await repositoryWithResolver.getNewVideos()).videos;

        expect(result, hasLength(1));
        expect(result.first.warnLabels, equals(['adult content']));
      });
    });

    group('local storage caching', () {
      late MockVideoLocalStorage mockLocalStorage;

      setUp(() {
        mockLocalStorage = MockVideoLocalStorage();
      });

      setUpAll(() {
        registerFallbackValue(<Event>[]);
      });

      group('getVideosByIds with localStorage', () {
        test('returns cached events from localStorage', () async {
          final cachedEvent = _createVideoEvent(
            id: 'cached-id',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/cached.mp4',
            createdAt: 1704067200,
          );

          when(
            () => mockLocalStorage.getEventsByIds(any()),
          ).thenAnswer((_) async => [cachedEvent]);

          final repositoryWithCache = VideosRepository(
            nostrClient: mockNostrClient,
            localStorage: mockLocalStorage,
          );

          final result = await repositoryWithCache.getVideosByIds([
            'cached-id',
          ]);

          expect(result, hasLength(1));
          expect(result.first.id, equals('cached-id'));
          // Should not query relay since all events were cached
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test(
          'queries relay for missing events when cache partial hit',
          () async {
            final cachedEvent = _createVideoEvent(
              id: 'cached-id',
              pubkey: 'test-pubkey',
              videoUrl: 'https://example.com/cached.mp4',
              createdAt: 1704067200,
            );
            final relayEvent = _createVideoEvent(
              id: 'relay-id',
              pubkey: 'test-pubkey',
              videoUrl: 'https://example.com/relay.mp4',
              createdAt: 1704067201,
            );

            when(
              () => mockLocalStorage.getEventsByIds(any()),
            ).thenAnswer((_) async => [cachedEvent]);
            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [relayEvent]);
            when(
              () => mockLocalStorage.saveEventsBatch(any()),
            ).thenAnswer((_) async {});

            final repositoryWithCache = VideosRepository(
              nostrClient: mockNostrClient,
              localStorage: mockLocalStorage,
            );

            final result = await repositoryWithCache.getVideosByIds([
              'cached-id',
              'relay-id',
            ], cacheResults: true);

            expect(result, hasLength(2));
            // Preserves input order
            expect(result[0].id, equals('cached-id'));
            expect(result[1].id, equals('relay-id'));
            // Should query relay for missing event
            verify(() => mockNostrClient.queryEvents(any())).called(1);
          },
        );

        test(
          'saves fetched events to cache when cacheResults is true',
          () async {
            final relayEvent = _createVideoEvent(
              id: 'relay-id',
              pubkey: 'test-pubkey',
              videoUrl: 'https://example.com/relay.mp4',
              createdAt: 1704067200,
            );

            when(
              () => mockLocalStorage.getEventsByIds(any()),
            ).thenAnswer((_) async => <Event>[]);
            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [relayEvent]);
            when(
              () => mockLocalStorage.saveEventsBatch(any()),
            ).thenAnswer((_) async {});

            final repositoryWithCache = VideosRepository(
              nostrClient: mockNostrClient,
              localStorage: mockLocalStorage,
            );

            await repositoryWithCache.getVideosByIds([
              'relay-id',
            ], cacheResults: true);

            verify(
              () => mockLocalStorage.saveEventsBatch([relayEvent]),
            ).called(1);
          },
        );

        test('does not save to cache when cacheResults is false', () async {
          final relayEvent = _createVideoEvent(
            id: 'relay-id',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/relay.mp4',
            createdAt: 1704067200,
          );

          when(
            () => mockLocalStorage.getEventsByIds(any()),
          ).thenAnswer((_) async => <Event>[]);
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [relayEvent]);

          final repositoryWithCache = VideosRepository(
            nostrClient: mockNostrClient,
            localStorage: mockLocalStorage,
          );

          await repositoryWithCache.getVideosByIds(['relay-id']);

          verifyNever(() => mockLocalStorage.saveEventsBatch(any()));
        });

        group('when saving fetched events to the cache fails', () {
          final relayEvent = _createVideoEvent(
            id: 'relay-id',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/relay.mp4',
            createdAt: 1704067200,
          );

          setUp(() async {
            await LogCaptureService().clearAllLogs();
            when(
              () => mockLocalStorage.getEventsByIds(any()),
            ).thenAnswer((_) async => <Event>[]);
            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [relayEvent]);
          });

          test(
            'still returns the fetched videos and logs the failure',
            () async {
              when(
                () => mockLocalStorage.saveEventsBatch(any()),
              ).thenAnswer((_) async => throw _journalCannotBeCreated);
              final repositoryWithCache = VideosRepository(
                nostrClient: mockNostrClient,
                localStorage: mockLocalStorage,
              );

              final result = await repositoryWithCache.getVideosByIds([
                'relay-id',
              ], cacheResults: true);

              expect(result.single.id, equals('relay-id'));
              // One line: the statement and its parameters are the event.
              const warning =
                  'Could not cache 1 fetched video event(s): '
                  'SqliteException(14): while executing statement, '
                  'unable to open database file';
              expect(
                _cacheSaveWarnings().map((entry) => entry.message),
                equals([warning]),
              );
            },
          );

          test('still throws a programming error', () async {
            when(
              () => mockLocalStorage.saveEventsBatch(any()),
            ).thenAnswer((_) async => throw StateError('broken invariant'));
            final repositoryWithCache = VideosRepository(
              nostrClient: mockNostrClient,
              localStorage: mockLocalStorage,
            );

            await expectLater(
              repositoryWithCache.getVideosByIds([
                'relay-id',
              ], cacheResults: true),
              throwsStateError,
            );
            expect(_cacheSaveWarnings(), isEmpty);
          });
        });
      });

      group('getVideosByAddressableIds with localStorage', () {
        test(
          'saves fetched events to cache when cacheResults is true',
          () async {
            final relayEvent = _createVideoEvent(
              id: 'dtag1',
              pubkey: 'pubkey1',
              videoUrl: 'https://example.com/video.mp4',
              createdAt: 1704067200,
            );

            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [relayEvent]);
            when(
              () => mockLocalStorage.saveEventsBatch(any()),
            ).thenAnswer((_) async {});

            final repositoryWithCache = VideosRepository(
              nostrClient: mockNostrClient,
              localStorage: mockLocalStorage,
            );

            await repositoryWithCache.getVideosByAddressableIds([
              '${EventKind.videoVertical}:pubkey1:dtag1',
            ], cacheResults: true);

            verify(
              () => mockLocalStorage.saveEventsBatch([relayEvent]),
            ).called(1);
          },
        );

        test('does not save to cache when cacheResults is false', () async {
          final relayEvent = _createVideoEvent(
            id: 'dtag1',
            pubkey: 'pubkey1',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1704067200,
          );

          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [relayEvent]);

          final repositoryWithCache = VideosRepository(
            nostrClient: mockNostrClient,
            localStorage: mockLocalStorage,
          );

          await repositoryWithCache.getVideosByAddressableIds([
            '${EventKind.videoVertical}:pubkey1:dtag1',
          ]);

          verifyNever(() => mockLocalStorage.saveEventsBatch(any()));
        });

        test('does not save to cache when no events are fetched', () async {
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);

          final repositoryWithCache = VideosRepository(
            nostrClient: mockNostrClient,
            localStorage: mockLocalStorage,
          );

          await repositoryWithCache.getVideosByAddressableIds([
            '${EventKind.videoVertical}:pubkey1:dtag1',
          ], cacheResults: true);

          verifyNever(() => mockLocalStorage.saveEventsBatch(any()));
        });

        test(
          'still returns the fetched videos when saving them to the cache '
          'fails',
          () async {
            await LogCaptureService().clearAllLogs();
            final relayEvent = _createVideoEvent(
              id: 'dtag1',
              pubkey: 'pubkey1',
              videoUrl: 'https://example.com/video.mp4',
              createdAt: 1704067200,
            );
            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => [relayEvent]);
            when(
              () => mockLocalStorage.saveEventsBatch(any()),
            ).thenAnswer((_) async => throw _journalCannotBeCreated);
            final repositoryWithCache = VideosRepository(
              nostrClient: mockNostrClient,
              localStorage: mockLocalStorage,
            );

            final result = await repositoryWithCache.getVideosByAddressableIds(
              ['${EventKind.videoVertical}:pubkey1:dtag1'],
              cacheResults: true,
            );

            expect(result.single.id, equals('dtag1'));
            expect(_cacheSaveWarnings(), hasLength(1));
          },
        );
      });
    });

    group('getCollabVideos', () {
      test('returns empty list when Funnelcake is not configured', () async {
        final result = await repository.getCollabVideos(
          taggedPubkey: 'collab-pubkey',
        );

        expect(result, isEmpty);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      group('Funnelcake confirmed collabs', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
        });

        test('returns API results when Funnelcake succeeds', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getCollabVideos(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'collab-event-1',
                pubkey: 'author-pubkey',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/collab.mp4',
              ),
            ],
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getCollabVideos(
            taggedPubkey: 'collab-pubkey',
          );

          expect(result, hasLength(1));
          expect(
            result.first.videoUrl,
            equals('https://example.com/collab.mp4'),
          );
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test(
          'preserves collaboratorPubkeys from Funnelcake REST response',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getCollabVideos(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => [
                _createVideoStats(
                  id: 'collab-event-1',
                  pubkey: 'author-pubkey',
                  dTag: 'dtag-1',
                  videoUrl: 'https://example.com/collab.mp4',
                  collaboratorPubkeys: const ['collab-pubkey'],
                ),
              ],
            );

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getCollabVideos(
              taggedPubkey: 'collab-pubkey',
            );

            expect(result, hasLength(1));
            expect(result.first.collaboratorPubkeys, equals(['collab-pubkey']));
            expect(result.first.hasCollaborators, isTrue);
          },
        );

        test('passes parameters to Funnelcake API', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getCollabVideos(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'collab-event-1',
                pubkey: 'author-pubkey',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/collab.mp4',
              ),
            ],
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getCollabVideos(
            taggedPubkey: 'collab-pubkey',
            limit: 10,
            until: 1704067200,
          );

          verify(
            () => mockFunnelcakeClient.getCollabVideos(
              pubkey: 'collab-pubkey',
              limit: 10,
              before: 1704067200,
            ),
          ).called(1);
        });

        test(
          'does not fall back to raw relay p-tags when Funnelcake throws',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getCollabVideos(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenThrow(const FunnelcakeException('Server error'));

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            await expectLater(
              repositoryWithApi.getCollabVideos(taggedPubkey: 'collab-pubkey'),
              throwsA(isA<FunnelcakeException>()),
            );

            verifyNever(() => mockNostrClient.queryEvents(any()));
          },
        );

        test(
          'trusts empty Funnelcake collab results without relay fallback',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getCollabVideos(
                pubkey: any(named: 'pubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer((_) async => <VideoStats>[]);

            final repositoryWithApi = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithApi.getCollabVideos(
              taggedPubkey: 'collab-pubkey',
            );

            expect(result, isEmpty);
            verifyNever(() => mockNostrClient.queryEvents(any()));
          },
        );

        test('returns empty list when Funnelcake is not available', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await repositoryWithApi.getCollabVideos(
            taggedPubkey: 'collab-pubkey',
          );

          verifyNever(
            () => mockFunnelcakeClient.getCollabVideos(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          );
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test('treats missing confirmed collabs as empty', () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getCollabVideos(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenThrow(FunnelcakeNotFoundException(resource: 'Collab videos'));

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repositoryWithApi.getCollabVideos(
            taggedPubkey: 'collab-pubkey',
          );

          expect(result, isEmpty);
          verifyNever(() => mockNostrClient.queryEvents(any()));
        });

        test('filters blocked pubkeys from API results', () async {
          final blockFilter = TestContentFilter(
            blockedPubkeys: {'blocked-author'},
          );

          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getCollabVideos(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              _createVideoStats(
                id: 'allowed-video',
                pubkey: 'good-author',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/good.mp4',
              ),
              _createVideoStats(
                id: 'blocked-video',
                pubkey: 'blocked-author',
                dTag: 'dtag-2',
                videoUrl: 'https://example.com/blocked.mp4',
              ),
            ],
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: blockFilter.call,
          );

          final result = await repositoryWithApi.getCollabVideos(
            taggedPubkey: 'collab-pubkey',
          );

          expect(result, hasLength(1));
          expect(result.first.id, equals('allowed-video'));
        });
      });
    });

    group('searchVideosLocally', () {
      test('returns empty list when query is empty', () async {
        final result = await repository.searchVideosLocally(query: '');
        expect(result, isEmpty);
      });

      test('returns empty list when query is whitespace only', () async {
        final result = await repository.searchVideosLocally(query: '   ');
        expect(result, isEmpty);
      });

      test('returns empty list when no local storage', () async {
        final result = await repository.searchVideosLocally(query: 'flutter');
        expect(result, isEmpty);
      });

      test('returns matching videos from local cache', () async {
        final mockLocalStorage = MockVideoLocalStorage();
        final matchingEvent = _createVideoEvent(
          id: 'local-1',
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/local.mp4',
          createdAt: 1704067200,
          hashtags: ['flutter'],
        );

        when(
          () => mockLocalStorage.searchEvents(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [matchingEvent]);

        when(
          () => mockLocalStorage.getEventsByHashtags(
            hashtags: any(named: 'hashtags'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [matchingEvent]);

        final repoWithStorage = VideosRepository(
          nostrClient: mockNostrClient,
          localStorage: mockLocalStorage,
        );

        final result = await repoWithStorage.searchVideosLocally(
          query: 'flutter',
        );

        expect(result, hasLength(1));
        expect(result.first.id, equals('local-1'));
      });

      test('applies block filter to local results', () async {
        final mockLocalStorage = MockVideoLocalStorage();
        final blockFilter = TestContentFilter(
          blockedPubkeys: {'blocked-pubkey'},
        );

        final okEvent = _createVideoEvent(
          id: 'ok-video',
          pubkey: 'good-pubkey',
          videoUrl: 'https://example.com/ok.mp4',
          createdAt: 1704067200,
          hashtags: ['video'],
        );
        final blockedEvent = _createVideoEvent(
          id: 'blocked-video',
          pubkey: 'blocked-pubkey',
          videoUrl: 'https://example.com/blocked.mp4',
          createdAt: 1704067100,
          hashtags: ['video'],
        );

        when(
          () => mockLocalStorage.searchEvents(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [okEvent, blockedEvent]);

        when(
          () => mockLocalStorage.getEventsByHashtags(
            hashtags: any(named: 'hashtags'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [okEvent, blockedEvent]);

        final repoWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          localStorage: mockLocalStorage,
          blockFilter: blockFilter.call,
        );

        final result = await repoWithFilter.searchVideosLocally(query: 'video');

        expect(result, hasLength(1));
        expect(result.first.id, equals('ok-video'));
      });

      test('combines content and hashtag matches without duplicates', () async {
        final mockLocalStorage = MockVideoLocalStorage();

        final contentMatch = _createVideoEvent(
          id: 'content-match',
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/content.mp4',
          createdAt: 1704067200,
          content: 'flutter tutorial',
        );
        final hashtagMatch = _createVideoEvent(
          id: 'hashtag-match',
          pubkey: 'pubkey-2',
          videoUrl: 'https://example.com/hashtag.mp4',
          createdAt: 1704067100,
          hashtags: ['flutter'],
        );
        final sharedMatch = _createVideoEvent(
          id: 'shared-match',
          pubkey: 'pubkey-3',
          videoUrl: 'https://example.com/shared.mp4',
          createdAt: 1704067000,
          content: 'flutter tips',
          hashtags: ['flutter'],
        );

        when(
          () => mockLocalStorage.searchEvents(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [contentMatch, sharedMatch]);

        when(
          () => mockLocalStorage.getEventsByHashtags(
            hashtags: any(named: 'hashtags'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [hashtagMatch, sharedMatch]);

        final repoWithStorage = VideosRepository(
          nostrClient: mockNostrClient,
          localStorage: mockLocalStorage,
        );

        final result = await repoWithStorage.searchVideosLocally(
          query: 'flutter',
        );

        // Should have 3 unique videos, not 4 (sharedMatch deduplicated)
        expect(result, hasLength(3));
        final ids = result.map((v) => v.id).toSet();
        expect(ids, contains('content-match'));
        expect(ids, contains('hashtag-match'));
        expect(ids, contains('shared-match'));
      });

      test(
        'countVideosLocally returns deduplicated local match count',
        () async {
          final mockLocalStorage = MockVideoLocalStorage();
          final matchingEvent = _createVideoEvent(
            id: 'shared-match',
            pubkey: 'pubkey-1',
            videoUrl: 'https://example.com/shared.mp4',
            createdAt: 1704067200,
            content: 'flutter tutorial',
            hashtags: ['flutter'],
          );

          when(
            () => mockLocalStorage.searchEvents(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
            ),
          ).thenAnswer((_) async => [matchingEvent]);

          when(
            () => mockLocalStorage.getEventsByHashtags(
              hashtags: any(named: 'hashtags'),
              limit: any(named: 'limit'),
            ),
          ).thenAnswer((_) async => [matchingEvent]);

          final repoWithStorage = VideosRepository(
            nostrClient: mockNostrClient,
            localStorage: mockLocalStorage,
          );

          final count = await repoWithStorage.countVideosLocally(
            query: 'flutter',
          );

          expect(count, equals(1));
        },
      );
    });

    group('searchVideosOnRelays', () {
      test('returns empty list when query is empty', () async {
        final result = await repository.searchVideosOnRelays(query: '');
        expect(result, isEmpty);
      });

      test('returns empty list when query is whitespace only', () async {
        final result = await repository.searchVideosOnRelays(query: '   ');
        expect(result, isEmpty);
      });

      test('returns NIP-50 results', () async {
        final event = _createVideoEvent(
          id: 'nip50-1',
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
        );

        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) => Stream.value(event));

        final result = await repository.searchVideosOnRelays(query: 'flutter');

        expect(result, hasLength(1));
        expect(result.first.id, equals('nip50-1'));
        verify(
          () => mockNostrClient.searchVideos('flutter', limit: 100),
        ).called(1);
      });

      test('passes custom limit to NIP-50 search', () async {
        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) => const Stream.empty());

        await repository.searchVideosOnRelays(query: 'flutter', limit: 50);

        verify(
          () => mockNostrClient.searchVideos('flutter', limit: 50),
        ).called(1);
      });

      test('handles NIP-50 failure gracefully', () async {
        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) => Stream.error(Exception('relay error')));

        final result = await repository.searchVideosOnRelays(query: 'flutter');

        expect(result, isEmpty);
      });

      test('applies block filter to relay results', () async {
        final blockFilter = TestContentFilter(
          blockedPubkeys: {'blocked-pubkey'},
        );

        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer(
          (_) => Stream.fromIterable([
            _createVideoEvent(
              id: 'ok-video',
              pubkey: 'good-pubkey',
              videoUrl: 'https://example.com/ok.mp4',
              createdAt: 1704067200,
            ),
            _createVideoEvent(
              id: 'blocked-video',
              pubkey: 'blocked-pubkey',
              videoUrl: 'https://example.com/blocked.mp4',
              createdAt: 1704067100,
            ),
          ]),
        );

        final repoWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: blockFilter.call,
        );

        final result = await repoWithFilter.searchVideosOnRelays(
          query: 'video',
        );

        expect(result, hasLength(1));
        expect(result.first.id, equals('ok-video'));
      });

      test('returns partial results when stream times out', () {
        return fakeAsync((async) {
          final controller = StreamController<Event>();

          when(
            () =>
                mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
          ).thenAnswer((_) => controller.stream);

          final future = repository.searchVideosOnRelays(query: 'flutter');

          // Advance past the 15-second timeout
          async.elapse(const Duration(seconds: 16));

          return future.then((result) async {
            expect(result, isEmpty);
            await controller.close();
          });
        });
      });

      test('collects stream events within timeout', () async {
        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer(
          (_) => Stream.value(
            _createVideoEvent(
              id: 'slow-result',
              pubkey: 'pubkey-1',
              videoUrl: 'https://example.com/video.mp4',
              createdAt: 1704067200,
            ),
          ),
        );

        final result = await repository.searchVideosOnRelays(query: 'flutter');

        expect(result, hasLength(1));
        expect(result.first.id, equals('slow-result'));
      });
    });

    group('searchVideosViaApi', () {
      test('returns empty page when query is empty', () async {
        final result = await repository.searchVideosViaApi(query: '');

        expect(result.videos, isEmpty);
        expect(result.hasMore, isFalse);
      });

      test('returns empty page when query is whitespace only', () async {
        final result = await repository.searchVideosViaApi(query: '   ');

        expect(result.videos, isEmpty);
        expect(result.hasMore, isFalse);
      });

      test('returns empty page when funnelcakeApiClient is null', () async {
        final result = await repository.searchVideosViaApi(query: 'flutter');

        expect(result.videos, isEmpty);
        expect(result.hasMore, isFalse);
      });

      test(
        'returns empty list when funnelcakeApiClient is not available',
        () async {
          final mockFunnelcake = MockFunnelcakeApiClient();
          when(() => mockFunnelcake.isAvailable).thenReturn(false);

          final repoWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcake,
          );

          final result = await repoWithApi.searchVideosViaApi(query: 'flutter');

          expect(result.videos, isEmpty);
          expect(result.hasMore, isFalse);
        },
      );

      test('returns transformed results on success', () async {
        final mockFunnelcake = MockFunnelcakeApiClient();
        when(() => mockFunnelcake.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcake.searchVideos(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sort: any(named: 'sort'),
          ),
        ).thenAnswer(
          (_) async => VideoSearchResponse(
            videos: [
              _createVideoStats(
                id: 'api-1',
                pubkey: 'pubkey-1',
                dTag: 'api-1',
                videoUrl: 'https://example.com/api.mp4',
              ),
            ],
            totalCount: 1,
            hasMore: true,
          ),
        );

        final repoWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcake,
        );

        final result = await repoWithApi.searchVideosViaApi(query: 'flutter');

        expect(result.videos, hasLength(1));
        expect(result.hasMore, isTrue);
        verify(() => mockFunnelcake.searchVideos(query: 'flutter')).called(1);
      });

      test('returns empty list on FunnelcakeException', () async {
        final mockFunnelcake = MockFunnelcakeApiClient();
        when(() => mockFunnelcake.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcake.searchVideos(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sort: any(named: 'sort'),
          ),
        ).thenThrow(const FunnelcakeException('search failed'));

        final repoWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcake,
        );

        final result = await repoWithApi.searchVideosViaApi(query: 'flutter');
        expect(result.videos, isEmpty);
      });

      test('applies block filter to API results', () async {
        final mockFunnelcake = MockFunnelcakeApiClient();
        final blockFilter = TestContentFilter(
          blockedPubkeys: {'blocked-pubkey'},
        );
        when(() => mockFunnelcake.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcake.searchVideos(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sort: any(named: 'sort'),
          ),
        ).thenAnswer(
          (_) async => VideoSearchResponse(
            videos: [
              _createVideoStats(
                id: 'ok-video',
                pubkey: 'good-pubkey',
                dTag: 'ok-video',
                videoUrl: 'https://example.com/ok.mp4',
              ),
              _createVideoStats(
                id: 'blocked-video',
                pubkey: 'blocked-pubkey',
                dTag: 'blocked-video',
                videoUrl: 'https://example.com/blocked.mp4',
              ),
            ],
            totalCount: 2,
          ),
        );

        final repoWithFilter = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcake,
          blockFilter: blockFilter.call,
        );

        final result = await repoWithFilter.searchVideosViaApi(query: 'video');

        expect(result.videos, hasLength(1));
      });

      test('passes custom limit to API', () async {
        final mockFunnelcake = MockFunnelcakeApiClient();
        when(() => mockFunnelcake.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcake.searchVideos(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sort: any(named: 'sort'),
          ),
        ).thenAnswer(
          (_) async => const VideoSearchResponse(videos: [], totalCount: 0),
        );

        final repoWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcake,
        );

        await repoWithApi.searchVideosViaApi(query: 'flutter', limit: 25);

        verify(
          () => mockFunnelcake.searchVideos(query: 'flutter', limit: 25),
        ).called(1);
      });

      test('passes custom sort to API', () async {
        final mockFunnelcake = MockFunnelcakeApiClient();
        when(() => mockFunnelcake.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcake.searchVideos(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sort: any(named: 'sort'),
          ),
        ).thenAnswer(
          (_) async => const VideoSearchResponse(videos: [], totalCount: 0),
        );

        final repoWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcake,
        );

        await repoWithApi.searchVideosViaApi(
          query: 'flutter',
          sort: VideoSearchSort.recent,
        );

        verify(
          () => mockFunnelcake.searchVideos(query: 'flutter', sort: 'recent'),
        ).called(1);
      });
    });

    group('deduplicateAndSortVideos', () {
      test('removes duplicate videos by ID', () async {
        final video1 = VideoEvent.fromNostrEvent(
          _createVideoEvent(
            id: 'shared-id',
            pubkey: 'pubkey-1',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1704067200,
          ),
        );
        final video2 = VideoEvent.fromNostrEvent(
          _createVideoEvent(
            id: 'shared-id',
            pubkey: 'pubkey-1',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1704067200,
          ),
        );

        final result = repository.deduplicateAndSortVideos([video1, video2]);

        expect(result, hasLength(1));
        expect(result.first.id, equals('shared-id'));
      });

      test(
        'removes republished addressable duplicates by coordinate',
        () async {
          final author = 'a' * 64;
          final video1 = VideoEvent.fromNostrEvent(
            _createVideoEventWithDTag(
              id: 'first-event-id',
              pubkey: author,
              dTag: 'same-d-tag',
              videoUrl: 'https://example.com/first.mp4',
              createdAt: 1704067200,
            ),
          );
          final video2 = VideoEvent.fromNostrEvent(
            _createVideoEventWithDTag(
              id: 'second-event-id',
              pubkey: author,
              dTag: 'same-d-tag',
              videoUrl: 'https://example.com/second.mp4',
              createdAt: 1704067300,
            ),
          );

          final result = repository.deduplicateAndSortVideos([video1, video2]);

          expect(result, hasLength(1));
        },
      );

      test(
        'does not collapse same d-tag videos from different authors',
        () async {
          final video1 = VideoEvent.fromNostrEvent(
            _createVideoEventWithDTag(
              id: 'author-a-event',
              pubkey: 'a' * 64,
              dTag: 'same-d-tag',
              videoUrl: 'https://example.com/a.mp4',
              createdAt: 1704067200,
            ),
          );
          final video2 = VideoEvent.fromNostrEvent(
            _createVideoEventWithDTag(
              id: 'author-b-event',
              pubkey: 'b' * 64,
              dTag: 'same-d-tag',
              videoUrl: 'https://example.com/b.mp4',
              createdAt: 1704067300,
            ),
          );

          final result = repository.deduplicateAndSortVideos([video1, video2]);

          expect(result, hasLength(2));
        },
      );

      test('sorts by loops then time', () async {
        final videoHighLoops = VideoEvent.fromNostrEvent(
          _createVideoEvent(
            id: 'high-loops',
            pubkey: 'pubkey-1',
            videoUrl: 'https://example.com/popular.mp4',
            createdAt: 1704067100,
            loops: 100,
          ),
        );
        final videoLowLoops = VideoEvent.fromNostrEvent(
          _createVideoEvent(
            id: 'low-loops',
            pubkey: 'pubkey-2',
            videoUrl: 'https://example.com/new.mp4',
            createdAt: 1704067200,
            loops: 5,
          ),
        );

        final result = repository.deduplicateAndSortVideos([
          videoLowLoops,
          videoHighLoops,
        ]);

        expect(result.first.id, equals('high-loops'));
      });

      test('returns empty list for empty input', () {
        final result = repository.deduplicateAndSortVideos([]);
        expect(result, isEmpty);
      });
    });

    group('getHashtagFeedVideos', () {
      test('does not request or wait for a separate classics feed', () async {
        final api = MockFunnelcakeApiClient();
        when(() => api.isAvailable).thenReturn(true);
        when(
          () => api.getVideosByHashtagPage(
            hashtag: 'fast',
            limit: any(named: 'limit'),
          ),
        ).thenAnswer(
          (_) async => (
            videos: [
              _createVideoStats(
                id: 'fast-video',
                pubkey: 'author',
                dTag: 'fast',
                videoUrl: 'https://example.com/fast.mp4',
              ),
            ],
            nextCursor: null,
          ),
        );
        when(
          () => api.getClassicVideosByHashtag(
            hashtag: 'fast',
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) => Completer<List<VideoStats>>().future);
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: api,
        );
        final result = await repo.getHashtagFeedVideos(
          hashtag: 'fast',
          timeout: const Duration(milliseconds: 20),
        );
        expect(result.succeeded, isTrue);
        expect(result.videos.map((video) => video.id), ['fast-video']);
        verifyNever(
          () => api.getClassicVideosByHashtag(
            hashtag: any(named: 'hashtag'),
            limit: any(named: 'limit'),
          ),
        );
      });

      group('first-page cache', () {
        late MockFunnelcakeApiClient api;
        late VideosRepository repo;
        late bool blocked;

        setUp(() {
          api = MockFunnelcakeApiClient();
          blocked = false;
          when(() => api.isAvailable).thenReturn(true);
          when(
            () => api.getVideosByHashtagPage(
              hashtag: 'fast',
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => (
              videos: [
                _createVideoStats(
                  id: 'fast-video',
                  pubkey: 'author',
                  dTag: 'fast',
                  videoUrl: 'https://example.com/fast.mp4',
                ),
              ],
              nextCursor: 'o:50',
            ),
          );
          when(
            () => api.getVideosByHashtagPage(hashtag: 'fast', cursor: 'o:50'),
          ).thenAnswer(
            (_) async => (
              videos: [
                _createVideoStats(
                  id: 'second-video',
                  pubkey: 'author',
                  dTag: 'second',
                  videoUrl: 'https://example.com/second.mp4',
                ),
              ],
              nextCursor: 'o:100',
            ),
          );
          repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: api,
            inMemoryFeedCache: InMemoryFeedCache(),
            blockFilter: (_) => blocked,
          );
        });

        test('serves a revisited first page and its cursor', () async {
          await repo.getHashtagFeedVideos(hashtag: 'fast');
          final cached = await repo.getHashtagFeedVideos(hashtag: 'fast');

          expect(cached.videos.map((video) => video.id), ['fast-video']);
          expect(cached.nextCursor, 'o:50');
          verify(
            () => api.getVideosByHashtagPage(
              hashtag: 'fast',
              limit: any(named: 'limit'),
            ),
          ).called(1);
        });

        test('reapplies blocking to the cached page', () async {
          await repo.getHashtagFeedVideos(hashtag: 'fast');
          blocked = true;
          final filtered = await repo.getHashtagFeedVideos(hashtag: 'fast');

          expect(filtered.videos, isEmpty);
          expect(filtered.nextCursor, 'o:50');
          verify(
            () => api.getVideosByHashtagPage(
              hashtag: 'fast',
              limit: any(named: 'limit'),
            ),
          ).called(1);
        });

        test('fetches a later page from the API', () async {
          await repo.getHashtagFeedVideos(hashtag: 'fast');
          final next = await repo.getHashtagFeedVideos(
            hashtag: 'fast',
            cursor: 'o:50',
          );

          expect(next.succeeded, isTrue);
          expect(next.videos.map((video) => video.id), ['second-video']);
          expect(next.nextCursor, 'o:100');
        });

        test('keeps the first page when a later page arrives', () async {
          await repo.getHashtagFeedVideos(hashtag: 'fast');
          await repo.getHashtagFeedVideos(hashtag: 'fast', cursor: 'o:50');
          final revisited = await repo.getHashtagFeedVideos(hashtag: 'fast');

          expect(revisited.videos.map((video) => video.id), ['fast-video']);
          expect(revisited.nextCursor, 'o:50');
          verify(
            () => api.getVideosByHashtagPage(
              hashtag: 'fast',
              limit: any(named: 'limit'),
            ),
          ).called(1);
        });
      });

      test(
        'cache expires and explicit refresh clears the cached page',
        () async {
          final api = MockFunnelcakeApiClient();
          var now = DateTime.utc(2026);
          final cache = InMemoryFeedCache(now: () => now);
          when(() => api.isAvailable).thenReturn(true);
          when(
            () => api.getVideosByHashtagPage(
              hashtag: 'fast',
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => (
              videos: [
                _createVideoStats(
                  id: 'fast-video',
                  pubkey: 'author',
                  dTag: 'fast',
                  videoUrl: 'https://example.com/fast.mp4',
                ),
              ],
              nextCursor: null,
            ),
          );
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: api,
            inMemoryFeedCache: cache,
          );
          await repo.getHashtagFeedVideos(hashtag: 'fast');
          now = now.add(const Duration(minutes: 1));
          await repo.getHashtagFeedVideos(hashtag: 'fast');
          repo.clearInMemoryFeedCache(key: 'hashtag:fast');
          await repo.getHashtagFeedVideos(hashtag: 'fast');
          verify(
            () => api.getVideosByHashtagPage(
              hashtag: 'fast',
              limit: any(named: 'limit'),
            ),
          ).called(3);
        },
      );

      test('bounds the hashtag cache to twenty pages', () async {
        final api = MockFunnelcakeApiClient();
        when(() => api.isAvailable).thenReturn(true);
        when(
          () => api.getVideosByHashtagPage(
            hashtag: any(named: 'hashtag'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer(
          (_) async => (
            videos: [
              _createVideoStats(
                id: 'video',
                pubkey: 'author',
                dTag: 'video',
                videoUrl: 'https://example.com/video.mp4',
              ),
            ],
            nextCursor: null,
          ),
        );
        final cache = InMemoryFeedCache();
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: api,
          inMemoryFeedCache: cache,
        );
        for (var index = 0; index < 21; index++) {
          await repo.getHashtagFeedVideos(hashtag: 'tag$index');
        }
        expect(cache.get('hashtag:tag0'), isNull);
        expect(cache.get('hashtag:tag1'), isNotNull);
        expect(cache.get('hashtag:tag20'), isNotNull);
        repo.clearInMemoryFeedCache();
        expect(cache.get('hashtag:tag20'), isNull);
      });

      test('returns empty list when hashtag is blank', () async {
        final result = await repository.getHashtagFeedVideos(hashtag: '  ');

        expect(result.succeeded, isFalse);
        expect(result.videos, isEmpty);
      });

      test('returns empty list when funnelcakeApiClient is null', () async {
        final result = await repository.getHashtagFeedVideos(hashtag: 'bts');

        expect(result.succeeded, isFalse);
        expect(result.videos, isEmpty);
      });

      test('returns empty list when the API is unavailable', () async {
        final mockFunnelcake = MockFunnelcakeApiClient();
        when(() => mockFunnelcake.isAvailable).thenReturn(false);

        final repoWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcake,
        );

        final result = await repoWithApi.getHashtagFeedVideos(hashtag: 'bts');

        expect(result.succeeded, isFalse);
        expect(result.videos, isEmpty);
      });

      test(
        'returns the ranked page without requesting a second feed',
        () async {
          final mockFunnelcake = MockFunnelcakeApiClient();
          when(() => mockFunnelcake.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcake.getVideosByHashtagPage(
              hashtag: 'bts',
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => (
              videos: [
                _createVideoStats(
                  id: 'trend-1',
                  pubkey: 'pubkey-1',
                  dTag: 'dtag-t1',
                  videoUrl: 'https://example.com/t1.mp4',
                ),
                _createVideoStats(
                  id: 'trend-2',
                  pubkey: 'pubkey-2',
                  dTag: 'dtag-t2',
                  videoUrl: 'https://example.com/t2.mp4',
                ),
              ],
              nextCursor: null,
            ),
          );

          final repoWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcake,
          );

          final result = await repoWithApi.getHashtagFeedVideos(hashtag: 'bts');

          expect(result.succeeded, isTrue);
          expect(result.videos.map((v) => v.id), [
            'trend-1',
            'trend-2',
          ]);
          expect(
            verify(
                  () => mockFunnelcake.getVideosByHashtagPage(
                    hashtag: 'bts',
                    limit: captureAny(named: 'limit'),
                  ),
                ).captured.single
                as int,
            50,
          );
        },
      );

      test(
        'applies block filter to the ranked results',
        () async {
          final mockFunnelcake = MockFunnelcakeApiClient();
          when(() => mockFunnelcake.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcake.getVideosByHashtagPage(
              hashtag: 'bts',
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => (
              videos: [
                _createVideoStats(
                  id: 'trend-blocked',
                  pubkey: 'blocked-pubkey',
                  dTag: 'dtag-tb',
                  videoUrl: 'https://example.com/tb.mp4',
                ),
                _createVideoStats(
                  id: 'trend-ok',
                  pubkey: 'allowed-pubkey',
                  dTag: 'dtag-to',
                  videoUrl: 'https://example.com/to.mp4',
                ),
              ],
              nextCursor: null,
            ),
          );

          final blockFilter = TestContentFilter(
            blockedPubkeys: {'blocked-pubkey'},
          );
          final repoWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcake,
            blockFilter: blockFilter.call,
          );

          final result = await repoWithApi.getHashtagFeedVideos(hashtag: 'bts');

          expect(result.succeeded, isTrue);
          expect(result.videos.map((v) => v.id), ['trend-ok']);
        },
      );

      test('returns empty list when the API throws', () async {
        final mockFunnelcake = MockFunnelcakeApiClient();
        when(() => mockFunnelcake.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcake.getVideosByHashtagPage(
            hashtag: 'bts',
            limit: any(named: 'limit'),
          ),
        ).thenThrow(const FunnelcakeException('boom'));

        final repoWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcake,
        );

        final result = await repoWithApi.getHashtagFeedVideos(hashtag: 'bts');

        expect(result.succeeded, isFalse);
        expect(result.videos, isEmpty);
      });
    });

    group('searchVideos', () {
      test('emits nothing for empty query', () async {
        final stream = repository.searchVideos(query: '');
        await expectLater(stream, emitsDone);
      });

      test('emits nothing for whitespace-only query', () async {
        final stream = repository.searchVideos(query: '   ');
        await expectLater(stream, emitsDone);
      });

      test('yields local results first', () async {
        final mockLocalStorage = MockVideoLocalStorage();
        final localEvent = _createVideoEvent(
          id: 'local-1',
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/local.mp4',
          createdAt: 1704067200,
          hashtags: ['flutter'],
        );

        when(
          () => mockLocalStorage.searchEvents(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [localEvent]);

        when(
          () => mockLocalStorage.getEventsByHashtags(
            hashtags: any(named: 'hashtags'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [localEvent]);

        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) => const Stream.empty());

        final repoWithStorage = VideosRepository(
          nostrClient: mockNostrClient,
          localStorage: mockLocalStorage,
        );

        final results = await repoWithStorage
            .searchVideos(query: 'flutter')
            .toList();

        // First emission should be the local result
        expect(results.first, hasLength(1));
        expect(results.first.first.id, equals('local-1'));
      });

      test('yields combined results as remote sources complete', () async {
        final mockLocalStorage = MockVideoLocalStorage();
        final mockFunnelcake = MockFunnelcakeApiClient();
        final localEvent = _createVideoEvent(
          id: 'local-1',
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/local.mp4',
          createdAt: 1704067200,
          hashtags: ['flutter'],
        );

        when(
          () => mockLocalStorage.searchEvents(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [localEvent]);

        when(
          () => mockLocalStorage.getEventsByHashtags(
            hashtags: any(named: 'hashtags'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [localEvent]);

        when(() => mockFunnelcake.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcake.searchVideos(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sort: any(named: 'sort'),
          ),
        ).thenAnswer(
          (_) async => VideoSearchResponse(
            videos: [
              _createVideoStats(
                id: 'api-1',
                pubkey: 'pubkey-2',
                dTag: 'api-1',
                videoUrl: 'https://example.com/api.mp4',
              ),
            ],
            totalCount: 1,
          ),
        );

        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer(
          (_) => Stream.value(
            _createVideoEvent(
              id: 'relay-1',
              pubkey: 'pubkey-3',
              videoUrl: 'https://example.com/relay.mp4',
              createdAt: 1704067100,
            ),
          ),
        );

        final repoWithAll = VideosRepository(
          nostrClient: mockNostrClient,
          localStorage: mockLocalStorage,
          funnelcakeApiClient: mockFunnelcake,
        );

        final results = await repoWithAll
            .searchVideos(query: 'flutter')
            .toList();

        // Should have 3 emissions: local, local+API, local+API+relay
        expect(results, hasLength(3));
        expect(results[0], hasLength(1));
        expect(results[1].first.id, equals('api-1'));
        expect(results.last, hasLength(3));
      });

      test('passes custom sort through progressive API search', () async {
        final mockFunnelcake = MockFunnelcakeApiClient();
        when(() => mockFunnelcake.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcake.searchVideos(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sort: any(named: 'sort'),
          ),
        ).thenAnswer(
          (_) async => const VideoSearchResponse(videos: [], totalCount: 0),
        );
        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) => const Stream.empty());

        final repoWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcake,
        );

        await repoWithApi
            .searchVideos(query: 'flutter', sort: VideoSearchSort.recent)
            .drain<void>();

        verify(
          () => mockFunnelcake.searchVideos(query: 'flutter', sort: 'recent'),
        ).called(1);
      });

      test('skips empty remote results without extra emission', () async {
        final mockLocalStorage = MockVideoLocalStorage();
        final localEvent = _createVideoEvent(
          id: 'local-1',
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/local.mp4',
          createdAt: 1704067200,
          hashtags: ['flutter'],
        );

        when(
          () => mockLocalStorage.searchEvents(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [localEvent]);

        when(
          () => mockLocalStorage.getEventsByHashtags(
            hashtags: any(named: 'hashtags'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [localEvent]);

        // Both remote sources return empty
        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) => const Stream.empty());

        final repoWithStorage = VideosRepository(
          nostrClient: mockNostrClient,
          localStorage: mockLocalStorage,
        );

        final results = await repoWithStorage
            .searchVideos(query: 'flutter')
            .toList();

        // Only 1 emission (local) since both remotes are empty
        expect(results, hasLength(1));
        expect(results.first, hasLength(1));
      });

      test('deduplicates across sources', () async {
        final mockLocalStorage = MockVideoLocalStorage();

        final sharedEvent = _createVideoEvent(
          id: 'shared-id',
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1704067200,
          hashtags: ['flutter'],
        );

        when(
          () => mockLocalStorage.searchEvents(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [sharedEvent]);

        when(
          () => mockLocalStorage.getEventsByHashtags(
            hashtags: any(named: 'hashtags'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [sharedEvent]);

        // Relay returns the same video
        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) => Stream.value(sharedEvent));

        final repoWithStorage = VideosRepository(
          nostrClient: mockNostrClient,
          localStorage: mockLocalStorage,
        );

        final results = await repoWithStorage
            .searchVideos(query: 'flutter')
            .toList();

        // Last emission should have 1 video (deduplicated)
        expect(results.last, hasLength(1));
      });

      test('handles remote source failure gracefully', () async {
        final mockLocalStorage = MockVideoLocalStorage();
        final localEvent = _createVideoEvent(
          id: 'local-1',
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/local.mp4',
          createdAt: 1704067200,
          hashtags: ['flutter'],
        );

        when(
          () => mockLocalStorage.searchEvents(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [localEvent]);

        when(
          () => mockLocalStorage.getEventsByHashtags(
            hashtags: any(named: 'hashtags'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => [localEvent]);

        // Relay throws — caught by searchVideosOnRelays internally
        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) => Stream.error(Exception('relay error')));

        final repoWithStorage = VideosRepository(
          nostrClient: mockNostrClient,
          localStorage: mockLocalStorage,
        );

        // The stream should yield local results; relay error is caught
        // internally by searchVideosOnRelays
        final results = <List<VideoEvent>>[];
        await repoWithStorage
            .searchVideos(query: 'flutter')
            .forEach(results.add);

        // searchVideosOnRelays catches exceptions internally and
        // returns [], so the stream completes normally with local only
        expect(results.first, hasLength(1));
      });

      test('catches API phase exception when searchVideosViaApi throws '
          'non-FunnelcakeException', () async {
        final mockLocalStorage = MockVideoLocalStorage();
        final mockFunnelcake = MockFunnelcakeApiClient();

        when(
          () => mockLocalStorage.searchEvents(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => []);

        when(
          () => mockLocalStorage.getEventsByHashtags(
            hashtags: any(named: 'hashtags'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => []);

        // Funnelcake throws a non-FunnelcakeException which escapes
        // searchVideosViaApi's internal catch
        when(() => mockFunnelcake.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcake.searchVideos(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sort: any(named: 'sort'),
          ),
        ).thenThrow(Exception('unexpected API error'));

        when(
          () => mockNostrClient.searchVideos(any(), limit: any(named: 'limit')),
        ).thenAnswer((_) => const Stream.empty());

        final repoWithApi = VideosRepository(
          nostrClient: mockNostrClient,
          localStorage: mockLocalStorage,
          funnelcakeApiClient: mockFunnelcake,
        );

        final results = await repoWithApi
            .searchVideos(query: 'flutter')
            .toList();

        // Should still complete with local results (empty in this case)
        expect(results, isNotEmpty);
      });
    });
    group('getVideosByLoops', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns videos from Funnelcake API', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideosByLoops(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => [
            _createVideoStats(
              id: 'event-1',
              pubkey: 'pubkey-1',
              dTag: 'dtag-1',
              videoUrl: 'https://example.com/video.mp4',
              loops: 100,
            ),
          ],
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getVideosByLoops();

        expect(result, hasLength(1));
        verify(
          () => mockFunnelcakeClient.getVideosByLoops(limit: 20),
        ).called(1);
      });

      test('returns empty list when API unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getVideosByLoops();

        expect(result, isEmpty);
        verifyNever(
          () => mockFunnelcakeClient.getVideosByLoops(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        );
      });

      test('returns empty list when API client is null', () async {
        final result = await repository.getVideosByLoops();

        expect(result, isEmpty);
      });

      test('propagates $FunnelcakeApiException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideosByLoops(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenThrow(
          const FunnelcakeApiException(message: 'error', statusCode: 500),
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(repo.getVideosByLoops, throwsA(isA<FunnelcakeApiException>()));
      });

      test('applies block filter to results', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideosByLoops(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => [
            _createVideoStats(
              id: 'event-1',
              pubkey: 'blocked-pubkey',
              dTag: 'dtag-1',
              videoUrl: 'https://example.com/video.mp4',
            ),
            _createVideoStats(
              id: 'event-2',
              pubkey: 'allowed-pubkey',
              dTag: 'dtag-2',
              videoUrl: 'https://example.com/video2.mp4',
            ),
          ],
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          blockFilter: (pubkey) => pubkey == 'blocked-pubkey',
        );

        final result = await repo.getVideosByLoops();

        expect(result, hasLength(1));
        expect(result.first.pubkey, equals('allowed-pubkey'));
      });

      test('passes parameters correctly', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideosByLoops(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async => []);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        await repo.getVideosByLoops(limit: 30, before: 1704067200);

        verify(
          () => mockFunnelcakeClient.getVideosByLoops(
            limit: 30,
            before: 1704067200,
          ),
        ).called(1);
      });
    });

    group('getClassicVideosByHashtag', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns videos from Funnelcake API', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getClassicVideosByHashtag(
            hashtag: any(named: 'hashtag'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer(
          (_) async => [
            _createVideoStats(
              id: 'event-1',
              pubkey: 'pubkey-1',
              dTag: 'dtag-1',
              videoUrl: 'https://example.com/video.mp4',
            ),
          ],
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getClassicVideosByHashtag(hashtag: 'bitcoin');

        expect(result, hasLength(1));
      });

      test('returns empty list when API unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getClassicVideosByHashtag(hashtag: 'bitcoin');

        expect(result, isEmpty);
      });

      test('returns empty list when API client is null', () async {
        final result = await repository.getClassicVideosByHashtag(
          hashtag: 'bitcoin',
        );

        expect(result, isEmpty);
      });

      test('propagates $FunnelcakeApiException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getClassicVideosByHashtag(
            hashtag: any(named: 'hashtag'),
            limit: any(named: 'limit'),
          ),
        ).thenThrow(
          const FunnelcakeApiException(message: 'error', statusCode: 500),
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repo.getClassicVideosByHashtag(hashtag: 'bitcoin'),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });
    });

    group('getClassicVines', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns videos from Funnelcake API', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => [
            _createVideoStats(
              id: 'event-1',
              pubkey: 'pubkey-1',
              dTag: 'dtag-1',
              videoUrl: 'https://example.com/video.mp4',
            ),
          ],
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getClassicVines();

        expect(result, hasLength(1));
      });

      test('returns empty list when API unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getClassicVines();

        expect(result, isEmpty);
      });

      test('returns empty list when API client is null', () async {
        final result = await repository.getClassicVines();

        expect(result, isEmpty);
      });

      test('propagates FunnelcakeException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenThrow(const FunnelcakeException('error'));

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(repo.getClassicVines, throwsA(isA<FunnelcakeException>()));
      });

      test('passes parameters correctly', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getClassicVines(
            sort: any(named: 'sort'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async => []);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        await repo.getClassicVines(
          sort: 'recent',
          limit: 30,
          offset: 10,
          before: 1704067200,
        );

        verify(
          () => mockFunnelcakeClient.getClassicVines(
            sort: 'recent',
            limit: 30,
            offset: 10,
            before: 1704067200,
          ),
        ).called(1);
      });
    });

    group('getVideosByFileHash', () {
      final hash = 'f3a8' * 16;
      final vinePubkey = '1' * 64;
      final claimantPubkey = '2' * 64;

      Event videoNaming(
        String id, {
        required String pubkey,
        required String fileHash,
        required int createdAt,
      }) => _createVideoEvent(
        id: id,
        pubkey: pubkey,
        videoUrl: 'https://media.divine.video/$fileHash',
        createdAt: createdAt,
        extraTags: [
          ['x', fileHash],
        ],
      );

      void stubRead({
        List<Event> events = const [],
        bool timedOut = false,
        bool noRelays = false,
      }) {
        when(() => mockNostrClient.queryEventsDetailed(any())).thenAnswer(
          (_) async => (events: events, timedOut: timedOut, noRelays: noRelays),
        );
      }

      test(
        'returns the videos naming the file, once each',
        () async {
          final claim = videoNaming(
            '3' * 64,
            pubkey: claimantPubkey,
            fileHash: hash,
            createdAt: 1772932336,
          );
          final vine = videoNaming(
            '4' * 64,
            pubkey: vinePubkey,
            fileHash: hash,
            createdAt: 1458771798,
          );
          // A relay that ignores the tag filter answers with other files.
          final unrelated = videoNaming(
            '5' * 64,
            pubkey: vinePubkey,
            fileHash: 'e8ba' * 16,
            createdAt: 1458771000,
          );
          stubRead(events: [claim, vine, unrelated, vine]);

          final result = await repository.getVideosByFileHash(
            hash.toUpperCase(),
          );

          expect(result.map((video) => video.id), [claim.id, vine.id]);
          final filters =
              verify(
                    () => mockNostrClient.queryEventsDetailed(captureAny()),
                  ).captured.single
                  as List<Filter>;
          expect(filters.single.x, equals([hash]));
          expect(
            filters.single.kinds,
            equals(NIP71VideoKinds.getAllVideoKinds()),
          );
        },
      );

      test(
        'reads 500 events naming the file, so newer posts naming it cannot '
        'crowd out the oldest',
        () async {
          stubRead();

          await repository.getVideosByFileHash(hash);

          final filters =
              verify(
                    () => mockNostrClient.queryEventsDetailed(captureAny()),
                  ).captured.single
                  as List<Filter>;
          expect(filters.single.limit, equals(500));
        },
      );

      test(
        'returns nothing when the relays know no video with the file',
        () async {
          stubRead();

          expect(await repository.getVideosByFileHash(hash), isEmpty);
        },
      );

      test('keeps what arrived before a read timed out', () async {
        final vine = videoNaming(
          '4' * 64,
          pubkey: vinePubkey,
          fileHash: hash,
          createdAt: 1458771798,
        );
        stubRead(events: [vine], timedOut: true);

        final result = await repository.getVideosByFileHash(hash);

        expect(result.map((video) => video.id), [vine.id]);
      });

      test('throws when no relay took the read', () async {
        stubRead(noRelays: true);

        await expectLater(
          repository.getVideosByFileHash(hash),
          throwsA(isA<RelayReadUnavailableException>()),
        );
      });

      test('throws when the read timed out with nothing', () async {
        stubRead(timedOut: true);

        await expectLater(
          repository.getVideosByFileHash(hash),
          throwsA(isA<RelayReadUnavailableException>()),
        );
      });
    });

    group('getVideosByAuthors', () {
      String memberKey(int index) => index.toRadixString(16).padLeft(64, '0');
      String videoIdFor(int index) =>
          (1000 + index).toRadixString(16).padLeft(64, '0');

      VideoStats statsFor(int index) => _createVideoStats(
        id: videoIdFor(index),
        pubkey: memberKey(index),
        dTag: 'd-$index',
        videoUrl: 'https://example.com/$index.mp4',
        createdAt: 1704067200 + index,
      );

      RecentVideosResponse pageOf(
        List<VideoStats> videos, {
        bool hasMore = false,
      }) => RecentVideosResponse(
        videos: videos,
        serverItemCount: videos.length,
        hasMore: hasMore,
      );

      MockFunnelcakeApiClient availableApi() {
        final api = MockFunnelcakeApiClient();
        when(() => api.isAvailable).thenReturn(true);
        return api;
      }

      void answerApi(
        MockFunnelcakeApiClient api,
        Future<RecentVideosResponse> Function(Invocation) answer,
      ) {
        when(
          () => api.getVideosByAuthors(
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
            sort: any(named: 'sort'),
          ),
        ).thenAnswer(answer);
      }

      void answerRelays(List<Event> events) {
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer(
          (_) async => (events: events, timedOut: false, noRelays: false),
        );
      }

      void failRelays(Object error) {
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenThrow(error);
      }

      Event relayVideo(int index) => _createVideoEvent(
        id: videoIdFor(index),
        pubkey: memberKey(index),
        videoUrl: 'https://example.com/relay-$index.mp4',
        createdAt: 1704067200 + index,
      );

      // The relays' copy of the video [statsFor] describes.
      Event indexedRelayVideo(int index, {String? id, int? createdAt}) =>
          _createVideoEventWithDTag(
            id: id ?? videoIdFor(index),
            pubkey: memberKey(index),
            dTag: 'd-$index',
            videoUrl: 'https://example.com/$index.mp4',
            createdAt: createdAt ?? 1704067200 + index,
          );

      test('returns nothing for a list with no members', () async {
        final result = await repository.getVideosByAuthors(
          authorPubkeys: const [],
        );

        expect(result, isEmpty);
        verifyNever(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        );
      });

      test('reads one relay filter over the members, newest first', () async {
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer(
          (_) async => (
            events: [
              _createVideoEvent(
                id: videoIdFor(1001),
                pubkey: memberKey(200),
                videoUrl: 'https://example.com/a.mp4',
                createdAt: 1704067200,
              ),
              _createVideoEvent(
                id: videoIdFor(1002),
                pubkey: memberKey(201),
                videoUrl: 'https://example.com/b.mp4',
                createdAt: 1704067300,
              ),
              _createVideoEvent(
                id: videoIdFor(1002),
                pubkey: memberKey(201),
                videoUrl: 'https://example.com/b.mp4',
                createdAt: 1704067300,
              ),
            ],
            timedOut: false,
            noRelays: false,
          ),
        );

        final result = await repository.getVideosByAuthors(
          authorPubkeys: [
            memberKey(200),
            memberKey(201),
          ],
          limit: 10,
        );

        expect(
          result.map((video) => video.id),
          equals([
            videoIdFor(1002),
            videoIdFor(1001),
          ]),
        );
        final filters =
            verify(
                  () => mockNostrClient.queryEventsDetailed(
                    captureAny(),
                    requireAllRelaysSettled: any(
                      named: 'requireAllRelaysSettled',
                    ),
                  ),
                ).captured.single
                as List<Filter>;
        expect(
          filters.single.authors,
          equals([
            memberKey(200),
            memberKey(201),
          ]),
        );
        expect(filters.single.kinds, equals([EventKind.videoVertical]));
        expect(filters.single.limit, equals(10));
      });

      test('bounds the relay filter by until when paging', () async {
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: false, noRelays: false),
        );

        await repository.getVideosByAuthors(
          authorPubkeys: [
            memberKey(200),
          ],
          until: 1704067200,
        );

        final filters =
            verify(
                  () => mockNostrClient.queryEventsDetailed(
                    captureAny(),
                    requireAllRelaysSettled: any(
                      named: 'requireAllRelaysSettled',
                    ),
                  ),
                ).captured.single
                as List<Filter>;
        expect(filters.single.until, equals(1704067200));
      });

      test(
        'reads a list past a hundred members as one filter per hundred, '
        'merged newest first',
        () async {
          final members = [
            for (var i = 0; i < 150; i++) memberKey(i),
          ];
          when(
            () => mockNostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((invocation) async {
            final filter =
                (invocation.positionalArguments.first as List<Filter>).single;
            // The second filter's member posted later than the first's, so
            // the merge has to order across filters, not just within one.
            final index = filter.authors!.first == memberKey(0) ? 0 : 1;
            return (
              events: [
                _createVideoEvent(
                  id: videoIdFor(index),
                  pubkey: filter.authors!.first,
                  videoUrl: 'https://example.com/$index.mp4',
                  createdAt: 1704067200 + index,
                ),
              ],
              timedOut: false,
              noRelays: false,
            );
          });

          final result = await repository.getVideosByAuthors(
            authorPubkeys: members,
          );

          expect(
            result.map((video) => video.id),
            equals([
              videoIdFor(1),
              videoIdFor(0),
            ]),
          );
          final filters = verify(
            () => mockNostrClient.queryEventsDetailed(
              captureAny(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).captured.cast<List<Filter>>();
          expect(filters, hasLength(2));
          expect(filters.first.single.authors, equals(members.sublist(0, 100)));
          expect(filters.last.single.authors, equals(members.sublist(100)));
        },
      );

      test(
        'treats one filter that timed out with nothing as a failed read',
        () async {
          // A feed missing the members of the filter that never settled
          // would pass for the complete one.
          final members = [
            for (var i = 0; i < 150; i++) memberKey(i),
          ];
          when(
            () => mockNostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((invocation) async {
            final filter =
                (invocation.positionalArguments.first as List<Filter>).single;
            if (filter.authors!.first == memberKey(0)) {
              return (
                events: [
                  _createVideoEvent(
                    id: videoIdFor(0),
                    pubkey: memberKey(0),
                    videoUrl: 'https://example.com/0.mp4',
                    createdAt: 1704067200,
                  ),
                ],
                timedOut: false,
                noRelays: false,
              );
            }
            return (events: <Event>[], timedOut: true, noRelays: false);
          });

          await expectLater(
            repository.getVideosByAuthors(authorPubkeys: members),
            throwsA(isA<RelayReadUnavailableException>()),
          );
        },
      );

      test('rethrows the relay error without a Funnelcake client', () async {
        final relayError = Exception('relay down');
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenThrow(relayError);

        await expectLater(
          repository.getVideosByAuthors(
            authorPubkeys: [
              memberKey(200),
            ],
          ),
          throwsA(same(relayError)),
        );
      });

      test('reports an empty answer every relay gave as empty', () async {
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: false, noRelays: false),
        );

        final result = await repository.getVideosByAuthors(
          authorPubkeys: [
            memberKey(200),
          ],
        );

        expect(result, isEmpty);
      });

      test('raises an unreachable read with no Funnelcake client', () async {
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: false, noRelays: true),
        );

        await expectLater(
          repository.getVideosByAuthors(
            authorPubkeys: [
              memberKey(200),
            ],
          ),
          throwsA(
            isA<RelayReadUnavailableException>().having(
              (error) => error.toString(),
              'toString',
              contains('no relay took the read'),
            ),
          ),
        );
      });

      test(
        'asks for every relay to settle before trusting an empty read',
        () async {
          when(
            () => mockNostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer(
            (_) async => (events: <Event>[], timedOut: false, noRelays: false),
          );

          await repository.getVideosByAuthors(
            authorPubkeys: [
              memberKey(200),
            ],
          );

          verify(
            () => mockNostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
            ),
          ).called(1);
        },
      );

      group('from Funnelcake', () {
        setUp(() => answerRelays(const []));

        test('answers from Funnelcake, newest first', () async {
          final api = availableApi();
          answerApi(api, (_) async => pageOf([statsFor(1), statsFor(2)]));
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: api,
          );

          final result = await repo.getVideosByAuthors(
            authorPubkeys: [memberKey(1), memberKey(2)],
            limit: 10,
          );

          expect(
            result.map((video) => video.id),
            equals([videoIdFor(2), videoIdFor(1)]),
          );
          verify(
            () => api.getVideosByAuthors(
              authors: [memberKey(1), memberKey(2)],
              limit: 10,
              sort: 'published',
            ),
          ).called(1);
        });

        test('keeps the engagement counts Funnelcake sends', () async {
          final api = availableApi();
          answerApi(
            api,
            (_) async => pageOf([
              _createVideoStats(
                id: videoIdFor(1),
                pubkey: memberKey(1),
                dTag: 'd-1',
                videoUrl: 'https://example.com/1.mp4',
                reactions: 6,
                comments: 2,
                reposts: 1,
              ),
            ]),
          );
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: api,
          );

          final videos = await repo.getVideosByAuthors(
            authorPubkeys: [memberKey(1)],
          );

          expect(videos.single.nostrLikeCount, 6);
          expect(videos.single.nostrCommentCount, 2);
          expect(videos.single.nostrRepostCount, 1);
          verifyNever(() => api.getBulkVideoStats(any()));
        });

        test(
          'keeps edited posts in reach of a publication-time page',
          () async {
            const until = 1704067300;
            final edited = _createVideoStats(
              id: videoIdFor(1),
              pubkey: memberKey(1),
              dTag: 'edited',
              videoUrl: 'https://example.com/edited.mp4',
              eventCreatedAt: until + 100,
              createdAt: until + 100,
              publishedAt: until,
            );
            final api = availableApi();
            answerApi(api, (invocation) async {
              final before = invocation.namedArguments[#before]! as int;
              final timestamp = invocation.namedArguments[#sort] == 'published'
                  ? edited.publishedAt!
                  : edited.eventCreatedAt!;
              return pageOf([if (timestamp < before) edited, statsFor(2)]);
            });
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
            );

            final videos = await repo.getVideosByAuthors(
              authorPubkeys: [memberKey(1), memberKey(2)],
              until: until,
            );

            expect(videos.map((video) => video.id), [
              videoIdFor(1),
              videoIdFor(2),
            ]);
          },
        );

        test(
          'reads two hundred members per request, one request at a time, '
          'merged newest first',
          () async {
            final members = [for (var i = 0; i < 250; i++) memberKey(i)];
            final api = availableApi();
            final gates = <Completer<RecentVideosResponse>>[];
            final requested = <List<String>>[];
            answerApi(api, (invocation) {
              requested.add(
                invocation.namedArguments[#authors]! as List<String>,
              );
              final gate = Completer<RecentVideosResponse>();
              gates.add(gate);
              return gate.future;
            });
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
            );

            final feed = repo.getVideosByAuthors(authorPubkeys: members);
            await pumpEventQueue();
            // The second group waits for the first, bounding the server's
            // concurrent scans.
            expect(gates, hasLength(1));
            gates.first.complete(pageOf([statsFor(0)]));
            await pumpEventQueue();
            expect(gates, hasLength(2));
            // The later group's member posted later, so the merge has to order
            // across groups, not just within one.
            gates.last.complete(pageOf([statsFor(249)]));

            expect(
              (await feed).map((video) => video.id),
              equals([videoIdFor(249), videoIdFor(0)]),
            );
            expect(requested.first, equals(members.sublist(0, 200)));
            expect(requested.last, equals(members.sublist(200)));
          },
        );

        test(
          'pages a group until it has the limit, a hundred videos per read',
          () async {
            final api = availableApi();
            answerApi(api, (invocation) async {
              final offset = invocation.namedArguments[#offset]! as int;
              final limit = invocation.namedArguments[#limit]! as int;
              return pageOf(
                [for (var i = offset; i < offset + limit; i++) statsFor(i)],
                hasMore: true,
              );
            });
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
            );

            final result = await repo.getVideosByAuthors(
              authorPubkeys: [memberKey(1)],
              limit: 130,
            );

            expect(result, hasLength(130));
            verifyInOrder([
              () => api.getVideosByAuthors(
                authors: any(named: 'authors'),
                limit: 100,
                sort: 'published',
              ),
              () => api.getVideosByAuthors(
                authors: any(named: 'authors'),
                limit: 30,
                offset: 100,
                sort: 'published',
              ),
            ]);
          },
        );

        test(
          'leaves malformed members out of the request and lowercases the rest',
          () async {
            final api = availableApi();
            answerApi(api, (_) async => pageOf([statsFor(1)]));
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
            );

            const mixedCase =
                'ABCDEF0123456789abcdef0123456789'
                'ABCDEF0123456789abcdef0123456789';

            await repo.getVideosByAuthors(
              authorPubkeys: ['not-a-pubkey', mixedCase, memberKey(2)],
            );

            verify(
              () => api.getVideosByAuthors(
                authors: [mixedCase.toLowerCase(), memberKey(2)],
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
                sort: 'published',
              ),
            ).called(1);
          },
        );

        test(
          'leaves out the videos the viewer filters, from either source',
          () async {
            final api = availableApi();
            answerApi(api, (_) async => pageOf([statsFor(1)]));
            answerRelays([indexedRelayVideo(1)]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
              blockFilter: (pubkey) => pubkey == memberKey(1),
            );

            final result = await repo.getVideosByAuthors(
              authorPubkeys: [memberKey(1)],
            );

            expect(result, isEmpty);
          },
        );
      });

      group('from the relays', () {
        test('reads the relays when Funnelcake holds no video', () async {
          // Members who post only to relays Funnelcake does not index.
          final api = availableApi();
          answerApi(api, (_) async => pageOf(const []));
          when(() => api.getBulkVideoStats(any())).thenAnswer(
            (_) async => const BulkVideoStatsResponse(stats: {}),
          );
          answerRelays([relayVideo(3)]);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: api,
          );

          final result = await repo.getVideosByAuthors(
            authorPubkeys: [memberKey(3)],
          );

          expect(result.map((video) => video.id), equals([videoIdFor(3)]));
        });

        test(
          "keeps Funnelcake's empty answer when the relay read then fails",
          () async {
            final api = availableApi();
            answerApi(api, (_) async => pageOf(const []));
            failRelays(Exception('relay down'));
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
            );

            final result = await repo.getVideosByAuthors(
              authorPubkeys: [memberKey(3)],
            );

            expect(result, isEmpty);
          },
        );

        test('reads the relays when a Funnelcake read fails', () async {
          final api = availableApi();
          answerApi(
            api,
            (_) async => throw const FunnelcakeApiException(
              message: 'Server error',
              statusCode: 500,
            ),
          );
          when(() => api.getBulkVideoStats(any())).thenAnswer(
            (_) async => const BulkVideoStatsResponse(stats: {}),
          );
          answerRelays([relayVideo(4)]);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: api,
          );

          final result = await repo.getVideosByAuthors(
            authorPubkeys: [memberKey(4)],
          );

          expect(result.map((video) => video.id), equals([videoIdFor(4)]));
        });

        test(
          "reads the relays when a later group's read fails",
          () async {
            // A feed missing a group of members would pass for the complete
            // one, so the answered group is not served on its own.
            final members = [for (var i = 0; i < 250; i++) memberKey(i)];
            final api = availableApi();
            answerApi(api, (invocation) async {
              final authors =
                  invocation.namedArguments[#authors]! as List<String>;
              if (authors.length == 200) return pageOf([statsFor(0)]);
              throw const FunnelcakeTimeoutException('by-authors');
            });
            when(() => api.getBulkVideoStats(any())).thenAnswer(
              (_) async => const BulkVideoStatsResponse(stats: {}),
            );
            answerRelays([relayVideo(5)]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
            );

            final result = await repo.getVideosByAuthors(
              authorPubkeys: members,
            );

            expect(result.map((video) => video.id), equals([videoIdFor(5)]));
          },
        );

        test(
          'surfaces the relay error when Funnelcake failed as well',
          () async {
            final relayError = Exception('relay down');
            final api = availableApi();
            answerApi(
              api,
              (_) async => throw const FunnelcakeTimeoutException('by-authors'),
            );
            failRelays(relayError);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
            );

            await expectLater(
              repo.getVideosByAuthors(authorPubkeys: [memberKey(6)]),
              throwsA(same(relayError)),
            );
          },
        );

        test(
          'propagates programming errors from the Funnelcake read',
          () async {
            final error = StateError('by-authors bug');
            final api = availableApi();
            answerApi(api, (_) async => throw error);
            answerRelays(const []);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
            );

            await expectLater(
              repo.getVideosByAuthors(authorPubkeys: [memberKey(7)]),
              throwsA(same(error)),
            );
          },
        );

        test(
          'hydrates relay videos with live engagement counts',
          () async {
            const author =
                'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
                'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
            const eventId =
                'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'
                'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
            final api = availableApi();
            answerApi(api, (_) async => pageOf(const []));
            answerRelays([
              _createVideoEvent(
                id: eventId,
                pubkey: author,
                videoUrl: 'https://example.com/member.mp4',
                createdAt: 1704067200,
              ),
            ]);
            when(() => api.getBulkVideoStats([eventId])).thenAnswer(
              (_) async => const BulkVideoStatsResponse(
                stats: {
                  eventId: BulkVideoStatsEntry(
                    eventId: eventId,
                    reactions: 6,
                    comments: 2,
                    reposts: 1,
                    views: 14,
                    loops: 7,
                  ),
                },
              ),
            );
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
            );

            final videos = await repo.getVideosByAuthors(
              authorPubkeys: const [author],
            );

            expect(videos.single.nostrLikeCount, 6);
            expect(videos.single.nostrCommentCount, 2);
            expect(videos.single.nostrRepostCount, 1);
            expect(videos.single.rawTags['views'], '14');
            expect(videos.single.totalLoops, 14);
          },
        );

        test(
          'reads only the relays when Funnelcake is unavailable',
          () async {
            final relayError = Exception('relay down');
            final api = MockFunnelcakeApiClient();
            when(() => api.isAvailable).thenReturn(false);
            failRelays(relayError);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: api,
            );

            await expectLater(
              repo.getVideosByAuthors(authorPubkeys: [memberKey(200)]),
              throwsA(same(relayError)),
            );
            verifyNever(
              () => api.getVideosByAuthors(
                authors: any(named: 'authors'),
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
                before: any(named: 'before'),
                sort: any(named: 'sort'),
              ),
            );
          },
        );
      });

      group('merging the two sources', () {
        late MockFunnelcakeApiClient api;
        late VideosRepository repo;

        setUp(() {
          api = availableApi();
          when(() => api.getBulkVideoStats(any())).thenAnswer(
            (_) async => const BulkVideoStatsResponse(stats: {}),
          );
          repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: api,
          );
        });

        test(
          'adds the videos of members only the relays hold',
          () async {
            // One member is indexed; the other posts only to relays
            // Funnelcake does not index.
            answerApi(api, (_) async => pageOf([statsFor(1)]));
            answerRelays([indexedRelayVideo(1), relayVideo(3)]);

            final result = await repo.getVideosByAuthors(
              authorPubkeys: [memberKey(1), memberKey(3)],
            );

            expect(
              result.map((video) => video.id),
              equals([videoIdFor(3), videoIdFor(1)]),
            );
            // Only the video Funnelcake did not return needs its counts.
            verify(
              () => api.getBulkVideoStats([videoIdFor(3)]),
            ).called(1);
          },
        );

        test(
          "emits Funnelcake's videos before the relays answer",
          () async {
            final relayAnswer =
                Completer<
                  ({List<Event> events, bool timedOut, bool noRelays})
                >();
            answerApi(api, (_) async => pageOf([statsFor(1)]));
            when(
              () => mockNostrClient.queryEventsDetailed(
                any(),
                requireAllRelaysSettled: any(
                  named: 'requireAllRelaysSettled',
                ),
              ),
            ).thenAnswer((_) => relayAnswer.future);
            final emitted = <List<String>>[];

            final done = repo
                .watchVideosByAuthors(
                  authorPubkeys: [memberKey(1), memberKey(3)],
                )
                .forEach(
                  (videos) => emitted.add([
                    for (final video in videos) video.id,
                  ]),
                );
            await pumpEventQueue();
            expect(
              emitted,
              equals([
                [videoIdFor(1)],
              ]),
            );

            relayAnswer.complete(
              (events: [relayVideo(3)], timedOut: false, noRelays: false),
            );
            await done;
            expect(
              emitted,
              equals([
                [videoIdFor(1)],
                [videoIdFor(3), videoIdFor(1)],
              ]),
            );
          },
        );

        test(
          'reads the relays while Funnelcake is still answering',
          () async {
            final apiAnswer = Completer<RecentVideosResponse>();
            answerApi(api, (_) => apiAnswer.future);
            answerRelays(const []);

            final feed = repo.getVideosByAuthors(
              authorPubkeys: [memberKey(1)],
            );
            await pumpEventQueue();
            verify(
              () => mockNostrClient.queryEventsDetailed(
                any(),
                requireAllRelaysSettled: true,
              ),
            ).called(1);

            apiAnswer.complete(pageOf([statsFor(1)]));
            expect(
              (await feed).map((video) => video.id),
              equals([videoIdFor(1)]),
            );
          },
        );

        test(
          "emits once when the relays add nothing to Funnelcake's answer",
          () async {
            answerApi(api, (_) async => pageOf([statsFor(1)]));
            answerRelays([indexedRelayVideo(1)]);

            final emissions = await repo
                .watchVideosByAuthors(authorPubkeys: [memberKey(1)])
                .toList();

            expect(emissions, hasLength(1));
            expect(
              emissions.single.map((video) => video.id),
              equals([videoIdFor(1)]),
            );
            verifyNever(() => api.getBulkVideoStats(any()));
          },
        );

        test(
          "keeps Funnelcake's answer when the relay read then fails",
          () async {
            answerApi(api, (_) async => pageOf([statsFor(1)]));
            failRelays(Exception('relay down'));

            final result = await repo.getVideosByAuthors(
              authorPubkeys: [memberKey(1)],
            );

            expect(result.map((video) => video.id), equals([videoIdFor(1)]));
          },
        );

        test(
          'takes a newer revision from the relays and keeps its counts',
          () async {
            // Funnelcake has not indexed the edit yet.
            const editedId =
                'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee'
                'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
            answerApi(
              api,
              (_) async => pageOf([
                _createVideoStats(
                  id: videoIdFor(1),
                  pubkey: memberKey(1),
                  dTag: 'd-1',
                  videoUrl: 'https://example.com/1.mp4',
                  eventCreatedAt: 1704067200,
                  reactions: 6,
                ),
              ]),
            );
            answerRelays([
              indexedRelayVideo(1, id: editedId, createdAt: 1704067300),
            ]);

            final result = await repo.getVideosByAuthors(
              authorPubkeys: [memberKey(1)],
            );

            expect(result.single.id, editedId);
            expect(result.single.nostrLikeCount, 6);
            verifyNever(() => api.getBulkVideoStats(any()));
          },
        );

        test('keeps the merge to the limit, newest first', () async {
          answerApi(api, (_) async => pageOf([statsFor(1), statsFor(2)]));
          answerRelays([relayVideo(3)]);

          final result = await repo.getVideosByAuthors(
            authorPubkeys: [memberKey(1), memberKey(2), memberKey(3)],
            limit: 2,
          );

          expect(
            result.map((video) => video.id),
            equals([videoIdFor(3), videoIdFor(2)]),
          );
        });
      });
    });

    group('getVideosByAuthor', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns videos from Funnelcake API', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideosByAuthor(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => VideosByAuthorResponse(
            videos: [
              _createVideoStats(
                id: 'event-1',
                pubkey: 'author-pubkey',
                dTag: 'dtag-1',
                videoUrl: 'https://example.com/video.mp4',
              ),
            ],
          ),
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getVideosByAuthor(pubkey: 'author-pubkey');

        expect(result, hasLength(1));
      });

      test('returns empty list when API unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getVideosByAuthor(pubkey: 'author-pubkey');

        expect(result, isEmpty);
      });

      test('returns empty list when API client is null', () async {
        final result = await repository.getVideosByAuthor(
          pubkey: 'author-pubkey',
        );

        expect(result, isEmpty);
      });

      test('propagates FunnelcakeException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideosByAuthor(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenThrow(const FunnelcakeException('error'));

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repo.getVideosByAuthor(pubkey: 'author-pubkey'),
          throwsA(isA<FunnelcakeException>()),
        );
      });

      test('passes parameters correctly', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideosByAuthor(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => const VideosByAuthorResponse(videos: <VideoStats>[]),
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        await repo.getVideosByAuthor(
          pubkey: 'author-pubkey',
          limit: 30,
          before: 1704067200,
        );

        verify(
          () => mockFunnelcakeClient.getVideosByAuthor(
            pubkey: 'author-pubkey',
            limit: 30,
            before: 1704067200,
          ),
        ).called(1);
      });
    });

    group('getVideoStats', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns VideoStats on success', () async {
        final testStats = _createVideoStats(
          id: 'event-1',
          pubkey: 'pubkey-1',
          dTag: 'dtag-1',
          videoUrl: 'https://example.com/video.mp4',
          loops: 42,
        );

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideoStats('event-1'),
        ).thenAnswer((_) async => testStats);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getVideoStats('event-1');

        expect(result, isNotNull);
        expect(result!.loops, equals(42));
      });

      test('returns null when API unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getVideoStats('event-1');

        expect(result, isNull);
      });

      test('returns null when API client is null', () async {
        final result = await repository.getVideoStats('event-1');

        expect(result, isNull);
      });

      test('propagates FunnelcakeException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideoStats(any()),
        ).thenThrow(const FunnelcakeException('error'));

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repo.getVideoStats('event-1'),
          throwsA(isA<FunnelcakeException>()),
        );
      });
    });

    group('getVideoViews', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns view count on success', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideoViews('event-1'),
        ).thenAnswer((_) async => 1234);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getVideoViews('event-1');

        expect(result, equals(1234));
      });

      test('returns null when API unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getVideoViews('event-1');

        expect(result, isNull);
      });

      test('returns null when API client is null', () async {
        final result = await repository.getVideoViews('event-1');

        expect(result, isNull);
      });

      test('propagates FunnelcakeException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideoViews(any()),
        ).thenThrow(const FunnelcakeException('error'));

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repo.getVideoViews('event-1'),
          throwsA(isA<FunnelcakeException>()),
        );
      });
    });

    group('fetchVideoWithStats', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
      });

      test('returns null for empty event ID', () async {
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );
        final result = await repo.fetchVideoWithStats('');
        expect(result, isNull);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      });

      test('returns null when event is not found on relay', () async {
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => []);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );
        final result = await repo.fetchVideoWithStats('missing-id');
        expect(result, isNull);
      });

      test(
        'merges engagement metadata from bulk-stats into returned video',
        () async {
          const eventId = 'abc123';
          final nostrEvent = _createVideoEvent(
            id: eventId,
            pubkey: 'pubkey-1',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1739350000,
          );

          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [nostrEvent]);

          when(
            () => mockFunnelcakeClient.getBulkVideoStats([eventId]),
          ).thenAnswer(
            (_) async => const BulkVideoStatsResponse(
              stats: {
                eventId: BulkVideoStatsEntry(
                  eventId: eventId,
                  reactions: 7,
                  comments: 5,
                  reposts: 3,
                  embeddedLoops: 42,
                  views: 100,
                ),
              },
            ),
          );

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );
          final result = await repo.fetchVideoWithStats(eventId);

          expect(result, isNotNull);
          expect(result!.originalLoops, equals(42));
          expect(result.rawTags['views'], equals('100'));
          expect(result.originalLikes, isNull);
          expect(result.originalComments, isNull);
          expect(result.originalReposts, isNull);
          expect(result.nostrLikeCount, equals(7));
          expect(result.nostrCommentCount, equals(5));
          expect(result.nostrRepostCount, equals(3));
        },
      );

      test(
        'returns video without stats when Funnelcake is unavailable',
        () async {
          const eventId = 'def456';
          final nostrEvent = _createVideoEvent(
            id: eventId,
            pubkey: 'pubkey-1',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1739350000,
          );

          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [nostrEvent]);

          when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );
          final result = await repo.fetchVideoWithStats(eventId);

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          expect(result.originalLoops, isNull);
        },
      );

      test('returns video without stats when stats hydration times out', () {
        const eventId = 'timeout-event-id';
        final nostrEvent = _createVideoEvent(
          id: eventId,
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1739350000,
        );

        return fakeAsync((async) {
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [nostrEvent]);

          // Funnelcake hangs indefinitely — never completes.
          when(
            () => mockFunnelcakeClient.getBulkVideoStats([eventId]),
          ).thenAnswer((_) => Completer<BulkVideoStatsResponse>().future);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          VideoEvent? result;
          unawaited(repo.fetchVideoWithStats(eventId).then((v) => result = v));

          // Advance past the 3-second stats-fetch timeout.
          async.elapse(const Duration(seconds: 4));

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          // No stats hydrated — originalLoops should remain null.
          expect(result!.originalLoops, isNull);
        });
      });
    });

    group('fetchVideoWithStatsForRouteId', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
      });

      const unreachableRouteId =
          'a695f6b60119d9521934a691347d9f78e8770b56da16bb255ee77ac112b4c1f6';
      const absentRouteId =
          'b695f6b60119d9521934a691347d9f78e8770b56da16bb255ee77ac112b4c1f6';

      test(
        'rethrows when Funnelcake was unreachable and no relay answered',
        () async {
          // Returning null here renders "Video not found - it could be gone,
          // out of reach, or hidden by your settings" for a video that exists
          // and that the API serves fine. A failed lookup must stay
          // distinguishable from a confirmed absence.
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getVideoEvent(any()),
          ).thenThrow(const FunnelcakeTimeoutException('https://example.com'));
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => const <Event>[]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await expectLater(
            repo.fetchVideoWithStatsForRouteId(unreachableRouteId),
            throwsA(isA<FunnelcakeException>()),
          );
        },
      );

      test(
        'returns null when Funnelcake confirms absence and no relay answered',
        () async {
          // A 404 surfaces as null from getVideoEvent. That is a real answer,
          // so "not found" is the honest result.
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getVideoEvent(any()),
          ).thenAnswer((_) async => null);
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => const <Event>[]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          expect(
            await repo.fetchVideoWithStatsForRouteId(absentRouteId),
            isNull,
          );
        },
      );

      test('resolves note1 route IDs via event ID lookup', () async {
        const eventId =
            'a695f6b60119d9521934a691347d9f78e8770b56da16bb255ee77ac112b4c1f6';
        final noteId = Nip19.encodeNoteId(eventId);
        final event = _createVideoEvent(
          id: eventId,
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1739350000,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(noteId);

        expect(result, isNotNull);
        expect(result!.id, equals(eventId));
      });

      test('normalizes raw 64-char hex route IDs before lookup', () async {
        const lowerEventId =
            'e695f6b60119d9521934a691347d9f78e8770b56da16bb255ee77ac112b4c1f6';
        const upperEventId =
            'E695F6B60119D9521934A691347D9F78E8770B56DA16BB255EE77AC112B4C1F6';
        final event = _createVideoEvent(
          id: lowerEventId,
          pubkey: 'pubkey-1',
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1739350000,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(upperEventId);

        expect(result, isNotNull);
        expect(result!.id, equals(lowerEventId));
      });

      test(
        'resolves event-id routes from local storage before relay',
        () async {
          const eventId =
              'e96357668c72c8923340b0ecf4bfacea'
              '505172c4190e9953e603124c67175f3b';
          final mockLocalStorage = MockVideoLocalStorage();
          final event = _createVideoEvent(
            id: eventId,
            pubkey: 'pubkey-1',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1739350000,
          );

          when(
            () => mockLocalStorage.getEventsByIds([eventId]),
          ).thenAnswer((_) async => [event]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            localStorage: mockLocalStorage,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(eventId);

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          verify(() => mockLocalStorage.getEventsByIds([eventId])).called(1);
          verifyNever(() => mockNostrClient.queryEvents(any()));
        },
      );

      test(
        'resolves acceptable legacy video kinds by raw 64-char route ID',
        () async {
          const eventId =
              'e96357668c72c8923340b0ecf4bfacea'
              '505172c4190e9953e603124c67175f3b';
          final legacyEvent = Event.fromJson({
            'id': eventId,
            'pubkey':
                '5bf0c63fcb93463407af97a5e5ee64fa'
                '883d107ef9e558472c4eb9aaaefa459d',
            'created_at': 1739350000,
            'kind': 22,
            'tags': [
              ['url', 'https://example.com/video.mp4'],
              ['title', 'Legacy Video'],
            ],
            'content': '',
            'sig': 'sig',
          });

          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [legacyEvent]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(eventId);

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
        },
      );

      test('falls back to stable-id lookup when a 64-char hex route is not an '
          'event id', () async {
        const hexStableId =
            'cdb77b012caba00133fc071b568e334b27'
            '9947f09d30df0ce819aedcd777b749';
        const eventId =
            'd695f6b60119d9521934a691347d9f78e8'
            '770b56da16bb255ee77ac112b4c1f6';
        const author =
            '5bf0c63fcb93463407af97a5e5ee64fa88'
            '3d107ef9e558472c4eb9aaaefa459d';
        final event = _createVideoEvent(
          id: eventId,
          pubkey: author,
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1739350000,
          extraTags: [
            ['d', hexStableId],
          ],
        );

        when(() => mockNostrClient.queryEvents(any())).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments.single as List<Filter>;
          final filter = filters.single;
          if (filter.ids?.contains(hexStableId) ?? false) {
            return <Event>[];
          }
          if (filter.d?.contains(hexStableId) ?? false) {
            return [event];
          }
          return <Event>[];
        });

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(hexStableId);

        expect(result, isNotNull);
        expect(result!.id, equals(eventId));
        expect(result.stableId, equals(hexStableId));
      });

      test(
        'falls back to stable-id lookup for acceptable legacy video kinds',
        () async {
          const hexStableId =
              'e96357668c72c8923340b0ecf4bfacea'
              '505172c4190e9953e603124c67175f3b';
          const eventId =
              'd695f6b60119d9521934a691347d9f78'
              'e8770b56da16bb255ee77ac112b4c1f6';
          final legacyEvent = Event.fromJson({
            'id': eventId,
            'pubkey':
                '5bf0c63fcb93463407af97a5e5ee64fa'
                '883d107ef9e558472c4eb9aaaefa459d',
            'created_at': 1739350000,
            'kind': 22,
            'tags': [
              ['url', 'https://example.com/video.mp4'],
              ['title', 'Legacy Stable Video'],
              ['d', hexStableId],
            ],
            'content': '',
            'sig': 'sig',
          });

          when(() => mockNostrClient.queryEvents(any())).thenAnswer((
            invocation,
          ) async {
            final filters =
                invocation.positionalArguments.single as List<Filter>;
            final filter = filters.single;
            if (filter.ids?.contains(hexStableId) ?? false) {
              return <Event>[];
            }
            if (filter.d?.contains(hexStableId) ?? false) {
              return [legacyEvent];
            }
            return <Event>[];
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(hexStableId);

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          expect(result.stableId, equals(hexStableId));
        },
      );

      test(
        'resolves shared stable IDs via Funnelcake REST without hitting relay',
        () async {
          const stableId =
              'e96357668c72c8923340b0ecf4bfacea'
              '505172c4190e9953e603124c67175f3b';
          const eventId =
              'e46ff7d0d71d6c8114b58728afa43f08'
              'd6286fd9a704683af799fd8f855586c2';
          final apiHit = Event.fromJson({
            'id': eventId,
            'pubkey':
                '076c979382b90f5d3a2b21f95e1ee86b'
                '6033f14c92e79b7fad3fe1f1073f4886',
            'created_at': 1777868006,
            'kind': 34236,
            'tags': [
              ['d', stableId],
              ['url', 'https://media.divine.video/$stableId'],
              ['title', 'Divine team swag'],
            ],
            'content': 'Divine team swag!',
            'sig': 'sig',
          });

          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getVideoEvent(stableId),
          ).thenAnswer((_) async => apiHit);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(stableId);

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          expect(result.stableId, equals(stableId));
          verify(() => mockFunnelcakeClient.getVideoEvent(stableId)).called(1);
          verifyNever(() => mockNostrClient.queryEvents(any()));
        },
      );

      test('falls back to relay when Funnelcake REST returns null '
          '(event only on personal relay)', () async {
        const stableId =
            'e96357668c72c8923340b0ecf4bfacea'
            '505172c4190e9953e603124c67175f3b';
        const eventId =
            'e46ff7d0d71d6c8114b58728afa43f08'
            'd6286fd9a704683af799fd8f855586c2';
        final relayHit = Event.fromJson({
          'id': eventId,
          'pubkey':
              '076c979382b90f5d3a2b21f95e1ee86b'
              '6033f14c92e79b7fad3fe1f1073f4886',
          'created_at': 1777868006,
          'kind': 34236,
          'tags': [
            ['d', stableId],
            ['url', 'https://media.divine.video/$stableId'],
            ['title', 'Personal relay only'],
          ],
          'content': 'Personal relay only',
          'sig': 'sig',
        });

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideoEvent(stableId),
        ).thenAnswer((_) async => null);
        when(() => mockNostrClient.queryEvents(any())).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments.single as List<Filter>;
          final filter = filters.single;
          if (filter.d?.contains(stableId) ?? false) {
            return [relayHit];
          }
          return <Event>[];
        });

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(stableId);

        expect(result, isNotNull);
        expect(result!.id, equals(eventId));
        verify(() => mockFunnelcakeClient.getVideoEvent(stableId)).called(1);
        verify(() => mockNostrClient.queryEvents(any())).called(greaterThan(0));
      });

      test('falls back to relay when Funnelcake REST throws', () async {
        const stableId =
            'e96357668c72c8923340b0ecf4bfacea'
            '505172c4190e9953e603124c67175f3b';
        const eventId =
            'e46ff7d0d71d6c8114b58728afa43f08'
            'd6286fd9a704683af799fd8f855586c2';
        final relayHit = Event.fromJson({
          'id': eventId,
          'pubkey':
              '076c979382b90f5d3a2b21f95e1ee86b'
              '6033f14c92e79b7fad3fe1f1073f4886',
          'created_at': 1777868006,
          'kind': 34236,
          'tags': [
            ['d', stableId],
            ['url', 'https://media.divine.video/$stableId'],
            ['title', 'REST down'],
          ],
          'content': 'REST down',
          'sig': 'sig',
        });

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideoEvent(stableId),
        ).thenThrow(const FunnelcakeTimeoutException('https://example.test'));
        when(() => mockNostrClient.queryEvents(any())).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments.single as List<Filter>;
          final filter = filters.single;
          if (filter.d?.contains(stableId) ?? false) {
            return [relayHit];
          }
          return <Event>[];
        });

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(stableId);

        expect(result, isNotNull);
        expect(result!.id, equals(eventId));
      });

      test('tries fallback route IDs when the primary route misses', () async {
        const fallbackEventId =
            'e46ff7d0d71d6c8114b58728afa43f08'
            'd6286fd9a704683af799fd8f855586c2';
        const author =
            '076c979382b90f5d3a2b21f95e1ee86b'
            '6033f14c92e79b7fad3fe1f1073f4886';
        const missingAddressableId = '34236:$author:missing-stable-id';
        final fallbackEvent = _createVideoEvent(
          id: fallbackEventId,
          pubkey: author,
          videoUrl: 'https://example.com/fallback.mp4',
          createdAt: 1777868006,
        );

        when(() => mockNostrClient.queryEvents(any())).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments.single as List<Filter>;
          final filter = filters.single;
          if (filter.ids?.contains(fallbackEventId) ?? false) {
            return [fallbackEvent];
          }
          return <Event>[];
        });

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(
          missingAddressableId,
          fallbackRouteIds: const [fallbackEventId],
        );

        expect(result, isNotNull);
        expect(result!.id, equals(fallbackEventId));
      });

      test('still tries fallback route IDs when the primary lookup was '
          'unreachable', () async {
        // The unreachable-lookup rethrow must not pre-empt the fallbacks.
        // A DM-shared video passes the bare stable ID as the primary route
        // and the author-scoped addressable as a fallback, which is a
        // relay-only query that resolves fine while Funnelcake is down.
        const fallbackEventId =
            'e46ff7d0d71d6c8114b58728afa43f08'
            'd6286fd9a704683af799fd8f855586c2';
        const author =
            '076c979382b90f5d3a2b21f95e1ee86b'
            '6033f14c92e79b7fad3fe1f1073f4886';
        const missingAddressableId = '34236:$author:missing-stable-id';
        final fallbackEvent = _createVideoEvent(
          id: fallbackEventId,
          pubkey: author,
          videoUrl: 'https://example.com/fallback.mp4',
          createdAt: 1777868006,
        );

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideoEvent(any()),
        ).thenThrow(const FunnelcakeTimeoutException('https://example.com'));
        when(() => mockNostrClient.queryEvents(any())).thenAnswer((
          invocation,
        ) async {
          final filters = invocation.positionalArguments.single as List<Filter>;
          final filter = filters.single;
          if (filter.ids?.contains(fallbackEventId) ?? false) {
            return [fallbackEvent];
          }
          return <Event>[];
        });

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(
          missingAddressableId,
          fallbackRouteIds: const [fallbackEventId],
        );

        expect(result, isNotNull);
        expect(result!.id, equals(fallbackEventId));
      });

      test(
        'rethrows once every fallback route ID has also come up empty',
        () async {
          const fallbackEventId =
              'e46ff7d0d71d6c8114b58728afa43f08'
              'd6286fd9a704683af799fd8f855586c2';
          const author =
              '076c979382b90f5d3a2b21f95e1ee86b'
              '6033f14c92e79b7fad3fe1f1073f4886';
          const missingAddressableId = '34236:$author:missing-stable-id';

          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getVideoEvent(any()),
          ).thenThrow(const FunnelcakeTimeoutException('https://example.com'));
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => const <Event>[]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await expectLater(
            repo.fetchVideoWithStatsForRouteId(
              missingAddressableId,
              fallbackRouteIds: const [fallbackEventId],
            ),
            throwsA(isA<FunnelcakeException>()),
          );
        },
      );

      test('returns null without blocking when relay queries hang past the '
          'route timeout', () async {
        const stableId =
            'e96357668c72c8923340b0ecf4bfacea'
            '505172c4190e9953e603124c67175f3b';

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideoEvent(stableId),
        ).thenAnswer((_) async => null);
        // Relay never completes — simulates a stuck subscription waiting
        // for EOSE from a still-connecting relay during cold start.
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) => Completer<List<Event>>().future);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo
            .fetchVideoWithStatsForRouteId(stableId)
            // Cap above the in-source 3s timeout but well below the 60s+
            // user-visible regression — a passing test proves the in-source
            // timeout fired before the test wrapper.
            .timeout(const Duration(seconds: 10));

        expect(result, isNull);
      });

      test('returns Funnelcake video when bulk-stats hydration hangs past '
          'the stats timeout', () async {
        const stableId =
            'e96357668c72c8923340b0ecf4bfacea'
            '505172c4190e9953e603124c67175f3b';
        const eventId =
            'e46ff7d0d71d6c8114b58728afa43f08'
            'd6286fd9a704683af799fd8f855586c2';
        final apiHit = Event.fromJson({
          'id': eventId,
          'pubkey':
              '076c979382b90f5d3a2b21f95e1ee86b'
              '6033f14c92e79b7fad3fe1f1073f4886',
          'created_at': 1777868006,
          'kind': 34236,
          'tags': [
            ['d', stableId],
            ['url', 'https://media.divine.video/$stableId'],
            ['title', 'Stats hang test'],
          ],
          'content': 'Stats hang test',
          'sig': 'sig',
        });

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getVideoEvent(stableId),
        ).thenAnswer((_) async => apiHit);
        // Bulk stats endpoint hangs forever — would have re-stalled the
        // spinner before the stats-timeout was added to the route helpers.
        when(
          () => mockFunnelcakeClient.getBulkVideoStats(any()),
        ).thenAnswer((_) => Completer<BulkVideoStatsResponse>().future);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo
            .fetchVideoWithStatsForRouteId(stableId)
            // Wider than the 3s stats timeout but well below the 15s
            // route-relay budget — a passing test proves stats hydration
            // degraded rather than blocking the caller.
            .timeout(const Duration(seconds: 8));

        expect(result, isNotNull);
        expect(result!.id, equals(eventId));
        // Stats never hydrated, so derived fields stay at the parsed
        // event's defaults rather than the (non-existent) API totals.
        verify(() => mockFunnelcakeClient.getVideoEvent(stableId)).called(1);
      });

      test('addressable relay lookup returns the video even when stats hang — '
          'the per-helper timeouts must not compound', () async {
        const eventId =
            'd695f6b60119d9521934a691347d9f78'
            'e8770b56da16bb255ee77ac112b4c1f6';
        const author =
            '4bf0c63fcb93463407af97a5e5ee64fa'
            '883d107ef9e558472c4eb9aaaefa459d';
        const dTag = 'addressable-stats-hang';
        const rawAddressableId = '34236:$author:$dTag';
        final event = _createVideoEventWithDTag(
          id: eventId,
          pubkey: author,
          dTag: dTag,
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1739350000,
        );

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        // The parser sets stableId from the raw addressable id's d-tag, so
        // the orchestrator still tries REST first. Stub it to miss so the
        // addressable relay branch is exercised.
        when(
          () => mockFunnelcakeClient.getVideoEvent(dTag),
        ).thenAnswer((_) async => null);
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);
        // Stats endpoint hangs forever. The pre-fix orchestrator wrapped
        // the whole addressable branch in a 3s timeout that would have
        // killed this successful relay lookup once stats stalled.
        when(
          () => mockFunnelcakeClient.getBulkVideoStats(any()),
        ).thenAnswer((_) => Completer<BulkVideoStatsResponse>().future);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo
            .fetchVideoWithStatsForRouteId(rawAddressableId)
            .timeout(const Duration(seconds: 8));

        expect(result, isNotNull);
        expect(result!.id, equals(eventId));
        expect(result.vineId, equals(dTag));
      });

      test('returns blocked-author videos for direct route lookups', () async {
        const stableId =
            'f96357668c72c8923340b0ecf4bfacea505172c4190e9953e603124c67175f3b';
        const eventId =
            'f46ff7d0d71d6c8114b58728afa43f08d6286fd9a704683af799fd8f855586c2';
        const blockedPubkey =
            '076c979382b90f5d3a2b21f95e1ee86b6033f14c92e79b7fad3fe1f1073f4886';
        final blockedEvent = _createVideoEvent(
          id: eventId,
          pubkey: blockedPubkey,
          videoUrl: 'https://media.divine.video/$stableId',
          createdAt: 1777868006,
          extraTags: [
            ['d', stableId],
            ['title', 'Blocked deep-link target'],
          ],
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [blockedEvent]);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          blockFilter: (pubkey) => pubkey == blockedPubkey,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(stableId);

        expect(result, isNotNull);
        expect(result!.id, equals(eventId));
        expect(result.pubkey, equals(blockedPubkey));
      });

      test('resolves nevent route IDs via event ID lookup', () async {
        const eventId =
            'b695f6b60119d9521934a691347d9f78e8770b56da16bb255ee77ac112b4c1f6';
        const author =
            '3bf0c63fcb93463407af97a5e5ee64fa883d107ef9e558472c4eb9aaaefa459d';
        final nevent = NIP19Tlv.encodeNevent(
          Nevent(id: eventId, author: author),
        );
        final event = _createVideoEvent(
          id: eventId,
          pubkey: author,
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1739350000,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(nevent);

        expect(result, isNotNull);
        expect(result!.id, equals(eventId));
      });

      for (final source in ['REST', 'cache', 'relay']) {
        test(
          'an naddr rejects the same author and d tag under the wrong kind '
          'from $source',
          () async {
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            final author = 'a' * 64;
            final event = _createVideoEventWithDTag(
              id: 'b' * 64,
              pubkey: author,
              dTag: 'shared-kind',
              videoUrl: 'https://example.com/video.mp4',
              createdAt: 1739350000,
            );
            // A relay answers every filter the event satisfies, so only the
            // naddr's exact-kind query keeps it out.
            _answerQueriesFrom(mockNostrClient, [
              if (source == 'relay') event,
            ]);
            when(
              () => mockFunnelcakeClient.getVideoEvent('shared-kind'),
            ).thenAnswer((_) async => source == 'REST' ? event : null);
            final local = MockVideoLocalStorage();
            when(
              () => local.getEventsByDTag('shared-kind'),
            ).thenAnswer((_) async => [event]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              localStorage: source == 'cache' ? local : null,
            );
            final reference = NIP19Tlv.encodeNaddr(
              Naddr(id: 'shared-kind', author: author, kind: 34235),
            );
            expect(await repo.fetchVideoWithStatsForRouteId(reference), isNull);
          },
        );
      }

      test(
        'an nevent rejects a REST event whose d tag equals '
        'the requested event ID',
        () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          final id = 'a' * 64;
          final impostor = _createVideoEventWithDTag(
            id: 'b' * 64,
            pubkey: 'c' * 64,
            dTag: id,
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1739350000,
          );
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => <Event>[]);
          when(
            () => mockFunnelcakeClient.getVideoEvent(id),
          ).thenAnswer((_) async => impostor);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );
          final reference = NIP19Tlv.encodeNevent(Nevent(id: id));
          expect(await repo.fetchVideoWithStatsForRouteId(reference), isNull);
        },
      );

      test('resolves naddr route IDs via addressable lookup', () async {
        const eventId =
            'c695f6b60119d9521934a691347d9f78e8770b56da16bb255ee77ac112b4c1f6';
        const author =
            '4bf0c63fcb93463407af97a5e5ee64fa883d107ef9e558472c4eb9aaaefa459d';
        const dTag = 'shared-video';
        final naddr = NIP19Tlv.encodeNaddr(
          Naddr(id: dTag, author: author, kind: EventKind.videoVertical),
        );
        final event = _createVideoEventWithDTag(
          id: eventId,
          pubkey: author,
          dTag: dTag,
          videoUrl: 'https://example.com/video.mp4',
          createdAt: 1739350000,
        );

        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [event]);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(naddr);

        expect(result, isNotNull);
        expect(result!.id, equals(eventId));
        expect(result.vineId, equals(dTag));
      });

      test(
        'resolves raw kind:pubkey:d-tag addressable IDs via addressable lookup',
        () async {
          const eventId =
              'd695f6b60119d9521934a691347d9f78'
              'e8770b56da16bb255ee77ac112b4c1f6';
          const author =
              '4bf0c63fcb93463407af97a5e5ee64fa'
              '883d107ef9e558472c4eb9aaaefa459d';
          const dTag = 'my-vine-id';
          // Raw addressable coordinate as produced by
          // VideoNotification.videoAddressableId — no bech32 encoding.
          const rawAddressableId = '34236:$author:$dTag';
          final event = _createVideoEventWithDTag(
            id: eventId,
            pubkey: author,
            dTag: dTag,
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1739350000,
          );

          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [event]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(
            rawAddressableId,
          );

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          expect(result.vineId, equals(dTag));

          // Verify the relay was queried by author + d-tag, not by event ID.
          final captured =
              verify(
                    () => mockNostrClient.queryEvents(captureAny()),
                  ).captured.single
                  as List<Filter>;
          expect(captured, hasLength(1));
          expect(captured.single.authors, equals([author]));
          expect(captured.single.d, equals([dTag]));
        },
      );

      test(
        'raw addressable routes ignore same-d-tag REST hits from a different '
        'author before falling back to relay',
        () async {
          const eventId =
              'd695f6b60119d9521934a691347d9f78'
              'e8770b56da16bb255ee77ac112b4c1f6';
          const wrongEventId =
              'e695f6b60119d9521934a691347d9f78'
              'e8770b56da16bb255ee77ac112b4c1f6';
          const author =
              '4bf0c63fcb93463407af97a5e5ee64fa'
              '883d107ef9e558472c4eb9aaaefa459d';
          const wrongAuthor =
              '5bf0c63fcb93463407af97a5e5ee64fa'
              '883d107ef9e558472c4eb9aaaefa459d';
          const dTag = 'shared-dtag';
          const rawAddressableId = '34236:$author:$dTag';
          final wrongRestEvent = _createVideoEventWithDTag(
            id: wrongEventId,
            pubkey: wrongAuthor,
            dTag: dTag,
            videoUrl: 'https://example.com/wrong.mp4',
            createdAt: 1739350000,
          );
          final relayEvent = _createVideoEventWithDTag(
            id: eventId,
            pubkey: author,
            dTag: dTag,
            videoUrl: 'https://example.com/correct.mp4',
            createdAt: 1739350100,
          );

          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getVideoEvent(dTag),
          ).thenAnswer((_) async => wrongRestEvent);
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [relayEvent]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(
            rawAddressableId,
          );

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          expect(result.pubkey, equals(author));
          verify(() => mockFunnelcakeClient.getVideoEvent(dTag)).called(1);

          final captured =
              verify(
                    () => mockNostrClient.queryEvents(captureAny()),
                  ).captured.single
                  as List<Filter>;
          expect(captured.single.authors, equals([author]));
          expect(captured.single.d, equals([dTag]));
        },
      );

      test(
        'addressable relay lookup accepts legacy NIP-71 kinds — '
        'naddr1 pointing at kind 22 must resolve like a raw 64-hex route',
        () async {
          const eventId =
              'a895f6b60119d9521934a691347d9f78'
              'e8770b56da16bb255ee77ac112b4c1f6';
          const author =
              '4bf0c63fcb93463407af97a5e5ee64fa'
              '883d107ef9e558472c4eb9aaaefa459d';
          const dTag = 'legacy-vine-22';
          // naddr1 referencing legacy kind 22 (NIP-71 short video) — the
          // pre-relax addressable branch gated on isVideoKind() and would
          // drop this at the kind check before querying the relay.
          final naddr = NIP19Tlv.encodeNaddr(
            Naddr(id: dTag, author: author, kind: 22),
          );
          final legacyEvent = Event.fromJson({
            'id': eventId,
            'pubkey': author,
            'created_at': 1739350000,
            'kind': 22,
            'tags': [
              ['d', dTag],
              ['url', 'https://example.com/legacy.mp4'],
              ['title', 'Legacy kind-22 addressable'],
            ],
            'content': '',
            'sig': 'sig',
          });

          when(() => mockNostrClient.queryEvents(any())).thenAnswer((
            invocation,
          ) async {
            final filters =
                invocation.positionalArguments.single as List<Filter>;
            final filter = filters.single;
            // Only match the addressable filter (kind + author + d-tag),
            // so the test fails loudly if the gate sends us back to the
            // event-id or stable-id branches instead.
            if ((filter.kinds?.contains(22) ?? false) &&
                (filter.authors?.contains(author) ?? false) &&
                (filter.d?.contains(dTag) ?? false)) {
              return [legacyEvent];
            }
            return <Event>[];
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(naddr);

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          expect(result.vineId, equals(dTag));
        },
      );

      test(
        'raw addressable coordinates accept legacy NIP-71 kinds — '
        'a 34235:pubkey:d-tag route must stay author-scoped instead of '
        'degrading to a bare d-tag lookup of the whole coordinate string',
        () async {
          const eventId =
              'b995f6b60119d9521934a691347d9f78'
              'e8770b56da16bb255ee77ac112b4c1f6';
          const author =
              '4bf0c63fcb93463407af97a5e5ee64fa'
              '883d107ef9e558472c4eb9aaaefa459d';
          const dTag = 'normal-video-34235';
          // DM share-card fallbacks build raw coordinates from the shared
          // ref's kind, which can be 34235 (addressable normal video). The
          // pre-fix parse branch gated on isVideoKind() (34236 only), so
          // this string fell through to a stableId candidate whose relay
          // query searched d: ['34235:<pubkey>:<d-tag>'] — unmatched.
          const rawAddressableId = '34235:$author:$dTag';
          final legacyEvent = Event.fromJson({
            'id': eventId,
            'pubkey': author,
            'created_at': 1739350000,
            'kind': 34235,
            'tags': [
              ['d', dTag],
              ['url', 'https://example.com/normal.mp4'],
              ['title', 'Kind-34235 addressable'],
            ],
            'content': '',
            'sig': 'sig',
          });

          when(() => mockNostrClient.queryEvents(any())).thenAnswer((
            invocation,
          ) async {
            final filters =
                invocation.positionalArguments.single as List<Filter>;
            final filter = filters.single;
            // Only match the addressable filter (kind + author + d-tag),
            // so the test fails loudly if the parse gate degrades the
            // coordinate to an unscoped stable-id lookup again.
            if ((filter.kinds?.contains(34235) ?? false) &&
                (filter.authors?.contains(author) ?? false) &&
                (filter.d?.contains(dTag) ?? false)) {
              return [legacyEvent];
            }
            return <Event>[];
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(
            rawAddressableId,
          );

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          expect(result.vineId, equals(dTag));
          expect(result.pubkey, equals(author));
        },
      );

      group('when the route names an author', () {
        const author =
            '4bf0c63fcb93463407af97a5e5ee64fa'
            '883d107ef9e558472c4eb9aaaefa459d';
        const otherAuthor =
            '5bf0c63fcb93463407af97a5e5ee64fa'
            '883d107ef9e558472c4eb9aaaefa459d';
        // Divine's d tag is the sha256 of the uploaded file, so two accounts
        // that upload the same bytes share one.
        const dTag =
            'ea331e1d9e63bb0bb35ff888f142a888'
            '4fd0859ce2428ea3ec33613fa7629478';
        const authorEventId =
            'a1a1f6b60119d9521934a691347d9f78'
            'e8770b56da16bb255ee77ac112b4c1f6';
        const otherEventId =
            'b2b2f6b60119d9521934a691347d9f78'
            'e8770b56da16bb255ee77ac112b4c1f6';

        final otherAuthorsVideo = _createVideoEventWithDTag(
          id: otherEventId,
          pubkey: otherAuthor,
          dTag: dTag,
          videoUrl: 'https://example.com/other.mp4',
          createdAt: 1739350100,
        );

        test("returns null instead of another author's same-d-tag video "
            "when the named author's naddr1 video is missing", () async {
          _answerQueriesFrom(mockNostrClient, [otherAuthorsVideo]);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );
          final naddr = NIP19Tlv.encodeNaddr(
            Naddr(id: dTag, author: author, kind: EventKind.videoVertical),
          );

          // Positive control: the relay does hold a video under this d tag,
          // and a bare d-tag link, which names no author, still opens it.
          final bare = await repo.fetchVideoWithStatsForRouteId(dTag);
          expect(bare?.id, equals(otherEventId));

          expect(await repo.fetchVideoWithStatsForRouteId(naddr), isNull);
        });

        test(
          "returns null instead of another author's same-d-tag video "
          "when the named author's raw coordinate video is missing",
          () async {
            _answerQueriesFrom(mockNostrClient, [otherAuthorsVideo]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            expect(
              await repo.fetchVideoWithStatsForRouteId('34236:$author:$dTag'),
              isNull,
            );
          },
        );

        test("resolves a 34236 coordinate to the named author's Kind 34235 "
            'video, not a newer same-d-tag video by another author', () async {
          // Before #10776 Divine wrote 34236 coordinates for 34235 videos, so
          // the kind-exact addressable query misses these links.
          final authorsHorizontalVideo = _createVideoEventWithDTag(
            id: authorEventId,
            pubkey: author,
            dTag: dTag,
            videoUrl: 'https://example.com/author.mp4',
            createdAt: 1739350000,
            kind: EventKind.videoHorizontal,
          );
          _answerQueriesFrom(mockNostrClient, [
            authorsHorizontalVideo,
            otherAuthorsVideo,
          ]);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(
            '34236:$author:$dTag',
          );

          expect(result?.id, equals(authorEventId));
        });

        test('resolves an upper-case raw coordinate pubkey to the named '
            'author, not a newer same-d-tag video by another author', () async {
          final authorsVideo = _createVideoEventWithDTag(
            id: authorEventId,
            pubkey: author,
            dTag: dTag,
            videoUrl: 'https://example.com/author.mp4',
            createdAt: 1739350000,
          );
          _answerQueriesFrom(mockNostrClient, [
            authorsVideo,
            otherAuthorsVideo,
          ]);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(
            '34236:${author.toUpperCase()}:$dTag',
          );

          expect(result?.id, equals(authorEventId));
        });

        test('returns null when Funnelcake and the relay hold only another '
            "author's same-d-tag video", () async {
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          when(
            () => mockFunnelcakeClient.getVideoEvent(dTag),
          ).thenAnswer((_) async => otherAuthorsVideo);
          _answerQueriesFrom(mockNostrClient, [otherAuthorsVideo]);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          expect(
            await repo.fetchVideoWithStatsForRouteId('34236:$author:$dTag'),
            isNull,
          );
          verify(() => mockFunnelcakeClient.getVideoEvent(dTag)).called(1);
        });

        test('returns null when the cache and the relay hold only another '
            "author's same-d-tag video", () async {
          final mockLocalStorage = MockVideoLocalStorage();
          when(
            () => mockLocalStorage.getEventsByDTag(dTag),
          ).thenAnswer((_) async => [otherAuthorsVideo]);
          _answerQueriesFrom(mockNostrClient, [otherAuthorsVideo]);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            localStorage: mockLocalStorage,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          expect(
            await repo.fetchVideoWithStatsForRouteId('34236:$author:$dTag'),
            isNull,
          );
          verify(() => mockLocalStorage.getEventsByDTag(dTag)).called(1);
        });

        group('when an event id is a candidate', () {
          // A hex route is looked up as an event id and as a d tag, so anyone
          // can answer it by publishing a video whose d tag is that id.
          final squattingVideo = _createVideoEventWithDTag(
            id: otherEventId,
            pubkey: otherAuthor,
            dTag: authorEventId,
            videoUrl: 'https://example.com/squat.mp4',
            createdAt: 1739350200,
          );
          final authorsRegularVideo = _createVideoEventWithDTag(
            id: authorEventId,
            pubkey: author,
            dTag: 'unrelated-d-tag',
            videoUrl: 'https://example.com/author.mp4',
            createdAt: 1739350000,
            kind: 22,
          );

          test('holds a fallback to the author of an author-named primary '
              'route', () async {
            _answerQueriesFrom(mockNostrClient, [squattingVideo]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            // Positive control: an unattributed lookup finds the squatter.
            final bare = await repo.fetchVideoWithStatsForRouteId(
              authorEventId,
            );
            expect(bare?.id, equals(otherEventId));

            expect(
              await repo.fetchVideoWithStatsForRouteId(
                '34236:$author:$dTag',
                fallbackRouteIds: [authorEventId],
              ),
              isNull,
            );
          });

          test('does not resolve a fallback event id that belongs to another '
              "author's video", () async {
            // A notification pairs the coordinate with an anchor event id an
            // outside party wrote, which can name a real video by anyone.
            final othersRegularVideo = _createVideoEventWithDTag(
              id: otherEventId,
              pubkey: otherAuthor,
              dTag: 'others-d-tag',
              videoUrl: 'https://example.com/others.mp4',
              createdAt: 1739350200,
              kind: 22,
            );
            _answerQueriesFrom(mockNostrClient, [othersRegularVideo]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            expect(
              await repo.fetchVideoWithStatsForRouteId(
                '34236:$author:$dTag',
                fallbackRouteIds: [otherEventId],
              ),
              isNull,
            );
          });

          test('resolves a fallback event id published by the author of the '
              'primary route', () async {
            _answerQueriesFrom(mockNostrClient, [authorsRegularVideo]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo.fetchVideoWithStatsForRouteId(
              '34236:$author:$dTag',
              fallbackRouteIds: [authorEventId],
            );

            expect(result?.id, equals(authorEventId));
          });

          test('holds the route to expectedAuthor in the cache, Funnelcake '
              'and the relay', () async {
            final mockLocalStorage = MockVideoLocalStorage();
            when(
              () => mockLocalStorage.getEventsByIds(any()),
            ).thenAnswer((_) async => []);
            when(
              () => mockLocalStorage.getEventsByDTag(authorEventId),
            ).thenAnswer((_) async => [squattingVideo]);
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
            when(
              () => mockFunnelcakeClient.getVideoEvent(authorEventId),
            ).thenAnswer((_) async => squattingVideo);
            _answerQueriesFrom(mockNostrClient, [squattingVideo]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              localStorage: mockLocalStorage,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            expect(
              await repo.fetchVideoWithStatsForRouteId(
                authorEventId,
                expectedAuthor: author,
              ),
              isNull,
            );
            verify(
              () => mockLocalStorage.getEventsByDTag(authorEventId),
            ).called(1);
            verify(
              () => mockFunnelcakeClient.getVideoEvent(authorEventId),
            ).called(1);
          });

          test('resolves the route by an upper-case expectedAuthor', () async {
            _answerQueriesFrom(mockNostrClient, [
              authorsRegularVideo,
            ]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo.fetchVideoWithStatsForRouteId(
              authorEventId,
              expectedAuthor: author.toUpperCase(),
            );

            expect(result?.id, equals(authorEventId));
          });

          test('skips a candidate that names a different author than '
              'expectedAuthor', () async {
            final authorsVideo = _createVideoEventWithDTag(
              id: authorEventId,
              pubkey: author,
              dTag: dTag,
              videoUrl: 'https://example.com/author.mp4',
              createdAt: 1739350000,
            );
            _answerQueriesFrom(mockNostrClient, [
              authorsVideo,
              otherAuthorsVideo,
            ]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            expect(
              await repo.fetchVideoWithStatsForRouteId(
                '34236:$otherAuthor:$dTag',
                expectedAuthor: author,
              ),
              isNull,
            );
          });

          test('ignores an expectedAuthor that is not a hex pubkey', () async {
            _answerQueriesFrom(mockNostrClient, [authorsRegularVideo]);
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repo.fetchVideoWithStatsForRouteId(
              authorEventId,
              expectedAuthor: 'npub1notahexpubkey',
            );

            expect(result?.id, equals(authorEventId));
          });
        });
      });

      test(
        'resolves plain stable IDs from local storage before relay',
        () async {
          const eventId =
              'd695f6b60119d9521934a691347d9f78'
              'e8770b56da16bb255ee77ac112b4c1f6';
          const stableId = 'shared-video';
          final event = _createVideoEventWithDTag(
            id: eventId,
            pubkey: 'pubkey-1',
            dTag: stableId,
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1739350000,
          );
          final mockLocalStorage = MockVideoLocalStorage();

          when(
            () => mockLocalStorage.getEventsByDTag(stableId),
          ).thenAnswer((_) async => [event]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            localStorage: mockLocalStorage,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(stableId);

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          verify(() => mockLocalStorage.getEventsByDTag(stableId)).called(1);
          verifyNever(() => mockNostrClient.queryEvents(any()));
        },
      );

      test('raw addressable routes ignore same-d-tag local cache hits from a '
          'different author before falling back to relay', () async {
        const eventId =
            'd695f6b60119d9521934a691347d9f78'
            'e8770b56da16bb255ee77ac112b4c1f6';
        const wrongEventId =
            'e695f6b60119d9521934a691347d9f78'
            'e8770b56da16bb255ee77ac112b4c1f6';
        const author =
            '4bf0c63fcb93463407af97a5e5ee64fa'
            '883d107ef9e558472c4eb9aaaefa459d';
        const wrongAuthor =
            '5bf0c63fcb93463407af97a5e5ee64fa'
            '883d107ef9e558472c4eb9aaaefa459d';
        const dTag = 'cached-shared-dtag';
        const rawAddressableId = '34236:$author:$dTag';
        final wrongCachedEvent = _createVideoEventWithDTag(
          id: wrongEventId,
          pubkey: wrongAuthor,
          dTag: dTag,
          videoUrl: 'https://example.com/wrong.mp4',
          createdAt: 1739350000,
        );
        final relayEvent = _createVideoEventWithDTag(
          id: eventId,
          pubkey: author,
          dTag: dTag,
          videoUrl: 'https://example.com/correct.mp4',
          createdAt: 1739350100,
        );
        final mockLocalStorage = MockVideoLocalStorage();

        when(
          () => mockLocalStorage.getEventsByDTag(dTag),
        ).thenAnswer((_) async => [wrongCachedEvent]);
        when(
          () => mockNostrClient.queryEvents(any()),
        ).thenAnswer((_) async => [relayEvent]);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          localStorage: mockLocalStorage,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.fetchVideoWithStatsForRouteId(
          rawAddressableId,
        );

        expect(result, isNotNull);
        expect(result!.id, equals(eventId));
        expect(result.pubkey, equals(author));
        verify(() => mockLocalStorage.getEventsByDTag(dTag)).called(1);

        final captured =
            verify(
                  () => mockNostrClient.queryEvents(captureAny()),
                ).captured.single
                as List<Filter>;
        expect(captured.single.authors, equals([author]));
        expect(captured.single.d, equals([dTag]));
      });

      test(
        'falls back to relay lookup for stable IDs missing from local cache',
        () async {
          const eventId =
              'f695f6b60119d9521934a691347d9f78'
              'e8770b56da16bb255ee77ac112b4c1f6';
          const stableId = 'relay-only-video';
          final event = _createVideoEventWithDTag(
            id: eventId,
            pubkey: 'pubkey-2',
            dTag: stableId,
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1739350100,
          );
          final mockLocalStorage = MockVideoLocalStorage();

          when(
            () => mockLocalStorage.getEventsByDTag(stableId),
          ).thenAnswer((_) async => const []);
          when(
            () => mockNostrClient.queryEvents(any()),
          ).thenAnswer((_) async => [event]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            localStorage: mockLocalStorage,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.fetchVideoWithStatsForRouteId(stableId);

          expect(result, isNotNull);
          expect(result!.id, equals(eventId));
          verify(() => mockLocalStorage.getEventsByDTag(stableId)).called(1);

          final captured =
              verify(
                    () => mockNostrClient.queryEvents(captureAny()),
                  ).captured.single
                  as List<Filter>;
          expect(captured, hasLength(1));
          expect(captured.single.d, equals([stableId]));
          expect(
            captured.single.kinds,
            equals(NIP71VideoKinds.getAllAcceptableVideoKinds()),
          );
        },
      );
    });

    group('getVideoStatsByIds', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;
      late VideosRepository repo;

      String idFor(int index) => index.toRadixString(16).padLeft(64, '0');

      VideoStats rowFor(String id) => VideoStats.fromJson({
        'id': id,
        'pubkey': 'c' * 64,
        'created_at': 1458771798,
        'kind': 34236,
        'd_tag': id,
        'verified_archive': true,
        'archive_provenance_available': true,
      });

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );
      });

      test('splits the ids into requests the server accepts', () async {
        final ids = List.generate(150, idFor);
        when(() => mockFunnelcakeClient.getVideosByIds(any())).thenAnswer(
          (invocation) async => [
            for (final id in invocation.positionalArguments.single as List)
              rowFor(id as String),
          ],
        );

        final rows = await repo.getVideoStatsByIds(ids);

        expect(rows!.keys, unorderedEquals(ids));
        final batches = verify(
          () => mockFunnelcakeClient.getVideosByIds(captureAny()),
        ).captured.cast<List<String>>();
        expect(batches.map((batch) => batch.length), [100, 50]);
      });

      test('leaves out ids the server has no row for', () async {
        when(
          () => mockFunnelcakeClient.getVideosByIds(any()),
        ).thenAnswer((_) async => [rowFor(idFor(1))]);
        when(
          () => mockFunnelcakeClient.getVideoStats(idFor(2)),
        ).thenAnswer((_) async => null);

        final rows = await repo.getVideoStatsByIds([idFor(1), idFor(2)]);

        expect(rows!.keys, [idFor(1)]);
      });

      test('checks omitted bulk rows through exact-event stats', () async {
        final omitted = rowFor(idFor(2));
        when(
          () => mockFunnelcakeClient.getVideosByIds(any()),
        ).thenAnswer((_) async => [rowFor(idFor(1))]);
        when(
          () => mockFunnelcakeClient.getVideoStats(idFor(2)),
        ).thenAnswer((_) async => omitted);

        final rows = await repo.getVideoStatsByIds([idFor(1), idFor(2)]);

        expect(rows![idFor(2)], same(omitted));
        expect(rows[idFor(2)]!.isVerifiedArchive, isTrue);
        verify(
          () => mockFunnelcakeClient.getVideoStats(idFor(2)),
        ).called(1);
        verifyNever(() => mockFunnelcakeClient.getVideoStats(idFor(1)));
      });

      test('propagates an omitted row stats lookup failure', () async {
        const failure = FunnelcakeException('stats unavailable');
        when(
          () => mockFunnelcakeClient.getVideosByIds(any()),
        ).thenAnswer((_) async => []);
        when(
          () => mockFunnelcakeClient.getVideoStats(idFor(1)),
        ).thenThrow(failure);

        await expectLater(
          repo.getVideoStatsByIds([idFor(1)]),
          throwsA(same(failure)),
        );
      });

      test('asks nothing for no ids', () async {
        expect(await repo.getVideoStatsByIds(const []), isEmpty);
        verifyNever(() => mockFunnelcakeClient.getVideosByIds(any()));
      });

      test('returns null when the API is unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        expect(await repo.getVideoStatsByIds([idFor(1)]), isNull);
        verifyNever(() => mockFunnelcakeClient.getVideosByIds(any()));
      });
    });

    group('getBulkVideoStats', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns BulkVideoStatsResponse on success', () async {
        const testResponse = BulkVideoStatsResponse(
          stats: {
            'event-1': BulkVideoStatsEntry(
              eventId: 'event-1',
              reactions: 10,
              comments: 5,
              reposts: 2,
            ),
          },
        );

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getBulkVideoStats(['event-1']),
        ).thenAnswer((_) async => testResponse);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getBulkVideoStats(['event-1']);

        expect(result, isNotNull);
        expect(result!.stats, hasLength(1));
      });

      test('returns null when API unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getBulkVideoStats(['event-1']);

        expect(result, isNull);
      });

      test('returns null when API client is null', () async {
        final result = await repository.getBulkVideoStats(['event-1']);

        expect(result, isNull);
      });

      test('propagates FunnelcakeException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getBulkVideoStats(any()),
        ).thenThrow(const FunnelcakeException('error'));

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repo.getBulkVideoStats(['event-1']),
          throwsA(isA<FunnelcakeException>()),
        );
      });
    });

    group('getVideoDiscoveryPage', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
      });

      test(
        'continues recommendations from an opaque cursor with viewer hints',
        () async {
          final recommended = _createVideoStats(
            id: 'discovery-page-2-video',
            pubkey: 'recommended-pubkey',
            dTag: 'recommended-dtag',
            videoUrl: 'https://example.com/discovery-page-2.mp4',
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              cursor: any(named: 'cursor'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer(
            (_) async => RecommendationsResponse(
              videos: [recommended],
              source: 'personalized',
              nextCursor: 'discovery-page-3',
              hasMore: true,
            ),
          );

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.getVideoDiscoveryPage(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: 'discovery-page-2',
            preferredLanguages: const ['es'],
            viewerCountry: 'MX',
          );

          expect(result.videos.single.id, equals('discovery-page-2-video'));
          expect(result.paginationCursor, equals('discovery-page-3'));
          expect(result.hasMore, isTrue);
          verify(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: 'user-pubkey',
              limit: 10,
              cursor: 'discovery-page-2',
              preferredLanguages: const ['es'],
              viewerCountry: 'MX',
            ),
          ).called(1);
        },
      );

      test(
        'starts chronological fallback at the head after an archive-only page',
        () async {
          const nextVideoTimestamp = 1700000050;
          final secondPopular = _createVideoStats(
            id: 'popular-continuation-2',
            pubkey: 'popular-pubkey-2',
            dTag: 'popular-dtag-2',
            videoUrl: 'https://example.com/popular-2.mp4',
            createdAt: nextVideoTimestamp,
          );
          final classic = _createVideoStats(
            id: 'popular-archive',
            pubkey: 'archive-pubkey',
            dTag: 'archive-dtag',
            videoUrl: 'https://example.com/archive.mp4',
            createdAt: 1400000000,
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final before = invocation.namedArguments[#before] as int?;
            if (before == null) return [classic];
            return before > nextVideoTimestamp ? [secondPopular] : [];
          });
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );
          final firstPage = await repo.getVideoDiscoveryPage(
            userPubkey: null,
            limit: 10,
          );
          expect(firstPage.videos.single.id, 'popular-archive');
          expect(firstPage.paginationCursor, isNotNull);
          expect(firstPage.hasMore, isTrue);

          final secondPage = await repo.getVideoDiscoveryPage(
            userPubkey: null,
            limit: 10,
            cursor: firstPage.paginationCursor,
          );
          expect(secondPage.videos.single.id, 'popular-continuation-2');
          expect(secondPage.paginationCursor, isNotNull);
          expect(secondPage.hasMore, isTrue);
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: 10,
            ),
          ).called(1);
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: 10,
              before: any(
                named: 'before',
                that: allOf(isNotNull, greaterThan(nextVideoTimestamp)),
              ),
            ),
          ).called(1);
          verifyNever(
            () => mockFunnelcakeClient.getRecommendations(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              cursor: any(named: 'cursor'),
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          );
        },
      );
    });

    group('getRecommendedVideos', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
      });

      test('returns home feed result from recommendations endpoint', () async {
        final recommended = _createVideoStats(
          id: 'recommended-video',
          pubkey: 'recommended-pubkey',
          dTag: 'recommended-dtag',
          videoUrl: 'https://example.com/recommended.mp4',
        );
        when(
          () => mockFunnelcakeClient.getRecommendations(
            seed: any(named: 'seed'),
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            fallback: any(named: 'fallback'),
            category: any(named: 'category'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer(
          (_) async => RecommendationsResponse(
            videos: [recommended],
            source: 'personalized',
            rawBody: '{"videos":[{"id":"recommended-video"}]}',
          ),
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
          limit: 10,
        );

        expect(result.videos, hasLength(1));
        expect(result.videos.single.id, equals('recommended-video'));
        expect(result.videoListSources, isEmpty);
        expect(result.listOnlyVideoIds, isEmpty);
        verify(
          () => mockFunnelcakeClient.getRecommendations(
            seed: any(named: 'seed'),
            pubkey: 'user-pubkey',
            limit: 10,
          ),
        ).called(1);
      });

      group('a first page read while the same read is in flight', () {
        late Completer<RecommendationsResponse> firstPage;
        late List<String?> requestedSeeds;
        late VideosRepository repo;

        setUp(() {
          firstPage = Completer<RecommendationsResponse>();
          requestedSeeds = [];
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((invocation) {
            requestedSeeds.add(invocation.namedArguments[#seed] as String?);
            return firstPage.future;
          });
          repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );
        });

        RecommendationsResponse page() => RecommendationsResponse(
          videos: [
            _createVideoStats(
              id: 'first-page-video',
              pubkey: 'recommended-pubkey',
              dTag: 'first-page-dtag',
              videoUrl: 'https://example.com/first-page.mp4',
            ),
          ],
          source: 'personalized',
          nextCursor: 'server-cursor-2',
          hasMore: true,
        );

        test('joins it instead of sending the request again', () async {
          final startup = repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            revalidate: true,
          );
          final loadMore = repo.getRecommendedVideos(userPubkey: 'user-pubkey');
          await pumpEventQueue();
          firstPage.complete(page());

          final results = await Future.wait([startup, loadMore]);

          expect(requestedSeeds, hasLength(1));
          for (final result in results) {
            expect(result.videos.single.id, 'first-page-video');
            expect(result.paginationCursor, 'server-cursor-2');
          }
        });

        test('still sends a refresh, which reshuffles the session', () async {
          final startup = repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            revalidate: true,
          );
          final refresh = repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            skipCache: true,
          );
          await pumpEventQueue();
          firstPage.complete(page());
          await Future.wait([startup, refresh]);

          expect(requestedSeeds, hasLength(2));
          expect(requestedSeeds.first, isNot(requestedSeeds.last));
        });
      });

      test(
        'keeps For You paginated after first-page timeout and recovers '
        'recommendations with its own seed after another feed loads',
        () async {
          final popular = _createVideoStats(
            id: 'popular-after-timeout',
            pubkey: 'popular-pubkey',
            dTag: 'popular-dtag',
            videoUrl: 'https://example.com/popular.mp4',
            createdAt: 1700000200,
          );
          final recovered = _createVideoStats(
            id: 'recovered-recommended',
            pubkey: 'recommended-pubkey',
            dTag: 'recommended-dtag',
            videoUrl: 'https://example.com/recovered.mp4',
          );
          final discovery = _createVideoStats(
            id: 'separate-discovery-video',
            pubkey: 'discovery-pubkey',
            dTag: 'discovery-dtag',
            videoUrl: 'https://example.com/discovery.mp4',
          );

          var recommendationCalls = 0;
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((invocation) async {
            recommendationCalls++;
            if (recommendationCalls == 1) {
              throw const FunnelcakeTimeoutException(
                'https://api.divine.video/api/users/user-pubkey/recommendations',
              );
            }
            expect(invocation.namedArguments[#cursor], isNull);
            expect(
              invocation.namedArguments[#seedVideoId],
              'popular-after-timeout',
            );
            return RecommendationsResponse(
              videos: [recovered],
              source: 'personalized',
              nextCursor: 'server-cursor-2',
              hasMore: true,
            );
          });
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [popular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final fallbackPage = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          expect(fallbackPage.videos.single.id, 'popular-after-timeout');
          expect(fallbackPage.hasMore, isTrue);
          expect(fallbackPage.paginationCursor, isNotNull);

          when(
            () => mockFunnelcakeClient.getWatchingVideos(limit: 5),
          ).thenAnswer((_) async => [discovery]);
          final discoveryPage = await repo.getVideoDiscoveryPage(
            userPubkey: null,
            limit: 5,
          );
          expect(discoveryPage.videos.single.id, 'separate-discovery-video');

          final recoveredPage = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: fallbackPage.paginationCursor,
          );
          expect(recoveredPage.videos.single.id, 'recovered-recommended');
          expect(recoveredPage.paginationCursor, 'server-cursor-2');
          expect(recoveredPage.hasMore, isTrue);
        },
      );

      test(
        'continues paging popular fallback when recommendations retry still '
        'times out',
        () async {
          const thirdTimestamp = 1700000299;
          final firstPopular = _createVideoStats(
            id: 'popular-page-1',
            pubkey: 'popular-pubkey-1',
            dTag: 'popular-dtag-1',
            videoUrl: 'https://example.com/popular-1.mp4',
            createdAt: 1700000500,
          );
          final secondPopular = _createVideoStats(
            id: 'popular-page-2',
            pubkey: 'popular-pubkey-2',
            dTag: 'popular-dtag-2',
            videoUrl: 'https://example.com/popular-2.mp4',
            createdAt: 1700000300,
          );
          final thirdPopular = _createVideoStats(
            id: 'popular-page-3',
            pubkey: 'popular-pubkey-3',
            dTag: 'popular-dtag-3',
            videoUrl: 'https://example.com/popular-3.mp4',
            createdAt: thirdTimestamp,
          );

          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenThrow(
            const FunnelcakeTimeoutException(
              'https://api.divine.video/api/users/user-pubkey/recommendations',
            ),
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final before = invocation.namedArguments[#before] as int?;
            if (before == null) return [firstPopular];
            if (before > 1700000300) return [secondPopular];
            return before > thirdTimestamp ? [thirdPopular] : [];
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final page1 = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          expect(page1.videos.single.id, 'popular-page-1');
          expect(page1.hasMore, isTrue);
          expect(page1.paginationCursor, isNotNull);

          final page2 = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: page1.paginationCursor,
          );
          expect(page2.videos.single.id, 'popular-page-2');
          expect(page2.hasMore, isTrue);
          expect(page2.paginationCursor, isNotNull);
          expect(page2.paginationCursor, isNot(page1.paginationCursor));
          final page3 = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: page2.paginationCursor,
          );
          expect(page3.videos.single.id, 'popular-page-3');
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: 10,
              before: any(
                named: 'before',
                that: allOf(isNotNull, greaterThan(1700000500)),
              ),
            ),
          ).called(1);
        },
      );

      test(
        'decrements fallback cursor when popular page timestamp does not '
        'advance',
        () async {
          final newerThanCursor = _createVideoStats(
            id: 'popular-newer-than-cursor',
            pubkey: 'popular-pubkey',
            dTag: 'popular-dtag',
            videoUrl: 'https://example.com/popular-newer.mp4',
            createdAt: 1700000600,
          );

          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenThrow(
            const FunnelcakeTimeoutException(
              'https://api.divine.video/api/users/user-pubkey/recommendations',
            ),
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [newerThanCursor]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final page = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: 'recommended-fallback:1700000500',
          );
          expect(page.videos.single.id, 'popular-newer-than-cursor');
          expect(
            page.paginationCursor,
            'recommended-fallback:1700000499:popular-newer-than-cursor',
          );
          expect(page.hasMore, isTrue);
        },
      );

      test(
        'walks fallback popular pages past seen-only batches up to '
        'maxSeenOnlyFeedPages',
        () async {
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenThrow(
            const FunnelcakeTimeoutException(
              'https://api.divine.video/api/users/user-pubkey/recommendations',
            ),
          );

          var watchingCalls = 0;
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async {
            watchingCalls++;
            return [
              _createVideoStats(
                id: 'seen-popular-$watchingCalls',
                pubkey: 'popular-pubkey-$watchingCalls',
                dTag: 'popular-dtag-$watchingCalls',
                videoUrl: 'https://example.com/seen-$watchingCalls.mp4',
                createdAt: 1700001000 - watchingCalls * 100,
              ),
            ];
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                  id.startsWith('seen-popular-'),
            ),
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          expect(watchingCalls, equals(maxSeenOnlyFeedPages));
          expect(result.videos, isEmpty);
          expect(result.hasMore, isTrue);
          expect(result.paginationCursor, startsWith('recommended-fallback:'));
        },
      );

      group('the popular fallback', () {
        final blockedVideo = _createVideoStats(
          id: 'blocked-video',
          pubkey: 'blocked-pubkey',
          dTag: 'blocked-dtag',
          videoUrl: 'https://example.com/blocked.mp4',
          createdAt: 1700000500,
        );
        final otherVideo = _createVideoStats(
          id: 'other-video',
          pubkey: 'other-pubkey',
          dTag: 'other-dtag',
          videoUrl: 'https://example.com/other.mp4',
          createdAt: 1700000400,
        );
        final noneSeen = SeenVideoLookup(
          wasSeenRecently: (id, {within = const Duration(hours: 24)}) => false,
        );

        setUp(() {
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenThrow(
            const FunnelcakeTimeoutException(
              'https://api.divine.video/api/users/user-pubkey/recommendations',
            ),
          );
        });

        void answerFirstPageBlocked() {
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (invocation) async => invocation.namedArguments[#before] == null
                ? [blockedVideo]
                : [otherVideo],
          );
        }

        test('reads on past a first page all by blocked authors', () async {
          answerFirstPageBlocked();
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: {'blocked-pubkey'}.contains,
            seenVideoLookup: noneSeen,
          );

          final page = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(page.videos.map((v) => v.id), equals(['other-video']));
          expect(page.hasMore, isTrue);
        });

        test(
          'reads on past an all-blocked page without a seen filter',
          () async {
            answerFirstPageBlocked();
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
              blockFilter: {'blocked-pubkey'}.contains,
            );

            final page = await repo.getRecommendedVideos(
              userPubkey: 'user-pubkey',
              limit: 10,
            );

            expect(page.videos.map((v) => v.id), equals(['other-video']));
            expect(page.hasMore, isTrue);
          },
        );

        test('reads on past an all-blocked first page read again', () async {
          answerFirstPageBlocked();
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
            blockFilter: {'blocked-pubkey'}.contains,
            seenVideoLookup: noneSeen,
          );

          await repo.getRecommendedVideos(userPubkey: 'user-pubkey', limit: 10);
          final again = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(again.videos.map((v) => v.id), equals(['other-video']));
          expect(again.hasMore, isTrue);
        });

        test('reads on past an all-blocked later page from its oldest '
            'video', () async {
          final firstVideo = _createVideoStats(
            id: 'first-video',
            pubkey: 'first-pubkey',
            dTag: 'first-dtag',
            videoUrl: 'https://example.com/first.mp4',
            createdAt: 1700000600,
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final before = invocation.namedArguments[#before] as int?;
            if (before == null) return [firstVideo];
            // Funnelcake's before bound is exclusive.
            return before > 1700000500 ? [blockedVideo] : [otherVideo];
          });
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: {'blocked-pubkey'}.contains,
            seenVideoLookup: noneSeen,
          );

          final first = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          final next = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: first.paginationCursor,
          );

          expect(first.videos.map((v) => v.id), equals(['first-video']));
          expect(next.videos.map((v) => v.id), equals(['other-video']));
          expect(next.hasMore, isTrue);
        });

        test('reads on past an all-blocked later page by its event time, not '
            'its publish date', () async {
          final firstVideo = _createVideoStats(
            id: 'first-video',
            pubkey: 'first-pubkey',
            dTag: 'first-dtag',
            videoUrl: 'https://example.com/first.mp4',
            createdAt: 1700000600,
          );
          // A classic Vine: published years before its event was created.
          final blockedClassic = _createVideoStats(
            id: 'blocked-classic',
            pubkey: 'blocked-pubkey',
            dTag: 'blocked-classic-dtag',
            videoUrl: 'https://example.com/blocked-classic.mp4',
            createdAt: 1700000500,
            eventCreatedAt: 1700000500,
            publishedAt: 1400000000,
          );
          final befores = <int?>[];
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final before = invocation.namedArguments[#before] as int?;
            befores.add(before);
            if (before == null) return [firstVideo];
            // Funnelcake bounds `before` on the event's created_at.
            if (before > 1700000500) return [blockedClassic];
            if (before > 1600000000) return [otherVideo];
            return [];
          });
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: {'blocked-pubkey'}.contains,
            seenVideoLookup: noneSeen,
          );

          final first = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          final next = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: first.paginationCursor,
          );

          expect(next.videos.map((v) => v.id), equals(['other-video']));
          expect(befores.last, equals(1700000500));
        });

        test('reads on past an all-blocked later page from the oldest of '
            'several videos', () async {
          final firstVideo = _createVideoStats(
            id: 'first-video',
            pubkey: 'first-pubkey',
            dTag: 'first-dtag',
            videoUrl: 'https://example.com/first.mp4',
            createdAt: 1700000600,
          );
          final olderBlocked = _createVideoStats(
            id: 'older-blocked',
            pubkey: 'blocked-pubkey',
            dTag: 'older-blocked-dtag',
            videoUrl: 'https://example.com/older-blocked.mp4',
            createdAt: 1700000450,
          );
          final befores = <int?>[];
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final before = invocation.namedArguments[#before] as int?;
            befores.add(before);
            if (before == null) return [firstVideo];
            // Newest first, and the before bound is exclusive.
            if (before > 1700000500) return [blockedVideo, olderBlocked];
            if (before > 1700000450) return [olderBlocked];
            return [otherVideo];
          });
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            blockFilter: {'blocked-pubkey'}.contains,
            seenVideoLookup: noneSeen,
          );

          final first = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          final next = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: first.paginationCursor,
          );

          expect(next.videos.map((v) => v.id), equals(['other-video']));
          // The emptied page moves on from its oldest video, not its newest.
          expect(befores.last, equals(1700000450));
          expect(befores, isNot(contains(1700000500)));
        });

        test(
          'reads on past an all-blocked page from a relay without search',
          () async {
            final blockedEvent = _createVideoEvent(
              id: 'blocked-event',
              pubkey: 'blocked-pubkey',
              videoUrl: 'https://example.com/blocked.mp4',
              createdAt: 1700000500,
            );
            final otherEvent = _createVideoEvent(
              id: 'other-event',
              pubkey: 'other-pubkey',
              videoUrl: 'https://example.com/other.mp4',
              createdAt: 1700000400,
            );
            when(
              () => mockNostrClient.queryEvents(
                any(),
                useCache: any(named: 'useCache'),
              ),
            ).thenAnswer((invocation) async {
              final filter =
                  (invocation.positionalArguments[0] as List<Filter>).single;
              // The relay does not support NIP-50 search.
              if (filter.search != null) return [];
              return filter.until == null ? [blockedEvent] : [otherEvent];
            });
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              blockFilter: {'blocked-pubkey'}.contains,
              seenVideoLookup: noneSeen,
            );

            final page = await repo.getRecommendedVideos(
              userPubkey: 'user-pubkey',
              limit: 10,
            );

            expect(page.videos.map((v) => v.id), equals(['other-event']));
            expect(page.hasMore, isTrue);
          },
        );

        test(
          'reads on past an all-blocked page from a relay with search',
          () async {
            final blockedEvent = _createVideoEvent(
              id: 'blocked-event',
              pubkey: 'blocked-pubkey',
              videoUrl: 'https://example.com/blocked.mp4',
              createdAt: 1700000500,
            );
            final otherEvent = _createVideoEvent(
              id: 'other-event',
              pubkey: 'other-pubkey',
              videoUrl: 'https://example.com/other.mp4',
              createdAt: 1700000400,
            );
            when(
              () => mockNostrClient.queryEvents(
                any(),
                useCache: any(named: 'useCache'),
              ),
            ).thenAnswer((invocation) async {
              final filter =
                  (invocation.positionalArguments[0] as List<Filter>).single;
              // Only the NIP-50 sorted query answers.
              if (filter.search == null) return [];
              return filter.until == null ? [blockedEvent] : [otherEvent];
            });
            final repo = VideosRepository(
              nostrClient: mockNostrClient,
              blockFilter: {'blocked-pubkey'}.contains,
              seenVideoLookup: noneSeen,
            );

            final page = await repo.getRecommendedVideos(
              userPubkey: 'user-pubkey',
              limit: 10,
            );

            expect(page.videos.map((v) => v.id), equals(['other-event']));
            expect(page.hasMore, isTrue);
          },
        );

        test('serves its first page from the session cache', () async {
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [otherVideo]);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
            seenVideoLookup: noneSeen,
          );

          await repo.getRecommendedVideos(userPubkey: 'user-pubkey', limit: 10);
          final again = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(again.videos.map((v) => v.id), equals(['other-video']));
          expect(again.hasMore, isTrue);
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(limit: 10),
          ).called(1);
        });

        test('keeps only its first page in the session cache', () async {
          final firstVideo = _createVideoStats(
            id: 'first-video',
            pubkey: 'first-pubkey',
            dTag: 'first-dtag',
            videoUrl: 'https://example.com/first.mp4',
            createdAt: 1700000600,
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (invocation) async => invocation.namedArguments[#before] == null
                ? [firstVideo]
                : [otherVideo],
          );
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
            seenVideoLookup: noneSeen,
          );

          final first = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: first.paginationCursor,
          );
          final again = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(again.videos.map((v) => v.id), equals(['first-video']));
        });
      });

      test(
        'attaches fallback continuation cursor when server marks '
        'recommendations page terminal',
        () async {
          final terminal = _createVideoStats(
            id: 'last-rec-video',
            pubkey: 'rec-pubkey',
            dTag: 'rec-dtag',
            videoUrl: 'https://example.com/last-rec.mp4',
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer(
            (_) async => RecommendationsResponse(
              videos: [terminal],
              source: 'personalized',
            ),
          );

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          expect(result.videos.single.id, 'last-rec-video');
          expect(result.hasMore, isTrue);
          expect(result.paginationCursor, isNotNull);
        },
      );

      test(
        'pages popular instead of replaying a terminal recommendations page '
        'on fallback continuation',
        () async {
          final terminal = _createVideoStats(
            id: 'terminal-rec-video',
            pubkey: 'rec-pubkey',
            dTag: 'rec-dtag',
            videoUrl: 'https://example.com/terminal-rec.mp4',
          );
          final firstPopular = _createVideoStats(
            id: 'popular-page-1',
            pubkey: 'popular-pubkey-1',
            dTag: 'popular-dtag-1',
            videoUrl: 'https://example.com/popular-1.mp4',
            createdAt: 1700000500,
          );
          final secondPopular = _createVideoStats(
            id: 'popular-page-2',
            pubkey: 'popular-pubkey-2',
            dTag: 'popular-dtag-2',
            videoUrl: 'https://example.com/popular-2.mp4',
            createdAt: 1700000300,
          );

          var recommendationCalls = 0;
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((_) async {
            recommendationCalls++;
            return RecommendationsResponse(
              videos: [terminal],
              source: 'personalized',
            );
          });
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final before = invocation.namedArguments[#before] as int?;
            return before == null ? [firstPopular] : [secondPopular];
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final page1 = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          expect(page1.videos.single.id, 'terminal-rec-video');
          expect(page1.hasMore, isTrue);
          expect(page1.paginationCursor, isNotNull);

          final page2 = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: page1.paginationCursor,
          );
          expect(page2.videos.single.id, 'popular-page-1');
          expect(page2.hasMore, isTrue);
          expect(page2.paginationCursor, startsWith('recommended-popular:'));

          final page3 = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: page2.paginationCursor,
          );
          expect(page3.videos.single.id, 'popular-page-2');
          expect(page3.hasMore, isTrue);
          expect(page3.paginationCursor, 'recommended-popular:1700000300');

          expect(recommendationCalls, equals(1));
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: 10,
              before: any(
                named: 'before',
                that: allOf(isNotNull, greaterThan(1700000500)),
              ),
            ),
          ).called(1);
        },
      );

      test(
        'serves a recovered terminal recommendation before resuming popular',
        () async {
          const fallbackCursor = 'recommended-fallback:1700000499';
          final recovered = _createVideoStats(
            id: 'terminal-recovery',
            pubkey: 'rec-author',
            dTag: 'recovered',
            videoUrl: 'https://example.com/recovered.mp4',
          );
          final popular = _createVideoStats(
            id: 'older-popular',
            pubkey: 'popular-author',
            dTag: 'popular',
            videoUrl: 'https://example.com/popular.mp4',
            createdAt: 1700000300,
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              pubkey: 'user-pubkey',
              limit: 25,
              seed: any(named: 'seed'),
            ),
          ).thenAnswer(
            (_) async => RecommendationsResponse(
              videos: [recovered],
              source: 'personalized',
            ),
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: 25,
              before: 1700000499,
            ),
          ).thenAnswer((_) async => [popular]);
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final resumed = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            cursor: fallbackCursor,
          );
          final afterRecovery = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            cursor: resumed.paginationCursor,
          );

          expect(resumed.videos.single.id, 'terminal-recovery');
          expect(resumed.hasMore, isTrue);
          expect(afterRecovery.videos.single.id, 'older-popular');
          verify(
            () => mockFunnelcakeClient.getRecommendations(
              pubkey: 'user-pubkey',
              limit: 25,
              seed: any(named: 'seed'),
            ),
          ).called(1);
        },
      );

      test(
        'does not restart an exhausted multi-page recommendation session',
        () async {
          final first = _createVideoStats(
            id: 'first-recommendation',
            pubkey: 'rec-author',
            dTag: 'first',
            videoUrl: 'https://example.com/first.mp4',
          );
          final last = _createVideoStats(
            id: 'last-recommendation',
            pubkey: 'rec-author',
            dTag: 'last',
            videoUrl: 'https://example.com/last.mp4',
          );
          final popular = _createVideoStats(
            id: 'popular-continuation',
            pubkey: 'popular-author',
            dTag: 'popular',
            videoUrl: 'https://example.com/popular.mp4',
            createdAt: 1700000500,
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              pubkey: 'user-pubkey',
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
            ),
          ).thenAnswer((invocation) async {
            if (invocation.namedArguments[#cursor] == null) {
              return RecommendationsResponse(
                videos: [first],
                source: 'personalized',
                hasMore: true,
                nextCursor: 'last-page',
              );
            }
            return RecommendationsResponse(
              videos: [last],
              source: 'personalized',
            );
          });
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            return invocation.namedArguments[#before] == null ? [popular] : [];
          });
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final firstPage = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
          );
          final lastPage = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            cursor: firstPage.paginationCursor,
          );
          final fallback = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            cursor: lastPage.paginationCursor,
          );
          final afterFallback = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            cursor: fallback.paginationCursor,
          );

          expect(firstPage.videos.single.id, 'first-recommendation');
          expect(lastPage.videos.single.id, 'last-recommendation');
          expect(fallback.videos.single.id, 'popular-continuation');
          expect(afterFallback.videos, isEmpty);
          expect(afterFallback.hasMore, isFalse);
          verify(
            () => mockFunnelcakeClient.getRecommendations(
              pubkey: 'user-pubkey',
              limit: any(named: 'limit'),
              seed: any(named: 'seed'),
            ),
          ).called(1);
        },
      );

      test(
        'recovers via popular fallback when server rejects cursor with 400',
        () async {
          final popular = _createVideoStats(
            id: 'popular-after-400',
            pubkey: 'popular-pubkey',
            dTag: 'popular-dtag',
            videoUrl: 'https://example.com/popular-400.mp4',
            createdAt: 1700000600,
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenThrow(
            const FunnelcakeApiException(
              message: 'Invalid cursor',
              statusCode: 400,
              url:
                  'https://api.divine.video/api/users/user-pubkey/recommendations',
            ),
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [popular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: 'stale-cursor',
          );
          expect(result.videos.single.id, 'popular-after-400');
          expect(result.hasMore, isTrue);
          expect(result.paginationCursor, isNotNull);
        },
      );

      test(
        'falls back to popular and stays in popular pagination when a later '
        'recommendations page fails after page one succeeded',
        () async {
          final pageOneRec = _createVideoStats(
            id: 'recommended-page-1',
            pubkey: 'rec-pubkey-1',
            dTag: 'rec-dtag-1',
            videoUrl: 'https://example.com/rec-1.mp4',
            createdAt: 1700000700,
          );
          final firstPopular = _createVideoStats(
            id: 'popular-after-paginated-timeout',
            pubkey: 'popular-pubkey-1',
            dTag: 'popular-dtag-1',
            videoUrl: 'https://example.com/popular-1.mp4',
            createdAt: 1700000500,
          );
          final secondPopular = _createVideoStats(
            id: 'popular-after-paginated-next',
            pubkey: 'popular-pubkey-2',
            dTag: 'popular-dtag-2',
            videoUrl: 'https://example.com/popular-2.mp4',
            createdAt: 1700000300,
          );

          final requestedCursors = <String?>[];
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            requestedCursors.add(cursor);
            if (cursor == null) {
              return RecommendationsResponse(
                videos: [pageOneRec],
                source: 'personalized',
                hasMore: true,
                nextCursor: 'server-cursor-page-2',
              );
            }
            throw const FunnelcakeTimeoutException(
              'https://api.divine.video/api/users/user-pubkey/recommendations',
            );
          });
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((invocation) async {
            final before = invocation.namedArguments[#before] as int?;
            return before == null ? [firstPopular] : [secondPopular];
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final pageOne = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          expect(pageOne.videos.single.id, equals('recommended-page-1'));
          expect(pageOne.paginationCursor, equals('server-cursor-page-2'));

          final fallbackPage = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: pageOne.paginationCursor,
          );
          expect(
            fallbackPage.videos.single.id,
            equals('popular-after-paginated-timeout'),
          );
          expect(fallbackPage.hasMore, isTrue);
          expect(
            fallbackPage.paginationCursor,
            startsWith('recommended-popular:'),
          );

          final nextPage = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: fallbackPage.paginationCursor,
          );
          expect(
            nextPage.videos.single.id,
            equals('popular-after-paginated-next'),
          );
          expect(nextPage.hasMore, isTrue);
          expect(
            nextPage.paginationCursor,
            startsWith('recommended-popular:'),
          );
          expect(
            nextPage.paginationCursor,
            isNot(fallbackPage.paginationCursor),
          );
          // Must not restart page 1 recommendations after mid-session failure.
          expect(requestedCursors, equals([null, 'server-cursor-page-2']));
        },
      );

      test(
        'falls back to popular and stays in popular pagination on paginated '
        'HTTP 500',
        () async {
          final firstPopular = _createVideoStats(
            id: 'popular-after-paginated-500',
            pubkey: 'popular-pubkey-1',
            dTag: 'popular-dtag-1',
            videoUrl: 'https://example.com/popular-1.mp4',
            createdAt: 1700000500,
          );

          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenThrow(
            const FunnelcakeApiException(
              message: 'Failed to fetch recommendations',
              statusCode: 500,
              url:
                  'https://api.divine.video/api/users/user-pubkey/recommendations',
            ),
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [firstPopular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final fallbackPage = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: 'server-cursor-deep',
          );
          expect(
            fallbackPage.videos.single.id,
            equals('popular-after-paginated-500'),
          );
          expect(fallbackPage.hasMore, isTrue);
          expect(
            fallbackPage.paginationCursor,
            startsWith('recommended-popular:'),
          );
        },
      );

      test(
        'fetches popular again instead of serving the cached first page when '
        'a later recommendations page fails',
        () async {
          final cachedPopular = _createVideoStats(
            id: 'popular-cached-at-session-start',
            pubkey: 'popular-pubkey-1',
            dTag: 'popular-dtag-1',
            videoUrl: 'https://example.com/popular-cached.mp4',
            createdAt: 1700000500,
          );
          final freshPopular = _createVideoStats(
            id: 'popular-fresh-after-paginated-failure',
            pubkey: 'popular-pubkey-2',
            dTag: 'popular-dtag-2',
            videoUrl: 'https://example.com/popular-fresh.mp4',
            createdAt: 1700000600,
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenThrow(
            const FunnelcakeTimeoutException(
              'https://api.divine.video/api/users/user-pubkey/recommendations',
            ),
          );
          var watchingCalls = 0;
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async {
            watchingCalls++;
            return watchingCalls == 1 ? [cachedPopular] : [freshPopular];
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
          );

          // A failed first page falls back to popular and caches that page.
          final firstPage = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          expect(
            firstPage.videos.single.id,
            equals('popular-cached-at-session-start'),
          );

          final fallbackPage = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: 'server-cursor-deep',
          );

          expect(
            fallbackPage.videos.single.id,
            equals('popular-fresh-after-paginated-failure'),
          );
          expect(watchingCalls, equals(2));
        },
      );

      test(
        'rethrows a paginated recommendations failure when popular fallback '
        'also returns no videos',
        () async {
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              seedVideoId: any(named: 'seedVideoId'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenThrow(
            const FunnelcakeTimeoutException(
              'https://api.divine.video/api/users/user-pubkey/recommendations',
            ),
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenThrow(
            const FunnelcakeTimeoutException(
              'https://api.divine.video/api/v2/videos?sort=watching',
            ),
          );
          when(
            () => mockNostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => const []);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          await expectLater(
            repo.getRecommendedVideos(
              userPubkey: 'user-pubkey',
              limit: 10,
              cursor: 'server-cursor-deep',
            ),
            throwsA(isA<FunnelcakeTimeoutException>()),
          );
        },
      );

      test(
        'drops recommendations the viewer has seen',
        () async {
          final recentlySeen = _createVideoStats(
            id: 'recently-seen-video',
            pubkey: 'recently-seen-pubkey',
            dTag: 'recently-seen-dtag',
            videoUrl: 'https://example.com/recently-seen.mp4',
          );
          final unseen = _createVideoStats(
            id: 'unseen-video',
            pubkey: 'unseen-pubkey',
            dTag: 'unseen-dtag',
            videoUrl: 'https://example.com/unseen.mp4',
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer(
            (_) async => RecommendationsResponse(
              videos: [recentlySeen, unseen],
              source: 'personalized',
            ),
          );

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently:
                  (videoId, {within = const Duration(hours: 24)}) =>
                      videoId == 'recently-seen-video',
            ),
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(result.videos.map((video) => video.id), ['unseen-video']);
        },
      );

      test(
        'falls back to unseen popular videos when every recommendation was '
        'seen',
        () async {
          final firstSeen = _createVideoStats(
            id: 'first-seen-video',
            pubkey: 'first-seen-pubkey',
            dTag: 'first-seen-dtag',
            videoUrl: 'https://example.com/first-seen.mp4',
          );
          final secondSeen = _createVideoStats(
            id: 'second-seen-video',
            pubkey: 'second-seen-pubkey',
            dTag: 'second-seen-dtag',
            videoUrl: 'https://example.com/second-seen.mp4',
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer(
            (_) async => RecommendationsResponse(
              videos: [firstSeen, secondSeen],
              source: 'personalized',
            ),
          );

          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => [
              firstSeen,
              _createVideoStats(
                id: 'unseen-popular-video',
                pubkey: 'unseen-popular-pubkey',
                dTag: 'unseen-popular-dtag',
                videoUrl: 'https://example.com/unseen-popular.mp4',
              ),
            ],
          );

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                  id != 'unseen-popular-video',
            ),
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(result.videos.map((video) => video.id), [
            'unseen-popular-video',
          ]);
        },
      );

      test(
        'waits for seen lookup initialization before dropping seen videos',
        () async {
          final recentlySeen = _createVideoStats(
            id: 'recently-seen-video',
            pubkey: 'recently-seen-pubkey',
            dTag: 'recently-seen-dtag',
            videoUrl: 'https://example.com/recently-seen.mp4',
          );
          final unseen = _createVideoStats(
            id: 'unseen-video',
            pubkey: 'unseen-pubkey',
            dTag: 'unseen-dtag',
            videoUrl: 'https://example.com/unseen.mp4',
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer(
            (_) async => RecommendationsResponse(
              videos: [recentlySeen, unseen],
              source: 'personalized',
            ),
          );

          final initializeCompleter = Completer<void>();
          var initialized = false;
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            seenVideoLookup: SeenVideoLookup(
              initialize: () => initializeCompleter.future,
              wasSeenRecently:
                  (videoId, {within = const Duration(hours: 24)}) =>
                      initialized && videoId == 'recently-seen-video',
            ),
          );

          var completed = false;
          final resultFuture = repo
              .getRecommendedVideos(userPubkey: 'user-pubkey', limit: 10)
              .then((result) {
                completed = true;
                return result;
              });

          await pumpEventQueue();
          expect(completed, isFalse);

          initialized = true;
          initializeCompleter.complete();
          final result = await resultFuture;

          expect(result.videos.map((video) => video.id), ['unseen-video']);
        },
      );

      test(
        'fetches deeper recommendation pages when the first page is all seen',
        () async {
          final firstSeen = _createVideoStats(
            id: 'first-seen-video',
            pubkey: 'first-seen-pubkey',
            dTag: 'first-seen-dtag',
            videoUrl: 'https://example.com/first-seen.mp4',
          );
          final secondSeen = _createVideoStats(
            id: 'second-seen-video',
            pubkey: 'second-seen-pubkey',
            dTag: 'second-seen-dtag',
            videoUrl: 'https://example.com/second-seen.mp4',
          );
          final deeperUnseen = _createVideoStats(
            id: 'deeper-unseen-video',
            pubkey: 'deeper-unseen-pubkey',
            dTag: 'deeper-unseen-dtag',
            videoUrl: 'https://example.com/deeper-unseen.mp4',
          );
          final requestedCursors = <String?>[];
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            requestedCursors.add(cursor);
            if (cursor == null) {
              return RecommendationsResponse(
                videos: [firstSeen, secondSeen],
                source: 'personalized',
                nextCursor: 'page-2',
                hasMore: true,
              );
            }
            expect(cursor, equals('page-2'));
            return RecommendationsResponse(
              videos: [deeperUnseen],
              source: 'personalized',
              nextCursor: 'page-3',
              hasMore: true,
            );
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently:
                  (videoId, {within = const Duration(hours: 24)}) =>
                      videoId != 'deeper-unseen-video',
            ),
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 2,
          );

          expect(result.videos.map((video) => video.id), [
            'deeper-unseen-video',
          ]);
          expect(result.paginationCursor, equals('page-3'));
          expect(result.hasMore, isTrue);
          expect(result.recommendationPageCount, 2);
          expect(requestedCursors, [null, 'page-2']);
        },
      );

      test(
        'drops seen videos from cursor pages while preserving pagination '
        'metadata',
        () async {
          final requestedCursors = <String?>[];
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            requestedCursors.add(cursor);
            return RecommendationsResponse(
              videos: [
                _createVideoStats(
                  id: 'recently-seen-$cursor',
                  pubkey: 'recently-seen-pubkey-$cursor',
                  dTag: 'recently-seen-dtag-$cursor',
                  videoUrl: 'https://example.com/recently-seen-$cursor.mp4',
                ),
                _createVideoStats(
                  id: 'unseen-$cursor',
                  pubkey: 'unseen-pubkey-$cursor',
                  dTag: 'unseen-dtag-$cursor',
                  videoUrl: 'https://example.com/unseen-$cursor.mp4',
                ),
              ],
              source: 'personalized',
              nextCursor: 'next-$cursor',
              hasMore: true,
            );
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently:
                  (videoId, {within = const Duration(hours: 24)}) =>
                      videoId.startsWith('recently-seen-'),
            ),
          );

          // One unseen video is half of this page, so it is not read past.
          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            cursor: 'cursor-1',
            limit: 2,
          );

          expect(requestedCursors, ['cursor-1']);
          expect(result.paginationCursor, 'next-cursor-1');
          expect(result.hasMore, isTrue);
          expect(result.videos.map((video) => video.id), ['unseen-cursor-1']);
        },
      );

      test(
        'deduplicates videos sharing an addressable identity in one page',
        () async {
          const author = 'recommended-pubkey';
          const sharedDTag = 'shared-dtag';
          // Same kind:pubkey:d-tag republished with a fresh event id — the
          // server's emitted-id cursor dedupes by event id, so this slips
          // through and must be collapsed by feedDedupKey here.
          final first = _createVideoStats(
            id: 'first-event-id',
            pubkey: author,
            dTag: sharedDTag,
            videoUrl: 'https://example.com/first.mp4',
            createdAt: 1704067250,
          );
          final republished = _createVideoStats(
            id: 'republished-event-id',
            pubkey: author,
            dTag: sharedDTag,
            videoUrl: 'https://example.com/republished.mp4',
            createdAt: 1704067150,
          );
          final other = _createVideoStats(
            id: 'other-event-id',
            pubkey: 'other-pubkey',
            dTag: 'other-dtag',
            videoUrl: 'https://example.com/other.mp4',
            createdAt: 1704067100,
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer(
            (_) async => RecommendationsResponse(
              videos: [first, republished, other],
              source: 'personalized',
            ),
          );

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(result.videos, hasLength(2));
          expect(
            result.videos.map((v) => v.feedDedupKey).toSet(),
            hasLength(2),
            reason: 'no duplicate feedDedupKey survives',
          );
          expect(
            result.videos.where((v) => v.pubkey == author).length,
            1,
            reason: 'the republished addressable video collapses to one entry',
          );
        },
      );

      test('caches refreshed recommendations for feed remounts', () async {
        final requestedSeeds = <String?>[];
        var callCount = 0;
        when(
          () => mockFunnelcakeClient.getRecommendations(
            seed: any(named: 'seed'),
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            fallback: any(named: 'fallback'),
            category: any(named: 'category'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          requestedSeeds.add(invocation.namedArguments[#seed] as String?);
          callCount += 1;
          return RecommendationsResponse(
            videos: [
              _createVideoStats(
                id: 'recommended-video-$callCount',
                pubkey: 'recommended-pubkey-$callCount',
                dTag: 'recommended-dtag-$callCount',
                videoUrl: 'https://example.com/recommended-$callCount.mp4',
              ),
            ],
            source: 'personalized',
            nextCursor: 'cursor-$callCount',
            hasMore: true,
          );
        });

        final feedCache = InMemoryFeedCache();
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          inMemoryFeedCache: feedCache,
        );

        final refreshed = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
          skipCache: true,
        );
        final cachedAfterRefresh = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
        );
        final secondRefresh = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
          skipCache: true,
        );
        final cachedAfterSecondRefresh = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
        );

        expect(refreshed.videos.single.id, equals('recommended-video-1'));
        expect(
          cachedAfterRefresh.videos.single.id,
          equals('recommended-video-1'),
        );
        expect(secondRefresh.videos.single.id, equals('recommended-video-2'));
        expect(
          cachedAfterSecondRefresh.videos.single.id,
          equals('recommended-video-2'),
        );
        expect(cachedAfterSecondRefresh.paginationCursor, equals('cursor-2'));
        expect(cachedAfterSecondRefresh.hasMore, isTrue);
        expect(requestedSeeds, hasLength(2));
        expect(requestedSeeds.first, isNotNull);
        expect(requestedSeeds.first, isNotEmpty);
        expect(requestedSeeds.last, isNot(requestedSeeds.first));
        verify(
          () => mockFunnelcakeClient.getRecommendations(
            seed: any(named: 'seed'),
            pubkey: 'user-pubkey',
            limit: any(named: 'limit'),
          ),
        ).called(2);
      });

      // Session-start revalidation bypasses the cache read but must keep the
      // current recommendation session seed: drawing a new seed reshuffles
      // the session, which is reserved for explicit pull-to-refresh
      // (skipCache).
      test(
        'revalidate bypasses the cache but keeps the session seed',
        () async {
          final requestedSeeds = <String?>[];
          var callCount = 0;
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((invocation) async {
            requestedSeeds.add(invocation.namedArguments[#seed] as String?);
            callCount += 1;
            return RecommendationsResponse(
              videos: [
                _createVideoStats(
                  id: 'recommended-video-$callCount',
                  pubkey: 'recommended-pubkey-$callCount',
                  dTag: 'recommended-dtag-$callCount',
                  videoUrl: 'https://example.com/recommended-$callCount.mp4',
                ),
              ],
              source: 'personalized',
              nextCursor: 'cursor-$callCount',
              hasMore: true,
            );
          });

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
          );

          final first = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
          );
          // Served from the in-memory cache — no second network call.
          final cached = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
          );
          // Revalidation refetches the first page with the same session seed.
          final revalidated = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            revalidate: true,
          );

          expect(first.videos.single.id, equals('recommended-video-1'));
          expect(cached.videos.single.id, equals('recommended-video-1'));
          expect(revalidated.videos.single.id, equals('recommended-video-2'));
          expect(requestedSeeds, hasLength(2));
          expect(requestedSeeds.first, isNotNull);
          expect(requestedSeeds.first, isNotEmpty);
          expect(requestedSeeds.last, requestedSeeds.first);
          verify(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: 'user-pubkey',
              limit: any(named: 'limit'),
            ),
          ).called(2);
        },
      );

      test('drops cached recommendations seen since caching', () async {
        final first = _createVideoStats(
          id: 'first-video',
          pubkey: 'first-pubkey',
          dTag: 'first-dtag',
          videoUrl: 'https://example.com/first.mp4',
        );
        final second = _createVideoStats(
          id: 'second-video',
          pubkey: 'second-pubkey',
          dTag: 'second-dtag',
          videoUrl: 'https://example.com/second.mp4',
        );
        when(
          () => mockFunnelcakeClient.getRecommendations(
            seed: any(named: 'seed'),
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            fallback: any(named: 'fallback'),
            category: any(named: 'category'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer(
          (_) async => RecommendationsResponse(
            videos: [first, second],
            source: 'personalized',
            nextCursor: 'page-2',
            hasMore: true,
          ),
        );

        final recentlySeenIds = <String>{};
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          inMemoryFeedCache: InMemoryFeedCache(),
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (videoId, {within = const Duration(hours: 24)}) =>
                recentlySeenIds.contains(videoId),
          ),
        );

        final fresh = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
          limit: 10,
        );
        recentlySeenIds.add('first-video');
        final cached = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
          limit: 10,
        );

        expect(fresh.videos.map((video) => video.id), [
          'first-video',
          'second-video',
        ]);
        expect(cached.videos.map((video) => video.id), ['second-video']);
        expect(cached.paginationCursor, equals('page-2'));
        expect(cached.hasMore, isTrue);
        verify(
          () => mockFunnelcakeClient.getRecommendations(
            seed: any(named: 'seed'),
            pubkey: 'user-pubkey',
            limit: 10,
          ),
        ).called(1);
      });

      test('keeps the same session seed across cursor pagination', () async {
        final requestedSeeds = <String?>[];
        var callCount = 0;
        when(
          () => mockFunnelcakeClient.getRecommendations(
            seed: any(named: 'seed'),
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            fallback: any(named: 'fallback'),
            category: any(named: 'category'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          requestedSeeds.add(invocation.namedArguments[#seed] as String?);
          callCount += 1;
          return RecommendationsResponse(
            videos: [
              _createVideoStats(
                id: 'recommended-video-$callCount',
                pubkey: 'recommended-pubkey-$callCount',
                dTag: 'recommended-dtag-$callCount',
                videoUrl: 'https://example.com/recommended-$callCount.mp4',
              ),
            ],
            source: 'personalized',
            nextCursor: 'cursor-${callCount + 1}',
            hasMore: true,
          );
        });

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final firstPage = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
        );
        final cursorPage = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
          cursor: firstPage.paginationCursor,
        );

        expect(cursorPage.videos.single.id, equals('recommended-video-2'));
        expect(requestedSeeds, hasLength(2));
        expect(requestedSeeds.first, isNotNull);
        expect(requestedSeeds.first, isNotEmpty);
        expect(requestedSeeds.last, requestedSeeds.first);
      });

      test(
        'does not commit refreshed session seed when first page fails',
        () async {
          final requestedSeeds = <String?>[];
          final popular = _createVideoStats(
            id: 'popular-video',
            pubkey: 'popular-pubkey',
            dTag: 'popular-dtag',
            videoUrl: 'https://example.com/popular.mp4',
          );
          var callCount = 0;
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((invocation) async {
            requestedSeeds.add(invocation.namedArguments[#seed] as String?);
            callCount += 1;
            if (callCount == 2) {
              throw const FunnelcakeException('refresh failed');
            }
            return RecommendationsResponse(
              videos: [
                _createVideoStats(
                  id: 'recommended-video-$callCount',
                  pubkey: 'recommended-pubkey-$callCount',
                  dTag: 'recommended-dtag-$callCount',
                  videoUrl: 'https://example.com/recommended-$callCount.mp4',
                ),
              ],
              source: 'personalized',
              nextCursor: 'cursor-${callCount + 1}',
              hasMore: true,
            );
          });
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [popular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
          );

          final firstPage = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
          );
          final fallback = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            skipCache: true,
          );
          await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            cursor: firstPage.paginationCursor,
          );

          expect(fallback.videos.single.id, equals('popular-video'));
          expect(requestedSeeds, hasLength(3));
          expect(requestedSeeds[0], isNotNull);
          expect(requestedSeeds[0], isNotEmpty);
          expect(requestedSeeds[1], isNot(requestedSeeds[0]));
          expect(requestedSeeds[2], requestedSeeds[0]);
        },
      );

      test('passes viewer country hint to recommendations endpoint', () async {
        final recommended = _createVideoStats(
          id: 'country-recommended-video',
          pubkey: 'recommended-pubkey',
          dTag: 'recommended-dtag',
          videoUrl: 'https://example.com/country-recommended.mp4',
        );
        when(
          () => mockFunnelcakeClient.getRecommendations(
            seed: any(named: 'seed'),
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            fallback: any(named: 'fallback'),
            category: any(named: 'category'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer(
          (_) async => RecommendationsResponse(
            videos: [recommended],
            source: 'personalized',
          ),
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
          limit: 10,
          viewerCountry: 'BR',
        );

        expect(result.videos, hasLength(1));
        expect(result.videos.single.id, equals('country-recommended-video'));
        verify(
          () => mockFunnelcakeClient.getRecommendations(
            seed: any(named: 'seed'),
            pubkey: 'user-pubkey',
            limit: 10,
            viewerCountry: 'BR',
          ),
        ).called(1);
      });

      test(
        'falls back to popular videos when no pubkey is available',
        () async {
          final popular = _createVideoStats(
            id: 'popular-video',
            pubkey: 'popular-pubkey',
            dTag: 'popular-dtag',
            videoUrl: 'https://example.com/popular.mp4',
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [popular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: null,
            limit: 10,
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.single.id, equals('popular-video'));
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(limit: 10),
          ).called(1);
          verifyNever(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
            ),
          );
        },
      );

      test(
        'revalidate bypasses the popular cache in the fallback path',
        () async {
          final popular = _createVideoStats(
            id: 'popular-video',
            pubkey: 'popular-pubkey',
            dTag: 'popular-dtag',
            videoUrl: 'https://example.com/popular.mp4',
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [popular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
          );

          // Populate the popular first-page cache.
          await repo.getPopularVideos();

          // Revalidating For You with no pubkey falls back to popular and
          // must not answer that fallback from the cached popular page.
          final result = await repo.getRecommendedVideos(
            userPubkey: null,
            limit: 10,
            revalidate: true,
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.single.id, equals('popular-video'));
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).called(2); // 1 popular cache fill + 1 revalidated fallback
        },
      );

      test(
        'falls back to popular videos when recommendations are empty',
        () async {
          final seenPopular = _createVideoStats(
            id: 'seen-popular-video',
            pubkey: 'seen-popular-pubkey',
            dTag: 'seen-popular-dtag',
            videoUrl: 'https://example.com/seen-popular.mp4',
          );
          final unseenPopular = _createVideoStats(
            id: 'unseen-popular-video',
            pubkey: 'unseen-popular-pubkey',
            dTag: 'unseen-popular-dtag',
            videoUrl: 'https://example.com/unseen-popular.mp4',
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
            ),
          ).thenAnswer(
            (_) async =>
                const RecommendationsResponse(videos: [], source: 'popular'),
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [seenPopular, unseenPopular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            seenVideoLookup: SeenVideoLookup(
              wasSeenRecently:
                  (videoId, {within = const Duration(hours: 24)}) =>
                      videoId == 'seen-popular-video',
            ),
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(result.videos.map((video) => video.id), [
            'unseen-popular-video',
          ]);
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(limit: 10),
          ).called(1);
        },
      );

      test(
        'does not cache empty-recommendations popular fallback as recommended',
        () async {
          final popular = _createVideoStats(
            id: 'popular-video',
            pubkey: 'popular-pubkey',
            dTag: 'popular-dtag',
            videoUrl: 'https://example.com/popular.mp4',
          );
          final recommended = _createVideoStats(
            id: 'recommended-video',
            pubkey: 'recommended-pubkey',
            dTag: 'recommended-dtag',
            videoUrl: 'https://example.com/recommended.mp4',
          );
          var recommendationCallCount = 0;
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((_) async {
            recommendationCallCount += 1;
            if (recommendationCallCount == 1) {
              return const RecommendationsResponse(
                videos: [],
                source: 'popular',
              );
            }
            return RecommendationsResponse(
              videos: [recommended],
              source: 'personalized',
            );
          });
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [popular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
          );

          final fallback = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          final recovered = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(fallback.videos.single.id, equals('popular-video'));
          expect(recovered.videos.single.id, equals('recommended-video'));
          verify(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: 'user-pubkey',
              limit: 10,
            ),
          ).called(2);
        },
      );

      test(
        'falls back to popular videos when recommendations are unavailable',
        () async {
          final popular = _createVideoEvent(
            id: 'popular-video',
            pubkey: 'popular-pubkey',
            videoUrl: 'https://example.com/popular.mp4',
            createdAt: 1700000000,
          );
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);
          when(
            () => mockNostrClient.queryEvents(any(), useCache: false),
          ).thenAnswer((_) async => [popular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.single.id, equals('popular-video'));
          verifyNever(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
            ),
          );
          verify(
            () => mockNostrClient.queryEvents(any(), useCache: false),
          ).called(1);
        },
      );

      test(
        'does not cache unavailable-recommendations fallback as recommended',
        () async {
          var recommendationsAvailable = false;
          final popular = _createVideoEvent(
            id: 'popular-video',
            pubkey: 'popular-pubkey',
            videoUrl: 'https://example.com/popular.mp4',
            createdAt: 1700000000,
          );
          final recommended = _createVideoStats(
            id: 'recommended-video',
            pubkey: 'recommended-pubkey',
            dTag: 'recommended-dtag',
            videoUrl: 'https://example.com/recommended.mp4',
          );
          when(
            () => mockFunnelcakeClient.isAvailable,
          ).thenAnswer((_) => recommendationsAvailable);
          when(
            () => mockNostrClient.queryEvents(any(), useCache: false),
          ).thenAnswer((_) async => [popular]);
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer(
            (_) async => RecommendationsResponse(
              videos: [recommended],
              source: 'personalized',
            ),
          );

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
          );

          final fallback = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          recommendationsAvailable = true;
          final recovered = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(fallback.videos.single.id, equals('popular-video'));
          expect(recovered.videos.single.id, equals('recommended-video'));
          verify(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: 'user-pubkey',
              limit: 10,
            ),
          ).called(1);
        },
      );

      test('falls back to popular videos when API client is null', () async {
        final popular = _createVideoEvent(
          id: 'popular-video',
          pubkey: 'popular-pubkey',
          videoUrl: 'https://example.com/popular.mp4',
          createdAt: 1700000000,
        );
        when(
          () => mockNostrClient.queryEvents(any(), useCache: false),
        ).thenAnswer((_) async => [popular]);

        final repo = VideosRepository(nostrClient: mockNostrClient);

        final result = await repo.getRecommendedVideos(
          userPubkey: 'user-pubkey',
          limit: 10,
        );

        expect(result.videos, hasLength(1));
        expect(result.videos.single.id, equals('popular-video'));
        verify(
          () => mockNostrClient.queryEvents(any(), useCache: false),
        ).called(1);
      });

      test(
        'falls back to popular videos when no user pubkey is available',
        () async {
          final popular = _createVideoStats(
            id: 'popular-video',
            pubkey: 'popular-pubkey',
            dTag: 'popular-dtag',
            videoUrl: 'https://example.com/popular.mp4',
          );
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [popular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: null,
            limit: 10,
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.single.id, equals('popular-video'));
          verifyNever(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
            ),
          );
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(limit: 10),
          ).called(1);
        },
      );

      test(
        'uses recommendations pagination for subsequent forYou pages',
        () async {
          final recommended = _createVideoStats(
            id: 'recommended-page-2-video',
            pubkey: 'recommended-pubkey',
            dTag: 'recommended-dtag',
            videoUrl: 'https://example.com/recommended-page-2.mp4',
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              cursor: any(named: 'cursor'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer(
            (_) async => RecommendationsResponse(
              videos: [recommended],
              source: 'personalized',
              nextCursor: 'rec-page-3',
              hasMore: true,
            ),
          );

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            cursor: 'rec-page-2',
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.single.id, equals('recommended-page-2-video'));
          expect(result.paginationCursor, equals('rec-page-3'));
          expect(result.hasMore, isTrue);
          verify(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: 'user-pubkey',
              limit: 10,
              cursor: 'rec-page-2',
            ),
          ).called(1);
          verifyNever(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          );
        },
      );

      test(
        'uses timestamp fallback as recommendation cursor when provided',
        () async {
          final recommended = _createVideoStats(
            id: 'recommended-until-video',
            pubkey: 'recommended-pubkey',
            dTag: 'recommended-dtag',
            videoUrl: 'https://example.com/recommended-until.mp4',
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              cursor: any(named: 'cursor'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer(
            (_) async => RecommendationsResponse(
              videos: [recommended],
              source: 'personalized',
              nextCursor: 'rec-page-3',
              hasMore: true,
            ),
          );

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
            until: 1700000000,
          );

          expect(result.videos, hasLength(1));
          expect(result.videos.single.id, equals('recommended-until-video'));
          expect(result.paginationCursor, equals('rec-page-3'));
          expect(result.hasMore, isTrue);
          verify(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: 'user-pubkey',
              limit: 10,
              cursor: '1700000000',
            ),
          ).called(1);
          verifyNever(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          );
        },
      );

      test(
        'the popular fallback reads on when every video on its cached page is '
        'by an author blocked since',
        () async {
          final blockedVideo = _createVideoStats(
            id: 'blocked-video',
            pubkey: 'blocked-pubkey',
            dTag: 'blocked-dtag',
            videoUrl: 'https://example.com/blocked.mp4',
          );
          final otherVideo = _createVideoStats(
            id: 'other-video',
            pubkey: 'other-pubkey',
            dTag: 'other-dtag',
            videoUrl: 'https://example.com/other.mp4',
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenThrow(const FunnelcakeException('recommendations failed'));
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (invocation) async => invocation.namedArguments[#before] == null
                ? [blockedVideo]
                : [otherVideo],
          );
          final blocked = <String>{};
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
            blockFilter: blocked.contains,
          );

          final first = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          blocked.add('blocked-pubkey');
          final again = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(first.videos.map((v) => v.id), equals(['blocked-video']));
          expect(again.videos.map((v) => v.id), equals(['other-video']));
          expect(again.hasMore, isTrue);
        },
      );

      test(
        'the popular fallback leaves out authors blocked since its cached page '
        'was read',
        () async {
          final blockedVideo = _createVideoStats(
            id: 'blocked-video',
            pubkey: 'blocked-pubkey',
            dTag: 'blocked-dtag',
            videoUrl: 'https://example.com/blocked.mp4',
          );
          final otherVideo = _createVideoStats(
            id: 'other-video',
            pubkey: 'other-pubkey',
            dTag: 'other-dtag',
            videoUrl: 'https://example.com/other.mp4',
          );
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenThrow(const FunnelcakeException('recommendations failed'));
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [blockedVideo, otherVideo]);
          final blocked = <String>{};
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
            blockFilter: blocked.contains,
          );

          final first = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          blocked.add('blocked-pubkey');
          final again = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(
            first.videos.map((v) => v.id),
            equals(['blocked-video', 'other-video']),
          );
          expect(again.videos.map((v) => v.id), equals(['other-video']));
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(limit: 10),
          ).called(1);
        },
      );

      test(
        'falls back to popular videos when recommendations throw on first page',
        () async {
          final popular = _createVideoStats(
            id: 'popular-video',
            pubkey: 'popular-pubkey',
            dTag: 'popular-dtag',
            videoUrl: 'https://example.com/popular.mp4',
          );
          final recommended = _createVideoStats(
            id: 'recommended-video',
            pubkey: 'recommended-pubkey',
            dTag: 'recommended-dtag',
            videoUrl: 'https://example.com/recommended.mp4',
          );
          var recommendationCallCount = 0;
          when(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
              fallback: any(named: 'fallback'),
              category: any(named: 'category'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((_) async {
            recommendationCallCount += 1;
            if (recommendationCallCount == 1) {
              throw const FunnelcakeException('recommendations failed');
            }
            return RecommendationsResponse(
              videos: [recommended],
              source: 'personalized',
            );
          });
          when(
            () => mockFunnelcakeClient.getWatchingVideos(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer((_) async => [popular]);

          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
          );

          final fallback = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );
          final recovered = await repo.getRecommendedVideos(
            userPubkey: 'user-pubkey',
            limit: 10,
          );

          expect(fallback.videos.single.id, equals('popular-video'));
          expect(recovered.videos.single.id, equals('recommended-video'));
          verify(
            () => mockFunnelcakeClient.getRecommendations(
              seed: any(named: 'seed'),
              pubkey: 'user-pubkey',
              limit: 10,
            ),
          ).called(2);
          verify(
            () => mockFunnelcakeClient.getWatchingVideos(limit: 10),
          ).called(1);
        },
      );
    });

    group('getRecommendations', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
      });

      test('returns RecommendationsResponse on success', () async {
        final testStats = _createVideoStats(
          id: 'event-1',
          pubkey: 'pubkey-1',
          dTag: 'dtag-1',
          videoUrl: 'https://example.com/video.mp4',
        );
        final testResponse = RecommendationsResponse(
          videos: [testStats],
          source: 'popular',
        );

        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            fallback: any(named: 'fallback'),
            category: any(named: 'category'),
          ),
        ).thenAnswer((_) async => testResponse);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getRecommendations(pubkey: 'user-pubkey');

        expect(result, isNotNull);
        expect(result!.videos, hasLength(1));
        expect(result.source, equals('popular'));
      });

      test('returns null when API unavailable', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(false);

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        final result = await repo.getRecommendations(pubkey: 'user-pubkey');

        expect(result, isNull);
      });

      test('returns null when API client is null', () async {
        final result = await repository.getRecommendations(
          pubkey: 'user-pubkey',
        );

        expect(result, isNull);
      });

      test('propagates FunnelcakeException', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            fallback: any(named: 'fallback'),
            category: any(named: 'category'),
          ),
        ).thenThrow(const FunnelcakeException('error'));

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        expect(
          () => repo.getRecommendations(pubkey: 'user-pubkey'),
          throwsA(isA<FunnelcakeException>()),
        );
      });

      test('passes parameters correctly', () async {
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeClient.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            fallback: any(named: 'fallback'),
            category: any(named: 'category'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer(
          (_) async =>
              const RecommendationsResponse(videos: [], source: 'category'),
        );

        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
        );

        await repo.getRecommendations(
          pubkey: 'user-pubkey',
          limit: 50,
          fallback: 'recent',
          category: 'sports',
          preferredLanguages: const ['pt'],
          viewerCountry: 'BR',
        );

        verify(
          () => mockFunnelcakeClient.getRecommendations(
            pubkey: 'user-pubkey',
            limit: 50,
            fallback: 'recent',
            category: 'sports',
            preferredLanguages: const ['pt'],
            viewerCountry: 'BR',
          ),
        ).called(1);
      });
    });

    group('clearInMemoryFeedCache', () {
      late MockFunnelcakeApiClient mockFunnelcakeClient;
      late InMemoryFeedCache feedCache;
      late VideosRepository repoWithCache;

      setUp(() {
        mockFunnelcakeClient = MockFunnelcakeApiClient();
        when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        feedCache = InMemoryFeedCache();
        repoWithCache = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeClient,
          inMemoryFeedCache: feedCache,
        );
      });

      test('clears a single key', () async {
        when(
          () => mockFunnelcakeClient.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => _recentPage([
            _createVideoStats(
              id: 'v1',
              pubkey: 'p1',
              dTag: 'd1',
              videoUrl: 'https://example.com/v1.mp4',
            ),
          ]),
        );

        // Populate cache
        await repoWithCache.getNewVideos();

        // Clear latest cache
        repoWithCache.clearInMemoryFeedCache(key: 'latest');

        // Next call hits network again
        await repoWithCache.getNewVideos();
        verify(
          () => mockFunnelcakeClient.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).called(2);
      });

      test('clears all keys', () async {
        when(
          () => mockFunnelcakeClient.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => _recentPage([
            _createVideoStats(
              id: 'v1',
              pubkey: 'p1',
              dTag: 'd1',
              videoUrl: 'https://example.com/v1.mp4',
            ),
          ]),
        );
        when(
          () => mockFunnelcakeClient.getWatchingVideos(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer(
          (_) async => [
            _createVideoStats(
              id: 'pop1',
              pubkey: 'p1',
              dTag: 'd1',
              videoUrl: 'https://example.com/pop1.mp4',
            ),
          ],
        );

        // Populate both caches
        await repoWithCache.getNewVideos();
        await repoWithCache.getPopularVideos();

        // Clear all
        repoWithCache.clearInMemoryFeedCache();

        // Both hit network again
        await repoWithCache.getNewVideos();
        await repoWithCache.getPopularVideos();

        verify(
          () => mockFunnelcakeClient.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).called(2);
        verify(
          () => mockFunnelcakeClient.getWatchingVideos(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).called(2);
      });
    });

    group('applyContentPreferences', () {
      const goodPubkey =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const blockedPubkey =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      const cleanId =
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
      const nsfwId =
          'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
      const violenceId =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

      VideoEvent buildVideo({
        required String id,
        required String pubkey,
        List<String> moderationLabels = const [],
        List<String> contentWarningLabels = const [],
        List<String> warnLabels = const [],
        String? dimensions,
        String videoUrl = 'https://example.com/video.mp4',
      }) {
        return VideoEvent(
          id: id,
          pubkey: pubkey,
          createdAt: 1704067200,
          content: '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
          videoUrl: videoUrl,
          dimensions: dimensions,
          moderationLabels: moderationLabels,
          contentWarningLabels: contentWarningLabels,
          warnLabels: warnLabels,
        );
      }

      test(
        'feed shape applies by default and list opt-out '
        'preserves every safety gate',
        () {
          final deletedId = 'f' * 64;
          final unsafeId = '1' * 64;
          final warnedId = '2' * 64;
          final repo = VideosRepository(
            nostrClient: mockNostrClient,
            blockFilter: (pubkey) => pubkey == blockedPubkey,
            deletedFilter: (video) => video.id == deletedId,
            contentFilter: (video) => video.moderationLabels.contains('nudity'),
            feedShapeFilter: (video) => video.width != video.height,
            warningLabelsResolver: (video) =>
                video.contentWarningLabels.contains('violence')
                ? const ['violence']
                : const [],
          );
          final permitted = buildVideo(
            id: cleanId,
            pubkey: goodPubkey,
            dimensions: '720x1280',
          );
          final blocked = buildVideo(
            id: nsfwId,
            pubkey: blockedPubkey,
            dimensions: '720x1280',
          );
          final deleted = buildVideo(
            id: deletedId,
            pubkey: goodPubkey,
            dimensions: '720x1280',
          );
          final hidden = buildVideo(
            id: violenceId,
            pubkey: goodPubkey,
            dimensions: '720x1280',
            moderationLabels: const ['nudity'],
          );
          final unsafe = buildVideo(
            id: unsafeId,
            pubkey: goodPubkey,
            dimensions: '720x1280',
            videoUrl: 'http://example.com/video.mp4',
          );
          final warned = buildVideo(
            id: warnedId,
            pubkey: goodPubkey,
            dimensions: '720x1280',
            contentWarningLabels: const ['violence'],
          );
          final input = [permitted, blocked, deleted, hidden, unsafe, warned];
          expect(repo.applyContentPreferences(input), isEmpty);
          final list = repo.applyContentPreferences(
            input,
            includeFeedShape: false,
          );
          expect(list.map((video) => video.id), [cleanId, warnedId]);
          expect(list.first.warnLabels, isEmpty);
          expect(list.last.warnLabels, ['violence']);
          expect(repo.applyContentPreferences(input), isEmpty);
        },
      );

      test('returns videos unchanged when no filters are injected', () {
        final repo = VideosRepository(nostrClient: mockNostrClient);
        final videos = [
          buildVideo(id: cleanId, pubkey: goodPubkey),
          buildVideo(id: nsfwId, pubkey: blockedPubkey),
        ];

        final result = repo.applyContentPreferences(videos);

        expect(result, equals(videos));
      });

      test('removes videos whose pubkey is blocked', () {
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          blockFilter: (pubkey) => pubkey == blockedPubkey,
        );
        final good = buildVideo(id: cleanId, pubkey: goodPubkey);
        final bad = buildVideo(id: nsfwId, pubkey: blockedPubkey);

        final result = repo.applyContentPreferences([good, bad]);

        expect(result, equals([good]));
      });

      test('removes videos whose content filter returns true', () {
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          contentFilter: (video) => video.moderationLabels.contains('nudity'),
        );
        final clean = buildVideo(id: cleanId, pubkey: goodPubkey);
        final nsfw = buildVideo(
          id: nsfwId,
          pubkey: goodPubkey,
          moderationLabels: const ['nudity'],
        );

        final result = repo.applyContentPreferences([clean, nsfw]);

        expect(result, equals([clean]));
      });

      test('applies warn labels from the resolver', () {
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          warningLabelsResolver: (video) =>
              video.contentWarningLabels.contains('violence')
              ? const ['violence']
              : const [],
        );
        final video = buildVideo(
          id: violenceId,
          pubkey: goodPubkey,
          contentWarningLabels: const ['violence'],
        );

        final result = repo.applyContentPreferences([video]);

        expect(result, hasLength(1));
        expect(result.single.warnLabels, equals(const ['violence']));
      });

      test('clears stale warnLabels when resolver returns empty', () {
        final repo = VideosRepository(
          nostrClient: mockNostrClient,
          warningLabelsResolver: (_) => const [],
        );
        final video = buildVideo(
          id: violenceId,
          pubkey: goodPubkey,
          warnLabels: const ['violence'],
        );

        final result = repo.applyContentPreferences([video]);

        expect(result, hasLength(1));
        expect(result.single.warnLabels, isEmpty);
      });
    });

    group('non-loopback http:// filtering (#3836)', () {
      group('via _tryParseAndFilter (Nostr ingest)', () {
        test('filters out non-loopback http:// video URLs', () async {
          final cleartextEvent = _createVideoEvent(
            id: 'cleartext-id',
            pubkey: 'test-pubkey',
            videoUrl: 'http://example.com/video.mp4',
            createdAt: 1704067200,
          );
          final httpsEvent = _createVideoEvent(
            id: 'https-id',
            pubkey: 'test-pubkey',
            videoUrl: 'https://example.com/video.mp4',
            createdAt: 1704067201,
          );
          when(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).thenAnswer(
            (_) async => _completedRelayRead([cleartextEvent, httpsEvent]),
          );

          final result = (await repository.getNewVideos()).videos;

          expect(result, hasLength(1));
          expect(result.first.id, equals('https-id'));
        });

        test('allows loopback http://10.0.2.2', () async {
          final loopbackEvent = _createVideoEvent(
            id: 'android-emulator-host',
            pubkey: 'test-pubkey',
            videoUrl: 'http://10.0.2.2:8000/video.mp4',
            createdAt: 1704067200,
          );
          when(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).thenAnswer((_) async => _completedRelayRead([loopbackEvent]));

          final result = (await repository.getNewVideos()).videos;

          expect(result, hasLength(1));
          expect(result.first.id, equals('android-emulator-host'));
        });

        test('allows loopback http://localhost', () async {
          final loopbackEvent = _createVideoEvent(
            id: 'localhost-host',
            pubkey: 'test-pubkey',
            videoUrl: 'http://localhost:8000/video.mp4',
            createdAt: 1704067200,
          );
          when(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).thenAnswer((_) async => _completedRelayRead([loopbackEvent]));

          final result = (await repository.getNewVideos()).videos;

          expect(result, hasLength(1));
          expect(result.first.id, equals('localhost-host'));
        });

        test('allows loopback http://127.0.0.1', () async {
          final loopbackEvent = _createVideoEvent(
            id: 'ipv4-loopback',
            pubkey: 'test-pubkey',
            videoUrl: 'http://127.0.0.1:8000/video.mp4',
            createdAt: 1704067200,
          );
          when(
            () =>
                mockNostrClient.readEvents(any(), preserveAllPageEvents: true),
          ).thenAnswer((_) async => _completedRelayRead([loopbackEvent]));

          final result = (await repository.getNewVideos()).videos;

          expect(result, hasLength(1));
          expect(result.first.id, equals('ipv4-loopback'));
        });

        test(
          'rejects hostnames that contain but do not equal a loopback host',
          () async {
            final spoofA = _createVideoEvent(
              id: 'spoof-a',
              pubkey: 'test-pubkey',
              videoUrl: 'http://10.0.2.2.example.com/video.mp4',
              createdAt: 1704067200,
            );
            final spoofB = _createVideoEvent(
              id: 'spoof-b',
              pubkey: 'test-pubkey',
              videoUrl: 'http://localhost.evil.com/video.mp4',
              createdAt: 1704067201,
            );
            when(
              () => mockNostrClient.readEvents(
                any(),
                preserveAllPageEvents: true,
              ),
            ).thenAnswer((_) async => _completedRelayRead([spoofA, spoofB]));

            final result = (await repository.getNewVideos()).videos;

            expect(result, isEmpty);
          },
        );
      });

      group('via _transformVideoStats (Funnelcake API path)', () {
        late MockFunnelcakeApiClient mockFunnelcakeClient;

        setUp(() {
          mockFunnelcakeClient = MockFunnelcakeApiClient();
          when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
        });

        test('filters out non-loopback http:// video URLs', () async {
          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
            ),
          ).thenAnswer(
            (_) async => _recentPage([
              _createVideoStats(
                id: 'cleartext-id',
                pubkey: 'pubkey-1',
                dTag: 'dtag-1',
                videoUrl: 'http://example.com/video.mp4',
              ),
              _createVideoStats(
                id: 'https-id',
                pubkey: 'pubkey-2',
                dTag: 'dtag-2',
                videoUrl: 'https://example.com/video.mp4',
              ),
            ]),
          );

          final repositoryWithApi = VideosRepository(
            nostrClient: mockNostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
          );

          final result = (await repositoryWithApi.getNewVideos()).videos;

          expect(result, hasLength(1));
          expect(result.first.id, equals('https-id'));
        });
      });

      group(
        'via _fetchMissingVideosFromFunnelcake (addressable-id fallback)',
        () {
          late MockFunnelcakeApiClient mockFunnelcakeClient;

          setUp(() {
            mockFunnelcakeClient = MockFunnelcakeApiClient();
            when(() => mockFunnelcakeClient.isAvailable).thenReturn(true);
          });

          test('filters out non-loopback http:// video URLs', () async {
            when(
              () => mockNostrClient.queryEvents(any()),
            ).thenAnswer((_) async => <Event>[]);

            final cleartextStats = _createVideoStats(
              id: 'cleartext-id',
              pubkey: 'pubkey1',
              dTag: 'dtag1',
              videoUrl: 'http://example.com/video.mp4',
            );

            when(
              () => mockFunnelcakeClient.getVideosByAuthor(
                pubkey: 'pubkey1',
                limit: any(named: 'limit'),
                before: any(named: 'before'),
              ),
            ).thenAnswer(
              (_) async => VideosByAuthorResponse(videos: [cleartextStats]),
            );

            final repositoryWithFunnelcake = VideosRepository(
              nostrClient: mockNostrClient,
              funnelcakeApiClient: mockFunnelcakeClient,
            );

            final result = await repositoryWithFunnelcake
                .getVideosByAddressableIds([
                  '${EventKind.videoVertical}:pubkey1:dtag1',
                ]);

            expect(result, isEmpty);
          });
        },
      );

      group('via applyContentPreferences (cache-restoration path)', () {
        VideoEvent buildVideo({required String id, required String videoUrl}) {
          return VideoEvent(
            id: id,
            pubkey: 'test-pubkey',
            createdAt: 1704067200,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
            videoUrl: videoUrl,
          );
        }

        test('filters out non-loopback http:// video URLs', () {
          final repo = VideosRepository(nostrClient: mockNostrClient);
          final cleartext = buildVideo(
            id: 'cleartext-id',
            videoUrl: 'http://example.com/video.mp4',
          );
          final secure = buildVideo(
            id: 'https-id',
            videoUrl: 'https://example.com/video.mp4',
          );

          final result = repo.applyContentPreferences([cleartext, secure]);

          expect(result, hasLength(1));
          expect(result.single.id, equals('https-id'));
        });

        test('allows loopback http:// hosts', () {
          final repo = VideosRepository(nostrClient: mockNostrClient);
          final emulator = buildVideo(
            id: 'android-emulator-host',
            videoUrl: 'http://10.0.2.2:8000/video.mp4',
          );
          final localhost = buildVideo(
            id: 'localhost-host',
            videoUrl: 'http://localhost:8000/video.mp4',
          );
          final ipv4 = buildVideo(
            id: 'ipv4-loopback',
            videoUrl: 'http://127.0.0.1:8000/video.mp4',
          );

          final result = repo.applyContentPreferences([
            emulator,
            localhost,
            ipv4,
          ]);

          expect(
            result.map((v) => v.id),
            equals([
              'android-emulator-host',
              'localhost-host',
              'ipv4-loopback',
            ]),
          );
        });

        test(
          'rejects hostnames that contain but do not equal a loopback host',
          () {
            final repo = VideosRepository(nostrClient: mockNostrClient);
            final spoofA = buildVideo(
              id: 'spoof-a',
              videoUrl: 'http://10.0.2.2.example.com/video.mp4',
            );
            final spoofB = buildVideo(
              id: 'spoof-b',
              videoUrl: 'http://localhost.evil.com/video.mp4',
            );

            final result = repo.applyContentPreferences([spoofA, spoofB]);

            expect(result, isEmpty);
          },
        );
      });
    });
  });
}

QueryResult _completedRelayRead(List<Event> events) => QueryResult(
  events: events,
  endedBy: QueryEnd.complete,
  answeredNetworkRelayCount: 1,
);

/// Wraps [videos] as a recent-videos page.
///
/// [serverItemCount] defaults to the length of [videos]; pass it explicitly to
/// model the server returning rows the client then dropped as malformed.
RecentVideosResponse _recentPage(
  List<VideoStats> videos, {
  int? serverItemCount,
  bool? hasMore,
  String? nextCursor,
}) => RecentVideosResponse(
  videos: videos,
  serverItemCount: serverItemCount ?? videos.length,
  hasMore: hasMore,
  nextCursor: nextCursor,
);

/// How a cache save fails on a full iOS disk, where SQLite cannot create its
/// rollback journal. Like the real `SqliteException`, it goes on to quote the
/// statement with every bound parameter.
const _journalCannotBeCreated = _FakeSqliteException(
  'SqliteException(14): while executing statement, '
  'unable to open database file\n'
  '  Causing statement: INSERT OR REPLACE INTO event (id, content) '
  "VALUES (?, ?), parameters: relay-id, the event's content",
);

class _FakeSqliteException implements Exception {
  const _FakeSqliteException(this.description);

  final String description;

  @override
  String toString() => description;
}

List<LogEntry> _cacheSaveWarnings() => LogCaptureService()
    .getRecentLogs()
    .where((entry) => entry.message.startsWith('Could not cache'))
    .toList();

/// Creates a mock video event for testing.
Event _createVideoEvent({
  required String id,
  required String pubkey,
  required String? videoUrl,
  required int createdAt,
  int? loops,
  List<String>? hashtags,
  List<List<String>>? extraTags,
  bool hasContentWarning = false,
  String content = '',
}) {
  final tags = <List<String>>[
    if (videoUrl != null) ['url', videoUrl],
    if (loops != null) ['loops', loops.toString()],
    ['d', id], // Required for addressable events
    if (hashtags != null)
      for (final tag in hashtags) ['t', tag],
    ...?extraTags,
    if (hasContentWarning) ['content-warning', 'adult content'],
  ];

  return Event.fromJson({
    'id': id,
    'pubkey': pubkey,
    'created_at': createdAt,
    'kind': EventKind.videoVertical,
    'tags': tags,
    'content': content,
    'sig': '',
  });
}

/// Creates a mock video event with a custom d-tag for testing.
Event _createVideoEventWithDTag({
  required String id,
  required String pubkey,
  required String dTag,
  required String? videoUrl,
  required int createdAt,
  int? publishedAt,
  int? loops,
  List<String>? hashtags,
  bool hasContentWarning = false,
  int kind = EventKind.videoVertical,
}) {
  final tags = <List<String>>[
    if (videoUrl != null) ['url', videoUrl],
    if (loops != null) ['loops', loops.toString()],
    ['d', dTag], // Custom d-tag
    if (publishedAt != null) ['published_at', publishedAt.toString()],
    if (hashtags != null)
      for (final tag in hashtags) ['t', tag],
    if (hasContentWarning) ['content-warning', 'adult content'],
  ];

  return Event.fromJson({
    'id': id,
    'pubkey': pubkey,
    'created_at': createdAt,
    'kind': kind,
    'tags': tags,
    'content': '',
    'sig': '',
  });
}

/// Answers [NostrClient.queryEvents] the way a relay holding [stored] would:
/// each filter is applied with [Filter.checkEvent], so an `authors` list is
/// matched exactly and a filter without one matches every author.
void _answerQueriesFrom(MockNostrClient client, List<Event> stored) {
  when(() => client.queryEvents(any())).thenAnswer((invocation) async {
    final filters = invocation.positionalArguments.single as List<Filter>;
    return [
      for (final event in stored)
        if (filters.any((filter) => filter.checkEvent(event))) event,
    ];
  });
}

/// Answers [NostrClient.queryEventsDetailed] with whatever the test stubbed
/// on [NostrClient.queryEvents], as a read that finished.
///
/// The Following relay walk reads through `queryEventsDetailed` so it can tell
/// a read that ran out of time from one that found nothing older. Tests about
/// timed-out reads stub `queryEventsDetailed` themselves.
void _answerDetailedReadsAsFinished(MockNostrClient client) {
  when(() => client.queryEventsDetailed(any())).thenAnswer(
    (invocation) async => (
      events: await client.queryEvents(
        invocation.positionalArguments.first as List<Filter>,
      ),
      timedOut: false,
      noRelays: false,
    ),
  );
}

/// Answers [NostrClient.queryEventsDetailed] from [feed] the way relays and
/// the client do: the rows the filter matches, newest first with ties in id
/// order (NIP-01), cut to the filter's `limit`.
void _answerReadsFrom(MockNostrClient client, List<Event> feed) {
  when(() => client.queryEventsDetailed(any())).thenAnswer((invocation) async {
    final filters = invocation.positionalArguments.first as List<Filter>;
    final filter = filters.single;
    final matching = feed.where(filter.checkEvent).toList()
      ..sort((a, b) {
        final byTime = b.createdAt.compareTo(a.createdAt);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    return (
      events: matching.take(filter.limit ?? matching.length).toList(),
      timedOut: false,
      noRelays: false,
    );
  });
}

/// Creates a mock VideoStats for testing Funnelcake API fallback.
VideoStats _createVideoStats({
  required String id,
  required String pubkey,
  required String dTag,
  required String videoUrl,
  int createdAt = 1704067200,
  int? publishedAt,
  int? eventCreatedAt,
  String title = 'Test Video',
  String thumbnail = 'https://example.com/thumb.jpg',
  int? loops,
  int? views,
  int reactions = 0,
  int comments = 0,
  int reposts = 0,
  Map<String, String> rawTags = const {},
  List<String> moderationLabels = const [],
  List<String> collaboratorPubkeys = const [],
  int kind = EventKind.videoVertical,
}) {
  return VideoStats(
    id: id,
    pubkey: pubkey,
    createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
    kind: kind,
    eventCreatedAt: eventCreatedAt ?? createdAt,
    publishedAt: publishedAt,
    dTag: dTag,
    title: title,
    thumbnail: thumbnail,
    videoUrl: videoUrl,
    reactions: reactions,
    comments: comments,
    reposts: reposts,
    engagementScore: 0,
    loops: loops,
    views: views,
    rawTags: rawTags,
    // These older archive fixtures represent responses without provenance.
    isArchiveVerificationUnknown: rawTags['platform'] == 'vine',
    moderationLabels: moderationLabels,
    collaboratorPubkeys: collaboratorPubkeys,
  );
}

class _VideoStatsWithWarnLabels extends VideoStats {
  _VideoStatsWithWarnLabels({required this.base, required this.warnLabels})
    : super(
        id: base.id,
        pubkey: base.pubkey,
        createdAt: base.createdAt,
        dTag: base.dTag,
        title: base.title,
        description: base.description,
        thumbnail: base.thumbnail,
        videoUrl: base.videoUrl,
        kind: base.kind,
        publishedAt: base.publishedAt,
        sha256: base.sha256,
        authorName: base.authorName,
        authorAvatar: base.authorAvatar,
        blurhash: base.blurhash,
        dimensions: base.dimensions,
        reactions: base.reactions,
        comments: base.comments,
        reposts: base.reposts,
        engagementScore: base.engagementScore,
        trendingScore: base.trendingScore,
        loops: base.loops,
        views: base.views,
        rawTags: base.rawTags,
        textTrackRef: base.textTrackRef,
        textTrackContent: base.textTrackContent,
        moderationLabels: base.moderationLabels,
      );

  final VideoStats base;
  final List<String> warnLabels;

  @override
  VideoEvent toVideoEvent() =>
      base.toVideoEvent().copyWith(warnLabels: warnLabels);
}
