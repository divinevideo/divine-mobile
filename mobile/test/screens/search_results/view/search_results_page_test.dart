import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_cache/media_cache.dart' show CancellableCacheOperation;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/hashtag_search/hashtag_search_bloc.dart';
import 'package:openvine/blocs/list_search/list_search_bloc.dart';
import 'package:openvine/blocs/nostr_id_search/nostr_id_search_cubit.dart';
import 'package:openvine/blocs/search_results_filter/search_results_filter.dart';
import 'package:openvine/blocs/user_search/user_search_bloc.dart';
import 'package:openvine/blocs/video_search/video_search_bloc.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/observability/screen_frame_trace.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/og_viner_cache_provider.dart';
import 'package:openvine/providers/user_ranking_providers.dart';
import 'package:openvine/screens/search_results/view/search_results_page.dart';
import 'package:openvine/screens/search_results/view/search_results_view.dart';
import 'package:openvine/screens/search_results/widgets/widgets.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/og_viner_cache_service.dart';
import 'package:openvine/services/user_ranking/user_ranking_signals_loader.dart';
import 'package:openvine/widgets/og_viner_badge.dart';
import 'package:openvine/widgets/screen_frame_trace_scope.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:user_ranking/user_ranking.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../../helpers/large_screen_layout.dart';
import '../../../helpers/test_provider_overrides.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockHashtagRepository extends Mock implements HashtagRepository {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockPeopleListsRepository extends Mock
    implements PeopleListsRepository {}

const _viewerPubkey =
    '7777777777777777777777777777777777777777777777777777777777777777';

final _profileRepositoryAvailable = StateProvider<bool>((ref) => false);
final _videosRepositorySelection = StateProvider<int>((ref) => 0);
final _curatedRepositorySelection = StateProvider<int>((ref) => 0);
final _rankingLoaderSelection = StateProvider<bool>((ref) => false);
final _profileReadinessSelection = StateProvider<int>((ref) => 0);

class _MockRankingSignalsLoader extends Mock
    implements UserRankingSignalsLoader {}

class _TestNostrSession extends NostrSession {
  _TestNostrSession(this.owner);
  final String owner;
  @override
  NostrSessionReadiness build() =>
      NostrSessionReadiness.identityKnown(pubkey: owner);
}

void main() {
  late _MockRankingSignalsLoader rankingLoader;
  setUp(() {
    rankingLoader = _MockRankingSignalsLoader();
    when(() => rankingLoader.isEligible(any())).thenReturn(true);
    when(() => rankingLoader.load(any())).thenAnswer(
      (invocation) async => {
        for (final key
            in invocation.positionalArguments.single as Iterable<String>)
          key: UserRankingSignals(pubkey: key),
      },
    );
    when(() => rankingLoader.refreshInBackground(any())).thenReturn(null);
  });
  setUpAll(() {
    registerFallbackValue(defaultVideoSearchSort);
    registerFallbackValue(SearchCancellationToken('test-search'));
  });

  group(SearchResultsPage, () {
    late MockProfileRepository mockProfileRepository;
    late _MockVideosRepository mockVideosRepository;
    late _MockHashtagRepository mockHashtagRepository;
    late _MockCuratedListRepository mockCuratedListRepository;
    late _MockPeopleListsRepository mockPeopleListsRepository;

    setUp(() {
      mockProfileRepository = createMockProfileRepository();
      mockVideosRepository = _MockVideosRepository();
      mockHashtagRepository = _MockHashtagRepository();
      mockCuratedListRepository = _MockCuratedListRepository();
      mockPeopleListsRepository = _MockPeopleListsRepository();

      // These policy tests render thumbnails, but must not open the shared
      // disk cache and leave database cleanup work in the merged test isolate.
      final imageCache = createMockMediaCacheManager();
      when(() => imageCache.getFileFromCache(any()))
          .thenAnswer((_) async => null);
      when(
        () => imageCache.cacheFileCancellable(
          any(),
          key: any(named: 'key'),
          authHeaders: any(named: 'authHeaders'),
        ),
      ).thenAnswer(
        (_) => CancellableCacheOperation.fromStream(const Stream.empty()),
      );
      debugImageCacheOverride = imageCache;
    });

    tearDown(() => debugImageCacheOverride = null);

    Widget createTestWidget({
      Override? profileRepositoryOverride,
      Override? rankingLoaderOverride,
      Override? videosRepositoryOverride,
      Override? curatedRepositoryOverride,
      Override? listThumbnailPolicyOverride,
      MockFollowRepository? mockFollowRepository,
      List<Override> flagOverrides = const [],
      bool requestFocusOnMount = false,
      String? initialQuery,
      AuthService? authService,
    }) {
      return testMaterialApp(
        home: SearchResultsPage(
          requestFocusOnMount: requestFocusOnMount,
          initialQuery: initialQuery,
        ),
        mockFollowRepository: mockFollowRepository,
        mockAuthService: authService,
        mockProfileRepository: profileRepositoryOverride == null
            ? mockProfileRepository
            : null,
        additionalOverrides: [
          rankingLoaderOverride ??
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
          videosRepositoryOverride ??
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          hashtagRepositoryProvider.overrideWithValue(mockHashtagRepository),
          curatedRepositoryOverride ??
              curatedListRepositoryProvider.overrideWithValue(
                mockCuratedListRepository,
              ),
          peopleListsRepositoryProvider.overrideWithValue(
            mockPeopleListsRepository,
          ),
          ?profileRepositoryOverride,
          listThumbnailPolicyOverride ??
              curatedListThumbnailFilterProvider.overrideWith(
                (ref) =>
                    (_) => false,
              ),
          ...flagOverrides,
        ],
      );
    }

    group('OG Viner badges from video search', () {
      VideoEvent archiveVideo(
        String key, {
        bool verified = false,
        bool unknown = false,
      }) => VideoEvent(
        id: key * 64,
        pubkey: key * 64,
        createdAt: 1451606400,
        timestamp: DateTime.utc(2016),
        content: '',
        authorName: 'Archive creator $key',
        rawTags: const {'platform': 'vine'},
        isVerifiedArchive: verified,
        isArchiveVerificationUnknown: unknown,
      );

      Finder badgeFor(VideoEvent video) => find.descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is SearchVideoTile && widget.video.pubkey == video.pubkey,
        ),
        matching: find.byType(OgVinerBadge),
      );

      Future<OgVinerCacheService> mountSearch(
        WidgetTester tester,
        List<VideoEvent> videos, {
        Stream<List<VideoEvent>>? resultBatches,
        Future<({List<VideoEvent> videos, int totalCount, bool hasMore})>?
        nextPage,
      }) async {
        final cache = OgVinerCacheService();
        when(
          () => mockVideosRepository.searchVideos(
            query: 'archive',
            sort: any(named: 'sort'),
            onApiSettled: any(named: 'onApiSettled'),
          ),
        ).thenAnswer((_) => resultBatches ?? Stream.value(videos));
        when(
          () => mockVideosRepository.searchVideosViaApi(
            query: 'archive',
            offset: 50,
            sort: any(named: 'sort'),
            onContentFiltered: any(named: 'onContentFiltered'),
          ),
        ).thenAnswer(
          (_) =>
              nextPage ??
              Future.value((
                videos: <VideoEvent>[],
                totalCount: videos.length,
                hasMore: false,
              )),
        );
        when(
          () => mockVideosRepository.deduplicateVideosPreservingOrder(any()),
        ).thenAnswer((call) {
          final videos = call.positionalArguments.single as List<VideoEvent>;
          final seen = <String>{};
          return videos.where((video) => seen.add(video.feedDedupKey)).toList();
        });
        // With no AdaptiveLayoutScope above it the grid draws two columns at
        // any width, so in the 800 px default window the third tile is below
        // the window and never built.
        setTestWindowSize(tester, 402, height: 874);
        await tester.pumpWidget(
          createTestWidget(
            flagOverrides: [
              ogVinerCacheServiceProvider.overrideWith((ref) => cache),
            ],
          ),
        );
        final context = tester.element(find.byType(SearchResultsView));
        context.read<SearchResultsFilterCubit>().filterChanged(.videos);
        context.read<VideoSearchBloc>().add(
          const VideoSearchQueryChanged('archive'),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        await tester.pump();
        return cache;
      }

      testWidgets('badges a verified search creator from an empty cache', (
        tester,
      ) async {
        final video = archiveVideo('a', verified: true);
        final cache = await mountSearch(tester, [video]);

        expect(find.byType(SearchVideoTile), findsOneWidget);
        expect(badgeFor(video), findsOneWidget);
        expect(cache.isOgViner(video.pubkey), isTrue);
      });

      testWidgets(
        'badges a same-ID search result when archive verification arrives',
        (
          tester,
        ) async {
          final cached = archiveVideo('a');
          final batches = StreamController<List<VideoEvent>>();
          addTearDown(batches.close);
          batches.add([cached]);
          final cache = await mountSearch(
            tester,
            [cached],
            resultBatches: batches.stream,
          );
          final bloc = tester
              .element(find.byType(SearchResultsView))
              .read<VideoSearchBloc>();
          expect(bloc.state.status, VideoSearchStatus.searching);
          expect(find.byType(SearchVideoTile), findsOneWidget);
          expect(badgeFor(cached), findsNothing);
          expect(cache.isOgViner(cached.pubkey), isFalse);

          batches.add([cached.copyWith(isVerifiedArchive: true)]);
          await tester.pump();
          await tester.pump();

          expect(bloc.state.status, VideoSearchStatus.searching);
          expect(badgeFor(cached), findsOneWidget);
          expect(cache.isOgViner(cached.pubkey), isTrue);
          expect(bloc.state.videos.single.isVerifiedArchive, isTrue);
          expect(
            tester
                .widget<SearchVideoTile>(find.byType(SearchVideoTile))
                .video
                .isVerifiedArchive,
            isTrue,
          );
        },
      );

      testWidgets('badges a newly verified creator on the next search page', (
        tester,
      ) async {
        final first = archiveVideo('a', verified: true);
        final second = archiveVideo('b', verified: true);
        final nextPage =
            Completer<
              ({List<VideoEvent> videos, int totalCount, bool hasMore})
            >();
        final cache = await mountSearch(
          tester,
          [first],
          nextPage: nextPage.future,
        );
        expect(badgeFor(first), findsOneWidget);
        expect(cache.isOgViner(second.pubkey), isFalse);

        tester
            .element(find.byType(SearchResultsView))
            .read<VideoSearchBloc>()
            .add(const VideoSearchLoadMore());
        await tester.pump();
        nextPage.complete((videos: [second], totalCount: 2, hasMore: false));
        await tester.pump();
        await tester.pump();

        expect(find.byType(SearchVideoTile), findsNWidgets(2));
        expect(badgeFor(second), findsOneWidget);
        expect(cache.isOgViner(second.pubkey), isTrue);
      });

      testWidgets('badges the creator when a later page replaces a revision', (
        tester,
      ) async {
        final first = archiveVideo('a');
        final cached = archiveVideo('b').copyWith(
          addressableDTag: 'archived-clip',
          audioEventId: 'd' * 64,
        );
        final replacement = cached.copyWith(
          id: 'e' * 64,
          isVerifiedArchive: true,
          audioEventId: 'f' * 64,
        );
        final nextPage =
            Completer<
              ({List<VideoEvent> videos, int totalCount, bool hasMore})
            >();
        final cache = await mountSearch(
          tester,
          [first, cached],
          nextPage: nextPage.future,
        );
        expect(badgeFor(cached), findsNothing);
        expect(cache.isOgViner(cached.pubkey), isFalse);

        tester
            .element(find.byType(SearchResultsView))
            .read<VideoSearchBloc>()
            .add(const VideoSearchLoadMore());
        await tester.pump();
        nextPage.complete((
          videos: [replacement],
          totalCount: 2,
          hasMore: false,
        ));
        await tester.pump();
        await tester.pump();

        final tiles = tester.widgetList<SearchVideoTile>(
          find.byType(SearchVideoTile),
        );
        expect(tiles.map((tile) => tile.video.id), [first.id, replacement.id]);
        expect(tiles.last.video.audioEventId, replacement.audioEventId);
        expect(badgeFor(replacement), findsOneWidget);
        expect(cache.isOgViner(replacement.pubkey), isTrue);
      });

      testWidgets('hydrates a cached result found again on the next API page', (
        tester,
      ) async {
        final first = archiveVideo('a', verified: true);
        final cached = archiveVideo('b').copyWith(audioEventId: 'd' * 64);
        final verified = archiveVideo('b', verified: true).copyWith(
          addressableDTag: 'archived-clip',
        );
        final newResult = archiveVideo('c');
        final nextPage =
            Completer<
              ({List<VideoEvent> videos, int totalCount, bool hasMore})
            >();
        final cache = await mountSearch(
          tester,
          [first, cached],
          nextPage: nextPage.future,
        );
        expect(badgeFor(cached), findsNothing);

        tester
            .element(find.byType(SearchResultsView))
            .read<VideoSearchBloc>()
            .add(const VideoSearchLoadMore());
        await tester.pump();
        nextPage.complete((
          videos: [newResult, verified],
          totalCount: 3,
          hasMore: false,
        ));
        await tester.pump();
        await tester.pump();

        final tiles = tester.widgetList<SearchVideoTile>(
          find.byType(SearchVideoTile),
        );
        expect(tiles.map((tile) => tile.video.id), [
          first.id,
          cached.id,
          newResult.id,
        ]);
        expect(tiles.elementAt(1).video.audioEventId, cached.audioEventId);
        expect(badgeFor(cached), findsOneWidget);
        expect(cache.isOgViner(cached.pubkey), isTrue);
      });

      testWidgets(
        'keeps tag-only and unknown archive search creators unbadged',
        (
          tester,
        ) async {
          final verified = archiveVideo('a', verified: true);
          final tagged = archiveVideo('c');
          final unknown = archiveVideo('d', unknown: true);
          final cache = await mountSearch(tester, [verified, tagged, unknown]);

          expect(find.byType(SearchVideoTile), findsNWidgets(3));
          expect(badgeFor(verified), findsOneWidget);
          expect(badgeFor(tagged), findsNothing);
          expect(badgeFor(unknown), findsNothing);
          expect(cache.isOgViner(tagged.pubkey), isFalse);
          expect(cache.isOgViner(unknown.pubkey), isFalse);
        },
      );
    });

    testWidgets('traces the page as search while profiles get ready', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          profileRepositoryOverride: profileRepositoryProvider
              .overrideWithValue(null),
        ),
      );
      await tester.pump();

      // Above the readiness gate, whose muted tickers are not a route on top.
      expect(
        tester
            .widget<ScreenFrameTraceScope>(find.byType(ScreenFrameTraceScope))
            .screen,
        TracedScreen.search,
      );
      expect(
        TickerMode.valuesOf(
          tester.element(find.byType(ScreenFrameTraceScope)),
        ).enabled,
        isTrue,
      );
    });

    testWidgets(
      'offstage search cannot claim focus before profiles are ready',
      (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            requestFocusOnMount: true,
            profileRepositoryOverride: profileRepositoryProvider
                .overrideWithValue(null),
          ),
        );
        await tester.pump();
        final editable = tester.widget<EditableText>(
          find.byType(EditableText, skipOffstage: false),
        );
        expect(editable.focusNode.hasFocus, isFalse);
        expect(tester.testTextInput.isVisible, isFalse);
      },
    );

    for (final scenario in [
      (name: 'empty search', query: '', explicitFocus: false, focused: true),
      (
        name: 'explicit-focus search',
        query: 'cats',
        explicitFocus: true,
        focused: true,
      ),
      (
        name: 'prefilled search',
        query: 'cats',
        explicitFocus: false,
        focused: false,
      ),
    ]) {
      testWidgets(
        '${scenario.name} preserves mount focus intent until profiles become ready',
        (tester) async {
          await tester.pumpWidget(
            createTestWidget(
              initialQuery: scenario.query,
              requestFocusOnMount: scenario.explicitFocus,
              profileRepositoryOverride: profileRepositoryProvider.overrideWith(
                (ref) => ref.watch(_profileRepositoryAvailable)
                    ? mockProfileRepository
                    : null,
              ),
            ),
          );
          await tester.pump();
          final hidden = tester.state<EditableTextState>(
            find.byType(EditableText, skipOffstage: false),
          );
          expect(hidden.widget.focusNode.hasFocus, isFalse);
          expect(tester.testTextInput.isVisible, isFalse);
          final container = ProviderScope.containerOf(
            tester.element(find.byType(SearchResultsPage)),
          );
          container.read(_profileRepositoryAvailable.notifier).state = true;
          await tester.pump();
          await tester.pump();
          final visible = tester.state<EditableTextState>(
            find.byType(EditableText),
          );
          expect(visible, same(hidden));
          expect(visible.widget.focusNode.hasFocus, scenario.focused);
          expect(tester.testTextInput.isVisible, scenario.focused);
          visible.widget.focusNode.unfocus();
          await tester.pump();
          container.read(_profileRepositoryAvailable.notifier).state = false;
          await tester.pump();
          container.read(_profileRepositoryAvailable.notifier).state = true;
          await tester.pump();
          await tester.pump();
          expect(visible.widget.focusNode.hasFocus, isFalse);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 350));
        },
      );
    }

    testWidgets('Nostr resolver follows edits through profile readiness', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          profileRepositoryOverride: profileRepositoryProvider.overrideWith(
            (ref) => ref.watch(_profileRepositoryAvailable)
                ? mockProfileRepository
                : null,
          ),
        ),
      );
      final view = find.byType(SearchResultsView, skipOffstage: false);
      final context = tester.element(view);
      final container = ProviderScope.containerOf(context);
      final controller = tester
          .widget<TextField>(find.byType(TextField, skipOffstage: false))
          .controller!;
      controller.text = 'cats';
      await tester.pump();
      expect(
        tester.element(view).read<NostrIdSearchCubit>().state.query,
        'cats',
      );
      container.read(_profileRepositoryAvailable.notifier).state = true;
      await tester.pump();
      expect(
        tester.element(view).read<NostrIdSearchCubit>().state.query,
        'cats',
      );
      controller.text = 'dogs';
      await tester.pump();
      expect(
        tester.element(view).read<NostrIdSearchCubit>().state.query,
        'dogs',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
    });

    testWidgets(
      'same-owner fresh profiles retain loaded pages and continue pagination',
      (tester) async {
        final fresh = createMockProfileRepository();
        when(
          () => mockVideosRepository.searchVideos(
            query: any(named: 'query'),
            sort: any(named: 'sort'),
            onApiSettled: any(named: 'onApiSettled'),
          ),
        ).thenAnswer((_) => Stream.value(const <VideoEvent>[]));
        when(
          () => mockHashtagRepository.searchHashtags(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => const <String>[]);
        when(() => mockCuratedListRepository.searchAllLists(any()))
            .thenAnswer((_) => Stream.value(const <CuratedListSearchResult>[]));

        final first = UserProfile(
          pubkey: 'a' * 64,
          name: 'First',
          createdAt: DateTime.utc(2026),
          eventId: '1' * 64,
          rawData: const {},
        );
        final second = UserProfile(
          pubkey: 'b' * 64,
          name: 'Second',
          createdAt: DateTime.utc(2026),
          eventId: '2' * 64,
          rawData: const {},
        );
        final third = UserProfile(
          pubkey: 'c' * 64,
          name: 'Third',
          createdAt: DateTime.utc(2026),
          eventId: '3' * 64,
          rawData: const {},
        );
        void stub(
          MockProfileRepository repository,
          List<UserProfile> Function(int) page,
        ) {
          when(
            () => repository.searchUsersProgressive(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
              boostPubkeys: any(named: 'boostPubkeys'),
              cancellationToken: any(named: 'cancellationToken'),
            ),
          ).thenAnswer((call) {
            final offset = call.namedArguments[#offset] as int;
            return Stream.value(
              ProgressiveSearchResult(
                profiles: page(offset),
                sources: const {},
                isComplete: true,
                nextRestOffset: offset + 20,
                restHasMore: true,
              ),
            );
          });
        }

        stub(
          mockProfileRepository,
          (offset) => offset == 0 ? [first] : [second],
        );
        stub(fresh, (_) => [third]);
        await tester.pumpWidget(
          createTestWidget(
            profileRepositoryOverride: profileRepositoryProvider.overrideWith(
              (ref) => switch (ref.watch(_profileReadinessSelection)) {
                0 => mockProfileRepository,
                1 => null,
                _ => fresh,
              },
            ),
          ),
        );
        final context = tester.element(find.byType(SearchResultsView));
        final original = context.read<UserSearchBloc>();
        final videos = context.read<VideoSearchBloc>();
        final hashtags = context.read<HashtagSearchBloc>();
        await tester.enterText(find.byType(TextField), 'person');
        await tester.pump(const Duration(milliseconds: 350));
        for (
          var i = 0;
          i < 10 && original.state.status != UserSearchStatus.success;
          i++
        ) {
          await tester.runAsync(() async {});
          await tester.pump();
        }
        expect(original.state.results, [first]);
        original.add(const UserSearchLoadMore());
        for (var i = 0; i < 10 && original.state.results.length < 2; i++) {
          await tester.runAsync(() async {});
          await tester.pump();
        }
        expect(original.state.results, [first, second]);
        final container = ProviderScope.containerOf(context);
        container.read(_profileReadinessSelection.notifier).state = 1;
        await tester.pump();
        container.read(_profileReadinessSelection.notifier).state = 2;
        await tester.pump();
        final current = tester.element(find.byType(SearchResultsView));
        final next = current.read<UserSearchBloc>();
        expect(original.isClosed, isTrue);
        expect(current.read<VideoSearchBloc>(), same(videos));
        expect(current.read<HashtagSearchBloc>(), same(hashtags));
        expect(next.state.query, 'person');
        expect(next.state.results, [first, second]);
        expect(next.state.offset, 40);
        next.add(const UserSearchLoadMore());
        for (var i = 0; i < 10 && next.state.results.length < 3; i++) {
          await tester.runAsync(() async {});
          await tester.pump();
        }
        expect(next.state.results, [first, second, third]);
        verify(
          () => fresh.searchUsersProgressive(
            query: 'person',
            limit: any(named: 'limit'),
            offset: 40,
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'refreshes people dependencies while retaining unrelated search blocs',
      (tester) async {
        final replacement = _MockRankingSignalsLoader();
        await tester.pumpWidget(
          createTestWidget(
            rankingLoaderOverride: userRankingSignalsLoaderProvider
                .overrideWith(
                  (ref) => ref.watch(_rankingLoaderSelection)
                      ? replacement
                      : rankingLoader,
                ),
          ),
        );
        await tester.pump();
        final context = tester.element(find.byType(SearchResultsView));
        final original = context.read<UserSearchBloc>();
        final videos = context.read<VideoSearchBloc>();
        final hashtags = context.read<HashtagSearchBloc>();
        expect(original.isClosed, isFalse);
        final container = ProviderScope.containerOf(context);
        container.read(_rankingLoaderSelection.notifier).state = true;
        await tester.pump();
        await tester.pump();
        expect(original.isClosed, isTrue);
        final refreshedContext = tester.element(find.byType(SearchResultsView));
        expect(refreshedContext.read<VideoSearchBloc>(), same(videos));
        expect(refreshedContext.read<HashtagSearchBloc>(), same(hashtags));
        expect(
          tester.element(find.byType(SearchResultsView)).read<UserSearchBloc>(),
          isNot(same(original)),
        );
      },
    );

    testWidgets(
      'policy and readiness replacements preserve typed query and category',
      (
        tester,
      ) async {
        final replacement = _MockCuratedListRepository();
        final replacementProfile = createMockProfileRepository();
        final pending =
            StreamController<List<CuratedListSearchResult>>.broadcast();
        addTearDown(pending.close);
        final now = DateTime.utc(2026);
        final row = CuratedList(
          id: 'dance',
          name: 'Dance',
          pubkey: 'a' * 64,
          videoEventIds: ['b' * 64],
          thumbnailUrls: const ['https://example.com/visible.jpg'],
          createdAt: now,
          updatedAt: now,
        );
        when(() => mockCuratedListRepository.searchAllLists(any()))
            .thenAnswer((_) => Stream.value([CuratedListSearchResult(row)]));
        when(() => replacement.searchAllLists(any()))
            .thenAnswer((_) => pending.stream);
        when(
          () => mockVideosRepository.searchVideos(
            query: any(named: 'query'),
            sort: any(named: 'sort'),
            onApiSettled: any(named: 'onApiSettled'),
          ),
        ).thenAnswer((_) => Stream.value(const <VideoEvent>[]));
        when(
          () => mockHashtagRepository.searchHashtags(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => const <String>[]);
        for (final profile in [mockProfileRepository, replacementProfile]) {
          when(
            () => profile.searchUsersProgressive(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
              boostPubkeys: any(named: 'boostPubkeys'),
              cancellationToken: any(named: 'cancellationToken'),
            ),
          ).thenAnswer((_) => const Stream<ProgressiveSearchResult>.empty());
        }
        await tester.pumpWidget(
          createTestWidget(
            profileRepositoryOverride: profileRepositoryProvider.overrideWith(
              (ref) => switch (ref.watch(_profileReadinessSelection)) {
                0 => mockProfileRepository,
                1 => null,
                _ => replacementProfile,
              },
            ),
            curatedRepositoryOverride: curatedListRepositoryProvider
                .overrideWith(
                  (ref) => ref.watch(_curatedRepositorySelection) == 0
                      ? mockCuratedListRepository
                      : replacement,
                ),
          ),
        );
        await tester.enterText(find.byType(TextField), 'dance');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.runAsync(() async {});
        await tester.pump();
        final oldBloc = BlocProvider.of<ListSearchBloc>(
          tester.element(find.byType(SearchResultsView)),
        );
        final oldResults = [
          oldBloc,
          BlocProvider.of<VideoSearchBloc>(
            tester.element(find.byType(SearchResultsView)),
          ),
          BlocProvider.of<UserSearchBloc>(
            tester.element(find.byType(SearchResultsView)),
          ),
          BlocProvider.of<HashtagSearchBloc>(
            tester.element(find.byType(SearchResultsView)),
          ),
        ];
        expect(
          oldBloc.state.videoResults.single.list.thumbnailUrls,
          row.thumbnailUrls,
        );
        final category = BlocProvider.of<SearchResultsFilterCubit>(
          tester.element(find.byType(SearchResultsView)),
        );
        category.filterChanged(SearchResultsFilter.lists);
        await tester.pump();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SearchResultsPage)),
        );
        container.read(_curatedRepositorySelection.notifier).state = 1;
        await tester.pump();
        final newBloc = BlocProvider.of<ListSearchBloc>(
          tester.element(find.byType(SearchResultsView)),
        );
        for (final result in oldResults) {
          expect(result.isClosed, isTrue);
        }
        final nextResults = [
          newBloc,
          BlocProvider.of<VideoSearchBloc>(
            tester.element(find.byType(SearchResultsView)),
          ),
          BlocProvider.of<UserSearchBloc>(
            tester.element(find.byType(SearchResultsView)),
          ),
          BlocProvider.of<HashtagSearchBloc>(
            tester.element(find.byType(SearchResultsView)),
          ),
        ];
        expect(
          BlocProvider.of<SearchResultsFilterCubit>(
            tester.element(find.byType(SearchResultsView)),
          ),
          same(category),
        );
        expect(category.state, SearchResultsFilter.lists);
        expect(newBloc.state.videoResults, isEmpty);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'dance',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.runAsync(() async {});
        await tester.pump();
        verify(() => replacement.searchAllLists('dance')).called(1);
        expect(newBloc.state.query, 'dance');
        expect(newBloc.state.videoResults, isEmpty);
        pending.add([
          CuratedListSearchResult(row.copyWith(thumbnailUrls: const [])),
        ]);
        await tester.pump();
        expect(newBloc.state.videoResults.single.list.thumbnailUrls, isEmpty);

        container.read(_profileReadinessSelection.notifier).state = 1;
        await tester.pump();
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        for (final result in nextResults) {
          expect(result.isClosed, result is UserSearchBloc);
        }
        expect(category.isClosed, isFalse);
        expect(category.state, SearchResultsFilter.lists);

        container.read(_profileReadinessSelection.notifier).state = 2;
        await tester.pump();
        final readyBloc = BlocProvider.of<ListSearchBloc>(
          tester.element(find.byType(SearchResultsView)),
        );
        expect(readyBloc, same(newBloc));
        expect(readyBloc.state.videoResults.single.list.thumbnailUrls, isEmpty);
        expect(
          BlocProvider.of<SearchResultsFilterCubit>(
            tester.element(find.byType(SearchResultsView)),
          ),
          same(category),
        );
        expect(category.state, SearchResultsFilter.lists);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'dance',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.runAsync(() async {});
        await tester.pump();
        verifyNever(() => replacement.searchAllLists('dance'));
        expect(readyBloc.state.query, 'dance');
        expect(readyBloc.state.videoResults.single.list.thumbnailUrls, isEmpty);
        pending.add([
          CuratedListSearchResult(row.copyWith(thumbnailUrls: const [])),
        ]);
        await tester.pump();
        expect(readyBloc.state.videoResults.single.list.thumbnailUrls, isEmpty);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 350));
        expect(category.isClosed, isTrue);
        expect(readyBloc.isClosed, isTrue);
      },
    );

    testWidgets(
      'current list policy refreshes search without replacing the repository',
      (tester) async {
        final original =
            StreamController<List<CuratedListSearchResult>>.broadcast();
        addTearDown(original.close);
        final pending =
            StreamController<List<CuratedListSearchResult>>.broadcast();
        addTearDown(pending.close);
        final row = CuratedList(
          id: 'dance',
          name: 'Dance',
          pubkey: 'a' * 64,
          videoEventIds: ['b' * 64],
          thumbnailUrls: const ['https://example.com/visible.jpg'],
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
        );
        var policyChanged = false;
        when(() => mockCuratedListRepository.searchAllLists(any())).thenAnswer(
          (_) => policyChanged ? pending.stream : original.stream,
        );
        when(
          () => mockVideosRepository.searchVideos(
            query: any(named: 'query'),
            sort: any(named: 'sort'),
            onApiSettled: any(named: 'onApiSettled'),
          ),
        ).thenAnswer((_) => Stream.value(const <VideoEvent>[]));
        when(
          () => mockHashtagRepository.searchHashtags(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => const <String>[]);
        when(
          () => mockProfileRepository.searchUsersProgressive(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
            boostPubkeys: any(named: 'boostPubkeys'),
            cancellationToken: any(named: 'cancellationToken'),
          ),
        ).thenAnswer((_) => const Stream<ProgressiveSearchResult>.empty());
        await tester.pumpWidget(
          createTestWidget(
            listThumbnailPolicyOverride: curatedListThumbnailFilterProvider
                .overrideWith((ref) {
                  final generation = ref.watch(blocklistVersionProvider);
                  return (_) => generation != 0;
                }),
          ),
        );
        await tester.enterText(find.byType(TextField), 'dance');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.runAsync(() async {});
        await tester.pump();
        var context = tester.element(find.byType(SearchResultsView));
        original.add([CuratedListSearchResult(row)]);
        await tester.pump();
        final oldBloc = BlocProvider.of<ListSearchBloc>(context);
        final oldVideoBloc = BlocProvider.of<VideoSearchBloc>(context);
        await tester.showKeyboard(find.byType(TextField));
        final editable = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        expect(editable.widget.focusNode.hasFocus, isTrue);
        final category = BlocProvider.of<SearchResultsFilterCubit>(context);
        category.filterChanged(SearchResultsFilter.lists);
        await tester.pump();
        expect(
          oldBloc.state.videoResults.single.list.thumbnailUrls,
          row.thumbnailUrls,
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SearchResultsPage)),
        );
        policyChanged = true;
        container.read(blocklistVersionProvider.notifier).increment();
        await tester.pump();
        context = tester.element(find.byType(SearchResultsView));
        final current = BlocProvider.of<ListSearchBloc>(context);
        expect(
          tester.state<EditableTextState>(find.byType(EditableText)),
          same(editable),
        );
        expect(editable.widget.focusNode.hasFocus, isTrue);
        expect(BlocProvider.of<VideoSearchBloc>(context), same(oldVideoBloc));
        expect(current, isNot(same(oldBloc)));
        expect(oldBloc.isClosed, isTrue);
        expect(
          container.read(curatedListRepositoryProvider),
          same(mockCuratedListRepository),
        );
        expect(current.state.videoResults, isEmpty);
        original.add([CuratedListSearchResult(row)]);
        await tester.pump();
        expect(current.state.videoResults, isEmpty);
        expect(
          BlocProvider.of<SearchResultsFilterCubit>(context),
          same(category),
        );
        expect(category.state, SearchResultsFilter.lists);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'dance',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.runAsync(() async {});
        await tester.pump();
        verify(() => mockCuratedListRepository.searchAllLists('dance'))
            .called(2);
        pending.add([
          CuratedListSearchResult(row.copyWith(thumbnailUrls: const [])),
        ]);
        await tester.pump();
        expect(current.state.videoResults.single.list.thumbnailUrls, isEmpty);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 350));
        expect(current.isClosed, isTrue);
      },
    );

    testWidgets(
      'searches people lists alongside video lists without experimental flags',
      (tester) async {
        when(() => mockCuratedListRepository.searchAllLists(any()))
            .thenAnswer((_) => Stream.value(const <CuratedListSearchResult>[]));
        when(
          () => mockPeopleListsRepository.searchPublicLists(
            any(),
            viewerPubkey: any(named: 'viewerPubkey'),
          ),
        ).thenAnswer((_) => Stream.value(const <PeopleListSearchResult>[]));
        await tester.pumpWidget(
          createTestWidget(
            authService: createMockAuthService(
              authState: AuthState.authenticated,
              currentPublicKeyHex: _viewerPubkey,
            ),
          ),
        );
        await tester.pump();
        final bloc = BlocProvider.of<ListSearchBloc>(
          tester.element(find.byType(SearchResultsView)),
        );
        bloc.add(const ListSearchQueryChanged('crew'));
        await tester.pump();
        expect(bloc.state.requestedQuery, 'crew');
        expect(bloc.state.query, isEmpty);
        verifyNever(
          () => mockCuratedListRepository.searchAllLists(any()),
        );
        verifyNever(
          () => mockPeopleListsRepository.searchPublicLists(
            any(),
            viewerPubkey: any(named: 'viewerPubkey'),
          ),
        );
        await tester.pump(searchDebounceDuration);
        // Rx cancellation completes in the root zone; flush without advancing time.
        await tester.runAsync(() async {});
        await tester.pump();
        expect(bloc.isClosed, isFalse);
        expect(
          BlocProvider.of<ListSearchBloc>(
            tester.element(find.byType(SearchResultsView)),
          ),
          same(bloc),
        );
        expect(bloc.state.query, 'crew');
        expect(bloc.state.videoStatus, ListSearchSourceStatus.success);
        expect(bloc.state.peopleStatus, ListSearchSourceStatus.success);
        verify(
          () => mockPeopleListsRepository.searchPublicLists(
            'crew',
            viewerPubkey: _viewerPubkey,
          ),
        ).called(1);
        verify(() => mockCuratedListRepository.searchAllLists('crew'))
            .called(1);
      },
    );

    testWidgets('uses the follow graph to rank people search', (tester) async {
      final followedPubkey = 'a' * 64;
      final followRepository = createMockFollowRepository(
        followingPubkeys: [followedPubkey],
      );
      when(
        () => mockProfileRepository.searchUsersProgressive(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          sortBy: any(named: 'sortBy'),
          hasVideos: any(named: 'hasVideos'),
          boostPubkeys: any(named: 'boostPubkeys'),
          cancellationToken: any(named: 'cancellationToken'),
        ),
      ).thenAnswer((_) => const Stream<ProgressiveSearchResult>.empty());

      await tester.pumpWidget(
        createTestWidget(mockFollowRepository: followRepository),
      );
      final bloc = BlocProvider.of<UserSearchBloc>(
        tester.element(find.byType(SearchResultsView)),
      );
      bloc.add(const UserSearchQueryChanged('sam'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      verify(
        () => mockProfileRepository.searchUsersProgressive(
          query: 'sam',
          limit: 50,
          sortBy: 'relevance',
          boostPubkeys: {followedPubkey},
          cancellationToken: any(named: 'cancellationToken'),
        ),
      ).called(1);
    });

    testWidgets('lists the signed-in account in people search', (
      tester,
    ) async {
      final viewer = 'f' * 64;
      final ownProfile = UserProfile(
        pubkey: viewer,
        displayName: 'Sam',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        eventId: 'event-$viewer',
        rawData: const {},
      );
      // Ranking never scores the viewer, as the real loader does.
      when(() => rankingLoader.isEligible(viewer)).thenReturn(false);
      when(() => rankingLoader.load(any())).thenAnswer(
        (invocation) async => {
          for (final key
              in invocation.positionalArguments.single as Iterable<String>)
            if (key != viewer) key: UserRankingSignals(pubkey: key),
        },
      );
      when(
        () => mockProfileRepository.searchUsersProgressive(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          sortBy: any(named: 'sortBy'),
          hasVideos: any(named: 'hasVideos'),
          boostPubkeys: any(named: 'boostPubkeys'),
          cancellationToken: any(named: 'cancellationToken'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          ProgressiveSearchResult(
            profiles: [ownProfile],
            sources: const {},
            isComplete: true,
          ),
        ),
      );

      await tester.pumpWidget(
        createTestWidget(
          flagOverrides: [
            nostrSessionProvider.overrideWith(() => _TestNostrSession(viewer)),
          ],
        ),
      );
      final bloc = BlocProvider.of<UserSearchBloc>(
        tester.element(find.byType(SearchResultsView)),
      );
      bloc.add(const UserSearchQueryChanged('sam'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(bloc.state.results, [ownProfile]);
    });

    testWidgets("drops the previous term's people while a new term loads", (
      tester,
    ) async {
      final alice = UserProfile(
        pubkey: 'a' * 64,
        displayName: 'Alice',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        eventId: 'event-alice',
        rawData: const {},
      );
      final pendingBob = StreamController<ProgressiveSearchResult>();
      addTearDown(pendingBob.close);
      when(
        () => mockProfileRepository.searchUsersProgressive(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          sortBy: any(named: 'sortBy'),
          hasVideos: any(named: 'hasVideos'),
          boostPubkeys: any(named: 'boostPubkeys'),
          cancellationToken: any(named: 'cancellationToken'),
        ),
      ).thenAnswer(
        (invocation) => invocation.namedArguments[#query] == 'alice'
            ? Stream.value(
                ProgressiveSearchResult(
                  profiles: [alice],
                  sources: const {},
                  isComplete: true,
                ),
              )
            : pendingBob.stream,
      );

      await tester.pumpWidget(createTestWidget());
      final bloc = BlocProvider.of<UserSearchBloc>(
        tester.element(find.byType(SearchResultsView)),
      );
      bloc.add(const UserSearchQueryChanged('alice'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(bloc.state.results, [alice]);

      bloc.add(const UserSearchQueryChanged('bob'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(bloc.state.status, UserSearchStatus.loading);
      expect(bloc.state.query, 'bob');
      expect(bloc.state.results, isEmpty);

      // Dispose and drain pending debounce timers.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets('shows a waiting state while the profile repository is null', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          profileRepositoryOverride: profileRepositoryProvider
              .overrideWithValue(
                null,
              ),
        ),
      );

      expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      final context = tester.element(
        find.byType(DivineCircularProgressIndicator),
      );
      expect(
        find.ancestor(
          of: find.byType(DivineCircularProgressIndicator),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is ColoredBox &&
                widget.color == context.vineColors.surface,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows search when the profile repository becomes available', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          profileRepositoryOverride: profileRepositoryProvider.overrideWith((
            ref,
          ) {
            final isAvailable = ref.watch(_profileRepositoryAvailable);
            return isAvailable ? mockProfileRepository : null;
          }),
        ),
      );

      expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SearchResultsPage)),
      );
      container.read(_profileRepositoryAvailable.notifier).state = true;
      await tester.pump();

      expect(find.byType(DivineCircularProgressIndicator), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('recreates search blocs when a repository identity changes', (
      tester,
    ) async {
      final replacementVideosRepository = _MockVideosRepository();
      await tester.pumpWidget(
        createTestWidget(
          videosRepositoryOverride: videosRepositoryProvider.overrideWith((
            ref,
          ) {
            final selection = ref.watch(_videosRepositorySelection);
            return selection == 0
                ? mockVideosRepository
                : replacementVideosRepository;
          }),
        ),
      );

      final contextBefore = tester.element(find.byType(SearchResultsView));
      final blocBefore = BlocProvider.of<VideoSearchBloc>(contextBefore);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SearchResultsPage)),
      );
      container.read(_videosRepositorySelection.notifier).state = 1;
      await tester.pump();

      final contextAfter = tester.element(find.byType(SearchResultsView));
      final blocAfter = BlocProvider.of<VideoSearchBloc>(contextAfter);
      expect(blocAfter, isNot(same(blocBefore)));
      expect(blocBefore.isClosed, isTrue);
    });

    testWidgets('recreates the list search bloc when the viewer changes', (
      tester,
    ) async {
      // The list search keeps the viewer's own lists past the Divine author
      // check, so the viewer is a dependency like the repositories are.
      final authStates = StreamController<AuthState>.broadcast();
      addTearDown(authStates.close);
      final authService = createMockAuthService(
        authState: AuthState.authenticated,
        currentPublicKeyHex: 'a' * 64,
      );
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => authStates.stream);
      await tester.pumpWidget(createTestWidget(authService: authService));

      final blocBefore = BlocProvider.of<ListSearchBloc>(
        tester.element(find.byType(SearchResultsView)),
      );

      when(() => authService.currentPublicKeyHex).thenReturn('b' * 64);
      authStates.add(AuthState.authenticating);
      await tester.pump();
      authStates.add(AuthState.authenticated);
      await tester.pump();

      final blocAfter = BlocProvider.of<ListSearchBloc>(
        tester.element(find.byType(SearchResultsView)),
      );
      expect(blocAfter, isNot(same(blocBefore)));
      expect(blocBefore.isClosed, isTrue);
    });

    testWidgets('re-runs active searches when the blocklist changes', (
      tester,
    ) async {
      when(
        () => mockVideosRepository.searchVideos(
          query: any(named: 'query'),
          sort: any(named: 'sort'),
          onApiSettled: any(named: 'onApiSettled'),
        ),
      ).thenAnswer((_) => Stream.value(const <VideoEvent>[]));
      when(
        () => mockProfileRepository.searchUsersProgressive(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          sortBy: any(named: 'sortBy'),
          hasVideos: any(named: 'hasVideos'),
          boostPubkeys: any(named: 'boostPubkeys'),
          cancellationToken: any(named: 'cancellationToken'),
        ),
      ).thenAnswer((_) => const Stream<ProgressiveSearchResult>.empty());
      when(
        () => mockHashtagRepository.searchHashtags(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) async => const <String>[]);
      when(
        () => mockCuratedListRepository.searchAllLists(any()),
      ).thenAnswer((_) => Stream.value(const <CuratedListSearchResult>[]));
      when(
        () => mockPeopleListsRepository.searchPublicLists(any()),
      ).thenAnswer((_) => Stream.value(const <PeopleListSearchResult>[]));

      await tester.pumpWidget(createTestWidget());
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'andy');
      // Advance past the search debounce window so the blocs fire.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      verify(
        () => mockVideosRepository.searchVideos(
          query: 'andy',
          sort: any(named: 'sort'),
          onApiSettled: any(named: 'onApiSettled'),
        ),
      ).called(1);

      // A block/unblock anywhere in the app bumps the blocklist version.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SearchResultsPage)),
      );
      container.read(blocklistVersionProvider.notifier).increment();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      // The still-open searches re-ran through the (block-filtering)
      // repository paths.
      verify(
        () => mockVideosRepository.searchVideos(
          query: 'andy',
          sort: any(named: 'sort'),
          onApiSettled: any(named: 'onApiSettled'),
        ),
      ).called(1);
      verify(
        () => mockHashtagRepository.searchHashtags(
          query: 'andy',
          limit: any(named: 'limit'),
        ),
      ).called(greaterThanOrEqualTo(2));

      // Dispose and drain pending debounce timers.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 400));
    });

    // #10644: typing back to the same text left the placeholders up for good.
    testWidgets('shows results when a letter is typed and deleted while they '
        'load', (tester) async {
      final tags = Completer<List<String>>();
      final videos = StreamController<List<VideoEvent>>();
      when(
        () => mockHashtagRepository.searchHashtags(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) => tags.future);
      when(
        () => mockVideosRepository.searchVideos(
          query: any(named: 'query'),
          sort: any(named: 'sort'),
          onApiSettled: any(named: 'onApiSettled'),
        ),
      ).thenAnswer((_) => videos.stream);
      when(
        () => mockProfileRepository.searchUsersProgressive(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          sortBy: any(named: 'sortBy'),
          hasVideos: any(named: 'hasVideos'),
          boostPubkeys: any(named: 'boostPubkeys'),
          cancellationToken: any(named: 'cancellationToken'),
        ),
      ).thenAnswer((_) => const Stream<ProgressiveSearchResult>.empty());
      when(
        () => mockCuratedListRepository.searchAllLists(any()),
      ).thenAnswer((_) => Stream.value(const <CuratedListSearchResult>[]));
      when(
        () => mockPeopleListsRepository.searchPublicLists(any()),
      ).thenAnswer((_) => Stream.value(const <PeopleListSearchResult>[]));

      setTestWindowSize(tester, 402, height: 874);
      await tester.pumpWidget(createTestWidget());
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.byType(SearchTagChip), findsNothing);
      expect(find.byType(SearchVideoTile), findsNothing);

      await tester.enterText(find.byType(TextField), 'abcd');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump(const Duration(milliseconds: 400));
      tags.complete(['abc', 'abcnews']);
      videos.add([
        VideoEvent(
          id: 'e' * 64,
          pubkey: _viewerPubkey,
          createdAt: 1700000000,
          timestamp: DateTime.utc(2023, 11, 14),
          content: '',
          title: 'abc',
        ),
      ]);
      unawaited(videos.close());
      await tester.pump();
      await tester.pump();

      expect(find.byType(SearchTagChip), findsNWidgets(2));
      expect(find.byType(SearchVideoTile), findsOneWidget);

      // Dispose and drain pending debounce timers.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets('shows the empty-query idle placeholder in default mode', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pump();

      // No query has been entered yet, so the page renders the shared
      // idle placeholder instead of the individual result sections.
      expect(find.byType(SearchSectionInitialState), findsOneWidget);
      expect(find.byType(PeopleSection, skipOffstage: false), findsNothing);
      expect(find.byType(TagsSection, skipOffstage: false), findsNothing);
      expect(find.byType(ListsSection, skipOffstage: false), findsNothing);
      expect(find.byType(VideosSection, skipOffstage: false), findsNothing);

      // Filter pill defaults to "All".
      expect(
        find.descendant(
          of: find.byType(SearchFilterPill),
          matching: find.text('All'),
        ),
        findsOneWidget,
      );

      // Dispose the page and advance past debounce windows owned by the
      // search blocs so no pending timers leak across tests.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 400));
    });
  });
}
