// ABOUTME: Pins the feed overlay's layout on the desktop stage: the action
// ABOUTME: column beside the video, the author block inside the video's width

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_frame.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockVideoInteractionsBloc extends Mock
    implements VideoInteractionsBloc {}

/// The design's 441 px wide loop frame with a gutter on each side, as
/// [FeedStageActions] sizes the overlay on the stage.
const double _frameWidth = 441;
final double _gutter = const FeedStageStyle().actionGutter;
final Size _overlaySize = Size(_frameWidth + _gutter * 2, 784);

const String _caption =
    'A long caption that runs the full width of the video on the stage';

void main() {
  late _MockVideoInteractionsBloc interactions;
  late VideoEvent video;

  setUp(() {
    interactions = _MockVideoInteractionsBloc();
    when(() => interactions.stream).thenAnswer((_) => const Stream.empty());
    when(() => interactions.state).thenReturn(const VideoInteractionsState());
    video = VideoEvent(
      id: '5' * 64,
      pubkey: testPubkeyFromSeed(3),
      createdAt: 1757385263,
      content: 'A description',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
      videoUrl: 'https://example.com/video.mp4',
      title: _caption,
    );
  });

  Future<void> pumpOverlay(
    WidgetTester tester, {
    TextDirection textDirection = TextDirection.ltr,
    double aboveVideo = 0,
    double belowVideo = 0,
    Size? overlaySize,
  }) async {
    await tester.binding.setSurfaceSize(overlaySize ?? _overlaySize);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final follow = createMockFollowRepository();
    when(() => follow.isFollowing(any())).thenReturn(false);
    when(follow.watchMyFollowingCached).thenAnswer(
      (_) => Stream.value(
        const CacheResult.live(FollowingSnapshot(pubkeys: [], count: 0)),
      ),
    );

    await tester.pumpWidget(
      testProviderScope(
        mockFollowRepository: follow,
        additionalOverrides: [
          userProfileReactiveProvider.overrideWith((ref, pubkey) async* {
            yield UserProfile(
              pubkey: pubkey,
              displayName: 'Alice',
              rawData: const {},
              createdAt: DateTime(2026),
              eventId: 'kind0_event_id',
            );
          }),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider<VideoInteractionsBloc>.value(
              value: interactions,
              child: Directionality(
                textDirection: textDirection,
                child: VideoOverlayActions(
                  video: video,
                  isVisible: true,
                  isActive: true,
                  isFullscreen: true,
                  videoInsets: EdgeInsets.fromLTRB(
                    _gutter,
                    aboveVideo,
                    _gutter,
                    belowVideo,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('$VideoOverlayActions on the desktop stage', () {
    testWidgets('stands the action column in the gutter beside the video', (
      tester,
    ) async {
      await pumpOverlay(tester);

      final actions = tester.getRect(find.byType(VideoOverlayActionColumn));
      // Flush with the overlay's trailing edge, clear of the video frame.
      expect(actions.right, equals(_overlaySize.width));
      expect(actions.left, greaterThanOrEqualTo(_gutter + _frameWidth));
    });

    testWidgets('keeps the author block inside the video, 16 px in', (
      tester,
    ) async {
      await pumpOverlay(tester);

      expect(tester.getRect(find.byType(UserAvatar)).left, _gutter + 16);
      final caption = tester.getRect(find.text(_caption));
      expect(caption.left, greaterThanOrEqualTo(_gutter + 16));
      expect(
        caption.right,
        lessThanOrEqualTo(_gutter + _frameWidth - 16),
      );
    });

    testWidgets('ends both at the bottom edge of a video that stops short '
        "of the overlay's", (tester) async {
      await pumpOverlay(tester);
      final caption = tester.getRect(find.text(_caption));
      final actions = tester.getRect(find.byType(VideoOverlayActionColumn));

      // A tall window: the video has 120 px of stage above and below it.
      await pumpOverlay(tester, aboveVideo: 120, belowVideo: 120);

      expect(
        tester.getRect(find.text(_caption)),
        rectMoreOrLessEquals(caption.translate(0, -120)),
      );
      expect(
        tester.getRect(find.byType(VideoOverlayActionColumn)),
        rectMoreOrLessEquals(actions.translate(0, -120)),
      );
    });

    testWidgets('runs the action column past a video shorter than it rather '
        'than hide its first action', (tester) async {
      await pumpOverlay(tester);
      final height = tester
          .getRect(find.byType(VideoOverlayActionColumn))
          .height;

      // A landscape video in a short window: not enough room above its
      // bottom edge for the whole column.
      final overlay = Size(_overlaySize.width, height + 60);
      await pumpOverlay(
        tester,
        overlaySize: overlay,
        aboveVideo: 120,
        belowVideo: 120,
      );

      final actions = tester.getRect(find.byType(VideoOverlayActionColumn));
      expect(actions.height, moreOrLessEquals(height));
      expect(actions.top, moreOrLessEquals(0));
    });

    testWidgets('mirrors both in right-to-left', (tester) async {
      await pumpOverlay(tester, textDirection: TextDirection.rtl);

      final actions = tester.getRect(find.byType(VideoOverlayActionColumn));
      expect(actions.left, equals(0));
      expect(actions.right, lessThanOrEqualTo(_gutter));
      expect(
        tester.getRect(find.byType(UserAvatar)).right,
        _gutter + _frameWidth - 16,
      );
    });
  });
}
