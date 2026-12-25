// ABOUTME: Tests the buttons over a playing video's stickers: where they stand
// ABOUTME: as the feed fits the video, when they show, and how taps resolve.

import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/challenges/challenge_link.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/sticker_responses_filter_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/notification_service.dart';
import 'package:openvine/utils/sticker_emoji_font.dart';
import 'package:openvine/widgets/video_editor/info_sticker/sticker_pill_palette.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_view.dart';
import 'package:openvine/widgets/video_feed_item/blurred_video_backdrop.dart';
import 'package:openvine/widgets/video_feed_item/interactive_sticker_overlay.dart';
import 'package:openvine/widgets/video_feed_item/link_sticker_sheet.dart';
import 'package:openvine/widgets/video_feed_item/player_gesture_surface.dart';
import 'package:openvine/widgets/video_feed_item/rsvp_sticker_overlay.dart';
import 'package:openvine/widgets/video_feed_item/video_sticker_tap_areas.dart';
import 'package:rsvp_repository/rsvp_repository.dart';
import 'package:video_responses_repository/video_responses_repository.dart';

class _MockController extends Mock implements DivineVideoPlayerController {}

class _MockNotificationService extends Mock implements NotificationService {}

class _MockRsvpRepository extends Mock implements RsvpRepository {}

class _MockVideoResponsesRepository extends Mock
    implements VideoResponsesRepository {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _SignedOut extends NostrSession {
  @override
  NostrSessionReadiness build() => const NostrSessionReadiness.signedOut();
}

const _link = VideoStickerRegion(
  kind: VideoStickerKind.link,
  target: 'https://divine.video/about',
  centerX: 0.5,
  centerY: 0.25,
  width: 0.4,
  height: 0.05,
  style: 'light',
  label: 'divine.video',
);

VideoEvent _video(
  List<VideoStickerRegion> regions, {
  String? audioEventId,
  List<List<String>> tags = const [],
}) => VideoEvent(
  id: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
  pubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
  createdAt: 1778120201,
  content: '',
  timestamp: DateTime.utc(2026),
  audioEventId: audioEventId,
  stickerRegions: regions,
  nostrEventTags: tags,
);

/// The video's own author, whose lists a playlist sticker may open.
const _listAuthor =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

/// Someone other than the video's author; a point on the curve.
const _otherListAuthor =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

const _playlist = VideoStickerRegion(
  kind: VideoStickerKind.playlist,
  target: '30005:$_listAuthor:all:recipes',
  centerX: 0.5,
  centerY: 0.7,
  width: 0.4,
  height: 0.05,
  style: 'light',
  label: 'All my recipes',
);

/// A challenge someone other than the video's author organizes.
const _challenge = VideoStickerRegion(
  kind: VideoStickerKind.challenge,
  target: '31923:$_otherListAuthor:loop:2026',
  centerX: 0.5,
  centerY: 0.7,
  width: 0.4,
  height: 0.05,
  style: 'light',
  label: 'Loop challenge',
);

/// A countdown to [end] across the middle of the frame, in a solid look.
VideoStickerRegion _countdown(DateTime end) => VideoStickerRegion(
  kind: VideoStickerKind.countdown,
  target: '${end.millisecondsSinceEpoch ~/ 1000}',
  centerX: 0.5,
  centerY: 0.5,
  width: 0.6,
  height: 0.15,
  style: 'light',
  label: 'Summer',
);

DivineVideoPlayerState _playing(
  Duration position, {
  int videoWidth = 1080,
  int videoHeight = 1920,
}) => DivineVideoPlayerState(
  status: PlaybackStatus.playing,
  position: position,
  videoWidth: videoWidth,
  videoHeight: videoHeight,
);

void main() {
  group('videoFrameRect', () {
    const box = Size(360, 640);

    test('fills the box with a video of its shape', () {
      expect(
        videoFrameRect(9 / 16, box, shouldPortraitExpand: true),
        equals(Offset.zero & box),
      );
    });

    test('covers the box with a wide video, cutting its sides off', () {
      final frame = videoFrameRect(16 / 9, box, shouldPortraitExpand: true);

      expect(frame.height, equals(640));
      expect(frame.width, closeTo(640 * 16 / 9, 1e-9));
      expect(frame.center, equals(box.center(Offset.zero)));
    });

    test('contains a square video, and any video the feed does not expand', () {
      // A quarter of the way up from center, where the feed letterboxes it.
      expect(
        videoFrameRect(1, box, shouldPortraitExpand: true),
        equals(const Rect.fromLTWH(0, 105, 360, 360)),
      );
      expect(
        videoFrameRect(16 / 9, box, shouldPortraitExpand: false),
        equals(const Rect.fromLTWH(0, 164.0625, 360, 202.5)),
      );
    });

    test('contains a video where its feed letterboxes it', () {
      expect(
        videoFrameRect(
          1,
          box,
          shouldPortraitExpand: true,
          letterboxAlignment: Alignment.center,
        ),
        equals(const Rect.fromLTWH(0, 140, 360, 360)),
      );
    });
  });

  group('openVideoSticker', () {
    testWidgets('shows a link outside Divine in the sheet first', (
      tester,
    ) async {
      const outside = VideoStickerRegion(
        kind: VideoStickerKind.link,
        target: 'https://example.com/hello',
        centerX: 0.5,
        centerY: 0.5,
        width: 0.4,
        height: 0.1,
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    openVideoSticker(context, outside, _video(const [])),
                child: const Text('tap'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(find.byType(LinkStickerSheetTile), findsOneWidget);
      expect(find.text('https://example.com/hello'), findsOneWidget);
    });

    testWidgets('opens the list a playlist sticker points to', (tester) async {
      Map<String, String>? opened;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => TextButton(
              onPressed: () =>
                  openVideoSticker(context, _playlist, _video(const [])),
              child: const Text('tap'),
            ),
          ),
          GoRoute(
            path: CuratedListByAuthorScreen.path,
            builder: (_, state) {
              opened = state.pathParameters;
              return const SizedBox();
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(
        opened,
        equals({'pubkey': _listAuthor, 'listId': 'all:recipes'}),
      );
    });

    testWidgets('opens the challenge a challenge sticker points to', (
      tester,
    ) async {
      String? opened;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => TextButton(
              onPressed: () =>
                  openVideoSticker(context, _challenge, _video(const [])),
              child: const Text('tap'),
            ),
          ),
          GoRoute(
            path: RoutePaths.challenge,
            builder: (_, state) {
              opened = state.pathParameters['naddr'];
              return const SizedBox();
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );

      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();

      expect(opened, isNotNull);
      expect(
        ChallengeLink.parse(opened!)?.coordinate,
        equals('31923:$_otherListAuthor:loop:2026'),
      );
    });

    group('a reply sticker', () {
      const root =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      const comment =
          'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

      /// Taps a reply sticker to [target] on a video replying under [root],
      /// and resolves with the video it opens and the comment its comments
      /// open on, if they open.
      Future<(String?, String?)> open(
        WidgetTester tester,
        String target,
      ) async {
        String? openedId;
        String? focusedComment;
        final region = VideoStickerRegion(
          kind: VideoStickerKind.reply,
          target: target,
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.1,
        );
        final reply = _video(
          [region],
          tags: [
            ['E', root, '', 'aa'],
            ['K', '34236'],
          ],
        );
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => TextButton(
                onPressed: () => openVideoSticker(context, region, reply),
                child: const Text('tap'),
              ),
            ),
            GoRoute(
              path: '${RoutePaths.videoDetailBase}/:id',
              builder: (_, state) {
                openedId = state.pathParameters['id'];
                final extra = state.extra as VideoDetailRouteExtra?;
                expect(
                  extra?.autoOpenComments,
                  equals(extra?.focusCommentId != null),
                );
                focusedComment = extra?.focusCommentId;
                return const SizedBox();
              },
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        await tester.tap(find.text('tap'));
        await tester.pumpAndSettle();
        return (openedId, focusedComment);
      }

      testWidgets('opens the video it replies to', (tester) async {
        expect(await open(tester, root), equals((root, null)));
      });

      testWidgets('opens the comments of the video on the comment', (
        tester,
      ) async {
        expect(await open(tester, comment), equals((root, comment)));
      });
    });
  });

  group(VideoStickerTapAreas, () {
    late _MockController controller;
    late StreamController<DivineVideoPlayerState> states;
    late List<VideoStickerRegion> opened;
    late int playerTaps;
    late int playerDoubleTaps;
    late int playerHolds;
    late _MockVideoResponsesRepository responsesRepository;
    late _MockRsvpRepository rsvpRepository;

    setUp(() {
      responsesRepository = _MockVideoResponsesRepository();
      rsvpRepository = _MockRsvpRepository();
      when(
        () => rsvpRepository.fetchAttendance(any()),
      ).thenAnswer((_) async => const RsvpAttendance());
      when(
        () => responsesRepository.fetchReplies(
          videoId: any(named: 'videoId'),
          videoAddress: any(named: 'videoAddress'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) async => const VideoResponses());
      controller = _MockController();
      states = StreamController<DivineVideoPlayerState>.broadcast();
      opened = [];
      playerTaps = 0;
      playerDoubleTaps = 0;
      playerHolds = 0;
      when(() => controller.state).thenReturn(_playing(Duration.zero));
      when(() => controller.stateStream).thenAnswer((_) => states.stream);
    });

    tearDown(() => states.close());

    Future<void> pump(
      WidgetTester tester,
      List<VideoStickerRegion> regions, {
      String? audioEventId,
      bool canSetReminders = true,
      bool isActive = true,
      bool isAddYoursSeries = false,
      Alignment? letterboxAlignment,
      bool opensChallenges = true,
    }) async {
      final areas = VideoStickerTapAreas(
        video: _video(regions, audioEventId: audioEventId),
        controller: controller,
        onOpen: (_, region, _) => opened.add(region),
        canSetReminders: canSetReminders,
        isActive: isActive,
        isAddYoursSeries: isAddYoursSeries,
        opensChallenges: opensChallenges,
      );
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            // A countdown's reminder is set through it.
            notificationServiceProvider.overrideWithValue(
              _MockNotificationService(),
            ),
            // An Add yours or replies sticker reads who joined or replied.
            videoResponsesRepositoryProvider.overrideWithValue(
              responsesRepository,
            ),
            followRepositoryProvider.overrideWithValue(_MockFollowRepository()),
            // An RSVP reads who is coming, and whether the viewer may join.
            rsvpRepositoryProvider.overrideWithValue(rsvpRepository),
            isDmRestrictedProvider.overrideWithValue(false),
            stickerResponsesFilterProvider.overrideWithValue(
              (videos) => videos,
            ),
            nostrSessionProvider.overrideWith(_SignedOut.new),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Stack(
              children: [
                Positioned.fill(
                  child: PlayerGestureSurface(
                    interactiveReady: true,
                    isOwnVideo: false,
                    onTap: () => playerTaps++,
                    onDoubleTapDown: (_) => playerDoubleTaps++,
                    onLongPressStart: () => playerHolds++,
                  ),
                ),
                Positioned.fill(
                  child: letterboxAlignment == null
                      ? areas
                      : FeedLetterboxAlignment(
                          alignment: letterboxAlignment,
                          child: areas,
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Future<void> tapAt(WidgetTester tester, Offset position) async {
      await tester.tapAt(position);
      await tester.pump(kDoubleTapTimeout);
    }

    group('interactions', () {
      testWidgets('opens the sticker a single tap lands on', (tester) async {
        await pump(tester, [_link]);

        await tapAt(tester, const Offset(240, 160));

        expect(opened, equals([_link]));
        expect(playerTaps, isZero);
      });

      testWidgets('leaves a tap beside the sticker to the player', (
        tester,
      ) async {
        await pump(tester, [_link]);

        await tapAt(tester, const Offset(180, 400));

        expect(opened, isEmpty);
        expect(playerTaps, equals(1));
      });

      testWidgets('leaves a double tap on the sticker to the player', (
        tester,
      ) async {
        await pump(tester, [_link]);

        await tester.tapAt(const Offset(180, 160));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(const Offset(180, 160));
        await tester.pump(kDoubleTapTimeout);

        expect(playerDoubleTaps, equals(1));
        expect(opened, isEmpty);
      });

      testWidgets('leaves a press held on the sticker to the player', (
        tester,
      ) async {
        await pump(tester, [_link]);

        // A sticker's tap lands only on release, so once the finger stays
        // down past the hold delay the player's hold takes the press. Under
        // Flutter's 500 ms default, a press this long opened the sticker.
        final gesture = await tester.startGesture(const Offset(180, 160));
        await tester.pump(
          kFeedHoldToPeekDelay + const Duration(milliseconds: 100),
        );
        await gesture.up();
        await tester.pump(kDoubleTapTimeout);

        expect(playerHolds, equals(1));
        expect(opened, isEmpty);
      });

      testWidgets('opens a sound sticker only on a video with a sound', (
        tester,
      ) async {
        const sound = VideoStickerRegion(
          kind: VideoStickerKind.sound,
          target: '',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.1,
          style: 'light',
          label: 'Song\nArtist',
        );
        await pump(tester, [sound]);

        await tapAt(tester, const Offset(180, 320));

        expect(opened, isEmpty);
        expect(playerTaps, equals(1));
        expect(find.byType(SocialStickerView), findsNothing);

        await pump(tester, [sound], audioEventId: 'f' * 64);
        await tapAt(tester, const Offset(180, 320));

        expect(opened, equals([sound]));
        expect(find.byType(SocialStickerView), findsOneWidget);
      });

      testWidgets('opens a sound sticker naming its own sound anywhere', (
        tester,
      ) async {
        const ownSound = VideoStickerRegion(
          kind: VideoStickerKind.sound,
          target: 'bundled_potato_flew',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.1,
        );
        await pump(tester, [ownSound]);

        await tapAt(tester, const Offset(180, 320));

        expect(opened, equals([ownSound]));
      });

      testWidgets('leaves the bars beside a contained video to the player', (
        tester,
      ) async {
        // A square video fills 360 points of the 640-point box, from 105
        // down, where the feed letterboxes it; the sticker reaches 18 points
        // above it, into the bar.
        when(
          () => controller.state,
        ).thenReturn(_playing(Duration.zero, videoHeight: 1080));
        const onEdge = VideoStickerRegion(
          kind: VideoStickerKind.hashtag,
          target: 'summer',
          centerX: 0.5,
          centerY: 0,
          width: 0.4,
          height: 0.1,
        );
        await pump(tester, [onEdge]);

        await tapAt(tester, const Offset(180, 105 - 10));
        expect(opened, isEmpty);
        expect(playerTaps, equals(1));

        await tapAt(tester, const Offset(180, 105 + 10));
        expect(opened, equals([onEdge]));
      });

      testWidgets('follows a feed that centers its videos', (tester) async {
        // Centered, the square video starts at 140, not at 105.
        when(
          () => controller.state,
        ).thenReturn(_playing(Duration.zero, videoHeight: 1080));
        const onEdge = VideoStickerRegion(
          kind: VideoStickerKind.hashtag,
          target: 'summer',
          centerX: 0.5,
          centerY: 0,
          width: 0.4,
          height: 0.1,
        );
        await pump(tester, [onEdge], letterboxAlignment: Alignment.center);

        await tapAt(tester, const Offset(180, 105 + 10));
        expect(opened, isEmpty);
        expect(playerTaps, equals(1));

        await tapAt(tester, const Offset(180, 140 + 10));
        expect(opened, equals([onEdge]));
      });

      testWidgets('turns its button with the sticker, clockwise', (
        tester,
      ) async {
        // 144 points long and 48 high, the smallest target. Turned an eighth
        // clockwise, it runs down to the right of its centre; neither point
        // below lies in the unturned box.
        const slanted = VideoStickerRegion(
          kind: VideoStickerKind.hashtag,
          target: 'summer',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.05,
          rotation: math.pi / 4,
        );
        await pump(tester, [slanted]);

        await tapAt(tester, const Offset(222, 362));
        expect(opened, equals([slanted]));
        expect(playerTaps, isZero);

        await tapAt(tester, const Offset(222, 278));
        expect(opened, equals([slanted]));
        expect(playerTaps, equals(1));
      });
    });

    group('renders', () {
      testWidgets('a button only while its sticker shows', (tester) async {
        const later = VideoStickerRegion(
          kind: VideoStickerKind.hashtag,
          target: 'summer',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.1,
          start: Duration(seconds: 2),
        );
        await pump(tester, [later]);
        final label = lookupAppLocalizations(
          const Locale('en'),
        ).videoStickerHashtagSemanticLabel('summer');

        expect(find.bySemanticsLabel(label), findsNothing);

        states.add(_playing(const Duration(milliseconds: 2500)));
        await tester.pump();

        expect(find.bySemanticsLabel(label), findsOneWidget);
      });

      testWidgets('draws a question, Add yours or replies sticker as its card '
          'with its own buttons, not as one button', (tester) async {
        VideoStickerRegion card(VideoStickerKind kind, String label) =>
            VideoStickerRegion(
              kind: kind,
              target: '',
              centerX: 0.5,
              centerY: 0.5,
              width: 0.6,
              height: 0.3,
              style: 'light',
              label: label,
            );
        await pump(tester, [
          card(VideoStickerKind.question, 'Ask me anything'),
          card(VideoStickerKind.prompt, 'Show your desk\ndesksetup'),
          card(VideoStickerKind.replies, 'Reply with a video'),
        ], isActive: false);

        expect(find.byType(InteractiveStickerOverlay), findsNWidgets(3));
        await tester.tap(find.text('Ask me anything'), warnIfMissed: false);
        await tester.pump(kDoubleTapTimeout);
        expect(opened, isEmpty);
      });

      testWidgets('draws an RSVP as its card only when whoever posted the '
          'video published its event', (tester) async {
        VideoStickerRegion rsvp(String host, double centerY) =>
            VideoStickerRegion(
              kind: VideoStickerKind.rsvp,
              target: '31923:$host:skate-1',
              centerX: 0.5,
              centerY: centerY,
              width: 0.6,
              height: 0.2,
              style: 'light',
              label: 'Skate session\n4084005600',
            );

        await pump(tester, [
          rsvp('a' * 64, 0.3),
          rsvp('e' * 64, 0.7),
        ], isActive: false);

        expect(find.byType(RsvpStickerOverlay), findsOneWidget);
        expect(find.text('Skate session'), findsOneWidget);
      });

      testWidgets('leaves an Add yours only some may answer out of its '
          'series, and keeps one in the frames', (tester) async {
        VideoStickerRegion addYours(VideoStickerAudience audience) =>
            VideoStickerRegion(
              kind: VideoStickerKind.prompt,
              target: '',
              centerX: 0.5,
              centerY: audience.isRestricted ? 0.3 : 0.7,
              width: 0.6,
              height: 0.16,
              style: audience.isRestricted ? null : 'light',
              label: audience.isRestricted
                  ? 'Show your desk\ndesksetup'
                  : 'Show your car\ncarsetup',
              audience: audience,
            );
        final regions = [
          addYours(VideoStickerAudience.following),
          addYours(VideoStickerAudience.everyone),
        ];

        await pump(tester, regions, isActive: false);
        expect(find.byType(InteractiveStickerOverlay), findsNWidgets(2));

        await pump(tester, regions, isActive: false, isAddYoursSeries: true);
        expect(find.byType(InteractiveStickerOverlay), findsOneWidget);
        expect(find.text('Show your car'), findsOneWidget);
      });

      testWidgets('draws the sticker sharp over its area', (tester) async {
        await pump(tester, [_link]);

        expect(find.byType(SocialStickerView), findsOneWidget);
        expect(find.text('divine.video'), findsOneWidget);
        expect(
          tester.getCenter(find.byType(SocialStickerView)),
          equals(const Offset(180, 160)),
        );
      });

      testWidgets('draws a see-through look without its fill', (
        tester,
      ) async {
        const dark = VideoStickerRegion(
          kind: VideoStickerKind.hashtag,
          target: 'summer',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.1,
          style: 'dark',
          label: 'summer',
        );
        await pump(tester, [dark]);

        expect(find.text('#summer'), findsOneWidget);
        // The see-through pill is in the frames already; a second one over it
        // would come out twice as dark.
        expect(find.byType(SocialStickerCopy), isNot(paints..rrect()));
      });

      testWidgets(
        'draws a see-through look with an emoji once its font is in',
        (tester) async {
          final font = Completer<bool>();
          debugLoadStickerEmojiFont = () => font.future;
          addTearDown(resetStickerEmojiFontForTesting);
          const party = VideoStickerRegion(
            kind: VideoStickerKind.hashtag,
            target: 'party🎉',
            centerX: 0.5,
            centerY: 0.5,
            width: 0.4,
            height: 0.1,
            style: 'dark',
            label: 'party🎉',
          );
          await pump(tester, [party]);

          expect(find.byType(SocialStickerView), findsNothing);
          await tapAt(tester, const Offset(180, 320));
          expect(opened, equals([party]));

          font.complete(true);
          await tester.pumpAndSettle();

          expect(find.text('#party🎉'), findsOneWidget);
        },
      );

      testWidgets('keeps a see-through look in a script it lacks as it is', (
        tester,
      ) async {
        debugLoadStickerEmojiFont = () async => true;
        addTearDown(resetStickerEmojiFontForTesting);
        const tokyo = VideoStickerRegion(
          kind: VideoStickerKind.hashtag,
          target: '東京',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.1,
          style: 'dark',
          label: '東京',
        );
        await pump(tester, [tokyo]);
        await tester.pump();

        expect(find.byType(SocialStickerView), findsNothing);
        await tapAt(tester, const Offset(180, 320));
        expect(opened, equals([tokyo]));
      });

      testWidgets('draws a solid look with an emoji before its font is in', (
        tester,
      ) async {
        final font = Completer<bool>();
        debugLoadStickerEmojiFont = () => font.future;
        addTearDown(resetStickerEmojiFontForTesting);
        const party = VideoStickerRegion(
          kind: VideoStickerKind.hashtag,
          target: 'party🎉',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.1,
          style: 'light',
          label: 'party🎉',
        );
        await pump(tester, [party]);

        expect(find.text('#party🎉'), findsOneWidget);
        await tapAt(tester, const Offset(180, 320));
        expect(opened, equals([party]));

        font.complete(true);
        await tester.pumpAndSettle();
        expect(find.text('#party🎉'), findsOneWidget);
      });

      testWidgets('draws a countdown with the time left over its date', (
        tester,
      ) async {
        await pump(tester, [
          _countdown(clock.now().add(const Duration(days: 12, hours: 4))),
        ]);

        final timeLeft = find.textContaining('12 days 0');
        expect(find.text('Summer'), findsOneWidget);
        expect(timeLeft, findsOneWidget);

        final before = tester.widget<Text>(timeLeft).data;
        await tester.pump(const Duration(seconds: 1));

        expect(tester.widget<Text>(timeLeft).data, isNot(equals(before)));
      });

      testWidgets('pauses the countdown while the feed item is inactive', (
        tester,
      ) async {
        final countdown = _countdown(
          clock.now().add(const Duration(seconds: 10)),
        );
        await pump(tester, [countdown], isActive: false);
        final timeLeft = find.textContaining(RegExp(r'^00:00:\d{2}$'));
        int secondsLeft() =>
            int.parse(tester.widget<Text>(timeLeft).data!.split(':').last);
        final before = secondsLeft();
        expect(before, greaterThan(3));

        await tester.pump(const Duration(seconds: 3));
        expect(secondsLeft(), before);

        await pump(tester, [countdown]);
        expect(secondsLeft(), before - 3);
        await tester.pump(const Duration(seconds: 1));
        expect(secondsLeft(), before - 4);
      });

      testWidgets('draws a countdown without a button where no reminder '
          'can be set', (tester) async {
        final countdown = _countdown(
          clock.now().add(const Duration(days: 12, hours: 4)),
        );
        await pump(tester, [countdown], canSetReminders: false);

        expect(find.textContaining('12 days 0'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            lookupAppLocalizations(
              const Locale('en'),
            ).videoStickerCountdownSemanticLabel,
          ),
          findsNothing,
        );

        await tapAt(tester, const Offset(180, 320));

        expect(opened, isEmpty);
        expect(playerTaps, equals(1));
      });

      testWidgets('draws a countdown that is over with its date', (
        tester,
      ) async {
        await pump(tester, [_countdown(DateTime.utc(2025, 6, 21, 12))]);

        expect(find.textContaining('2025'), findsOneWidget);
        expect(find.textContaining('days'), findsNothing);
      });

      testWidgets(
        'draws a solid look in a script it lacks, its text in proportion',
        (tester) async {
          const tokyo = VideoStickerRegion(
            kind: VideoStickerKind.hashtag,
            target: '東京',
            centerX: 0.5,
            centerY: 0.5,
            width: 0.75,
            height: 0.125,
            style: 'light',
            label: '東京',
          );
          await pump(tester, [tokyo]);

          // The pill fills the sticker's 270 by 80 area, hiding the sticker
          // in the frames however wide this phone draws its text.
          expect(
            find.byType(SocialStickerCopy),
            paints..rrect(
              rrect: RRect.fromRectAndRadius(
                const Rect.fromLTWH(0, 0, 270, 80),
                const Radius.circular(40),
              ),
              color: StickerPillPalette.of(InfoStickerStyle.light).background,
            ),
          );
          final text = find.text('#東京');
          final drawn = tester.getRect(text);
          final laidOut = tester.getSize(text);
          expect(
            drawn.width / drawn.height,
            closeTo(laidOut.width / laidOut.height, 0.001),
          );
          await tapAt(tester, const Offset(180, 320));
          expect(opened, equals([tokyo]));
        },
      );

      testWidgets('draws only the button for a sticker without its look', (
        tester,
      ) async {
        const bare = VideoStickerRegion(
          kind: VideoStickerKind.hashtag,
          target: 'summer',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.1,
        );
        await pump(tester, [bare]);

        expect(find.byType(SocialStickerView), findsNothing);
        await tapAt(tester, const Offset(180, 320));
        expect(opened, equals([bare]));
      });

      testWidgets('waits for the frames before drawing a sticker', (
        tester,
      ) async {
        when(
          () => controller.state,
        ).thenReturn(_playing(Duration.zero, videoWidth: 0, videoHeight: 0));
        await pump(tester, [_link]);

        expect(find.byType(SocialStickerView), findsNothing);

        states.add(_playing(const Duration(milliseconds: 200)));
        await tester.pump();

        expect(find.byType(SocialStickerView), findsOneWidget);
      });

      testWidgets('draws no crew again, and makes it a named button', (
        tester,
      ) async {
        // Published with a look by another app: its avatars are still not
        // in the tag, so the frames keep it as it is.
        const crew = VideoStickerRegion(
          kind: VideoStickerKind.crew,
          target:
              'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd '
              'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.1,
          style: 'light',
          label: 'Anna\nTom',
        );
        await pump(tester, [crew]);

        expect(find.byType(SocialStickerView), findsNothing);
        expect(
          find.bySemanticsLabel(
            lookupAppLocalizations(
              const Locale('en'),
            ).videoStickerCrewSemanticLabel,
          ),
          findsOneWidget,
        );
        await tapAt(tester, const Offset(180, 320));
        expect(opened, equals([crew]));
      });

      testWidgets('no button for a playlist of a list by someone else', (
        tester,
      ) async {
        // The video's author did not write this list, yet the pill could
        // show any title over it.
        const othersList = VideoStickerRegion(
          kind: VideoStickerKind.playlist,
          target: '30005:$_otherListAuthor:all:recipes',
          centerX: 0.5,
          centerY: 0.7,
          width: 0.4,
          height: 0.05,
          style: 'light',
          label: 'All my recipes',
        );
        await pump(tester, [othersList]);

        expect(
          find.bySemanticsLabel(
            lookupAppLocalizations(
              const Locale('en'),
            ).videoStickerPlaylistSemanticLabel('All my recipes'),
          ),
          findsNothing,
        );
      });

      testWidgets('names the challenge a challenge button opens', (
        tester,
      ) async {
        await pump(tester, [_challenge]);

        // Drawn again over the frames, sharp, as a pill with its title.
        expect(find.byType(SocialStickerView), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            lookupAppLocalizations(
              const Locale('en'),
            ).videoStickerChallengeSemanticLabel('Loop challenge'),
          ),
          findsOneWidget,
        );
        await tapAt(tester, const Offset(180, 448));
        expect(opened, equals([_challenge]));
      });

      testWidgets('no button for a challenge in a build without challenges', (
        tester,
      ) async {
        await pump(tester, [_challenge], opensChallenges: false);

        expect(find.byType(SocialStickerView), findsNothing);
        expect(
          find.bySemanticsLabel(
            lookupAppLocalizations(
              const Locale('en'),
            ).videoStickerChallengeSemanticLabel('Loop challenge'),
          ),
          findsNothing,
        );
        await tapAt(tester, const Offset(180, 448));
        expect(opened, isEmpty);
      });

      testWidgets('no button for a challenge no link can name', (
        tester,
      ) async {
        // 128 characters, but 256 bytes: one more than an naddr field holds.
        final unlinkable = VideoStickerRegion(
          kind: VideoStickerKind.challenge,
          target: '31923:$_otherListAuthor:${'é' * 128}',
          centerX: 0.5,
          centerY: 0.7,
          width: 0.4,
          height: 0.05,
          style: 'light',
          label: 'Loop challenge',
        );
        expect(
          VideoStickerRegion.fromTag(unlinkable.toTag()),
          equals(unlinkable),
        );

        await pump(tester, [unlinkable]);

        expect(find.byType(SocialStickerView), findsNothing);
        await tapAt(tester, const Offset(180, 448));
        expect(opened, isEmpty);
      });

      testWidgets('names the list a playlist button opens', (tester) async {
        await pump(tester, [_playlist]);

        expect(
          find.bySemanticsLabel(
            lookupAppLocalizations(
              const Locale('en'),
            ).videoStickerPlaylistSemanticLabel('All my recipes'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('names the link a button opens', (tester) async {
        await pump(tester, [_link]);

        expect(
          find.bySemanticsLabel(
            lookupAppLocalizations(
              const Locale('en'),
            ).videoStickerLinkSemanticLabel('https://divine.video/about'),
          ),
          findsOneWidget,
        );
      });
    });
  });
}
