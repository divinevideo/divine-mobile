// ABOUTME: Tests ClassicVines refresh recovery after transient API failures
// ABOUTME: Verifies refresh does not strand the feed without existing data

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/config/adaptive_classics.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/classic_vines_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/feed_repository_provider.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/stub_video_visibility.dart';

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockNostrClient extends Mock implements NostrClient {}

String _testId(int number) => number.toRadixString(16).padLeft(64, '0');

VideoStats _archiveStats(int number) => VideoStats.fromJson({
  'id': _testId(number),
  'pubkey': _testId(number + 1000),
  'created_at': 1400000000,
  'video_url': 'https://example.com/$number.mp4',
  'platform': 'vine',
  'verified_archive': true,
  'archive_provenance_available': true,
});

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _TestCurrentAuth extends CurrentAuthState {
  @override
  AuthState build() => AuthState.unauthenticated;

  void signIn() => state = AuthState.authenticated;
}

class _TestFunnelcakeAvailable extends FunnelcakeAvailable {
  @override
  Future<bool> build() async => true;
}

class _FunnelcakeUnavailable extends FunnelcakeAvailable {
  @override
  Future<bool> build() async => false;
}

Completer<bool>? _loadingAvailabilityCompleter;

/// Stands in for the account gate so a test can change eligibility mid-run.
class _Eligibility extends Notifier<bool> {
  _Eligibility({required this.initial});

  final bool initial;

  @override
  bool build() => initial;

  void setEligible(bool value) => state = value;
}

final _eligibilityProvider = NotifierProvider<_Eligibility, bool>(
  () => _Eligibility(initial: false),
);

class _LoadingFunnelcakeAvailable extends FunnelcakeAvailable {
  @override
  Future<bool> build() async => _loadingAvailabilityCompleter!.future;
}

/// A repository whose viewer hides nothing.
_MockVideosRepository _repositoryHidingNothing() {
  final repository = _MockVideosRepository();
  stubVideoVisibility(repository);
  return repository;
}

void main() {
  group(ClassicVinesFeed, () {
    late _MockVideosRepository mockVideosRepository;
    late _MockVideoEventService mockVideoEventService;
    late _MockContentBlocklistRepository mockBlocklistRepository;
    late SharedPreferences sharedPreferences;
    late _MockAnalyticsService analytics;
    late StreamController<void> privacyChanges;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      sharedPreferences = await SharedPreferences.getInstance();

      analytics = _MockAnalyticsService();
      privacyChanges = StreamController<void>.broadcast(sync: true);
      when(() => analytics.privacyChanges)
          .thenAnswer((_) => privacyChanges.stream);
      addTearDown(privacyChanges.close);
      mockVideosRepository = _repositoryHidingNothing();
      mockVideoEventService = _MockVideoEventService();
      mockBlocklistRepository = _MockContentBlocklistRepository();

      when(
        () => mockVideosRepository.getClassicVideos(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer(
        (_) async => HomeFeedResult(
          videos: [_videoEvent('classic-default')],
          paginationCursor: 'classic-offset:50',
          hasMore: true,
        ),
      );
      when(() => mockVideoEventService.discoveryVideos).thenReturn(const []);
      when(
        () => mockBlocklistRepository.shouldFilterFromFeeds(any()),
      ).thenReturn(false);
    });

    ProviderContainer createContainer({
      VideosRepository Function()? repository,
      bool adaptiveClassics = false,
      bool? eligible,
      FunnelcakeAvailable Function() available = _TestFunnelcakeAvailable.new,
    }) {
      return ProviderContainer(
        overrides: [
          appReadyProvider.overrideWithValue(true),
          if (eligible != null) ...[
            _eligibilityProvider.overrideWith(
              () => _Eligibility(initial: eligible),
            ),
            adaptiveClassicsEnabledProvider.overrideWith(
              (ref) => ref.watch(_eligibilityProvider),
            ),
          ] else if (adaptiveClassics)
            adaptiveClassicsEnabledProvider.overrideWithValue(true),
          analyticsServiceProvider.overrideWithValue(analytics),
          currentAuthStateProvider.overrideWith(_TestCurrentAuth.new),
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          if (repository == null)
            videosRepositoryProvider.overrideWithValue(mockVideosRepository)
          else
            videosRepositoryProvider.overrideWith((_) => repository()),
          videoEventServiceProvider.overrideWithValue(mockVideoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            mockBlocklistRepository,
          ),
          funnelcakeAvailableProvider.overrideWith(available),
        ],
      );
    }

    test(
      'privacy reset rejects a late grid page even if consent returns',
      () async {
        final pending = Completer<HomeFeedResult>();
        final pageStarted = Completer<void>();
        var firstPages = 0;
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            archiveOnly: any(named: 'archiveOnly'),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#cursor] != null) {
            pageStarted.complete();
            return pending.future;
          }
          firstPages++;
          return HomeFeedResult(
            videos: [
              _videoEvent(firstPages.toRadixString(16).padLeft(64, '0')),
            ],
            paginationCursor: 'page-$firstPages',
            hasMore: true,
          );
        });
        final container = createContainer(adaptiveClassics: true);
        addTearDown(container.dispose);
        await container.read(funnelcakeAvailableProvider.future);
        await container.read(classicVinesFeedProvider.future);
        final next = container
            .read(classicVinesFeedProvider.notifier)
            .loadMore();
        await pageStarted.future;
        privacyChanges.add(null);
        privacyChanges.add(null);
        await container.pump();
        await container.read(classicVinesFeedProvider.future);
        pending.complete(
          HomeFeedResult(
            videos: [_videoEvent('obsolete')],
            paginationCursor: 'obsolete',
            hasMore: true,
          ),
        );
        await next;
        expect(
          container
              .read(classicVinesFeedProvider)
              .value!
              .videos
              .map((v) => v.id),
          [2.toRadixString(16).padLeft(64, '0')],
        );
      },
    );

    test(
      'late pagination failure cannot restore a previous account grid',
      () async {
        final pending = Completer<HomeFeedResult>();
        final pageStarted = Completer<void>();
        var firstPages = 0;
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            archiveOnly: any(named: 'archiveOnly'),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#cursor] != null) {
            pageStarted.complete();
            return pending.future;
          }
          return HomeFeedResult(
            videos: [
              _videoEvent((++firstPages).toRadixString(16).padLeft(64, '0')),
            ],
            paginationCursor: 'page-$firstPages',
            hasMore: true,
          );
        });
        final container = createContainer();
        addTearDown(container.dispose);
        await container.read(funnelcakeAvailableProvider.future);
        await container.read(classicVinesFeedProvider.future);
        final next = container
            .read(classicVinesFeedProvider.notifier)
            .loadMore();
        await pageStarted.future;
        (container.read(currentAuthStateProvider.notifier) as _TestCurrentAuth)
            .signIn();
        await container.pump();
        await container.read(classicVinesFeedProvider.future);
        pending.completeError(Exception('viewer changed'));
        await next;
        expect(
          container
              .read(classicVinesFeedProvider)
              .value!
              .videos
              .map((v) => v.id),
          [2.toRadixString(16).padLeft(64, '0')],
        );
      },
    );

    test(
      'the camera-verified setting starts the ranked window over, so its old '
      'cursor never reaches the replaced repository',
      () async {
        // The recommendation server rejects a cursor from another repository's
        // browsing session.
        VideosRepository repositoryWith(String name) {
          final repository = _repositoryHidingNothing();
          when(
            () => repository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: any(named: 'archiveOnly'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor];
            if (cursor == null) {
              return HomeFeedResult(
                videos: [_videoEvent('$name-first')],
                paginationCursor: '$name-cursor',
                hasMore: true,
                recommendationPageCount: 1,
              );
            }
            if (cursor != '$name-cursor') {
              throw const FunnelcakeException('Cursor context changed');
            }
            return HomeFeedResult(
              videos: [_videoEvent('$name-next')],
              hasMore: false,
              recommendationPageCount: 1,
            );
          });
          return repository;
        }

        var repository = repositoryWith('before');
        final container = createContainer(
          repository: () => repository,
          adaptiveClassics: true,
        );
        addTearDown(container.dispose);
        await container.read(funnelcakeAvailableProvider.future);
        Future<List<String>> gridIds() async => (await container.read(
          classicVinesFeedProvider.future,
        )).videos.map((video) => video.id).toList();
        expect(await gridIds(), ['before-first']);

        repository = repositoryWith('after');
        container.invalidate(videosRepositoryProvider);
        container
            .read(videoProvenanceFilterVersionProvider.notifier)
            .increment();
        await container.pump();
        expect(await gridIds(), ['after-first']);

        await container.read(classicVinesFeedProvider.notifier).loadMore();
        expect(await gridIds(), ['after-first', 'after-next']);
      },
    );

    group('account gate changes', () {
      void stubPages(List<HomeFeedResult> firstPages) {
        var index = 0;
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            archiveOnly: any(named: 'archiveOnly'),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#cursor] != null) {
            return HomeFeedResult(
              videos: [_videoEvent('next-page')],
              hasMore: false,
            );
          }
          return firstPages[index++];
        });
      }

      Future<List<String>> gridIds(ProviderContainer container) async =>
          (await container.read(
            classicVinesFeedProvider.future,
          )).videos.map((video) => video.id).toList();

      test(
        'keeps an archive grid and its cursor when eligibility arrives',
        () async {
          stubPages([
            HomeFeedResult(
              videos: [_videoEvent('archive')],
              paginationCursor: 'classic-offset:50',
              hasMore: true,
            ),
          ]);
          final container = createContainer(eligible: false);
          addTearDown(container.dispose);
          await container.read(funnelcakeAvailableProvider.future);
          expect(await gridIds(container), ['archive']);

          container.read(_eligibilityProvider.notifier).setEligible(true);
          await container.pump();

          expect(await gridIds(container), ['archive']);
          await container.read(classicVinesFeedProvider.notifier).loadMore();
          expect(await gridIds(container), ['archive', 'next-page']);
          verify(
            () => mockVideosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              skipCache: any(named: 'skipCache'),
            ),
          ).called(1);
          verify(
            () => mockVideosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: 'classic-offset:50',
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).called(1);
        },
      );

      test(
        'archive pagination survives an eligibility and context rollover',
        () async {
          final api = _MockFunnelcakeApiClient();
          final nostr = _MockNostrClient();
          when(() => nostr.publicKey).thenReturn('');
          when(() => api.isAvailable).thenReturn(true);
          when(() => api.isDisposed).thenReturn(false);
          when(
            () => api.getBulkVideoStats(any()),
          ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
          registerFallbackValue(
            const ClassicRecommendationsRequest(seed: 'test-session'),
          );
          var context = 0;
          var recommendationRequests = 0;
          when(
            () => api.getClassicRecommendations(request: any(named: 'request')),
          ).thenAnswer((_) async {
            recommendationRequests++;
            if (context == 0) {
              throw const FunnelcakeException('Ranking unavailable');
            }
            return RecommendationsResponse(
              videos: [_archiveStats(99)],
              source: 'mixed',
            );
          });
          final archiveOffsets = <int>[];
          when(
            () => api.getClassicVines(
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer((invocation) async {
            archiveOffsets.add(invocation.namedArguments[#offset] as int);
            final start = archiveOffsets.length == 1 ? 1 : 26;
            return List.generate(25, (index) => _archiveStats(start + index));
          });

          late final ProviderContainer container;
          final repository = VideosRepository(
            nostrClient: nostr,
            funnelcakeApiClient: api,
            classicRecommendationsEnabled: true,
            classicRecommendationsAllowed: () => container.read(
              _eligibilityProvider,
            ),
            classicContextKey: () => context,
          );
          container = createContainer(
            eligible: true,
            repository: () => repository,
          );
          addTearDown(container.dispose);
          await container.read(funnelcakeAvailableProvider.future);
          final original = await gridIds(container);
          expect(
            original,
            unorderedEquals(List.generate(25, (i) => _testId(i + 1))),
          );

          container.read(_eligibilityProvider.notifier).setEligible(false);
          await container.pump();
          context++;
          container.read(_eligibilityProvider.notifier).setEligible(true);
          await container.pump();
          expect(await gridIds(container), original);

          final feed = container.read(classicVinesFeedProvider.notifier);
          await feed.loadMore();
          expect(recommendationRequests, 1);
          expect(
            await gridIds(container),
            unorderedEquals(List.generate(50, (i) => _testId(i + 1))),
          );
          expect(archiveOffsets, [
            archiveOffsets.first,
            archiveOffsets.first + 50,
          ]);

          await feed.refresh();
          expect(await gridIds(container), [_testId(99)]);
          expect(recommendationRequests, 2);
        },
      );

      test('a deduped ranked page keeps its ranked continuation', () async {
        final selected = _videoEvent('ranked');
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer(
          (invocation) async => switch (invocation.namedArguments[#cursor]) {
            null => HomeFeedResult(
              videos: [selected],
              recommendationPageCount: 1,
              paginationCursor: 'ranked-page-2',
              hasMore: true,
            ),
            'ranked-page-2' => HomeFeedResult(
              videos: [selected],
              recommendationPageCount: 1,
              paginationCursor: 'ranked-page-3',
              hasMore: true,
            ),
            'ranked-page-3' => HomeFeedResult(
              videos: [_videoEvent('next-ranked')],
              recommendationPageCount: 1,
            ),
            _ => throw StateError('Unexpected cursor'),
          },
        );
        final container = createContainer(eligible: true);
        addTearDown(container.dispose);
        await container.read(funnelcakeAvailableProvider.future);
        expect(await gridIds(container), ['ranked']);

        final feed = container.read(classicVinesFeedProvider.notifier);
        await feed.loadMore();
        expect(await gridIds(container), ['ranked']);

        await feed.loadMore();
        expect(await gridIds(container), ['ranked', 'next-ranked']);
      });

      test(
        'replaces a personalized grid with the archive when eligibility ends',
        () async {
          stubPages([
            HomeFeedResult(
              videos: [_videoEvent('ranked')],
              paginationCursor: 'adaptive',
              hasMore: true,
              recommendationPageCount: 1,
            ),
            HomeFeedResult(
              videos: [_videoEvent('archive')],
              paginationCursor: 'classic-offset:50',
              hasMore: true,
            ),
          ]);
          final container = createContainer(eligible: true);
          addTearDown(container.dispose);
          await container.read(funnelcakeAvailableProvider.future);
          expect(await gridIds(container), ['ranked']);

          container.read(_eligibilityProvider.notifier).setEligible(false);
          await container.pump();

          expect(await gridIds(container), ['archive']);
        },
      );

      test('a failed refresh preserves the ranked window provenance', () async {
        var ordinaryReads = 0;
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#skipCache] == true) {
            throw StateError('Temporary refresh failure');
          }
          return ordinaryReads++ == 0
              ? HomeFeedResult(
                  videos: [_videoEvent('ranked')],
                  recommendationPageCount: 1,
                )
              : HomeFeedResult(videos: [_videoEvent('archive')]);
        });
        final container = createContainer(eligible: true);
        addTearDown(container.dispose);
        await container.read(funnelcakeAvailableProvider.future);
        expect(await gridIds(container), ['ranked']);

        await container.read(classicVinesFeedProvider.notifier).refresh();
        expect(await gridIds(container), ['ranked']);

        container.read(_eligibilityProvider.notifier).setEligible(false);
        await container.pump();

        expect(await gridIds(container), ['archive']);
      });

      test(
        'revocation clears ranked grid and replay while the archive is pending',
        () async {
          final archive = Completer<HomeFeedResult>();
          final ranked = _videoEvent('ranked');
          var reads = 0;
          when(
            () => mockVideosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((_) async {
            if (reads++ == 0) {
              return HomeFeedResult(
                videos: [ranked],
                hasMore: true,
                recommendationPageCount: 1,
              );
            }
            return archive.future;
          });
          final container = createContainer(eligible: true);
          addTearDown(container.dispose);
          await container.read(funnelcakeAvailableProvider.future);
          expect(await gridIds(container), ['ranked']);

          final repository = container.read(feedRepositoryProvider);
          final source = ClassicVinesViewSource(anchor: ranked);
          // Keep playback open through revocation. A one-shot `.first` read
          // cancels its subscription and lets an otherwise unused feed pause.
          final playbackVideos = <List<VideoEvent>>[];
          final playback = repository
              .watchView(source)
              .listen(playbackVideos.add);
          addTearDown(playback.cancel);
          final playbackHasMore = <bool>[];
          final pagination = repository
              .watchHasMore(source)
              .listen(playbackHasMore.add);
          addTearDown(pagination.cancel);
          expect(await repository.watchView(source).first, [ranked]);
          expect(playbackVideos.last, [ranked]);
          expect(playbackHasMore.last, isTrue);
          expect(container.read(classicVinesFeedCountProvider), 1);

          container.read(_eligibilityProvider.notifier).setEligible(false);
          await container.pump();

          expect(reads, 2);
          expect(await repository.watchView(source).first, isEmpty);
          expect(await repository.watchHasMore(source).first, isFalse);
          expect(playbackVideos.last, isEmpty);
          expect(playbackHasMore.last, isFalse);
          expect(container.read(classicVinesFeedCountProvider), 0);

          final archived = _videoEvent('archive');
          archive.complete(HomeFeedResult(videos: [archived]));
          expect(await gridIds(container), ['archive']);
          await container.pump();
          expect(await repository.watchView(source).first, [archived]);
          expect(playbackVideos.last, [archived]);
          expect(container.read(classicVinesFeedCountProvider), 1);
        },
      );

      test('keeps an archive grid when eligibility ends', () async {
        stubPages([
          HomeFeedResult(
            videos: [_videoEvent('archive')],
            paginationCursor: 'classic-offset:50',
            hasMore: true,
          ),
        ]);
        final container = createContainer(eligible: true);
        addTearDown(container.dispose);
        await container.read(funnelcakeAvailableProvider.future);
        expect(await gridIds(container), ['archive']);

        container.read(_eligibilityProvider.notifier).setEligible(false);
        await container.pump();

        expect(await gridIds(container), ['archive']);
        verify(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            skipCache: any(named: 'skipCache'),
          ),
        ).called(1);
      });

      test('a privacy reset still reloads a grid it kept', () async {
        stubPages([
          HomeFeedResult(
            videos: [_videoEvent('archive')],
            paginationCursor: 'classic-offset:50',
            hasMore: true,
          ),
          HomeFeedResult(
            videos: [_videoEvent('ranked')],
            paginationCursor: 'adaptive',
            hasMore: true,
            recommendationPageCount: 1,
          ),
        ]);
        final container = createContainer(eligible: false);
        addTearDown(container.dispose);
        await container.read(funnelcakeAvailableProvider.future);
        await gridIds(container);
        container.read(_eligibilityProvider.notifier).setEligible(true);
        await container.pump();
        expect(await gridIds(container), ['archive']);

        privacyChanges.add(null);
        await container.pump();

        expect(await gridIds(container), ['ranked']);
      });
    });

    test('loads the first classics page through the repository', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      await container.read(funnelcakeAvailableProvider.future);
      final state = await container.read(classicVinesFeedProvider.future);

      expect(state.videos.map((video) => video.id), ['classic-default']);
      expect(state.hasMoreContent, isTrue);
      verify(
        () => mockVideosRepository.getClassicVideos(
          limit: 50,
        ),
      ).called(1);
    });

    test('filters repository classics through app feed filters', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      when(
        () => mockVideosRepository.getClassicVideos(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer(
        (_) async => HomeFeedResult(
          videos: [
            _videoEvent('classic-supported'),
            _videoEvent('classic-blocked', pubkey: 'blocked-author'),
            _videoEvent(
              'classic-webm',
              videoUrl: 'https://example.com/classic-webm.webm',
            ),
          ],
          paginationCursor: 'classic-offset:50',
          hasMore: true,
        ),
      );
      final filteredIds = <List<String>>[];
      when(
        () => mockVideosRepository.applyContentPreferences(
          any(),
          onHidden: any(named: 'onHidden'),
        ),
      ).thenAnswer((
        invocation,
      ) {
        final videos = invocation.positionalArguments.first as List<VideoEvent>;
        filteredIds.add(videos.map((video) => video.id).toList());
        return videos
            .where((video) => video.pubkey != 'blocked-author')
            .toList();
      });

      final container = createContainer();
      addTearDown(container.dispose);

      await container.read(funnelcakeAvailableProvider.future);
      final state = await container.read(classicVinesFeedProvider.future);

      expect(state.videos.map((video) => video.id), ['classic-supported']);
      expect(filteredIds, [
        ['classic-supported', 'classic-blocked'],
      ]);
    });

    test('refresh requests a fresh repository page', () async {
      var calls = 0;
      when(
        () => mockVideosRepository.getClassicVideos(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer((invocation) async {
        calls++;
        return HomeFeedResult(
          videos: [_videoEvent('classic-$calls')],
          paginationCursor: 'classic-offset:${calls * 50}',
          hasMore: true,
        );
      });

      final container = createContainer();
      addTearDown(container.dispose);

      await container.read(funnelcakeAvailableProvider.future);
      await container.read(classicVinesFeedProvider.future);
      for (var i = 0; i < 12; i++) {
        await container.read(classicVinesFeedProvider.notifier).refresh();
      }

      expect(calls, 13);
      verify(
        () => mockVideosRepository.getClassicVideos(
          limit: 50,
          skipCache: true,
        ),
      ).called(12);
    });

    test(
      'tries the next classics page when the first page has no videos',
      () async {
        final cursors = <String?>[];
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          cursors.add(cursor);
          if (cursors.length == 1) {
            return const HomeFeedResult(
              videos: [],
              paginationCursor: 'classic-offset:50',
              hasMore: true,
            );
          }
          return HomeFeedResult(
            videos: [_videoEvent('classic-recovered')],
            paginationCursor: 'classic-offset:100',
            hasMore: true,
          );
        });

        final container = createContainer();
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final state = await container.read(classicVinesFeedProvider.future);

        expect(state.videos.map((video) => video.id), ['classic-recovered']);
        expect(cursors, [null, 'classic-offset:50']);
      },
    );

    test('retries the first page on the current repository', () async {
      final replacement = _repositoryHidingNothing();
      when(
        () => replacement.getClassicVideos(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer(
        (_) async => HomeFeedResult(
          videos: [_videoEvent('classic-current')],
          paginationCursor: 'classic-offset:50',
          hasMore: true,
        ),
      );
      VideosRepository repository = mockVideosRepository;
      late ProviderContainer container;
      when(
        () => mockVideosRepository.getClassicVideos(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer((_) async {
        // The repository is replaced while its read is in flight.
        repository = replacement;
        container.invalidate(videosRepositoryProvider);
        throw Exception('read superseded');
      });
      container = createContainer(repository: () => repository);
      addTearDown(container.dispose);

      await container.read(funnelcakeAvailableProvider.future);
      final state = await container.read(classicVinesFeedProvider.future);

      expect(state.videos.map((video) => video.id), ['classic-current']);
    });

    test(
      'retries the first classics page after a transient API error',
      () async {
        var calls = 0;
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) async {
          calls++;
          if (calls == 1) {
            throw Exception('network unavailable');
          }
          return HomeFeedResult(
            videos: [_videoEvent('classic-retry')],
            paginationCursor: 'classic-offset:50',
            hasMore: true,
          );
        });

        final container = createContainer();
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final state = await container.read(classicVinesFeedProvider.future);

        expect(state.videos.map((video) => video.id), ['classic-retry']);
        expect(calls, 2);
      },
    );

    test(
      'preserves existing videos with an error when refresh API fails',
      () async {
        var calls = 0;
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) async {
          calls++;
          if (calls == 1) {
            return HomeFeedResult(
              videos: [_videoEvent('classic-initial')],
              paginationCursor: 'classic-offset:50',
              hasMore: true,
            );
          }
          throw Exception('server unavailable');
        });

        final container = createContainer();
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final initialState = await container.read(
          classicVinesFeedProvider.future,
        );
        expect(initialState.videos.map((video) => video.id), [
          'classic-initial',
        ]);

        await container.read(classicVinesFeedProvider.notifier).refresh();

        final asyncState = container.read(classicVinesFeedProvider);
        expect(asyncState.hasError, isFalse);

        final refreshedState = asyncState.value!;
        expect(refreshedState.videos.map((video) => video.id), [
          'classic-initial',
        ]);
        expect(refreshedState.isRefreshing, isFalse);
        expect(refreshedState.error, contains('server unavailable'));
      },
    );

    test(
      'preserves existing videos when refresh API returns an empty page',
      () async {
        var calls = 0;
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) async {
          calls++;
          if (calls == 1) {
            return HomeFeedResult(
              videos: [_videoEvent('classic-initial')],
              paginationCursor: 'classic-offset:50',
              hasMore: true,
            );
          }
          return const HomeFeedResult(videos: [], hasMore: false);
        });

        final container = createContainer();
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final initialState = await container.read(
          classicVinesFeedProvider.future,
        );
        expect(initialState.videos.map((video) => video.id), [
          'classic-initial',
        ]);

        await container.read(classicVinesFeedProvider.notifier).refresh();

        final refreshedState = container.read(classicVinesFeedProvider).value!;
        expect(refreshedState.videos.map((video) => video.id), [
          'classic-initial',
        ]);
        expect(refreshedState.isRefreshing, isFalse);
        expect(refreshedState.error, contains('returned no videos'));
      },
    );

    group('when filters hide every classic', () {
      late bool filtersOn;

      setUp(() {
        filtersOn = false;
        stubVideoVisibility(
          mockVideosRepository,
          visibilityPolicy: VideoVisibilityPolicy(
            isSourceHidden: (_) => filtersOn,
            hiddenSourceReason: (_) => FeedHiddenReason.camera,
          ),
        );
        // The relay copies the provider falls back to.
        when(() => mockVideoEventService.discoveryVideos).thenReturn([
          _videoEvent('classic-relay').copyWith(rawTags: {'platform': 'vine'}),
        ]);
      });

      void answerWith(Future<HomeFeedResult> Function() page) => when(
        () => mockVideosRepository.getClassicVideos(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer((_) => page());

      Future<HomeFeedResult> hiddenPage() async => HomeFeedResult(
        videos: [_videoEvent('classic-hidden')],
        hasMore: false,
      );

      Future<HomeFeedResult> failedPage() async =>
          throw Exception('server unavailable');

      Future<ProviderContainer> loadedContainer({
        FunnelcakeAvailable Function() available = _TestFunnelcakeAvailable.new,
      }) async {
        final container = createContainer(available: available);
        addTearDown(container.dispose);
        await container.read(funnelcakeAvailableProvider.future);
        await container.read(classicVinesFeedProvider.future);
        return container;
      }

      test('a refresh the API answered gives the reason', () async {
        final container = await loadedContainer();
        expect(
          container.read(classicVinesFeedProvider).value!.videos,
          isNotEmpty,
        );
        filtersOn = true;
        answerWith(hiddenPage);

        await container.read(classicVinesFeedProvider.notifier).refresh();

        final feed = container.read(classicVinesFeedProvider).value!;
        expect(feed.videos, isEmpty);
        expect(feed.hiddenReasons, {FeedHiddenReason.camera});
        expect(feed.error, isNull);
      });

      test('a failed refresh keeps the grid and its error', () async {
        final container = await loadedContainer();
        filtersOn = true;
        answerWith(failedPage);

        await container.read(classicVinesFeedProvider.notifier).refresh();

        final feed = container.read(classicVinesFeedProvider).value!;
        expect(feed.videos.map((video) => video.id), ['classic-default']);
        expect(feed.hiddenReasons, isEmpty);
        expect(feed.error, contains('server unavailable'));
      });

      test('a refresh that cannot reach the API keeps the grid', () async {
        final container = await loadedContainer(
          available: _FunnelcakeUnavailable.new,
        );
        filtersOn = true;

        await container.read(classicVinesFeedProvider.notifier).refresh();

        final feed = container.read(classicVinesFeedProvider).value!;
        expect(feed.videos.map((video) => video.id), ['classic-relay']);
        expect(feed.hiddenReasons, isEmpty);
      });

      test('a failed first load reports the failure', () async {
        filtersOn = true;
        answerWith(failedPage);

        final container = await loadedContainer();

        final feed = container.read(classicVinesFeedProvider).value!;
        expect(feed.videos, isEmpty);
        expect(feed.hiddenReasons, isEmpty);
        expect(feed.error, contains('server unavailable'));
      });
    });

    test('loadMore appends the next cursor page and dedupes videos', () async {
      when(
        () => mockVideosRepository.getClassicVideos(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          skipCache: any(named: 'skipCache'),
          archiveOnly: any(named: 'archiveOnly'),
        ),
      ).thenAnswer((invocation) async {
        final cursor = invocation.namedArguments[#cursor] as String?;
        if (cursor == null) {
          return HomeFeedResult(
            videos: [_videoEvent('classic-initial')],
            paginationCursor: 'classic-offset:50',
            hasMore: true,
          );
        }
        return HomeFeedResult(
          videos: [
            _videoEvent('classic-initial'),
            _videoEvent('classic-more'),
          ],
          paginationCursor: 'classic-offset:100',
          hasMore: false,
        );
      });

      final container = createContainer();
      addTearDown(container.dispose);

      await container.read(funnelcakeAvailableProvider.future);
      await container.read(classicVinesFeedProvider.future);
      await container.read(classicVinesFeedProvider.notifier).loadMore();

      final state = container.read(classicVinesFeedProvider).value!;
      expect(state.videos.map((video) => video.id), [
        'classic-initial',
        'classic-more',
      ]);
      expect(state.hasMoreContent, isFalse);
      expect(state.isLoadingMore, isFalse);
      verify(
        () => mockVideosRepository.getClassicVideos(
          limit: 50,
          cursor: 'classic-offset:50',
          skipCache: true,
          archiveOnly: true,
        ),
      ).called(1);
    });

    test(
      'loadMore preserves existing videos when the next page fails',
      () async {
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            archiveOnly: any(named: 'archiveOnly'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          if (cursor == null) {
            return HomeFeedResult(
              videos: [_videoEvent('classic-initial')],
              paginationCursor: 'classic-offset:50',
              hasMore: true,
            );
          }
          throw Exception('next page unavailable');
        });

        final container = createContainer();
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        await container.read(classicVinesFeedProvider.future);
        await container.read(classicVinesFeedProvider.notifier).loadMore();

        final state = container.read(classicVinesFeedProvider).value!;
        expect(state.videos.map((video) => video.id), ['classic-initial']);
        expect(state.isLoadingMore, isFalse);
        expect(state.error, contains('next page unavailable'));
      },
    );

    test(
      'a failed refresh does not strand a superseded page load',
      () async {
        final pending = Completer<HomeFeedResult>();
        var reads = 0;
        var firstPages = 0;
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            archiveOnly: any(named: 'archiveOnly'),
          ),
        ).thenAnswer((invocation) async {
          reads++;
          if (invocation.namedArguments[#cursor] != null) {
            return pending.future;
          }
          if (firstPages++ == 0) {
            return HomeFeedResult(
              videos: [_videoEvent('classic-initial')],
              paginationCursor: 'classic-offset:50',
              hasMore: true,
            );
          }
          throw Exception('server unavailable');
        });
        final container = createContainer();
        addTearDown(container.dispose);
        await container.read(funnelcakeAvailableProvider.future);
        await container.read(classicVinesFeedProvider.future);
        final notifier = container.read(classicVinesFeedProvider.notifier);

        final superseded = notifier.loadMore();
        expect(
          container.read(classicVinesFeedProvider).value!.isLoadingMore,
          isTrue,
        );
        await notifier.refresh();
        pending.complete(
          HomeFeedResult(
            videos: [_videoEvent('obsolete')],
            paginationCursor: 'obsolete',
            hasMore: true,
          ),
        );
        await superseded;

        final state = container.read(classicVinesFeedProvider).value!;
        expect(state.error, contains('server unavailable'));
        expect(state.isLoadingMore, isFalse);
        final readsBefore = reads;
        unawaited(notifier.loadMore());
        await pumpEventQueue();
        expect(reads, readsBefore + 1);
      },
    );

    test('stays loading while funnelcake availability is still resolving', () {
      _loadingAvailabilityCompleter = Completer<bool>();

      final container = ProviderContainer(
        overrides: [
          funnelcakeAvailableProvider.overrideWith(
            _LoadingFunnelcakeAvailable.new,
          ),
        ],
      );
      addTearDown(() {
        _loadingAvailabilityCompleter = null;
        container.dispose();
      });

      expect(container.read(classicVinesAvailableProvider).isLoading, isTrue);
    });
  });
}

VideoEvent _videoEvent(
  String id, {
  String? pubkey,
  bool isOriginalVine = false,
  String? videoUrl,
}) {
  return VideoEvent(
    id: id,
    pubkey: pubkey ?? 'author-$id',
    createdAt: DateTime(2026, 3, 17).millisecondsSinceEpoch ~/ 1000,
    content: id,
    timestamp: DateTime(2026, 3, 17),
    title: id,
    videoUrl: videoUrl ?? 'https://example.com/$id.mp4',
    thumbnailUrl: 'https://example.com/$id.jpg',
    originalLoops: 100,
    rawTags: isOriginalVine ? const {'platform': 'vine'} : const {},
  );
}
