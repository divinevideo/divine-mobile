// ABOUTME: Tests that the desktop stage insets a feed's video layers to the
// ABOUTME: video frame and rounds that frame

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/widgets/video_feed_item/blurred_video_backdrop.dart';
import 'package:openvine/widgets/video_feed_item/feed_reactions_overlay.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_frame.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_progress_bar.dart';

import '../../helpers/test_pubkeys.dart';

void main() {
  group(FeedStageStyle, () {
    test('matches the Stage design by default', () {
      const style = FeedStageStyle();

      // Clear of the top bar, and at each side of the actions' gutter and
      // the 88 px the previous and next buttons take.
      expect(
        style.videoInsets,
        const EdgeInsets.fromLTRB(156, 92, 156, 24),
      );
      expect(style.cornerRadius, equals(16));
      // The 48 px action column and the 20 px between it and the frame.
      expect(style.actionGutter, equals(68));
      expect(style.reactionTop, equals(49));
    });

    group('videoFrameIn', () {
      const style = FeedStageStyle();

      test("is the design's loop on the design's stage", () {
        // The stage of a 1440x900 window: 952 wide between rail and panel.
        final frame = style.videoFrameIn(
          const Size(952, 900),
          aspectRatio: 9 / 16,
        );

        expect(frame.top, equals(92));
        expect(frame.height, equals(784));
        expect(frame.width, moreOrLessEquals(441));
        expect(frame.center.dx, moreOrLessEquals(476));
      });

      test('centers a video its box is too tall for', () {
        // A tall, narrow window: the box is 423 wide and 1087 tall.
        final frame = style.videoFrameIn(
          const Size(735, 1203),
          aspectRatio: 9 / 16,
        );

        expect(frame.width, equals(423));
        expect(frame.height, moreOrLessEquals(752));
        // Not at the box's top: 167.5 px of stage show above the video.
        expect(frame.top, moreOrLessEquals(92 + (1087 - 752) / 2));
      });

      test('is the whole box for a video of unknown dimensions', () {
        expect(
          style.videoFrameIn(const Size(952, 900), aspectRatio: null),
          equals(const Rect.fromLTRB(156, 92, 796, 876)),
        );
      });
    });

    group('reactionInsetsIn', () {
      const style = FeedStageStyle();

      test("puts the comment where the design has it over the design's "
          'loop', () {
        const stage = Size(952, 900);
        final insets = style.reactionInsetsIn(stage, aspectRatio: 9 / 16)!;
        final frame = style.videoFrameIn(stage, aspectRatio: 9 / 16);

        // 16 px inside the frame's sides, 49 px below its top.
        expect(insets.left, moreOrLessEquals(frame.left + 16));
        expect(insets.top, equals(92 + 49));
        expect(insets.right, moreOrLessEquals(stage.width - frame.right + 16));
        expect(insets.bottom, equals(24));
      });

      test('follows the frame down in a window too tall for the video', () {
        const stage = Size(735, 1203);
        final insets = style.reactionInsetsIn(stage, aspectRatio: 9 / 16)!;
        final frame = style.videoFrameIn(stage, aspectRatio: 9 / 16);

        expect(insets.top, moreOrLessEquals(frame.top + 49));
        expect(insets.top, greaterThan(92 + 49));
        expect(insets.bottom, moreOrLessEquals(stage.height - frame.bottom));
      });

      test('is null when the stage leaves the video no frame', () {
        expect(
          style.reactionInsetsIn(const Size(200, 100), aspectRatio: 9 / 16),
          isNull,
        );
        expect(
          style.reactionInsetsIn(Size.infinite, aspectRatio: 9 / 16),
          isNull,
        );
      });
    });

    group('actionsLayerIn', () {
      const style = FeedStageStyle();

      test("is the design's loop with a gutter at each side", () {
        const stage = Size(952, 900);
        final frame = style.videoFrameIn(stage, aspectRatio: 9 / 16);
        final layer = style.actionsLayerIn(stage, aspectRatio: 9 / 16);

        expect(layer.left, moreOrLessEquals(frame.left - 68));
        expect(layer.right, moreOrLessEquals(frame.right + 68));
        expect(layer.top, equals(frame.top));
        expect(layer.bottom, equals(frame.bottom));
      });

      test("keeps the box's height beside a video shorter than it", () {
        const stage = Size(735, 1203);
        final layer = style.actionsLayerIn(stage, aspectRatio: 9 / 16);

        expect(layer.top, equals(92));
        expect(layer.bottom, equals(1203 - 24));
      });
    });

    test('compares by value', () {
      expect(const FeedStageStyle(), equals(const FeedStageStyle()));
      expect(
        const FeedStageStyle().hashCode,
        equals(const FeedStageStyle().hashCode),
      );
      expect(
        const FeedStageStyle(cornerRadius: 8),
        isNot(equals(const FeedStageStyle())),
      );
      expect(
        const FeedStageStyle(reactionTop: 8),
        isNot(equals(const FeedStageStyle())),
      );
    });
  });

  group(FeedStageReactions, () {
    VideoEvent video() => VideoEvent(
      id: '2' * 64,
      pubkey: testPubkeyFromSeed(2),
      createdAt: 1757385263,
      content: '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
      dimensions: '1080x1920',
    );

    testWidgets('fills the stage and stands the comment over the frame of '
        'the video, in a window of any shape', (tester) async {
      const style = FeedStageStyle();
      for (final stage in const [Size(952, 872), Size(735, 1203)]) {
        tester.view.physicalSize = stage;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: FeedStageReactions(style: style, video: video()),
          ),
        );

        final overlay = find.byType(FeedReactionsOverlay);
        expect(tester.getSize(overlay), equals(stage), reason: '$stage');
        expect(
          tester.widget<FeedReactionsOverlay>(overlay).contentInsets,
          equals(style.reactionInsetsIn(stage, aspectRatio: 9 / 16)),
          reason: '$stage',
        );
      }
    });
  });

  group(FeedStageActions, () {
    testWidgets('tells its child where the frame of the video is within the '
        'layer, in a window of any shape', (tester) async {
      const style = FeedStageStyle();
      const layerKey = Key('actions-layer');
      for (final (stage, dimensions, aspectRatio) in const [
        (Size(952, 872), '1080x1920', 9 / 16),
        (Size(735, 1203), '1080x1920', 9 / 16),
        (Size(952, 872), '1080x1080', 1.0),
        (Size(952, 872), '1920x1080', 16 / 9),
      ]) {
        final reason = '$dimensions on $stage';
        tester.view.physicalSize = stage;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        late EdgeInsets videoInsets;
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: FeedStageActions(
              style: style,
              video: VideoEvent(
                id: '3' * 64,
                pubkey: testPubkeyFromSeed(3),
                createdAt: 1757385263,
                content: '',
                timestamp: DateTime.fromMillisecondsSinceEpoch(
                  1757385263 * 1000,
                ),
                dimensions: dimensions,
              ),
              builder: (_, insets) {
                videoInsets = insets;
                return const SizedBox.expand(key: layerKey);
              },
            ),
          ),
        );

        final shown = videoInsets.deflateRect(
          tester.getRect(find.byKey(layerKey)),
        );
        final frame = style.videoFrameIn(stage, aspectRatio: aspectRatio);
        expect(shown.left, moreOrLessEquals(frame.left), reason: reason);
        expect(shown.top, moreOrLessEquals(frame.top), reason: reason);
        expect(shown.right, moreOrLessEquals(frame.right), reason: reason);
        expect(shown.bottom, moreOrLessEquals(frame.bottom), reason: reason);
        expect(videoInsets.left, moreOrLessEquals(68), reason: reason);
        expect(videoInsets.right, moreOrLessEquals(68), reason: reason);
      }
    });
  });

  group(FeedStageBackdrop, () {
    VideoEvent video({String? blurhash}) => VideoEvent(
      id: '1' * 64,
      pubkey: testPubkeyFromSeed(1),
      createdAt: 1757385263,
      content: '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
      blurhash: blurhash,
    );

    testWidgets('dims the blurred poster so the stage stays dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              FeedStageBackdrop(
                video: video(blurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj'),
              ),
            ],
          ),
        ),
      );

      final dim = tester.widget<Opacity>(find.byType(Opacity).first);
      expect(dim.opacity, equals(FeedStageBackdrop.opacity));
      expect(FeedStageBackdrop.opacity, lessThan(0.5));
      expect(find.byType(BlurredVideoBackdrop), findsOneWidget);
    });

    testWidgets('draws nothing for a video with no poster to blur', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(children: [FeedStageBackdrop(video: video())]),
        ),
      );

      expect(find.byType(BlurredVideoBackdrop), findsNothing);
    });
  });

  group(FeedStageVideoFrame, () {
    const stage = Size(952, 900);
    const childKey = Key('video-layer');

    Future<void> pumpFrame(
      WidgetTester tester, {
      required double? aspectRatio,
      bool showScrim = false,
      Widget? progressBar,
    }) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox.fromSize(
            size: stage,
            child: FeedStageVideoFrame(
              style: const FeedStageStyle(),
              aspectRatio: aspectRatio,
              showScrim: showScrim,
              progressBar: progressBar,
              child: const SizedBox.expand(key: childKey),
            ),
          ),
        ),
      ),
    );

    testWidgets("lays the progress line along the frame's bottom edge", (
      tester,
    ) async {
      const line = ValueKey('progress');
      tester.view.physicalSize = stage;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpFrame(
        tester,
        aspectRatio: 9 / 16,
        progressBar: const SizedBox.expand(key: line),
      );

      final rect = tester.getRect(find.byKey(line));
      // The design's loop: 441 wide, ending 24 above the stage's edge.
      expect(rect.width, moreOrLessEquals(441));
      expect(rect.bottom, moreOrLessEquals(876));
      expect(rect.height, equals(FeedStageProgressBar.height));
    });

    testWidgets("insets the video layer from the stage's edges", (
      tester,
    ) async {
      tester.view.physicalSize = stage;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpFrame(tester, aspectRatio: 9 / 16);

      final layer = tester.getRect(find.byKey(childKey));
      expect(layer.top, equals(92));
      expect(layer.bottom, equals(stage.height - 24));
      expect(layer.left, equals(156));
      expect(layer.right, equals(stage.width - 156));
    });

    testWidgets("rounds a portrait video's frame at the design's size", (
      tester,
    ) async {
      tester.view.physicalSize = stage;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpFrame(tester, aspectRatio: 9 / 16);

      final box = tester.getSize(find.byKey(childKey));
      final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
      final frame = clip.clipper!.getClip(box);
      // 784 tall leaves a 441 wide 9:16 frame, centered: the design's loop.
      expect(frame.height, equals(784));
      expect(frame.width, moreOrLessEquals(441));
      expect(frame.outerRect.center.dx, moreOrLessEquals(box.width / 2));
      expect(
        tester.getCenter(find.byKey(childKey)).dx,
        moreOrLessEquals(stage.width / 2),
      );
      expect(frame.tlRadius, equals(const Radius.circular(16)));
      expect(frame.brRadius, equals(const Radius.circular(16)));
    });

    testWidgets('keeps a square video out of the room beside it for its '
        'actions and the previous and next buttons', (tester) async {
      tester.view.physicalSize = stage;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpFrame(tester, aspectRatio: 1);

      final box = tester.getSize(find.byKey(childKey));
      final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
      final frame = clip.clipper!.getClip(box);
      // As wide as its box, not as wide as its 784 height would allow.
      expect(frame.width, equals(stage.width - 156 * 2));
      expect(frame.height, equals(frame.width));
    });

    testWidgets('only insets a video whose dimensions are unknown', (
      tester,
    ) async {
      tester.view.physicalSize = stage;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpFrame(tester, aspectRatio: null);

      expect(find.byType(ClipRRect), findsNothing);
      expect(tester.getRect(find.byKey(childKey)).top, equals(92));
    });

    testWidgets('darkens the bottom of the frame only when asked to', (
      tester,
    ) async {
      tester.view.physicalSize = stage;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpFrame(tester, aspectRatio: 9 / 16);
      final without = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .where((box) => (box.decoration as BoxDecoration).gradient != null);
      expect(without, isEmpty);

      await pumpFrame(tester, aspectRatio: 9 / 16, showScrim: true);
      final scrims = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            (widget.decoration as BoxDecoration).gradient != null,
      );
      expect(scrims, findsOneWidget);
      final scrim = tester.getRect(scrims);
      // Inside the frame, reaching its bottom edge.
      expect(scrim.bottom, equals(stage.height - 24));
      expect(scrim.width, moreOrLessEquals(441));
    });
  });
}
