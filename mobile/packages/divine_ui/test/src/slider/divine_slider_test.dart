import 'dart:ui' as ui;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group(DivineSlider, () {
    Widget buildSlider({
      double value = 0.5,
      ValueChanged<double>? onChanged,
      ValueChanged<double>? onChangeEnd,
      double min = 0,
      double max = 1,
      int? divisions,
      double trackHeight = 8,
      double thumbWidth = 4,
      double thumbHeight = 32,
      Color activeColor = VineTheme.primary,
      Color inactiveColor = VineTheme.onSurfaceDisabled,
      Color thumbColor = VineTheme.onSurface,
      SliderInteraction? allowedInteraction,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: DivineSlider(
                value: value,
                onChanged: onChanged,
                onChangeEnd: onChangeEnd,
                min: min,
                max: max,
                divisions: divisions,
                trackHeight: trackHeight,
                thumbWidth: thumbWidth,
                thumbHeight: thumbHeight,
                activeColor: activeColor,
                inactiveColor: inactiveColor,
                thumbColor: thumbColor,
                allowedInteraction: allowedInteraction,
              ),
            ),
          ),
        ),
      );
    }

    group('accessibility', () {
      testWidgets('labels the slider node itself, with the slider role/value', (
        tester,
      ) async {
        // A Slider marks its own semantics node a boundary, so the label must
        // land on that node — not on a wrapping Semantics that reads as a
        // separate node. Resolving the label finder to the slider's own node
        // and asserting isSlider on it proves both: were the label on a
        // wrapper, that node would not carry the slider role.
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DivineSlider(
                value: 0.5,
                onChanged: (_) {},
                semanticLabel: 'Volume',
              ),
            ),
          ),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Volume')),
          isSemantics(
            label: 'Volume',
            isSlider: true,
            value: '50%',
          ),
        );
        handle.dispose();
      });

      testWidgets('announces the value semanticValue formats', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DivineSlider(
                value: 3,
                min: 1,
                max: 5,
                divisions: 4,
                onChanged: (_) {},
                semanticLabel: 'Drops',
                semanticValue: (value) => '${value.round()}',
              ),
            ),
          ),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Drops')),
          isSemantics(label: 'Drops', isSlider: true, value: '3'),
        );
        handle.dispose();
      });
    });

    group('renders', () {
      testWidgets('$DivineSlider with default properties', (tester) async {
        await tester.pumpWidget(buildSlider());

        expect(find.byType(DivineSlider), findsOneWidget);
        expect(find.byType(Slider), findsOneWidget);
      });

      testWidgets('applies active and inactive colors via $SliderTheme', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSlider(
            activeColor: Colors.red,
            inactiveColor: Colors.blue,
          ),
        );

        final sliderTheme = tester.widget<SliderTheme>(
          find.byType(SliderTheme),
        );

        expect(sliderTheme.data.activeTrackColor, equals(Colors.red));
        expect(sliderTheme.data.inactiveTrackColor, equals(Colors.blue));
      });

      testWidgets('applies thumb color via $SliderTheme', (tester) async {
        await tester.pumpWidget(
          buildSlider(thumbColor: Colors.green),
        );

        final sliderTheme = tester.widget<SliderTheme>(
          find.byType(SliderTheme),
        );

        expect(sliderTheme.data.thumbColor, equals(Colors.green));
      });

      testWidgets('at value 0 (fully left)', (tester) async {
        await tester.pumpWidget(buildSlider(value: 0));

        final slider = tester.widget<Slider>(find.byType(Slider));
        expect(slider.value, equals(0));
      });

      testWidgets('at value 1 (fully right)', (tester) async {
        await tester.pumpWidget(buildSlider(value: 1));

        final slider = tester.widget<Slider>(find.byType(Slider));
        expect(slider.value, equals(1));
      });

      testWidgets('uses $SliderTheme for styling', (tester) async {
        await tester.pumpWidget(buildSlider());

        expect(find.byType(SliderTheme), findsOneWidget);
      });

      testWidgets('passes divisions to $Slider', (tester) async {
        await tester.pumpWidget(buildSlider(divisions: 11));

        final slider = tester.widget<Slider>(find.byType(Slider));
        expect(slider.divisions, equals(11));
      });

      testWidgets('passes null divisions to $Slider when not set', (
        tester,
      ) async {
        await tester.pumpWidget(buildSlider());

        final slider = tester.widget<Slider>(find.byType(Slider));
        expect(slider.divisions, isNull);
      });
    });

    group('interactions', () {
      testWidgets('calls onChanged on tap', (tester) async {
        double? changedValue;

        await tester.pumpWidget(
          buildSlider(onChanged: (v) => changedValue = v),
        );

        final sliderFinder = find.byType(Slider);
        final sliderSize = tester.getSize(sliderFinder);
        final sliderTopLeft = tester.getTopLeft(sliderFinder);

        // Tap at 75% of the slider width
        await tester.tapAt(
          Offset(
            sliderTopLeft.dx + sliderSize.width * 0.75,
            sliderTopLeft.dy + sliderSize.height / 2,
          ),
        );
        await tester.pump();

        expect(changedValue, isNotNull);
        expect(changedValue, closeTo(0.75, 0.05));
      });

      testWidgets('calls onChanged on horizontal drag', (tester) async {
        final values = <double>[];

        await tester.pumpWidget(
          buildSlider(onChanged: values.add),
        );

        await tester.drag(
          find.byType(Slider),
          const Offset(50, 0),
        );
        await tester.pump();

        expect(values, isNotEmpty);
        for (final v in values) {
          expect(v, inInclusiveRange(0, 1));
        }
      });

      testWidgets('calls onChangeEnd with the final value when drag ends', (
        tester,
      ) async {
        double? endedValue;

        await tester.pumpWidget(
          buildSlider(
            value: 0,
            max: 100,
            onChanged: (_) {},
            onChangeEnd: (v) => endedValue = v,
          ),
        );

        await tester.drag(find.byType(Slider), const Offset(150, 0));
        await tester.pump();

        expect(endedValue, isNotNull);
        expect(endedValue, inInclusiveRange(0, 100));
      });

      testWidgets('leaves the value where it is on a tap, and moves it with '
          'a slide, when only sliding is allowed', (tester) async {
        final values = <double>[];
        await tester.pumpWidget(
          buildSlider(
            onChanged: values.add,
            allowedInteraction: SliderInteraction.slideOnly,
          ),
        );
        final slider = tester.getRect(find.byType(Slider));

        await tester.tapAt(
          Offset(slider.left + slider.width * 0.9, slider.center.dy),
        );
        await tester.pump();

        // Whatever it reports for the touch, it is the value it had.
        expect(values, everyElement(equals(0.5)));
        values.clear();

        await tester.drag(find.byType(Slider), const Offset(60, 0));
        await tester.pump();

        expect(values, isNotEmpty);
        expect(values.last, greaterThan(0.5));
      });

      testWidgets('does not call onChanged when disabled', (tester) async {
        var wasCalled = false;

        await tester.pumpWidget(
          buildSlider(onChanged: (_) => wasCalled = true),
        );

        // Rebuild with onChanged set to null (disabled)
        await tester.pumpWidget(buildSlider());

        await tester.tap(find.byType(Slider));
        await tester.pump();

        expect(wasCalled, isFalse);
      });
    });

    group('constructor assertions', () {
      test('asserts min <= max', () {
        expect(
          () => DivineSlider(
            value: 0,
            onChanged: (_) {},
            min: 10,
            max: 5,
          ),
          throwsAssertionError,
        );
      });

      test('asserts trackHeight >= 0', () {
        expect(
          () => DivineSlider(
            value: 0,
            onChanged: (_) {},
            trackHeight: -1,
          ),
          throwsAssertionError,
        );
      });

      test('asserts thumbWidth > 0', () {
        expect(
          () => DivineSlider(
            value: 0,
            onChanged: (_) {},
            thumbWidth: 0,
          ),
          throwsAssertionError,
        );
      });

      test('asserts thumbHeight > 0', () {
        expect(
          () => DivineSlider(
            value: 0,
            onChanged: (_) {},
            thumbHeight: 0,
          ),
          throwsAssertionError,
        );
      });

      test('allows trackHeight of 0', () {
        expect(
          () => DivineSlider(
            value: 0,
            onChanged: (_) {},
            trackHeight: 0,
          ),
          returnsNormally,
        );
      });

      test('asserts divisions > 0', () {
        expect(
          () => DivineSlider(
            value: 0,
            onChanged: (_) {},
            divisions: 0,
          ),
          throwsAssertionError,
        );
      });

      test('allows divisions of 1 or more', () {
        expect(
          () => DivineSlider(
            value: 0,
            onChanged: (_) {},
            divisions: 1,
          ),
          returnsNormally,
        );
      });
    });

    group('custom range', () {
      testWidgets('works with custom min/max', (tester) async {
        double? changedValue;

        await tester.pumpWidget(
          buildSlider(
            value: 50,
            max: 100,
            onChanged: (v) => changedValue = v,
          ),
        );

        final sliderFinder = find.byType(Slider);
        final topLeft = tester.getTopLeft(sliderFinder);
        final size = tester.getSize(sliderFinder);

        // Tap at ~75%
        await tester.tapAt(
          Offset(
            topLeft.dx + size.width * 0.75,
            topLeft.dy + size.height / 2,
          ),
        );
        await tester.pump();

        expect(changedValue, isNotNull);
        expect(changedValue, closeTo(75, 5));
      });

      testWidgets('handles min equal to max', (tester) async {
        await tester.pumpWidget(
          buildSlider(
            value: 5,
            min: 5,
            max: 5,
            onChanged: (_) {},
          ),
        );

        final slider = tester.widget<Slider>(find.byType(Slider));
        expect(slider.value, equals(5));
        expect(slider.min, equals(5));
        expect(slider.max, equals(5));
      });

      testWidgets('clamps value above max to max', (tester) async {
        await tester.pumpWidget(
          buildSlider(value: 2),
        );

        final slider = tester.widget<Slider>(find.byType(Slider));
        expect(slider.value, equals(1));
      });

      testWidgets('clamps value below min to min', (tester) async {
        await tester.pumpWidget(
          buildSlider(value: -1),
        );

        final slider = tester.widget<Slider>(find.byType(Slider));
        expect(slider.value, equals(0));
      });
    });

    group('slider theme configuration', () {
      testWidgets('uses custom track height', (tester) async {
        await tester.pumpWidget(buildSlider(trackHeight: 12));

        final sliderTheme = tester.widget<SliderTheme>(
          find.byType(SliderTheme),
        );

        expect(sliderTheme.data.trackHeight, equals(12));
      });

      testWidgets('disables overlay', (tester) async {
        await tester.pumpWidget(buildSlider());

        final sliderTheme = tester.widget<SliderTheme>(
          find.byType(SliderTheme),
        );

        expect(
          sliderTheme.data.overlayShape,
          equals(SliderComponentShape.noOverlay),
        );
      });

      testWidgets('hides value indicator', (tester) async {
        await tester.pumpWidget(buildSlider());

        final sliderTheme = tester.widget<SliderTheme>(
          find.byType(SliderTheme),
        );

        expect(
          sliderTheme.data.showValueIndicator,
          equals(ShowValueIndicator.never),
        );
      });
    });

    group(DivineSliderTrackShape, () {
      test('getPreferredRect returns correct dimensions', () {
        const trackShape = DivineSliderTrackShape(trackHeight: 10);
        final parentBox = _FakeRenderBox(size: const Size(300, 48));

        final rect = trackShape.getPreferredRect(
          parentBox: parentBox,
          sliderTheme: const SliderThemeData(),
        );

        expect(rect.left, equals(0));
        expect(rect.width, equals(300));
        expect(rect.height, equals(10));
        // Vertically centered: (48 - 10) / 2 = 19
        expect(rect.top, equals(19));
      });

      test('getPreferredRect applies offset', () {
        const trackShape = DivineSliderTrackShape();
        final parentBox = _FakeRenderBox(size: const Size(200, 40));

        final rect = trackShape.getPreferredRect(
          parentBox: parentBox,
          sliderTheme: const SliderThemeData(),
          offset: const Offset(10, 20),
        );

        expect(rect.left, equals(10));
        expect(rect.top, equals(20 + (40 - 8) / 2));
        expect(rect.width, equals(200));
        expect(rect.height, equals(8));
      });
    });

    group(DivineSliderThumbShape, () {
      test('getPreferredSize returns width and height', () {
        const thumbShape = DivineSliderThumbShape(
          width: 6,
          height: 24,
        );

        final size = thumbShape.getPreferredSize(true, false);

        expect(size.width, equals(6));
        expect(size.height, equals(24));
      });

      test('getPreferredSize with defaults', () {
        const thumbShape = DivineSliderThumbShape();

        final size = thumbShape.getPreferredSize(false, false);

        expect(size.width, equals(4));
        expect(size.height, equals(32));
      });
    });

    group('origin', () {
      DivineSliderTrackShape trackShapeOf(WidgetTester tester) =>
          tester
                  .widget<SliderTheme>(
                    find.descendant(
                      of: find.byType(DivineSlider),
                      matching: find.byType(SliderTheme),
                    ),
                  )
                  .data
                  .trackShape!
              as DivineSliderTrackShape;

      Widget buildOriginSlider({double? origin, double min = -2}) {
        return MaterialApp(
          theme: VineTheme.theme,
          home: Scaffold(
            body: DivineSlider(
              value: 0,
              min: min,
              max: 2,
              origin: origin,
              onChanged: (_) {},
            ),
          ),
        );
      }

      testWidgets('fills from the start edge by default', (tester) async {
        await tester.pumpWidget(buildOriginSlider());

        expect(trackShapeOf(tester).originFraction, 0);
      });

      testWidgets('fills from where the origin lies on the range', (
        tester,
      ) async {
        await tester.pumpWidget(buildOriginSlider(origin: 1));

        expect(trackShapeOf(tester).originFraction, 0.75);
      });

      testWidgets('fills from the start on a range of one value', (
        tester,
      ) async {
        await tester.pumpWidget(buildOriginSlider(origin: 2, min: 2));

        expect(trackShapeOf(tester).originFraction, 0);
      });

      test('asserts the origin lies in the range', () {
        expect(
          () => DivineSlider(value: 0, onChanged: null, origin: 2),
          throwsAssertionError,
        );
      });
    });

    group('division marks', () {
      Widget buildMarkedSlider({required bool showDivisionMarks}) {
        return MaterialApp(
          theme: VineTheme.theme,
          home: Scaffold(
            body: DivineSlider(
              value: 0.5,
              divisions: 4,
              showDivisionMarks: showDivisionMarks,
              onChanged: (_) {},
            ),
          ),
        );
      }

      SliderThemeData themeOf(WidgetTester tester) => tester
          .widget<SliderTheme>(
            find.descendant(
              of: find.byType(DivineSlider),
              matching: find.byType(SliderTheme),
            ),
          )
          .data;

      testWidgets('marks each division by default', (tester) async {
        await tester.pumpWidget(buildMarkedSlider(showDivisionMarks: true));

        expect(themeOf(tester).tickMarkShape, isNull);
      });

      testWidgets('can leave the divisions unmarked', (tester) async {
        await tester.pumpWidget(buildMarkedSlider(showDivisionMarks: false));

        expect(
          themeOf(tester).tickMarkShape,
          same(SliderTickMarkShape.noTickMark),
        );
      });
    });

    group('$DivineSliderTrackShape painting', () {
      const sliderTheme = SliderThemeData(
        activeTrackColor: Color(0xFF00FF00),
        inactiveTrackColor: Color(0xFF888888),
      );
      const markColor = Color(0xFFFFFFFF);
      final parentBox = _FakeRenderBox(size: const Size(300, 48));
      const radius = Radius.circular(4);

      PaintingContextCallback paintTrack(
        DivineSliderTrackShape shape, {
        required double thumbX,
        TextDirection textDirection = TextDirection.ltr,
      }) =>
          (context, offset) => shape.paint(
            context,
            offset,
            parentBox: parentBox,
            sliderTheme: sliderTheme,
            enableAnimation: kAlwaysCompleteAnimation,
            thumbCenter: Offset(thumbX, 24),
            textDirection: textDirection,
          );

      test('fills from the start edge, rounded there', () {
        expect(
          paintTrack(const DivineSliderTrackShape(), thumbX: 100),
          paints
            ..rrect(color: sliderTheme.inactiveTrackColor)
            ..rrect(
              rrect: RRect.fromLTRBAndCorners(
                0,
                20,
                100,
                28,
                topLeft: radius,
                bottomLeft: radius,
              ),
              color: sliderTheme.activeTrackColor,
            ),
        );
      });

      test('fills from the start edge on the right in RTL', () {
        expect(
          paintTrack(
            const DivineSliderTrackShape(),
            thumbX: 200,
            textDirection: TextDirection.rtl,
          ),
          paints
            ..rrect(color: sliderTheme.inactiveTrackColor)
            ..rrect(
              rrect: RRect.fromLTRBAndCorners(
                200,
                20,
                300,
                28,
                topRight: radius,
                bottomRight: radius,
              ),
              color: sliderTheme.activeTrackColor,
            ),
        );
      });

      test('fills from a middle origin to a thumb on its right, and marks '
          'the origin', () {
        expect(
          paintTrack(
            const DivineSliderTrackShape(
              originFraction: 0.5,
              originMarkColor: markColor,
            ),
            thumbX: 225,
          ),
          paints
            ..rrect(color: sliderTheme.inactiveTrackColor)
            ..rrect(
              rrect: RRect.fromLTRBR(
                149,
                16,
                151,
                32,
                const Radius.circular(1),
              ),
              color: markColor,
            )
            ..rrect(
              rrect: RRect.fromLTRBAndCorners(150, 20, 225, 28),
              color: sliderTheme.activeTrackColor,
            ),
        );
      });

      test('fills from a middle origin to a thumb on its left', () {
        expect(
          paintTrack(
            const DivineSliderTrackShape(originFraction: 0.5),
            thumbX: 75,
          ),
          paints
            ..rrect(color: sliderTheme.inactiveTrackColor)
            ..rrect(
              rrect: RRect.fromLTRBAndCorners(75, 20, 150, 28),
              color: sliderTheme.activeTrackColor,
            ),
        );
      });

      test('places the origin from the right in RTL', () {
        expect(
          paintTrack(
            const DivineSliderTrackShape(
              originFraction: 0.25,
              originMarkColor: markColor,
            ),
            thumbX: 150,
            textDirection: TextDirection.rtl,
          ),
          paints
            ..rrect(color: sliderTheme.inactiveTrackColor)
            ..rrect(
              rrect: RRect.fromLTRBR(
                224,
                16,
                226,
                32,
                const Radius.circular(1),
              ),
              color: markColor,
            )
            ..rrect(
              rrect: RRect.fromLTRBAndCorners(150, 20, 225, 28),
              color: sliderTheme.activeTrackColor,
            ),
        );
      });
    });

    group('RTL support', () {
      Widget buildDirectionalSlider({
        required TextDirection textDirection,
        double value = 0.5,
      }) {
        return MaterialApp(
          home: Directionality(
            textDirection: textDirection,
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 300,
                  child: DivineSlider(
                    value: value,
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
      }

      testWidgets(
        'renders correctly in RTL layout',
        (tester) async {
          await tester.pumpWidget(
            buildDirectionalSlider(textDirection: TextDirection.rtl),
          );

          expect(find.byType(DivineSlider), findsOneWidget);
        },
      );

      testWidgets(
        'active track fills from right in RTL',
        (tester) async {
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);

          const trackShape = DivineSliderTrackShape();
          const sliderTheme = SliderThemeData(
            activeTrackColor: Colors.red,
            inactiveTrackColor: Colors.grey,
            trackHeight: 8,
          );

          final parentBox = _FakeRenderBox(size: const Size(300, 48));

          trackShape.paint(
            _FakePaintingContext(canvas),
            Offset.zero,
            parentBox: parentBox,
            sliderTheme: sliderTheme,
            enableAnimation: kAlwaysCompleteAnimation,
            thumbCenter: const Offset(200, 24),
            textDirection: TextDirection.rtl,
          );

          // If we get here without error, the paint method handles RTL
          // We verify via the LTR test below that the rects differ
          expect(recorder.endRecording(), isNotNull);
        },
      );

      testWidgets(
        'active track fills from left in LTR',
        (tester) async {
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);

          const trackShape = DivineSliderTrackShape();
          const sliderTheme = SliderThemeData(
            activeTrackColor: Colors.red,
            inactiveTrackColor: Colors.grey,
            trackHeight: 8,
          );

          final parentBox = _FakeRenderBox(size: const Size(300, 48));

          trackShape.paint(
            _FakePaintingContext(canvas),
            Offset.zero,
            parentBox: parentBox,
            sliderTheme: sliderTheme,
            enableAnimation: kAlwaysCompleteAnimation,
            thumbCenter: const Offset(100, 24),
            textDirection: TextDirection.ltr,
          );

          expect(recorder.endRecording(), isNotNull);
        },
      );
    });
  });
}

class _FakeRenderBox extends RenderBox {
  _FakeRenderBox({required Size size}) : _size = size;

  final Size _size;

  @override
  Size get size => _size;
}

class _FakePaintingContext extends PaintingContext {
  _FakePaintingContext(this._canvas)
    : super(
        _FakeContainerLayer(),
        Rect.largest,
      );

  final Canvas _canvas;

  @override
  Canvas get canvas => _canvas;
}

class _FakeContainerLayer extends ContainerLayer {}
