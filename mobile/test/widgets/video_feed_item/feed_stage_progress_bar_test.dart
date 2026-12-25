// ABOUTME: Tests the desktop stage's progress line: it follows the player,
// ABOUTME: moves between reports, and starts over with the loop

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_progress_bar.dart';

class _MockController extends Mock implements DivineVideoPlayerController {}

DivineVideoPlayerState _at(
  double seconds, {
  PlaybackStatus status = PlaybackStatus.playing,
}) => DivineVideoPlayerState(
  status: status,
  position: Duration(milliseconds: (seconds * 1000).round()),
  duration: const Duration(seconds: 6),
);

const double _width = 600;

void main() {
  group(FeedStageProgressBar, () {
    late _MockController controller;
    late StreamController<DivineVideoPlayerState> states;

    setUp(() {
      controller = _MockController();
      states = StreamController<DivineVideoPlayerState>.broadcast();
      when(() => controller.state).thenReturn(_at(3));
      when(() => controller.stateStream).thenAnswer((_) => states.stream);
    });

    tearDown(() => states.close());

    Future<void> pumpBar(
      WidgetTester tester, {
      bool reduceMotion = false,
    }) => tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: _width,
              child: FeedStageProgressBar(controller: controller),
            ),
          ),
        ),
      ),
    );

    RenderObject bar(WidgetTester tester) => tester.renderObject(
      find.descendant(
        of: find.byType(FeedStageProgressBar),
        matching: find.byType(CustomPaint),
      ),
    );

    PaintPattern paintsPlayed(double seconds) => paints
      ..rect(color: VineTheme.whiteText)
      ..something((method, arguments) {
        if (method != #drawRect) return false;
        final [Rect played, Paint paint] = arguments;
        return paint.color.toARGB32() == VineTheme.vineGreen.toARGB32() &&
            played.left == 0 &&
            (played.width - _width * seconds / 6).abs() < 0.01;
      });

    testWidgets('starts where the player is', (tester) async {
      await pumpBar(tester);

      expect(bar(tester), paintsPlayed(3));
    });

    testWidgets('keeps moving between two reports', (tester) async {
      await pumpBar(tester);

      states.add(_at(3));
      await tester.pumpAndSettle();

      // As far as the video plays until the next report.
      expect(bar(tester), paintsPlayed(3.2));
    });

    testWidgets('goes back to the start with the loop', (tester) async {
      when(() => controller.state).thenReturn(_at(5.9));
      await pumpBar(tester);

      states.add(_at(0));
      await tester.pump();

      expect(bar(tester), paintsPlayed(0));
      await tester.pumpAndSettle();
    });

    testWidgets('stands still while the video is paused', (tester) async {
      await pumpBar(tester);

      states.add(_at(4, status: PlaybackStatus.paused));
      await tester.pump();
      await tester.pump(FeedStageProgressBar.reportInterval);

      expect(bar(tester), paintsPlayed(4));
    });

    testWidgets('steps from report to report under reduced motion', (
      tester,
    ) async {
      await pumpBar(tester, reduceMotion: true);

      states.add(_at(4));
      await tester.pump();
      expect(bar(tester), paintsPlayed(4));

      await tester.pump(FeedStageProgressBar.reportInterval);
      expect(bar(tester), paintsPlayed(4));
    });

    testWidgets('follows another player when given one', (tester) async {
      await pumpBar(tester);
      final next = _MockController();
      when(() => next.state).thenReturn(_at(1));
      when(() => next.stateStream).thenAnswer((_) => const Stream.empty());
      controller = next;

      await pumpBar(tester);

      expect(bar(tester), paintsPlayed(1));
    });
  });
}
