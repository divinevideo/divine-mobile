import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/for_you_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/popular_videos_feed_provider.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/geo_blocking_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/stub_video_visibility.dart';

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _AlwaysAvailableFunnelcake extends FunnelcakeAvailable {
  @override
  Future<bool> build() async => true;
}

class _DelayedSecondGeoBlockingService extends GeoBlockingService {
  _DelayedSecondGeoBlockingService(this.secondCallCompleter);

  final Completer<GeoBlockResponse> secondCallCompleter;
  int _callCount = 0;

  @override
  Future<GeoBlockResponse> getGeoInfo() {
    _callCount += 1;
    if (_callCount == 2) {
      return secondCallCompleter.future;
    }
    return Future.value(_geoResponse());
  }
}

void main() {
  group('Explore feed refresh retention', () {
    late SharedPreferences sharedPreferences;
    late _MockVideoEventService mockVideoEventService;
    late _MockContentBlocklistRepository mockBlocklistRepository;
    late _MockVideosRepository mockVideosRepository;
    late _MockFunnelcakeApiClient mockFunnelcakeApiClient;
    late _MockAuthService mockAuthService;
    late _MockNostrClient mockNostrClient;

    setUpAll(() {
      registerFallbackValue(PopularVideosVariant.native);
      registerFallbackValue(Duration.zero);
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      sharedPreferences = await SharedPreferences.getInstance();

      mockVideoEventService = _MockVideoEventService();
      mockBlocklistRepository = _MockContentBlocklistRepository();
      mockVideosRepository = _MockVideosRepository();
      mockFunnelcakeApiClient = _MockFunnelcakeApiClient();
      mockAuthService = _MockAuthService();
      when(() => mockAuthService.authState).thenReturn(AuthState.authenticated);
      when(() => mockAuthService.authStateStream)
          .thenAnswer((_) => const Stream<AuthState>.empty());
      mockNostrClient = _MockNostrClient();

      stubVideoVisibility(mockVideosRepository);
      when(
        () => mockBlocklistRepository.shouldFilterFromFeeds(any()),
      ).thenReturn(false);
      when(
        () => mockAuthService.currentPublicKeyHex,
      ).thenReturn('viewer-pubkey');
      when(
        () => mockAuthService.authenticationSource,
      ).thenReturn(AuthenticationSource.importedKeys);
    });

    test(
      'popular videos keeps existing videos visible while refresh is in flight',
      () async {
        final initialVideos = [_video('popular-initial')];
        final refreshedVideos = [_video('popular-refreshed')];
        final refreshCompleter = Completer<PopularVideosPage>();
        var requestCount = 0;

        when(
          () => mockVideosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) {
          requestCount += 1;
          final skipCache = invocation.namedArguments[#skipCache] as bool?;
          if (requestCount == 1) {
            expect(skipCache, isNot(true));
            return Future.value(_popularPage(initialVideos));
          }
          expect(skipCache, isTrue);
          return refreshCompleter.future;
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            nostrServiceProvider.overrideWithValue(mockNostrClient),
          ],
        );
        addTearDown(container.dispose);

        final subscription = container.listen(
          popularVideosFeedProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);

        final initialState = await container.read(
          popularVideosFeedProvider.future,
        );
        expect(initialState.videos.map((video) => video.id), [
          'popular-initial',
        ]);

        final refreshFuture = container
            .read(popularVideosFeedProvider.notifier)
            .refresh();
        await pumpEventQueue();

        final refreshingState = container.read(popularVideosFeedProvider).value;
        expect(refreshingState, isNotNull);
        expect(refreshingState!.videos.map((video) => video.id), [
          'popular-initial',
        ]);
        expect(refreshingState.isRefreshing, isTrue);

        refreshCompleter.complete(_popularPage(refreshedVideos));
        await refreshFuture;

        final finalState = container.read(popularVideosFeedProvider).value;
        expect(finalState, isNotNull);
        expect(finalState!.videos.map((video) => video.id), [
          'popular-refreshed',
        ]);
        expect(finalState.isRefreshing, isFalse);
        verify(
          () => mockVideosRepository.getPopularVideosPage(
            limit: AppConstants.paginationBatchSize,
            variant: PopularVideosVariant.native,
            skipCache: true,
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).called(1);
      },
    );

    test('popular videos native source uses age-decayed v2 popular', () async {
      when(
        () => mockVideosRepository.getPopularVideosPage(
          limit: any(named: 'limit'),
          until: any(named: 'until'),
          variant: any(named: 'variant'),
          skipCache: any(named: 'skipCache'),
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
        ),
      ).thenAnswer((_) async => _popularPage([_video('popular-age-decayed')]));

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          appReadyProvider.overrideWithValue(true),
          videoEventServiceProvider.overrideWithValue(mockVideoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            mockBlocklistRepository,
          ),
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          nostrServiceProvider.overrideWithValue(mockNostrClient),
        ],
      );
      addTearDown(container.dispose);

      final state = await container.read(popularVideosFeedProvider.future);

      expect(state.videos.map((video) => video.id), ['popular-age-decayed']);
      verify(
        () => mockVideosRepository.getPopularVideosPage(
          limit: AppConstants.paginationBatchSize,
          variant: PopularVideosVariant.native,
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
        ),
      ).called(1);
    });

    test(
      'popular videos exposes selected variant as loading until its page resolves',
      () async {
        final classicCompleter = Completer<PopularVideosPage>();
        final requestedVariants = <PopularVideosVariant>[];

        when(
          () => mockVideosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) {
          final variant =
              invocation.namedArguments[#variant] as PopularVideosVariant;
          requestedVariants.add(variant);
          if (variant == PopularVideosVariant.native) {
            return Future.value(_popularPage([_video('popular-native')]));
          }
          return classicCompleter.future;
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            nostrServiceProvider.overrideWithValue(mockNostrClient),
          ],
        );
        addTearDown(container.dispose);

        final subscription = container.listen(
          popularVideosFeedProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final loadedVariantSubscription = container.listen(
          popularVideosLoadedVariantProvider,
          (_, next) {
            if (next != PopularVideosVariant.classic) return;
            final currentFeed = container.read(popularVideosFeedProvider).value;
            expect(
              currentFeed?.videos.map((video) => video.id),
              ['popular-classic'],
              reason: 'Loaded variant must not update before matching feed data is published.',
            );
          },
        );
        addTearDown(loadedVariantSubscription.close);

        final nativeState = await container.read(
          popularVideosFeedProvider.future,
        );
        expect(nativeState.videos.map((video) => video.id), ['popular-native']);
        expect(
          container.read(popularVideosLoadedVariantProvider),
          PopularVideosVariant.native,
        );

        container.read(popularVideosVariantProvider.notifier).state =
            PopularVideosVariant.classic;
        await pumpEventQueue();

        expect(requestedVariants, [
          PopularVideosVariant.native,
          PopularVideosVariant.classic,
        ]);
        expect(
          container.read(popularVideosLoadedVariantProvider),
          isNull,
          reason: 'The UI must not treat the old Native page as the selected Classic page.',
        );

        classicCompleter.complete(
          _popularPage([_vineArchiveVideo('popular-classic')]),
        );
        final classicState = await container.read(
          popularVideosFeedProvider.future,
        );

        expect(classicState.videos.map((video) => video.id), [
          'popular-classic',
        ]);
        expect(
          container.read(popularVideosLoadedVariantProvider),
          PopularVideosVariant.classic,
        );
      },
    );

    test(
      'popular videos preserves existing videos when refresh fails',
      () async {
        final initialVideos = [_video('popular-initial')];
        var requestCount = 0;

        when(
          () => mockVideosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) {
          requestCount += 1;
          final skipCache = invocation.namedArguments[#skipCache] as bool?;
          if (requestCount == 1) {
            return Future.value(_popularPage(initialVideos));
          }
          expect(skipCache, isTrue);
          throw StateError('age-decayed refresh failed');
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            nostrServiceProvider.overrideWithValue(mockNostrClient),
          ],
        );
        addTearDown(container.dispose);

        final subscription = container.listen(
          popularVideosFeedProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);

        final initialState = await container.read(
          popularVideosFeedProvider.future,
        );
        expect(initialState.videos.map((video) => video.id), [
          'popular-initial',
        ]);

        await container.read(popularVideosFeedProvider.notifier).refresh();

        final finalState = container.read(popularVideosFeedProvider).value;
        expect(finalState, isNotNull);
        expect(finalState!.videos.map((video) => video.id), [
          'popular-initial',
        ]);
        expect(finalState.isRefreshing, isFalse);
        expect(finalState.error, contains('age-decayed refresh failed'));
      },
    );

    test(
      'popular videos keeps a pending page active after a failed refresh',
      () async {
        final pageStarted = Completer<void>();
        final pendingPage = Completer<PopularVideosPage>();
        final cursors = <String?>[];
        when(
          () => mockVideosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          cursors.add(cursor);
          if (invocation.namedArguments[#skipCache] == true) {
            throw StateError('offline');
          }
          if (cursor == null) {
            return _popularPage([_video('first')], nextCursor: 'next');
          }
          if (pageStarted.isCompleted) {
            throw StateError('duplicate page request');
          }
          pageStarted.complete();
          return pendingPage.future;
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            nostrServiceProvider.overrideWithValue(mockNostrClient),
          ],
        );
        addTearDown(container.dispose);
        await container.read(popularVideosFeedProvider.future);
        final feed = container.read(popularVideosFeedProvider.notifier);
        final loading = feed.loadMore();
        await pageStarted.future;
        await feed.refresh();
        final retained = container.read(popularVideosFeedProvider).requireValue;
        expect(retained.error, contains('offline'));
        expect(retained.isLoadingMore, isTrue);
        await feed.loadMore();
        pendingPage.complete(_popularPage([_video('second')], hasMore: false));
        await loading;
        final result = container.read(popularVideosFeedProvider).requireValue;
        expect(result.videos.map((video) => video.id), ['first', 'second']);
        expect(result.isLoadingMore, isFalse);
        expect(cursors, [null, 'next', null]);
      },
    );

    test(
      'popular videos load more uses opaque cursor and filters duplicates',
      () async {
        final initialRawVideos = [
          _video('popular-initial'),
          for (var i = 1; i < AppConstants.paginationBatchSize; i++)
            _vineArchiveVideo('popular-vine-$i', createdAt: 1_742_169_600 - i),
        ];
        final loadMoreRawVideos = [
          _video('popular-initial'),
          _video('popular-more'),
        ];
        const oldestInitialCursor =
            '${1_742_169_600 - (AppConstants.paginationBatchSize - 1)}';
        final requestedCursors = <String?>[];

        when(
          () => mockVideosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          requestedCursors.add(cursor);
          if (cursor == null) {
            return _popularPage(
              initialRawVideos,
              nextCursor: oldestInitialCursor,
            );
          }
          if (cursor == oldestInitialCursor) {
            return _popularPage(loadMoreRawVideos, hasMore: false);
          }
          throw StateError('unexpected cursor $cursor');
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            nostrServiceProvider.overrideWithValue(mockNostrClient),
          ],
        );
        addTearDown(container.dispose);

        final subscription = container.listen(
          popularVideosFeedProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);

        final initialState = await container.read(
          popularVideosFeedProvider.future,
        );
        expect(initialState.videos.map((video) => video.id), [
          'popular-initial',
        ]);
        expect(initialState.hasMoreContent, isTrue);

        await container.read(popularVideosFeedProvider.notifier).loadMore();

        final finalState = container.read(popularVideosFeedProvider).value;
        expect(finalState, isNotNull);
        expect(finalState!.videos.map((video) => video.id), [
          'popular-initial',
          'popular-more',
        ]);
        expect(finalState.hasMoreContent, isFalse);
        expect(finalState.isLoadingMore, isFalse);
        expect(requestedCursors, [null, oldestInitialCursor]);
      },
    );

    group('Popular competing page requests', () {
      late ProviderContainer container;
      late PopularVideosFeed feed;
      final requests = <String?>[];
      final skippedCache = <bool>[];
      late Completer<PopularVideosPage> pending;
      Completer<PopularVideosPage>? refreshResult;
      Completer<PopularVideosPage>? nextPage;
      late Completer<void> refreshStarted;
      late Completer<void> started;

      setUp(() async {
        requests.clear();
        skippedCache.clear();
        refreshResult = null;
        nextPage = null;
        refreshStarted = Completer<void>();
        pending = Completer<PopularVideosPage>();
        started = Completer<void>();
        when(
          () => mockVideosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          requests.add(cursor);
          skippedCache.add(invocation.namedArguments[#skipCache] as bool);
          if (requests.length == 1) {
            return _popularPage([_video('initial')], nextCursor: 'old');
          }
          if (requests.length == 2) {
            started.complete();
            return pending.future;
          }
          if (cursor != null) {
            if (nextPage case final next?) return next.future;
            return _popularPage([_video('more')], hasMore: false);
          }
          if (refreshResult case final refresh?) {
            refreshStarted.complete();
            return refresh.future;
          }
          if (invocation.namedArguments[#variant] ==
              PopularVideosVariant.classic) {
            return _popularPage([
              _vineArchiveVideo('classic'),
            ], nextCursor: 'archive');
          }
          return _popularPage([_video('fresh')], nextCursor: 'new');
        });

        container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            nostrServiceProvider.overrideWithValue(mockNostrClient),
          ],
        );
        addTearDown(container.dispose);
        final subscription = container.listen(
          popularVideosFeedProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await container.read(popularVideosFeedProvider.future);
        feed = container.read(popularVideosFeedProvider.notifier);
      });

      for (final fail in [false, true]) {
        test('a late page cannot undo a refresh (failure: $fail)', () async {
          final loading = feed.loadMore();
          await started.future;
          await feed.refresh();
          if (fail) {
            pending.completeError(Exception('offline'));
          } else {
            pending.complete(
              _popularPage([_video('stale')], nextCursor: 'stale'),
            );
          }
          await loading;

          final current = container
              .read(popularVideosFeedProvider)
              .requireValue;
          expect(current.videos.map((v) => v.id), ['fresh']);
          expect(current.error, isNull);
          await feed.loadMore();
          expect(requests, [null, 'old', null, 'new']);
        });
      }

      test('scrolling during refresh cannot start the old page', () async {
        final refreshing = feed.refresh();
        await started.future;
        await feed.loadMore();
        pending.completeError(Exception('offline'));
        await refreshing;

        final current = container.read(popularVideosFeedProvider).requireValue;
        expect(current.isRefreshing, isFalse);
        expect(current.isLoadingMore, isFalse);
        expect(current.videos.single.id, 'initial');
        await feed.loadMore();
        expect(requests, [null, null, 'old']);
      });

      for (final pageFirst in [true, false]) {
        test(
          'a failed refresh keeps the active page (page first: $pageFirst)',
          () async {
            final loading = feed.loadMore();
            await started.future;
            final refresh = refreshResult = Completer<PopularVideosPage>();
            final refreshing = feed.refresh();
            await refreshStarted.future;

            Future<void> finishPage() async {
              pending.complete(
                _popularPage([_video('second')], nextCursor: 'third'),
              );
              await loading;
            }

            if (pageFirst) {
              await finishPage();
              expect(
                container
                    .read(popularVideosFeedProvider)
                    .requireValue
                    .isRefreshing,
                isTrue,
              );
            }
            refresh.completeError(Exception('offline'));
            await refreshing;
            final retained = container
                .read(popularVideosFeedProvider)
                .requireValue;
            expect(retained.error, contains('offline'));
            expect(retained.isLoadingMore, !pageFirst);
            if (!pageFirst) {
              await feed.loadMore();
              await finishPage();
            }

            final current = container
                .read(popularVideosFeedProvider)
                .requireValue;
            expect(current.videos.map((v) => v.id), ['initial', 'second']);
            expect(current.isLoadingMore, isFalse);
            expect(current.isRefreshing, isFalse);
            await feed.loadMore();
            expect(requests, [null, 'old', null, 'third']);
          },
        );
      }

      test('a late refresh cannot replace a different variant', () async {
        final refreshing = feed.refresh();
        await started.future;
        container.read(popularVideosVariantProvider.notifier).state =
            PopularVideosVariant.classic;
        await container.read(popularVideosFeedProvider.future);
        pending.complete(_popularPage([_video('stale')], nextCursor: 'stale'));
        await refreshing;

        final current = container.read(popularVideosFeedProvider).requireValue;
        expect(current.videos.single.id, 'classic');
        expect(
          container.read(popularVideosLoadedVariantProvider),
          PopularVideosVariant.classic,
        );
        await feed.loadMore();
        expect(requests, [null, null, null, 'archive']);
        // Only the refresh itself skips the cache.
        expect(skippedCache, [false, true, false, false]);
      });

      test('simultaneous load requests share one continuation', () async {
        final loading = feed.loadMore();
        final duplicate = feed.loadMore();
        await started.future;
        pending.complete(_popularPage([_video('more')], hasMore: false));
        await Future.wait([loading, duplicate]);
        expect(requests, [null, 'old']);
        expect(
          container
              .read(popularVideosFeedProvider)
              .requireValue
              .videos
              .map((v) => v.id),
          ['initial', 'more'],
        );
      });

      test('a second refresh while one runs sends no request', () async {
        final refreshing = feed.refresh();
        await started.future;
        await feed.refresh();
        pending.complete(_popularPage([_video('fresh')], nextCursor: 'new'));
        await refreshing;

        expect(requests, [null, null]);
        final current = container.read(popularVideosFeedProvider).requireValue;
        expect(current.videos.single.id, 'fresh');
        expect(current.isRefreshing, isFalse);
      });

      test('a refresh during a variant load keeps that load', () async {
        container.read(popularVideosVariantProvider.notifier).state =
            PopularVideosVariant.classic;
        await started.future;
        await feed.refresh();
        pending.complete(
          _popularPage([_vineArchiveVideo('classic')], nextCursor: 'archive'),
        );

        final current = await container.read(popularVideosFeedProvider.future);
        expect(current.videos.map((video) => video.id), ['classic']);
        await feed.loadMore();
        expect(requests, [null, null, 'archive']);
      });

      test('a failed refresh cannot mark a different variant', () async {
        final refreshing = feed.refresh();
        await started.future;
        container.read(popularVideosVariantProvider.notifier).state =
            PopularVideosVariant.classic;
        await container.read(popularVideosFeedProvider.future);
        pending.completeError(Exception('offline'));
        await refreshing;

        final current = container.read(popularVideosFeedProvider).requireValue;
        expect(current.videos.single.id, 'classic');
        expect(current.error, isNull);
      });

      test('a late first page cannot move a newer variant', () async {
        container.invalidate(popularVideosFeedProvider);
        await started.future;
        container.read(popularVideosVariantProvider.notifier).state =
            PopularVideosVariant.classic;
        await container.read(popularVideosFeedProvider.future);
        pending.complete(_popularPage([_video('stale')], nextCursor: 'stale'));
        await pumpEventQueue();

        expect(
          container.read(popularVideosLoadedVariantProvider),
          PopularVideosVariant.classic,
        );
        await feed.loadMore();
        expect(requests, [null, null, null, 'archive']);
      });

      test('a load waiting on a replaced build cannot block paging', () async {
        container.invalidate(popularVideosFeedProvider);
        await started.future;
        final waiting = feed.loadMore();
        container.read(popularVideosVariantProvider.notifier).state =
            PopularVideosVariant.classic;
        await container.read(popularVideosFeedProvider.future);
        pending.complete(_popularPage([_video('stale')], nextCursor: 'stale'));
        await waiting;

        expect(
          container.read(popularVideosFeedProvider).requireValue.isLoadingMore,
          isFalse,
        );
        await feed.loadMore();
        expect(requests, [null, null, null, 'archive']);
      });

      test('a refreshed page keeps its relay data when paging fails', () async {
        final pubkey = 'a' * 64;
        final eventId = 'b' * 64;
        final relayEvents = Completer<List<Event>>();
        when(
          () => mockNostrClient.queryEvents(
            any(),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((_) => relayEvents.future);
        String? proof() => container
            .read(popularVideosFeedProvider)
            .requireValue
            .videos
            .single
            .rawTags['verification'];

        final refreshing = feed.refresh();
        await started.future;
        // Compact rawTags (< 4 entries) triggers background enrichment.
        pending.complete(
          _popularPage([
            _video(eventId, pubkey: pubkey, rawTags: const {'d': 'seed'}),
          ], nextCursor: 'new'),
        );
        await refreshing;
        final next = nextPage = Completer<PopularVideosPage>();
        final loading = feed.loadMore();
        relayEvents.complete([
          Event(
            pubkey,
            34236,
            [
              ['d', 'seed'],
              ['verification', 'proof'],
            ],
            '',
            createdAt: 1_742_169_600,
          )..id = eventId,
        ]);
        await pumpEventQueue();
        expect(proof(), 'proof');

        next.completeError(Exception('offline'));
        await loading;
        expect(proof(), 'proof');
      });

      test('ignores enrichment from a superseded page after refresh', () async {
        final syntheticPubkey = 'a' * 64;
        final syntheticEventId = 'b' * 64;
        final enrichmentStarted = Completer<void>();
        final enrichmentResult = Completer<List<Event>>();
        var enrichCalls = 0;

        when(
          () => mockNostrClient.queryEvents(
            any(),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((_) {
          enrichCalls += 1;
          if (enrichCalls == 1) {
            enrichmentStarted.complete();
            return enrichmentResult.future;
          }
          return Future.value(const <Event>[]);
        });

        var pageCalls = 0;
        when(
          () => mockVideosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((_) async {
          pageCalls += 1;
          if (pageCalls == 1) {
            // Compact rawTags (< 4 entries) triggers background enrichment.
            return _popularPage([
              _video(
                syntheticEventId,
                pubkey: syntheticPubkey,
                rawTags: const {'d': 'seed'},
              ),
            ]);
          }
          return _popularPage([
            _video(
              syntheticEventId,
              pubkey: syntheticPubkey,
              rawTags: const {
                'd': 'seed',
                'title': 'fresh-title',
                'verification': 'fresh-proof',
                'x': '1',
              },
            ),
          ]);
        });

        final enrichContainer = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            nostrServiceProvider.overrideWithValue(mockNostrClient),
          ],
        );
        addTearDown(enrichContainer.dispose);
        final sub = enrichContainer.listen(
          popularVideosFeedProvider,
          (_, _) {},
        );
        addTearDown(sub.close);

        await enrichContainer.read(popularVideosFeedProvider.future);
        await enrichmentStarted.future;

        await enrichContainer
            .read(popularVideosFeedProvider.notifier)
            .refresh();

        final staleEvent = Event(
          syntheticPubkey,
          34236,
          [
            ['d', 'seed'],
            ['title', 'stale-title'],
            ['verification', 'stale-proof'],
          ],
          'stale content',
          createdAt: 1_742_169_600,
        )..id = syntheticEventId;
        enrichmentResult.complete([staleEvent]);
        await pumpEventQueue();

        final current = enrichContainer
            .read(popularVideosFeedProvider)
            .requireValue;
        expect(current.videos.single.rawTags['verification'], 'fresh-proof');
      });
    });

    group('Popular with real VideosRepository API errors', () {
      late VideosRepository realVideosRepository;
      late List<String?> requestedCursors;

      setUp(() {
        requestedCursors = <String?>[];
        when(() => mockFunnelcakeApiClient.isAvailable).thenReturn(true);
        when(
          () => mockFunnelcakeApiClient.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        when(
          () => mockNostrClient.queryEvents(
            any(),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((_) async => const <Event>[]);
        realVideosRepository = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeApiClient,
        );
      });

      for (final fail in [false, true]) {
        test(
          'leaving the app mid-refresh asks the API again (failure: $fail)',
          () async {
            final refreshStarted = Completer<void>();
            final refreshResult = Completer<V2PopularVideosResponse>();
            var callCount = 0;
            when(
              () => mockFunnelcakeApiClient.getV2PopularVideosPage(
                variant: any(named: 'variant'),
                limit: any(named: 'limit'),
                cursor: any(named: 'cursor'),
                before: any(named: 'before'),
                preferredLanguages: any(named: 'preferredLanguages'),
                viewerCountry: any(named: 'viewerCountry'),
              ),
            ).thenAnswer((_) async {
              callCount += 1;
              if (callCount == 2) {
                refreshStarted.complete();
                return refreshResult.future;
              }
              if (callCount > 2 && fail) {
                throw const FunnelcakeException('upstream 503');
              }
              return V2PopularVideosResponse(
                videos: [_videoStats(callCount == 1 ? 'initial' : 'fresh')],
                hasMore: false,
              );
            });

            final container = ProviderContainer(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
                videoEventServiceProvider.overrideWithValue(
                  mockVideoEventService,
                ),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  mockBlocklistRepository,
                ),
                videosRepositoryProvider.overrideWithValue(
                  VideosRepository(
                    nostrClient: mockNostrClient,
                    funnelcakeApiClient: mockFunnelcakeApiClient,
                    inMemoryFeedCache: InMemoryFeedCache(),
                  ),
                ),
                nostrServiceProvider.overrideWithValue(mockNostrClient),
              ],
            );
            addTearDown(container.dispose);
            final foreground = container.read(appForegroundProvider.notifier)
              ..setForeground(true);
            final sub = container.listen(popularVideosFeedProvider, (_, _) {});
            addTearDown(sub.close);
            await container.read(popularVideosFeedProvider.future);

            final refreshing = container
                .read(popularVideosFeedProvider.notifier)
                .refresh();
            await refreshStarted.future;
            for (final isForeground in [false, true]) {
              foreground.setForeground(isForeground);
              await container.read(popularVideosFeedProvider.future);
            }
            refreshResult.complete(
              V2PopularVideosResponse(
                videos: [_videoStats('late')],
                hasMore: false,
              ),
            );
            await refreshing;

            final current = container
                .read(popularVideosFeedProvider)
                .requireValue;
            expect(current.videos.single.id, fail ? 'initial' : 'fresh');
            expect(current.isRefreshing, isFalse);
          },
        );
      }

      test(
        'keeps visible videos and active continuation when API refresh fails',
        () async {
          final page2Started = Completer<void>();
          final page2Result = Completer<V2PopularVideosResponse>();
          var callCount = 0;

          when(
            () => mockFunnelcakeApiClient.getV2PopularVideosPage(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              before: any(named: 'before'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            requestedCursors.add(cursor);
            callCount += 1;
            if (callCount == 1) {
              return V2PopularVideosResponse(
                videos: [
                  for (var i = 0; i < AppConstants.paginationBatchSize; i++)
                    _videoStats('initial-$i'),
                ],
                hasMore: true,
                nextCursor: 'cursor-2',
              );
            }
            if (callCount == 2) {
              page2Started.complete();
              return page2Result.future;
            }
            if (cursor == null) {
              throw const FunnelcakeException('upstream 503');
            }
            return V2PopularVideosResponse(
              videos: [_videoStats('third')],
              hasMore: false,
            );
          });

          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              appReadyProvider.overrideWithValue(true),
              videoEventServiceProvider.overrideWithValue(
                mockVideoEventService,
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                mockBlocklistRepository,
              ),
              videosRepositoryProvider.overrideWithValue(realVideosRepository),
              nostrServiceProvider.overrideWithValue(mockNostrClient),
            ],
          );
          addTearDown(container.dispose);
          final sub = container.listen(popularVideosFeedProvider, (_, _) {});
          addTearDown(sub.close);

          await container.read(popularVideosFeedProvider.future);
          final feed = container.read(popularVideosFeedProvider.notifier);

          final loading = feed.loadMore();
          await page2Started.future;

          await feed.refresh();

          final afterFailedRefresh = container
              .read(popularVideosFeedProvider)
              .requireValue;
          expect(
            afterFailedRefresh.videos.length,
            AppConstants.paginationBatchSize,
          );
          expect(afterFailedRefresh.error, contains('upstream 503'));
          expect(afterFailedRefresh.isRefreshing, isFalse);
          expect(afterFailedRefresh.isLoadingMore, isTrue);

          page2Result.complete(
            V2PopularVideosResponse(
              videos: [
                for (var i = 0; i < AppConstants.paginationBatchSize; i++)
                  _videoStats('second-$i'),
              ],
              hasMore: true,
              nextCursor: 'cursor-3',
            ),
          );
          await loading;

          final afterPage2 = container
              .read(popularVideosFeedProvider)
              .requireValue;
          expect(
            afterPage2.videos.length,
            AppConstants.paginationBatchSize * 2,
          );
          expect(afterPage2.isLoadingMore, isFalse);
          expect(afterPage2.hasMoreContent, isTrue);

          await feed.loadMore();
          expect(requestedCursors, [null, 'cursor-2', null, 'cursor-3']);
        },
      );

      test(
        'keeps pagination retryable when API loadMore fails',
        () async {
          var loadMoreAttempts = 0;

          when(
            () => mockFunnelcakeApiClient.getV2PopularVideosPage(
              variant: any(named: 'variant'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              before: any(named: 'before'),
              preferredLanguages: any(named: 'preferredLanguages'),
              viewerCountry: any(named: 'viewerCountry'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            requestedCursors.add(cursor);
            if (cursor == null) {
              return V2PopularVideosResponse(
                videos: [
                  for (var i = 0; i < AppConstants.paginationBatchSize; i++)
                    _videoStats('initial-$i'),
                ],
                hasMore: true,
                nextCursor: 'cursor-2',
              );
            }
            loadMoreAttempts += 1;
            if (loadMoreAttempts == 1) {
              throw const FunnelcakeException('timeout');
            }
            return V2PopularVideosResponse(
              videos: [_videoStats('page-2')],
              hasMore: false,
            );
          });

          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              appReadyProvider.overrideWithValue(true),
              videoEventServiceProvider.overrideWithValue(
                mockVideoEventService,
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                mockBlocklistRepository,
              ),
              videosRepositoryProvider.overrideWithValue(realVideosRepository),
              nostrServiceProvider.overrideWithValue(mockNostrClient),
            ],
          );
          addTearDown(container.dispose);
          final sub = container.listen(popularVideosFeedProvider, (_, _) {});
          addTearDown(sub.close);

          await container.read(popularVideosFeedProvider.future);
          final feed = container.read(popularVideosFeedProvider.notifier);

          await feed.loadMore();
          final afterFail = container
              .read(popularVideosFeedProvider)
              .requireValue;
          expect(afterFail.videos.length, AppConstants.paginationBatchSize);
          expect(afterFail.hasMoreContent, isTrue);
          expect(afterFail.isLoadingMore, isFalse);
          expect(afterFail.error, contains('timeout'));

          await feed.loadMore();
          final afterRetry = container
              .read(popularVideosFeedProvider)
              .requireValue;
          expect(
            afterRetry.videos.length,
            AppConstants.paginationBatchSize + 1,
          );
          expect(afterRetry.videos.last.id, 'page-2');
          expect(afterRetry.hasMoreContent, isFalse);
          expect(afterRetry.error, isNull);
          expect(requestedCursors, [null, 'cursor-2', 'cursor-2']);
        },
      );
    });

    test('popular videos does not fall back to native leaderboard', () async {
      when(
        () => mockVideosRepository.getPopularVideosPage(
          limit: any(named: 'limit'),
          until: any(named: 'until'),
          variant: any(named: 'variant'),
          skipCache: any(named: 'skipCache'),
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
        ),
      ).thenThrow(StateError('age-decayed popular unavailable'));

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          appReadyProvider.overrideWithValue(true),
          videoEventServiceProvider.overrideWithValue(mockVideoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            mockBlocklistRepository,
          ),
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          nostrServiceProvider.overrideWithValue(mockNostrClient),
        ],
      );
      addTearDown(container.dispose);

      final state = await container.read(popularVideosFeedProvider.future);

      expect(state.videos, isEmpty);
      expect(state.hasMoreContent, isFalse);
      expect(state.error, contains('age-decayed popular unavailable'));
    });

    test(
      'for you keeps existing videos visible while refresh is in flight',
      () async {
        final refreshCompleter = Completer<HomeFeedResult>();
        final skipCacheRequests = <bool?>[];
        var requestCount = 0;

        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
            readFirstPageRestInBackground: any(
              named: 'readFirstPageRestInBackground',
            ),
          ),
        ).thenAnswer((invocation) {
          skipCacheRequests.add(invocation.namedArguments[#skipCache] as bool?);
          requestCount += 1;
          if (requestCount == 1) {
            return Future.value(_recommendedResult(['for-you-initial']));
          }
          return refreshCompleter.future;
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            authServiceProvider.overrideWithValue(mockAuthService),
            funnelcakeAvailableProvider.overrideWith(
              _AlwaysAvailableFunnelcake.new,
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final subscription = container.listen(forYouFeedProvider, (_, _) {});
        addTearDown(subscription.close);

        final initialState = await container.read(forYouFeedProvider.future);
        expect(initialState.videos.map((video) => video.id), [
          'for-you-initial',
        ]);

        final refreshFuture = container
            .read(forYouFeedProvider.notifier)
            .refresh();
        await pumpEventQueue();

        final refreshingState = container.read(forYouFeedProvider).value;
        expect(refreshingState, isNotNull);
        expect(refreshingState!.videos.map((video) => video.id), [
          'for-you-initial',
        ]);
        expect(refreshingState.isRefreshing, isTrue);

        refreshCompleter.complete(_recommendedResult(['for-you-refreshed']));
        await refreshFuture;

        final finalState = container.read(forYouFeedProvider).value;
        expect(finalState, isNotNull);
        expect(finalState!.videos.map((video) => video.id), [
          'for-you-refreshed',
        ]);
        expect(finalState.isRefreshing, isFalse);
        expect(skipCacheRequests, [false, true]);
      },
    );

    test('for you preserves existing pagination when refresh fails', () async {
      var requestCount = 0;
      final requestedCursors = <String?>[];
      final skipCacheRequests = <bool?>[];

      when(
        () => mockVideosRepository.getRecommendedVideos(
          userPubkey: any(named: 'userPubkey'),
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          skipCache: any(named: 'skipCache'),
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
          readFirstPageRestInBackground: any(
            named: 'readFirstPageRestInBackground',
          ),
        ),
      ).thenAnswer((invocation) {
        requestedCursors.add(invocation.namedArguments[#cursor] as String?);
        skipCacheRequests.add(invocation.namedArguments[#skipCache] as bool?);
        requestCount += 1;
        if (requestCount == 1) {
          return Future.value(
            _recommendedResult(['for-you-initial'], nextCursor: 'cursor-2'),
          );
        }
        if (requestCount == 2) {
          throw StateError('recommendations refresh failed');
        }
        return Future.value(
          _recommendedResult(['for-you-page-2'], nextCursor: 'cursor-3'),
        );
      });

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          appReadyProvider.overrideWithValue(true),
          videoEventServiceProvider.overrideWithValue(mockVideoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            mockBlocklistRepository,
          ),
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          authServiceProvider.overrideWithValue(mockAuthService),
          funnelcakeAvailableProvider.overrideWith(
            _AlwaysAvailableFunnelcake.new,
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(funnelcakeAvailableProvider.future);
      final subscription = container.listen(forYouFeedProvider, (_, _) {});
      addTearDown(subscription.close);

      final initialState = await container.read(forYouFeedProvider.future);
      expect(initialState.videos.map((video) => video.id), ['for-you-initial']);
      expect(initialState.hasMoreContent, isTrue);

      await container.read(forYouFeedProvider.notifier).refresh();

      final refreshedState = container.read(forYouFeedProvider).value;
      expect(refreshedState, isNotNull);
      expect(refreshedState!.videos.map((video) => video.id), [
        'for-you-initial',
      ]);
      expect(refreshedState.hasMoreContent, isTrue);
      expect(refreshedState.isRefreshing, isFalse);
      expect(refreshedState.error, contains('recommendations refresh failed'));

      await container.read(forYouFeedProvider.notifier).loadMore();

      final loadedState = container.read(forYouFeedProvider).value;
      expect(loadedState, isNotNull);
      expect(loadedState!.videos.map((video) => video.id), [
        'for-you-initial',
        'for-you-page-2',
      ]);
      expect(loadedState.hasMoreContent, isTrue);
      expect(requestedCursors, [null, null, 'cursor-2']);
      expect(skipCacheRequests, [false, true, false]);
    });

    test(
      'for you load more uses recommendation cursor and appends unseen videos',
      () async {
        final requestedCursors = <String?>[];
        var recommendationsCallCount = 0;

        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
            readFirstPageRestInBackground: any(
              named: 'readFirstPageRestInBackground',
            ),
          ),
        ).thenAnswer((invocation) {
          requestedCursors.add(invocation.namedArguments[#cursor] as String?);
          recommendationsCallCount += 1;
          if (recommendationsCallCount == 1) {
            return Future.value(
              _recommendedResult([
                'for-you-a',
                'for-you-b',
              ], nextCursor: 'cursor-2'),
            );
          }
          return Future.value(
            _recommendedResult([
              'for-you-b',
              'for-you-c',
            ], nextCursor: 'cursor-3'),
          );
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            authServiceProvider.overrideWithValue(mockAuthService),
            funnelcakeAvailableProvider.overrideWith(
              _AlwaysAvailableFunnelcake.new,
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final subscription = container.listen(forYouFeedProvider, (_, _) {});
        addTearDown(subscription.close);

        final initialState = await container.read(forYouFeedProvider.future);
        expect(initialState.videos.map((video) => video.id), [
          'for-you-a',
          'for-you-b',
        ]);
        expect(initialState.hasMoreContent, isTrue);

        await container.read(forYouFeedProvider.notifier).loadMore();

        final loadedState = container.read(forYouFeedProvider).value;
        expect(loadedState, isNotNull);
        expect(loadedState!.videos.map((video) => video.id), [
          'for-you-a',
          'for-you-b',
          'for-you-c',
        ]);
        expect(loadedState.hasMoreContent, isTrue);
        expect(requestedCursors, [null, 'cursor-2']);
      },
    );
    test(
      'window focus changes retain loaded recommendations and pagination',
      () async {
        final requestedCursors = <String?>[];
        var recommendationsCallCount = 0;

        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
            readFirstPageRestInBackground: any(
              named: 'readFirstPageRestInBackground',
            ),
          ),
        ).thenAnswer((invocation) {
          requestedCursors.add(invocation.namedArguments[#cursor] as String?);
          recommendationsCallCount += 1;
          if (recommendationsCallCount == 1) {
            return Future.value(
              _recommendedResult([
                'for-you-a',
                'for-you-b',
              ], nextCursor: 'cursor-2'),
            );
          }
          return Future.value(
            _recommendedResult([
              'for-you-b',
              'for-you-c',
            ], nextCursor: 'cursor-3'),
          );
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            authServiceProvider.overrideWithValue(mockAuthService),
            funnelcakeAvailableProvider.overrideWith(
              _AlwaysAvailableFunnelcake.new,
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final subscription = container.listen(forYouFeedProvider, (_, _) {});
        addTearDown(subscription.close);

        final initialState = await container.read(forYouFeedProvider.future);
        expect(initialState.videos.map((video) => video.id), [
          'for-you-a',
          'for-you-b',
        ]);
        expect(initialState.hasMoreContent, isTrue);

        await container.read(forYouFeedProvider.notifier).loadMore();

        final loadedState = container.read(forYouFeedProvider).value;
        expect(loadedState, isNotNull);
        expect(loadedState!.videos.map((video) => video.id), [
          'for-you-a',
          'for-you-b',
          'for-you-c',
        ]);
        expect(loadedState.hasMoreContent, isTrue);
        expect(requestedCursors, [null, 'cursor-2']);
        container
            .read(playbackWindowFocusedProvider.notifier)
            .setFocused(false);
        await container.pump();
        expect(container.read(playbackEligibleProvider), isFalse);
        expect(container.read(appReadyProvider), isTrue);
        container.read(playbackWindowFocusedProvider.notifier).setFocused(true);
        await container.pump();
        expect(container.read(playbackEligibleProvider), isTrue);
        final restored = await container.read(forYouFeedProvider.future);
        expect(restored.videos.map((video) => video.id), [
          'for-you-a',
          'for-you-b',
          'for-you-c',
        ]);
        expect(requestedCursors, [null, 'cursor-2']);
        await container.read(forYouFeedProvider.notifier).loadMore();
        expect(requestedCursors, [null, 'cursor-2', 'cursor-3']);
      },
    );

    test(
      'for you collapses a republished coordinate returned twice in one page',
      () async {
        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
            readFirstPageRestInBackground: any(
              named: 'readFirstPageRestInBackground',
            ),
          ),
        ).thenAnswer(
          (_) => Future.value(
            HomeFeedResult(
              videos: [
                _video(
                  'for-you-a',
                  pubkey: 'author-shared',
                  dTag: 'shared-d-tag',
                ),
                _video(
                  'for-you-b',
                  pubkey: 'author-shared',
                  dTag: 'shared-d-tag',
                ),
              ],
            ),
          ),
        );

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            authServiceProvider.overrideWithValue(mockAuthService),
            funnelcakeAvailableProvider.overrideWith(
              _AlwaysAvailableFunnelcake.new,
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final subscription = container.listen(forYouFeedProvider, (_, _) {});
        addTearDown(subscription.close);

        final state = await container.read(forYouFeedProvider.future);
        expect(state.videos.map((video) => video.id), ['for-you-a']);
      },
    );

    test(
      'for you retains the next cursor when offline refresh exhausts fallbacks',
      () async {
        final initial = List.generate(50, (i) => 'video-$i');
        var offline = false;
        when(() => mockFunnelcakeApiClient.isAvailable).thenReturn(true);
        when(() => mockNostrClient.publicKey).thenReturn('');
        when(
          () => mockFunnelcakeApiClient.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) async {
          if (offline) throw const FunnelcakeException('offline');
          if (invocation.namedArguments[#cursor] == 'next') {
            return _recommendationsResponse(['extra'], hasMore: false);
          }
          return _recommendationsResponse(initial, nextCursor: 'next');
        });
        when(
          () => mockFunnelcakeApiClient.getWatchingVideos(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenThrow(const FunnelcakeException('offline'));
        when(
          () => mockNostrClient.queryEvents(
            any(),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => const []);

        final repository = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeApiClient,
        );
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(repository),
            authServiceProvider.overrideWithValue(mockAuthService),
            funnelcakeAvailableProvider.overrideWith(
              _AlwaysAvailableFunnelcake.new,
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final subscription = container.listen(forYouFeedProvider, (_, _) {});
        addTearDown(subscription.close);

        final state = await container.read(forYouFeedProvider.future);
        final first = state.videos.map((video) => video.id).toList();
        expect(first, unorderedEquals(initial));
        final feed = container.read(forYouFeedProvider.notifier);
        offline = true;
        await feed.refresh();

        final retained = container.read(forYouFeedProvider).requireValue;
        expect(retained.videos.map((video) => video.id), first);
        expect(retained.error, contains('offline'));
        expect(retained.hasMoreContent, isTrue);

        offline = false;
        await feed.loadMore();
        final loaded = container.read(forYouFeedProvider).requireValue;
        expect(loaded.videos.map((video) => video.id), [...first, 'extra']);
      },
    );

    test(
      'for you uses repository deep-fetch when the first page is all seen',
      () async {
        when(() => mockFunnelcakeApiClient.isAvailable).thenReturn(true);
        when(() => mockNostrClient.publicKey).thenReturn('');
        when(
          () => mockFunnelcakeApiClient.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer(
          (_) async => _recommendationsResponse([
            'for-you-seen',
          ], nextCursor: 'cursor-2'),
        );
        when(
          () => mockFunnelcakeApiClient.getRecommendations(
            pubkey: any(named: 'pubkey'),
            limit: any(named: 'limit'),
            cursor: 'cursor-2',
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((_) async => _recommendationsResponse(['for-you-fresh']));

        final repository = VideosRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: mockFunnelcakeApiClient,
          seenVideoLookup: SeenVideoLookup(
            wasSeenRecently: (id, {within = const Duration(hours: 24)}) =>
                id == 'for-you-seen',
          ),
        );

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(repository),
            authServiceProvider.overrideWithValue(mockAuthService),
            funnelcakeAvailableProvider.overrideWith(
              _AlwaysAvailableFunnelcake.new,
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final subscription = container.listen(forYouFeedProvider, (_, _) {});
        addTearDown(subscription.close);

        final state = await container.read(forYouFeedProvider.future);
        expect(state.videos.map((video) => video.id), ['for-you-fresh']);
        verify(
          () => mockFunnelcakeApiClient.getRecommendations(
            pubkey: 'viewer-pubkey',
            limit: 50,
            cursor: 'cursor-2',
            seed: any(named: 'seed'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).called(1);
      },
    );

    test('for you cancels a queued cursor request on rebuild', () async {
      final geoCompleter = Completer<GeoBlockResponse>();
      final requests = <String?>[];

      when(
        () => mockVideosRepository.getRecommendedVideos(
          userPubkey: any(named: 'userPubkey'),
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          skipCache: any(named: 'skipCache'),
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
          readFirstPageRestInBackground: any(
            named: 'readFirstPageRestInBackground',
          ),
        ),
      ).thenAnswer((invocation) {
        final cursor = invocation.namedArguments[#cursor] as String?;
        requests.add(cursor);
        return Future.value(
          _recommendedResult(
            cursor == null ? ['for-you-rebuilt'] : ['for-you-page-2'],
            nextCursor: cursor == null ? 'cursor-2' : 'cursor-3',
          ),
        );
      });

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          appReadyProvider.overrideWithValue(true),
          videoEventServiceProvider.overrideWithValue(mockVideoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            mockBlocklistRepository,
          ),
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          authServiceProvider.overrideWithValue(mockAuthService),
          funnelcakeAvailableProvider.overrideWith(
            _AlwaysAvailableFunnelcake.new,
          ),
          geoBlockingServiceProvider.overrideWithValue(
            _DelayedSecondGeoBlockingService(geoCompleter),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(funnelcakeAvailableProvider.future);
      final subscription = container.listen(forYouFeedProvider, (_, _) {});
      addTearDown(subscription.close);

      final initialState = await container.read(forYouFeedProvider.future);
      expect(initialState.hasMoreContent, isTrue);
      expect(requests, [null]);

      final loadMoreFuture = container
          .read(forYouFeedProvider.notifier)
          .loadMore();
      await pumpEventQueue();

      container.read(blocklistVersionProvider.notifier).increment();
      await pumpEventQueue();

      geoCompleter.complete(_geoResponse());
      await loadMoreFuture;
      await pumpEventQueue();

      // The rebuild superseded the page while it was waiting for geo hints.
      // Only the new feed may send a request with the reused cursor.
      expect(requests, [null, null]);

      await container.read(forYouFeedProvider.notifier).loadMore();

      expect(requests, [null, null, 'cursor-2']);

      final loadedState = container.read(forYouFeedProvider).value;
      expect(loadedState, isNotNull);
      expect(loadedState!.videos.map((video) => video.id), [
        'for-you-rebuilt',
        'for-you-page-2',
      ]);
    });

    test(
      'for you ignores stale first page results after a newer rebuild',
      () async {
        final staleRefreshCompleter = Completer<HomeFeedResult>();
        final requestedCursors = <String?>[];
        var requestCount = 0;

        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
            readFirstPageRestInBackground: any(
              named: 'readFirstPageRestInBackground',
            ),
          ),
        ).thenAnswer((invocation) {
          final cursor = invocation.namedArguments[#cursor] as String?;
          requestedCursors.add(cursor);
          requestCount += 1;

          if (cursor != null) {
            return Future.value(
              _recommendedResult(['for-you-page-2'], hasMore: false),
            );
          }
          if (requestCount == 1) {
            return Future.value(
              _recommendedResult(['for-you-initial'], nextCursor: 'cursor-2'),
            );
          }
          if (requestCount == 2) {
            return staleRefreshCompleter.future;
          }
          return Future.value(
            _recommendedResult(['for-you-rebuilt'], nextCursor: 'cursor-3'),
          );
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            authServiceProvider.overrideWithValue(mockAuthService),
            funnelcakeAvailableProvider.overrideWith(
              _AlwaysAvailableFunnelcake.new,
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final subscription = container.listen(forYouFeedProvider, (_, _) {});
        addTearDown(subscription.close);

        final initialState = await container.read(forYouFeedProvider.future);
        expect(initialState.videos.map((video) => video.id), [
          'for-you-initial',
        ]);
        expect(initialState.hasMoreContent, isTrue);

        final refreshFuture = container
            .read(forYouFeedProvider.notifier)
            .refresh();
        await pumpEventQueue();

        container.read(blocklistVersionProvider.notifier).increment();
        await pumpEventQueue();

        final rebuiltState = await container.read(forYouFeedProvider.future);
        expect(rebuiltState.videos.map((video) => video.id), [
          'for-you-rebuilt',
        ]);

        staleRefreshCompleter.complete(
          _recommendedResult([
            'for-you-stale-refresh',
          ], nextCursor: 'stale-cursor'),
        );
        await refreshFuture;
        await pumpEventQueue();

        final afterStaleRefresh = container.read(forYouFeedProvider).value;
        expect(afterStaleRefresh, isNotNull);
        expect(afterStaleRefresh!.videos.map((video) => video.id), [
          'for-you-rebuilt',
        ]);

        await container.read(forYouFeedProvider.notifier).loadMore();

        expect(requestedCursors, [null, null, null, 'cursor-3']);
        final loadedState = container.read(forYouFeedProvider).value;
        expect(loadedState, isNotNull);
        expect(loadedState!.videos.map((video) => video.id), [
          'for-you-rebuilt',
          'for-you-page-2',
        ]);
      },
    );

    test(
      'for you keeps loading when a cursor page adds no visible videos',
      () async {
        final requestedCursors = <String?>[];
        var recommendationsCallCount = 0;

        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
            readFirstPageRestInBackground: any(
              named: 'readFirstPageRestInBackground',
            ),
          ),
        ).thenAnswer((invocation) {
          requestedCursors.add(invocation.namedArguments[#cursor] as String?);
          recommendationsCallCount += 1;
          if (recommendationsCallCount == 1) {
            return Future.value(
              _recommendedResult([
                'for-you-a',
                'for-you-b',
              ], nextCursor: 'cursor-2'),
            );
          }
          if (recommendationsCallCount == 2) {
            return Future.value(
              _recommendedResult([
                'FOR-YOU-A',
                'for-you-b',
              ], nextCursor: 'cursor-3'),
            );
          }
          return Future.value(
            _recommendedResult(
              ['for-you-c'],
              nextCursor: 'cursor-4',
              hasMore: false,
            ),
          );
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            authServiceProvider.overrideWithValue(mockAuthService),
            funnelcakeAvailableProvider.overrideWith(
              _AlwaysAvailableFunnelcake.new,
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final subscription = container.listen(forYouFeedProvider, (_, _) {});
        addTearDown(subscription.close);

        final initialState = await container.read(forYouFeedProvider.future);
        expect(initialState.videos.map((video) => video.id), [
          'for-you-a',
          'for-you-b',
        ]);
        expect(initialState.hasMoreContent, isTrue);

        await container.read(forYouFeedProvider.notifier).loadMore();

        final duplicatePageState = container.read(forYouFeedProvider).value;
        expect(duplicatePageState, isNotNull);
        expect(duplicatePageState!.videos.map((video) => video.id), [
          'for-you-a',
          'for-you-b',
        ]);
        expect(duplicatePageState.hasMoreContent, isTrue);

        await container.read(forYouFeedProvider.notifier).loadMore();

        final nextPageState = container.read(forYouFeedProvider).value;
        expect(nextPageState, isNotNull);
        expect(nextPageState!.videos.map((video) => video.id), [
          'for-you-a',
          'for-you-b',
          'for-you-c',
        ]);
        expect(nextPageState.hasMoreContent, isFalse);
        expect(requestedCursors, [null, 'cursor-2', 'cursor-3']);
      },
    );

    test(
      'for you stops load more when recommendations omit pagination cursor',
      () async {
        var recommendationsCallCount = 0;

        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
            readFirstPageRestInBackground: any(
              named: 'readFirstPageRestInBackground',
            ),
          ),
        ).thenAnswer((_) {
          recommendationsCallCount += 1;
          return Future.value(_recommendedResult(['for-you-legacy']));
        });

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            appReadyProvider.overrideWithValue(true),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            authServiceProvider.overrideWithValue(mockAuthService),
            funnelcakeAvailableProvider.overrideWith(
              _AlwaysAvailableFunnelcake.new,
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final subscription = container.listen(forYouFeedProvider, (_, _) {});
        addTearDown(subscription.close);

        final initialState = await container.read(forYouFeedProvider.future);
        expect(initialState.videos.map((video) => video.id), [
          'for-you-legacy',
        ]);
        expect(initialState.hasMoreContent, isFalse);

        await container.read(forYouFeedProvider.notifier).loadMore();

        final loadedState = container.read(forYouFeedProvider).value;
        expect(loadedState, isNotNull);
        expect(loadedState!.videos.map((video) => video.id), [
          'for-you-legacy',
        ]);
        expect(loadedState.hasMoreContent, isFalse);
        expect(recommendationsCallCount, 1);
      },
    );
  });
}

RecommendationsResponse _recommendationsResponse(
  List<String> ids, {
  String? nextCursor,
  bool hasMore = true,
}) {
  return RecommendationsResponse(
    videos: ids.map(_videoStats).toList(),
    source: 'personalized',
    nextCursor: nextCursor,
    hasMore: hasMore,
  );
}

HomeFeedResult _recommendedResult(
  List<String> ids, {
  String? nextCursor,
  bool hasMore = true,
}) {
  return HomeFeedResult(
    videos: ids.map(_video).toList(),
    paginationCursor: nextCursor,
    hasMore: hasMore,
  );
}

GeoBlockResponse _geoResponse() {
  return GeoBlockResponse(
    blocked: false,
    country: 'UNKNOWN',
    region: 'UNKNOWN',
    city: 'UNKNOWN',
  );
}

PopularVideosPage _popularPage(
  List<VideoEvent> videos, {
  String? nextCursor,
  bool hasMore = true,
}) {
  return PopularVideosPage(
    videos: videos,
    nextCursor: nextCursor,
    hasMore: hasMore,
  );
}

VideoEvent _video(
  String id, {
  String? pubkey,
  String? dTag,
  int createdAt = 1_742_169_600,
  Map<String, String> rawTags = const {
    'd': 'seed',
    'x': '1',
    'y': '2',
    'z': '3',
  },
}) {
  return VideoEvent(
    id: id,
    pubkey: pubkey ?? 'author-$id',
    createdAt: createdAt,
    content: 'video $id',
    timestamp: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
    videoUrl: 'https://example.com/$id.mp4',
    thumbnailUrl: 'https://example.com/$id.jpg',
    rawTags: dTag == null ? rawTags : {...rawTags, 'd': dTag},
    addressableDTag: dTag,
    originalLoops: AppConstants.paginationBatchSize,
  );
}

VideoEvent _vineArchiveVideo(String id, {int createdAt = 1_742_169_600}) {
  return _video(
    id,
    createdAt: createdAt,
    rawTags: const {
      'd': 'seed',
      'x': '1',
      'y': '2',
      'z': '3',
      'platform': 'vine',
    },
  );
}

VideoStats _videoStats(String id, {String? pubkey, String? dTag}) {
  return VideoStats(
    id: id,
    pubkey: pubkey ?? 'author-$id',
    createdAt: DateTime(2026, 3, 17),
    kind: 34236,
    dTag: dTag ?? id,
    title: id,
    thumbnail: 'https://example.com/$id.jpg',
    videoUrl: 'https://example.com/$id.mp4',
    reactions: 0,
    comments: 0,
    reposts: 0,
    engagementScore: 0,
  );
}
