// ABOUTME: Tests that a one-finger sideways swipe across the viewfinder steps
// ABOUTME: through the filters, and that taps, pinches and scrolls do not.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_filter_swipe.dart';

void main() {
  group(VideoRecorderFilterSwipe, () {
    late List<int> steps;

    setUp(() => steps = []);

    Future<void> pumpSwipe(
      WidgetTester tester, {
      TextDirection textDirection = TextDirection.ltr,
    }) => tester.pumpWidget(
      Directionality(
        textDirection: textDirection,
        child: VideoRecorderFilterSwipe(
          onStep: steps.add,
          // Takes hits as the camera texture does.
          child: const ColoredBox(color: Color(0xFF000000)),
        ),
      ),
    );

    final viewfinder = find.byType(ColoredBox);

    group('interactions', () {
      testWidgets('steps to the next filter on a swipe to the left', (
        tester,
      ) async {
        await pumpSwipe(tester);

        await tester.drag(viewfinder, const Offset(-120, 0));

        expect(steps, [1]);
      });

      testWidgets('steps back on a swipe to the right', (tester) async {
        await pumpSwipe(tester);

        await tester.drag(viewfinder, const Offset(120, 0));

        expect(steps, [-1]);
      });

      testWidgets('turns the directions round right to left', (tester) async {
        await pumpSwipe(tester, textDirection: TextDirection.rtl);

        await tester.drag(viewfinder, const Offset(-120, 0));
        await tester.drag(viewfinder, const Offset(120, 0));

        expect(steps, [-1, 1]);
      });

      testWidgets('steps on a short, quick flick', (tester) async {
        await pumpSwipe(tester);

        await tester.fling(viewfinder, const Offset(-40, 0), 1000);

        expect(steps, [1]);
      });

      testWidgets('leaves a short, slow drag alone', (tester) async {
        await pumpSwipe(tester);

        await tester.timedDrag(
          viewfinder,
          const Offset(-40, 0),
          const Duration(seconds: 1),
        );

        expect(steps, isEmpty);
      });

      testWidgets('leaves a drag that is not mostly sideways alone', (
        tester,
      ) async {
        await pumpSwipe(tester);

        await tester.drag(viewfinder, const Offset(-100, 80));

        expect(steps, isEmpty);
      });

      testWidgets('leaves a tap alone', (tester) async {
        await pumpSwipe(tester);

        await tester.tap(viewfinder);

        expect(steps, isEmpty);
      });

      testWidgets('ignores a swipe released after the viewfinder unmounts', (
        tester,
      ) async {
        await pumpSwipe(tester);
        final finger = await tester.startGesture(tester.getCenter(viewfinder));
        await finger.moveBy(const Offset(-120, 0));

        await tester.pumpWidget(const SizedBox.shrink());
        await finger.up();

        expect(tester.takeException(), isNull);
        expect(steps, isEmpty);
      });

      testWidgets('leaves a touch with a second finger alone', (tester) async {
        await pumpSwipe(tester);
        final center = tester.getCenter(viewfinder);

        final first = await tester.startGesture(center);
        final second = await tester.startGesture(center + const Offset(0, 50));
        await first.moveBy(const Offset(-120, 0));
        await second.moveBy(const Offset(120, 0));
        await second.up();
        await first.up();

        expect(steps, isEmpty);
      });
    });
  });
}
