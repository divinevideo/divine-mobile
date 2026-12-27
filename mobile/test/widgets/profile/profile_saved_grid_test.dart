import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_saved_videos/profile_saved_videos_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/profile/profile_masonry_grid.dart';
import 'package:openvine/widgets/profile/profile_saved_grid.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';

/// Pins the ambient physics that `AlwaysScrollableScrollPhysics` wraps, so a
/// test does not depend on process-wide target-platform state.
class _FixedPhysicsScrollBehavior extends ScrollBehavior {
  const _FixedPhysicsScrollBehavior(this.physics);

  final ScrollPhysics physics;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => physics;
}

class _MockProfileSavedVideosBloc
    extends MockBloc<ProfileSavedVideosEvent, ProfileSavedVideosState>
    implements ProfileSavedVideosBloc {}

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
  group(ProfileSavedGrid, () {
    late _MockProfileSavedVideosBloc mockBloc;
    late MockGoRouter mockGoRouter;

    setUp(() {
      mockBloc = _MockProfileSavedVideosBloc();
      mockGoRouter = MockGoRouter();
      when(
        () => mockGoRouter.push<void>(any(), extra: any(named: 'extra')),
      ).thenAnswer((_) async {});
    });

    /// [physics] is the ambient platform behaviour; [gridPhysics] is what the
    /// host hands the grid, and defaults to the grid's own default.
    Widget buildSubject({
      MockGoRouter? goRouter,
      ScrollPhysics? physics,
      ScrollPhysics? gridPhysics,
    }) {
      final grid = gridPhysics == null
          ? const ProfileSavedGrid(userIdHex: 'test-user')
          : ProfileSavedGrid(userIdHex: 'test-user', physics: gridPhysics);
      final app = testProviderScope(
        additionalOverrides: [],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            body: BlocProvider<ProfileSavedVideosBloc>.value(
              value: mockBloc,
              child: physics == null
                  ? grid
                  : ScrollConfiguration(
                      behavior: _FixedPhysicsScrollBehavior(physics),
                      child: grid,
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
      testWidgets('loading indicator when status is initial', (tester) async {
        when(() => mockBloc.state).thenReturn(const ProfileSavedVideosState());

        await tester.pumpWidget(buildSubject());

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });

      testWidgets('loading indicator when status is syncing', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.syncing,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });

      testWidgets('loading indicator when status is loading', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.loading,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });

      testWidgets('error message when status is failure', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.failure,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.text('Error loading saved videos'), findsOneWidget);
      });

      testWidgets('empty state when no saved videos', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.text('Nothing saved yet'), findsOneWidget);
        expect(
          find.text(
            "Bookmark videos from the share sheet and they'll show up here.",
          ),
          findsOneWidget,
        );
      });

      // Regression for #7587: a bookmark that did not resolve to a video was
      // rendered as "Nothing saved yet", telling a viewer who has bookmarks
      // to go make some. `savedEventIds` is what separates the two outcomes.
      testWidgets(
        'error message, not empty state, when saved IDs did not resolve',
        (tester) async {
          const savedId =
              '615a098cbf969c0d73b28c8f25eb59b9745db95c19d7b1998068d9b31c3df1a0';
          when(() => mockBloc.state).thenReturn(
            const ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.success,
              savedEventIds: [savedId],
            ),
          );

          await tester.pumpWidget(buildSubject());

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileErrorLoadingSaved), findsOneWidget);
          expect(find.text(l10n.profileNoSavedVideosTitle), findsNothing);
          expect(find.text(l10n.profileSavedOwnEmpty), findsNothing);
        },
      );

      testWidgets(
        'empty state, not error, when saved IDs resolved before filtering',
        (tester) async {
          const savedId =
              '615a098cbf969c0d73b28c8f25eb59b9745db95c19d7b1998068d9b31c3df1a0';
          when(() => mockBloc.state).thenReturn(
            const ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.success,
              savedEventIds: [savedId],
              lastFetchResolvedVideoCount: 1,
            ),
          );

          await tester.pumpWidget(buildSubject());

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileNoSavedVideosTitle), findsOneWidget);
          expect(find.text(l10n.profileErrorLoadingSaved), findsNothing);
        },
      );

      testWidgets('covers warned thumbnails and keeps the next preview', (
        tester,
      ) async {
        final videos = _createTestVideos();
        when(() => mockBloc.state).thenReturn(
          ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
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

      testWidgets('grid of saved videos when videos exist', (tester) async {
        final videos = _createTestVideos(count: 3);
        when(() => mockBloc.state).thenReturn(
          ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
            videos: videos,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(ProfileMasonryGrid), findsOneWidget);
      });

      // An empty list with a locked private section is not "nothing saved":
      // telling that viewer to go bookmark something is wrong, so the tab says
      // what happened and how to retry.
      testWidgets('locked notice instead of the empty state', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
            privateBookmarksLocked: true,
          ),
        );

        await tester.pumpWidget(buildSubject());

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.profileSavedPrivateItemsLocked), findsOneWidget);
        expect(find.text(l10n.profileNoSavedVideosTitle), findsNothing);
      });

      testWidgets('locked notice above the videos it could read', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
            videos: _createTestVideos(),
            privateBookmarksLocked: true,
          ),
        );

        await tester.pumpWidget(buildSubject());

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.profileSavedPrivateItemsLocked), findsOneWidget);
        expect(find.byType(ProfileMasonryGrid), findsOneWidget);
      });

      testWidgets('sizes each tile from its video dimensions', (tester) async {
        final videos = _createTestVideos();
        when(() => mockBloc.state).thenReturn(
          ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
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
          ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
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

      testWidgets('bottom loading indicator when loading more', (tester) async {
        final videos = _createTestVideos(count: 3);
        when(() => mockBloc.state).thenReturn(
          ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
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
        late StreamController<ProfileSavedVideosState> states;

        setUp(() {
          states = StreamController<ProfileSavedVideosState>();
          addTearDown(states.close);
          whenListen(
            mockBloc,
            states.stream,
            initialState: ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.success,
              videos: _createTestVideos(count: 1),
              isLoadingMore: true,
            ),
          );
        });

        testWidgets('asks for the next page once one arrived', (tester) async {
          await tester.pumpWidget(buildSubject());

          states.add(
            ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.success,
              videos: _createTestVideos(),
            ),
          );
          await tester.pump();
          await tester.pump();

          verify(
            () => mockBloc.add(const ProfileSavedVideosLoadMoreRequested()),
          ).called(1);
        });

        testWidgets('asks for nothing after a page that added no video', (
          tester,
        ) async {
          await tester.pumpWidget(buildSubject());

          states.add(
            ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.success,
              videos: _createTestVideos(count: 1),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(find.byType(BrandedLoadingIndicator), findsNothing);
          verifyNever(
            () => mockBloc.add(const ProfileSavedVideosLoadMoreRequested()),
          );
        });
      });

      testWidgets('asks for the next page of a list it opens with', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
            videos: _createTestVideos(count: 1),
          ),
        );

        await tester.pumpWidget(buildSubject());

        verify(
          () => mockBloc.add(const ProfileSavedVideosLoadMoreRequested()),
        ).called(1);
      });

      testWidgets('dispatches load more when scrolled near bottom', (
        tester,
      ) async {
        final manyVideos = _createTestVideos(count: 30);
        when(() => mockBloc.state).thenReturn(
          ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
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
          () => mockBloc.add(const ProfileSavedVideosLoadMoreRequested()),
        ).called(greaterThanOrEqualTo(1));
      });

      // Whether the unresolved state can reach page 2 depends on the ambient
      // scroll physics, so inject them rather than relying on the target
      // platform: `AlwaysScrollableScrollPhysics` resolves its parent through
      // the theme's ScrollBehavior, which is built once per process, so a
      // `debugDefaultTargetPlatformOverride` version of this test passes alone
      // and fails in a suite (#7623, #7639).
      //
      // A host with its own pull-to-refresh hands the grid
      // AlwaysScrollableScrollPhysics, so the drag is accepted even though the
      // content fits, and `maxScrollExtent` is 0 — which makes the mixin's
      // near-bottom test (`pixels >= maxScrollExtent - threshold`) trivially
      // true. What decides it is whether the drag moves `pixels` at all:
      // bouncing overscroll notifies, clamping pins the position at the
      // boundary and never does.
      testWidgets(
        'bouncing overscroll of the unresolved state requests the next page',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.success,
              savedEventIds: List.generate(40, (i) => 'saved-$i'),
              nextPageOffset: 36,
            ),
          );

          await tester.pumpWidget(
            buildSubject(
              physics: const BouncingScrollPhysics(),
              gridPhysics: const AlwaysScrollableScrollPhysics(),
            ),
          );
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileErrorLoadingSaved), findsOneWidget);

          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, 400),
          );
          await tester.pumpAndSettle();

          verify(
            () => mockBloc.add(const ProfileSavedVideosLoadMoreRequested()),
          ).called(greaterThanOrEqualTo(1));
        },
      );

      testWidgets(
        'clamping overscroll of the unresolved state cannot reach page 2',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.success,
              savedEventIds: List.generate(40, (i) => 'saved-$i'),
              nextPageOffset: 36,
            ),
          );

          await tester.pumpWidget(
            buildSubject(
              physics: const ClampingScrollPhysics(),
              gridPhysics: const AlwaysScrollableScrollPhysics(),
            ),
          );
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileErrorLoadingSaved), findsOneWidget);

          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, 400),
          );
          await tester.pumpAndSettle();

          verifyNever(
            () => mockBloc.add(const ProfileSavedVideosLoadMoreRequested()),
          );
        },
      );

      // The profile tab: the enclosing NestedScrollView owns the overscroll,
      // so the grid must not start one of its own even where the platform
      // bounces. Every sibling tab clamps for the same reason.
      testWidgets(
        'does not overscroll by default, even on a bouncing platform',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.success,
              savedEventIds: List.generate(40, (i) => 'saved-$i'),
              nextPageOffset: 36,
            ),
          );

          await tester.pumpWidget(
            buildSubject(physics: const BouncingScrollPhysics()),
          );
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileErrorLoadingSaved), findsOneWidget);

          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, 400),
          );
          await tester.pumpAndSettle();

          verifyNever(
            () => mockBloc.add(const ProfileSavedVideosLoadMoreRequested()),
          );
        },
      );

      testWidgets('navigates to fullscreen feed when tile is tapped', (
        tester,
      ) async {
        final videos = _createTestVideos(count: 3);
        when(() => mockBloc.state).thenReturn(
          ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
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

    group('accessibility', () {
      testWidgets('tiles announce a localized name and act as buttons', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final videos = _createTestVideos(count: 3);
        when(() => mockBloc.state).thenReturn(
          ProfileSavedVideosState(
            status: ProfileSavedVideosStatus.success,
            videos: videos,
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        // Read the merged SemanticsData: SemanticsNode.label is the node's
        // own pre-merge config and is not what the platform receives.
        final data = tester
            .getSemantics(
              find.bySemanticsIdentifier(SemanticIds.savedVideoThumbnail(0)),
            )
            .getSemanticsData();

        expect(data.label, l10n.profileVideoThumbnailLabel(1));
        expect(data.label, isNot(contains('saved_video_thumbnail')));
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);

        handle.dispose();
      });
    });

    group('scroll coordination with NestedScrollView', () {
      testWidgets(
        'keeps its scroll position measured when bookmarks replace the loading '
        'state',
        (tester) async {
          final states = StreamController<ProfileSavedVideosState>.broadcast();
          addTearDown(states.close);
          whenListen(
            mockBloc,
            states.stream,
            initialState: const ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.loading,
            ),
          );
          await tester.pumpWidget(buildSubject());
          final controller = PrimaryScrollController.of(
            tester.element(find.byType(ProfileSavedGrid)),
          );
          expect(controller.position.hasContentDimensions, isTrue);

          states.add(
            ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.success,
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
            ProfileSavedVideosState(
              status: ProfileSavedVideosStatus.success,
              videos: videos,
            ),
          );

          await tester.pumpWidget(
            testMaterialApp(
              theme: VineTheme.theme,
              home: Scaffold(
                body: NestedScrollView(
                  headerSliverBuilder: (context, innerBoxIsScrolled) => [
                    const SliverToBoxAdapter(child: SizedBox(height: 200)),
                  ],
                  body: BlocProvider<ProfileSavedVideosBloc>.value(
                    value: mockBloc,
                    child: const ProfileSavedGrid(userIdHex: 'test-user'),
                  ),
                ),
              ),
            ),
          );

          expect(find.byType(ProfileSavedGrid), findsOneWidget);
          expect(find.byType(ProfileMasonryGrid), findsOneWidget);

          final customScrollView = tester.widget<CustomScrollView>(
            find.byType(CustomScrollView).last,
          );
          expect(customScrollView.controller, isNull);
        },
      );
    });
  });
}
