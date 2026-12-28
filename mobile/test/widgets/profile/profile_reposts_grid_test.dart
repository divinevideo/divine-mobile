import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_reposted_videos/profile_reposted_videos_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/profile/profile_masonry_grid.dart';
import 'package:openvine/widgets/profile/profile_reposts_grid.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';

class _MockProfileRepostedVideosBloc
    extends MockBloc<ProfileRepostedVideosEvent, ProfileRepostedVideosState>
    implements ProfileRepostedVideosBloc {}

List<VideoEvent> _createTestVideos({int count = 2}) {
  final now = DateTime.now();
  final nowUnix = now.millisecondsSinceEpoch ~/ 1000;
  return List.generate(
    count,
    (i) => VideoEvent(
      id: 'video-$i',
      pubkey: 'aaa${'a' * 60}',
      createdAt: nowUnix - i,
      content: 'Video $i',
      timestamp: now.subtract(Duration(seconds: i)),
      title: 'Video $i',
      videoUrl: 'https://example.com/v$i.mp4',
      thumbnailUrl: 'https://example.com/thumb$i.jpg',
    ),
  );
}

void main() {
  group(ProfileRepostsGrid, () {
    late _MockProfileRepostedVideosBloc mockBloc;
    late MockGoRouter mockGoRouter;

    setUp(() {
      mockBloc = _MockProfileRepostedVideosBloc();
      mockGoRouter = MockGoRouter();
      when(
        () => mockGoRouter.push<void>(any(), extra: any(named: 'extra')),
      ).thenAnswer((_) async {});
    });

    Widget buildSubject({
      bool isOwnProfile = true,
      MockGoRouter? goRouter,
    }) {
      final app = testProviderScope(
        additionalOverrides: [],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            body: BlocProvider<ProfileRepostedVideosBloc>.value(
              value: mockBloc,
              child: ProfileRepostsGrid(
                isOwnProfile: isOwnProfile,
                userIdHex: 'test-user',
              ),
            ),
          ),
        ),
      );
      if (goRouter != null) {
        return MockGoRouterProvider(goRouter: goRouter, child: app);
      }
      return app;
    }

    group('renders', () {
      testWidgets('loading indicator when status is initial', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileRepostedVideosState(),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });

      testWidgets('loading indicator when status is syncing', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.syncing,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });

      testWidgets('loading indicator when status is loading', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.loading,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });

      testWidgets('error message when status is failure', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.failure,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.text('Error loading reposted videos'), findsOneWidget);
      });

      testWidgets('own profile empty state when no reposts', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.text('No reposts yet'), findsOneWidget);
        expect(
          find.text(
            "See something worth sharing? Repost it and it'll appear here.",
          ),
          findsOneWidget,
        );
      });

      testWidgets('other profile empty state when no reposts', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
          ),
        );

        await tester.pumpWidget(buildSubject(isOwnProfile: false));

        expect(find.text('No reposts yet'), findsOneWidget);
        expect(
          find.text(
            "They haven't passed anything on yet. When they do, it'll show up here.",
          ),
          findsOneWidget,
        );
      });

      // Same archetype as #7587 in the Saved tab: reposted coordinates that
      // did not resolve to videos were rendered as "nothing reposted yet".
      testWidgets(
        'error message, not empty state, when reposted IDs did not resolve',
        (tester) async {
          const coordinate =
              '34236:fc7031a810ce4b02b6195a7e477cfe3d08c0386038bd45b4431f82d9b3f5ffb0:d112a519c0332008b88ffc0ad2bfb562b0001571b7e6bb82819005dffa8fa24b';
          when(() => mockBloc.state).thenReturn(
            const ProfileRepostedVideosState(
              status: ProfileRepostedVideosStatus.success,
              repostedAddressableIds: [coordinate],
            ),
          );

          await tester.pumpWidget(buildSubject());

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileErrorLoadingReposts), findsOneWidget);
          expect(find.text(l10n.profileNoRepostsTitle), findsNothing);
        },
      );

      testWidgets(
        'empty state, not error, when reposted IDs resolved before filtering',
        (tester) async {
          const coordinate =
              '34236:fc7031a810ce4b02b6195a7e477cfe3d08c0386038bd45b4431f82d9b3f5ffb0:d112a519c0332008b88ffc0ad2bfb562b0001571b7e6bb82819005dffa8fa24b';
          when(() => mockBloc.state).thenReturn(
            const ProfileRepostedVideosState(
              status: ProfileRepostedVideosStatus.success,
              repostedAddressableIds: [coordinate],
              lastFetchResolvedVideoCount: 1,
            ),
          );

          await tester.pumpWidget(buildSubject());

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileNoRepostsTitle), findsOneWidget);
          expect(find.text(l10n.profileErrorLoadingReposts), findsNothing);
        },
      );

      testWidgets('covers warned thumbnails and keeps the next preview', (
        tester,
      ) async {
        final videos = _createTestVideos();
        when(() => mockBloc.state).thenReturn(
          ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: [
              videos.first.copyWith(warnLabels: ['violence']),
              videos.last,
            ],
          ),
        );
        await tester.pumpWidget(buildSubject());
        expect(
          tester
              .widget<ProfileTabThumbnail>(find.byType(ProfileTabThumbnail))
              .thumbnailUrl,
          videos.last.thumbnailUrl,
        );
      });

      testWidgets('grid of reposted videos when videos exist', (
        tester,
      ) async {
        final videos = _createTestVideos(count: 3);
        when(() => mockBloc.state).thenReturn(
          ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: videos,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(ProfileMasonryGrid), findsOneWidget);
      });

      testWidgets('sizes each tile from its video dimensions', (tester) async {
        final videos = _createTestVideos();
        when(() => mockBloc.state).thenReturn(
          ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: [
              videos[0].copyWith(dimensions: '480x480'),
              videos[1].copyWith(dimensions: '1080x1920'),
            ],
          ),
        );

        await tester.pumpWidget(buildSubject());

        final tiles = find.byType(ProfileTabThumbnail);
        final square = tester.getSize(tiles.at(0));
        final vertical = tester.getSize(tiles.at(1));
        expect(square.height, moreOrLessEquals(square.width));
        expect(vertical.height, moreOrLessEquals(vertical.width * 3 / 2));
      });

      testWidgets('ends with the bottom safe area', (tester) async {
        when(() => mockBloc.state).thenReturn(
          ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: _createTestVideos(count: 30),
          ),
        );

        await tester.pumpWidget(buildSubject());
        final scrollable = find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        );
        final withoutInset = tester
            .state<ScrollableState>(scrollable)
            .position
            .maxScrollExtent;
        expect(withoutInset, greaterThan(0));

        const bottomInset = 34.0;
        tester.view.viewPadding = FakeViewPadding(
          bottom: bottomInset * tester.view.devicePixelRatio,
        );
        addTearDown(tester.view.resetViewPadding);
        await tester.pumpAndSettle();

        // The last row can be scrolled clear of the home indicator.
        expect(
          tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
          moreOrLessEquals(withoutInset + bottomInset, epsilon: 1),
        );
      });

      testWidgets('bottom loading indicator when loading more', (
        tester,
      ) async {
        final videos = _createTestVideos(count: 3);
        when(() => mockBloc.state).thenReturn(
          ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: videos,
            isLoadingMore: true,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });
    });

    group('interactions', () {
      group('at the end of the list', () {
        late StreamController<ProfileRepostedVideosState> states;

        setUp(() {
          states = StreamController<ProfileRepostedVideosState>();
          addTearDown(states.close);
          whenListen(
            mockBloc,
            states.stream,
            initialState: ProfileRepostedVideosState(
              status: ProfileRepostedVideosStatus.success,
              videos: _createTestVideos(count: 1),
              isLoadingMore: true,
            ),
          );
        });

        testWidgets('asks for the next page once one arrived', (tester) async {
          await tester.pumpWidget(buildSubject());

          states.add(
            ProfileRepostedVideosState(
              status: ProfileRepostedVideosStatus.success,
              videos: _createTestVideos(),
            ),
          );
          await tester.pump();
          await tester.pump();

          verify(
            () => mockBloc.add(const ProfileRepostedVideosLoadMoreRequested()),
          ).called(1);
        });

        testWidgets('asks for nothing after a page that added no video', (
          tester,
        ) async {
          await tester.pumpWidget(buildSubject());

          states.add(
            ProfileRepostedVideosState(
              status: ProfileRepostedVideosStatus.success,
              videos: _createTestVideos(count: 1),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(find.byType(BrandedLoadingIndicator), findsNothing);
          verifyNever(
            () => mockBloc.add(const ProfileRepostedVideosLoadMoreRequested()),
          );
        });
      });

      testWidgets('asks for the next page of a list it opens with', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: _createTestVideos(count: 1),
          ),
        );

        await tester.pumpWidget(buildSubject());

        verify(
          () => mockBloc.add(const ProfileRepostedVideosLoadMoreRequested()),
        ).called(1);
      });

      testWidgets('asks for nothing on opening when no video could be found', (
        tester,
      ) async {
        final state = ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          repostedAddressableIds: List.generate(40, (i) => 'video-$i'),
          nextPageOffset: 36,
        );
        expect(state.hasMoreContent, isTrue);
        when(() => mockBloc.state).thenReturn(state);

        await tester.pumpWidget(buildSubject());

        verifyNever(
          () => mockBloc.add(const ProfileRepostedVideosLoadMoreRequested()),
        );
      });

      testWidgets('dispatches load more when scrolled near bottom', (
        tester,
      ) async {
        final manyVideos = _createTestVideos(count: 30);
        when(() => mockBloc.state).thenReturn(
          ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: manyVideos,
          ),
        );

        await tester.pumpWidget(buildSubject());

        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -5000),
        );
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(
            const ProfileRepostedVideosLoadMoreRequested(),
          ),
        ).called(greaterThanOrEqualTo(1));
      });

      testWidgets('navigates to fullscreen feed when tile is tapped', (
        tester,
      ) async {
        final videos = _createTestVideos(count: 3);
        when(() => mockBloc.state).thenReturn(
          ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: videos,
          ),
        );

        await tester.pumpWidget(buildSubject(goRouter: mockGoRouter));

        await tester.tap(find.byType(GestureDetector).first);
        await tester.pumpAndSettle();

        final args =
            verify(
                  () => mockGoRouter.push<void>(
                    any(),
                    extra: captureAny(named: 'extra'),
                  ),
                ).captured.single
                as PooledFullscreenVideoFeedArgs;
        addTearDown(() => args.tileOrigin?.takeImage()?.dispose());
        expect(args.initialVideoId, videos.first.id);
        expect(args.tileOrigin?.videoId, videos.first.id);
      });
    });

    group('scroll coordination with NestedScrollView', () {
      testWidgets(
        'keeps its scroll position measured when reposts replace the loading '
        'state',
        (tester) async {
          final states =
              StreamController<ProfileRepostedVideosState>.broadcast();
          addTearDown(states.close);
          whenListen(
            mockBloc,
            states.stream,
            initialState: const ProfileRepostedVideosState(
              status: ProfileRepostedVideosStatus.loading,
            ),
          );
          await tester.pumpWidget(buildSubject());
          final controller = PrimaryScrollController.of(
            tester.element(find.byType(ProfileRepostsGrid)),
          );
          expect(controller.position.hasContentDimensions, isTrue);

          states.add(
            ProfileRepostedVideosState(
              status: ProfileRepostedVideosStatus.success,
              videos: _createTestVideos(count: 3),
            ),
          );
          // A fling in the profile's NestedScrollView can read this position
          // before the tab is laid out again, so stop the frame after build.
          await tester.pump(Duration.zero, EnginePhase.build);

          expect(controller.positions, hasLength(1));
          expect(controller.position.hasContentDimensions, isTrue);
          await tester.pump();
          expect(find.byType(ProfileMasonryGrid), findsOneWidget);
        },
      );

      testWidgets(
        'uses PrimaryScrollController from NestedScrollView ancestor',
        (tester) async {
          final videos = _createTestVideos(count: 6);
          when(() => mockBloc.state).thenReturn(
            ProfileRepostedVideosState(
              status: ProfileRepostedVideosStatus.success,
              videos: videos,
            ),
          );

          await tester.pumpWidget(
            testMaterialApp(
              theme: VineTheme.theme,
              home: Scaffold(
                body: NestedScrollView(
                  headerSliverBuilder: (context, innerBoxIsScrolled) => [
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 200),
                    ),
                  ],
                  body: BlocProvider<ProfileRepostedVideosBloc>.value(
                    value: mockBloc,
                    child: const ProfileRepostsGrid(
                      isOwnProfile: true,
                      userIdHex: 'test-user',
                    ),
                  ),
                ),
              ),
            ),
          );

          expect(find.byType(ProfileRepostsGrid), findsOneWidget);
          expect(find.byType(ProfileMasonryGrid), findsOneWidget);

          final customScrollView = tester.widget<CustomScrollView>(
            find.byType(CustomScrollView).last,
          );
          expect(customScrollView.controller, isNull);
        },
      );

      testWidgets(
        'header scrolls away when scrolling inside the grid',
        (tester) async {
          final videos = _createTestVideos(count: 30);
          when(() => mockBloc.state).thenReturn(
            ProfileRepostedVideosState(
              status: ProfileRepostedVideosStatus.success,
              videos: videos,
            ),
          );

          await tester.pumpWidget(
            testMaterialApp(
              theme: VineTheme.theme,
              home: Scaffold(
                body: NestedScrollView(
                  headerSliverBuilder: (context, innerBoxIsScrolled) => [
                    const SliverToBoxAdapter(
                      child: SizedBox(
                        height: 200,
                        child: ColoredBox(
                          color: Colors.red,
                          child: Center(child: Text('Header')),
                        ),
                      ),
                    ),
                  ],
                  body: BlocProvider<ProfileRepostedVideosBloc>.value(
                    value: mockBloc,
                    child: const ProfileRepostsGrid(
                      isOwnProfile: true,
                      userIdHex: 'test-user',
                    ),
                  ),
                ),
              ),
            ),
          );

          expect(find.text('Header'), findsOneWidget);

          await tester.drag(
            find.byType(CustomScrollView).last,
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();

          // Header should have scrolled off screen (clipped from tree)
          expect(find.text('Header'), findsNothing);
        },
      );
    });

    group('accessibility', () {
      testWidgets('tiles announce a localized name and act as buttons', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final videos = _createTestVideos(count: 3);
        when(() => mockBloc.state).thenReturn(
          ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: videos,
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        final data = tester
            .getSemantics(
              find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
            )
            .getSemanticsData();

        expect(data.flagsCollection.isButton, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);

        handle.dispose();
      });
    });
  });
}
