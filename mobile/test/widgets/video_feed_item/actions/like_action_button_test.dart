// ABOUTME: Tests for LikeActionButton widget.
// ABOUTME: Verifies preview rendering, toggle dispatch, and the own-video
// ABOUTME: navigation branch that opens the likers list.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/video_engagement/video_engagement_list_screen.dart';
import 'package:openvine/widgets/video_feed_item/actions/like_action_button.dart';
import 'package:openvine/widgets/video_feed_item/actions/video_action_button.dart';

class _MockVideoInteractionsBloc extends Mock
    implements VideoInteractionsBloc {}

void main() {
  const testPubkey =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

  late VideoEvent testVideo;

  setUpAll(() {
    registerFallbackValue(const VideoInteractionsLikeToggled());
  });

  setUp(() {
    testVideo = VideoEvent(
      id: 'test-video-0123456789abcdef0123456789abcdef0123456789abcdef0123',
      pubkey: testPubkey,
      createdAt: 1757385263,
      content: 'Test video',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
      originalLikes: 42,
    );
  });

  Widget buildSubject({
    required VideoEvent video,
    bool isPreviewMode = false,
    bool isOwnVideo = false,
    VideoInteractionsBloc? bloc,
    VoidCallback? onInteracted,
    GoRouter? router,
  }) {
    final body = LikeActionButton(
      video: video,
      isPreviewMode: isPreviewMode,
      isOwnVideo: isOwnVideo,
      onInteracted: onInteracted,
    );

    final Widget app = router != null
        ? MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          )
        : MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: body),
          );

    if (bloc != null) {
      return BlocProvider<VideoInteractionsBloc>.value(
        value: bloc,
        child: app,
      );
    }

    return app;
  }

  GoRouter buildRouterCapturingNav({
    required VideoEvent video,
    required bool isOwnVideo,
    required VideoInteractionsBloc bloc,
    required List<String> visited,
  }) {
    return GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: BlocProvider<VideoInteractionsBloc>.value(
              value: bloc,
              child: LikeActionButton(
                video: video,
                isOwnVideo: isOwnVideo,
              ),
            ),
          ),
        ),
        // The real pattern with no name: the button must push the typed
        // route's location, recorded whole.
        GoRoute(
          path: VideoEngagementListScreen.likersPath,
          builder: (context, state) {
            visited.add(state.uri.toString());
            return const Scaffold(body: Text('likers-stub'));
          },
        ),
      ],
    );
  }

  group(LikeActionButton, () {
    group('preview mode', () {
      testWidgets(
        'renders without VideoInteractionsBloc when isPreviewMode is true',
        (tester) async {
          // This test ensures the widget can render in preview mode
          // WITHOUT a VideoInteractionsBloc in the widget tree.
          // This is critical for the video metadata preview screen.
          await tester.pumpWidget(
            buildSubject(video: testVideo, isPreviewMode: true),
          );

          // Should render successfully without throwing ProviderNotFoundError
          expect(find.byType(LikeActionButton), findsOneWidget);
          expect(find.byType(VideoActionButton), findsOneWidget);
        },
      );

      testWidgets('preview constructor renders without a video', (
        tester,
      ) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: LikeActionButton.preview()),
          ),
        );

        expect(find.byType(LikeActionButton), findsOneWidget);
        expect(find.byType(VideoActionButton), findsOneWidget);
      });

      testWidgets('displays zero like count in preview mode', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(video: testVideo, isPreviewMode: true),
        );

        // Preview mode shows count=0, which renders no text under the icon.
        expect(
          find.descendant(
            of: find.byType(LikeActionButton),
            matching: find.byType(Text),
          ),
          findsNothing,
        );
      });

      testWidgets('has correct semantics label in preview mode', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(video: testVideo, isPreviewMode: true),
        );

        final semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.identifier == 'like_button',
          ),
        );
        expect(semantics.properties.label, equals('Like video'));
      });
    });

    group('normal mode with bloc', () {
      late _MockVideoInteractionsBloc mockBloc;

      setUp(() {
        mockBloc = _MockVideoInteractionsBloc();
        when(() => mockBloc.stream).thenAnswer((_) => const Stream.empty());
      });

      testWidgets(
        'renders with VideoInteractionsBloc when isPreviewMode is false',
        (tester) async {
          when(
            () => mockBloc.state,
          ).thenReturn(const VideoInteractionsState(likeCount: 10));

          await tester.pumpWidget(
            buildSubject(video: testVideo, bloc: mockBloc),
          );

          expect(find.byType(LikeActionButton), findsOneWidget);
          expect(find.byType(VideoActionButton), findsOneWidget);
        },
      );

      testWidgets(
        'displays state.likeCount when loaded, not video.totalLikes',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            const VideoInteractionsState(
              status: VideoInteractionsStatus.success,
              likeCount: 50,
            ),
          );

          await tester.pumpWidget(
            buildSubject(video: testVideo, bloc: mockBloc),
          );

          expect(find.text('50'), findsOneWidget);
          expect(find.text('42'), findsNothing);
        },
      );

      testWidgets(
        'hides like count when nostrLikeCount is null and before BLoC has loaded',
        (tester) async {
          when(() => mockBloc.state).thenReturn(const VideoInteractionsState());

          await tester.pumpWidget(
            buildSubject(video: testVideo, bloc: mockBloc),
          );

          expect(find.text('42'), findsNothing);
          expect(find.byType(VideoActionButton), findsOneWidget);
        },
      );

      testWidgets('hides count when both sources are 0', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const VideoInteractionsState(
            status: VideoInteractionsStatus.success,
            likeCount: 0,
          ),
        );

        await tester.pumpWidget(buildSubject(video: testVideo, bloc: mockBloc));

        expect(find.text('0'), findsNothing);
      });

      testWidgets('calls onInteracted before dispatching like toggle', (
        tester,
      ) async {
        var interacted = false;
        when(() => mockBloc.state).thenReturn(const VideoInteractionsState());

        await tester.pumpWidget(
          buildSubject(
            video: testVideo,
            bloc: mockBloc,
            onInteracted: () => interacted = true,
          ),
        );

        await tester.tap(find.byType(GestureDetector));

        expect(interacted, isTrue);
        verify(
          () => mockBloc.add(const VideoInteractionsLikeToggled()),
        ).called(1);
      });
    });

    group('isOwnVideo navigates to likers list', () {
      late _MockVideoInteractionsBloc mockBloc;

      setUp(() {
        mockBloc = _MockVideoInteractionsBloc();
        when(() => mockBloc.stream).thenAnswer((_) => const Stream.empty());
        when(() => mockBloc.state).thenReturn(
          const VideoInteractionsState(
            status: VideoInteractionsStatus.success,
            likeCount: 3,
          ),
        );
      });

      testWidgets('does not dispatch toggle when tapped on own video', (
        tester,
      ) async {
        final visited = <String>[];
        final router = buildRouterCapturingNav(
          video: testVideo,
          isOwnVideo: true,
          bloc: mockBloc,
          visited: visited,
        );

        await tester.pumpWidget(buildSubject(video: testVideo, router: router));
        await tester.tap(find.byType(GestureDetector));
        await tester.pumpAndSettle();

        verifyNever(() => mockBloc.add(const VideoInteractionsLikeToggled()));
      });

      testWidgets('navigates to likers route with eventId path param', (
        tester,
      ) async {
        final visited = <String>[];
        final router = buildRouterCapturingNav(
          video: testVideo,
          isOwnVideo: true,
          bloc: mockBloc,
          visited: visited,
        );

        await tester.pumpWidget(buildSubject(video: testVideo, router: router));
        await tester.tap(find.byType(GestureDetector));
        await tester.pumpAndSettle();

        expect(visited, hasLength(1));
        expect(
          visited.single,
          equals(VideoLikersRouteData(eventId: testVideo.id).location),
        );
        expect(find.text('likers-stub'), findsOneWidget);
      });

      testWidgets("carries an addressable video's coordinate as ?a=", (
        tester,
      ) async {
        final addressable = VideoEvent(
          id: testVideo.id,
          pubkey: testPubkey,
          createdAt: 1757385263,
          content: 'Test video',
          timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
          addressableDTag: 'clip-d-tag',
        );
        expect(addressable.addressableId, isNotNull);
        final visited = <String>[];
        final router = buildRouterCapturingNav(
          video: addressable,
          isOwnVideo: true,
          bloc: mockBloc,
          visited: visited,
        );

        await tester.pumpWidget(
          buildSubject(video: addressable, router: router),
        );
        await tester.tap(find.byType(GestureDetector));
        await tester.pumpAndSettle();

        expect(
          visited.single,
          equals(
            VideoLikersRouteData(
              eventId: addressable.id,
              a: addressable.addressableId,
            ).location,
          ),
        );
      });
    });

    group('long-press opens likers list on any video', () {
      late _MockVideoInteractionsBloc mockBloc;

      setUp(() {
        mockBloc = _MockVideoInteractionsBloc();
        when(() => mockBloc.stream).thenAnswer((_) => const Stream.empty());
        when(() => mockBloc.state).thenReturn(
          const VideoInteractionsState(
            status: VideoInteractionsStatus.success,
            likeCount: 1,
          ),
        );
      });

      testWidgets(
        'long-press navigates to likers route even when not own video',
        (tester) async {
          final visited = <String>[];
          final router = buildRouterCapturingNav(
            video: testVideo,
            isOwnVideo: false,
            bloc: mockBloc,
            visited: visited,
          );

          await tester.pumpWidget(
            buildSubject(video: testVideo, router: router),
          );
          await tester.longPress(find.byType(GestureDetector));
          await tester.pumpAndSettle();

          expect(visited, hasLength(1));
          expect(
            visited.single,
            equals(VideoLikersRouteData(eventId: testVideo.id).location),
          );
          verifyNever(
            () => mockBloc.add(const VideoInteractionsLikeToggled()),
          );
        },
      );
    });
  });
}
