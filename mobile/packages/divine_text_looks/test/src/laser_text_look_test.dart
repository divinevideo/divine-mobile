import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(LaserTextLook, () {
    const look = DivineTextLooks.laser;

    group('burntAt', () {
      test('burns one line in after the other', () {
        final half = look.stillFrame / 2;

        expect(look.burntAt(half, line: 0, count: 2), 1);
        expect(look.burntAt(half, line: 1, count: 2), 0);
        expect(look.burntAt(half * 1.5, line: 1, count: 2), closeTo(0.5, 0.01));
        expect(look.burntAt(look.stillFrame, line: 1, count: 2), 1);
      });
    });

    group('opacityAt', () {
      test('fades the text at the end of the loop', () {
        expect(look.opacityAt(look.stillFrame), 1);
        expect(look.opacityAt(look.frameCount - 9), 1);
        expect(look.opacityAt(look.frameCount - 4), inExclusiveRange(0, 0.5));
        expect(look.opacityAt(look.frameCount - 1), lessThan(0.05));
      });
    });

    group('paintContent', () {
      /// How many pixels show the text in full on its left and its right half.
      Future<(int, int)> burnt(WidgetTester tester, int frame) async {
        final rendered = await renderLook(
          tester,
          look,
          frame: frame,
          textColor: const Color(0xFF00FF00),
        );
        final area = rendered.reserved;
        bool shows(Color color) => color.a > 0.9 && color.g > 0.9;
        return (
          rendered.count(
            shows,
            within: Rect.fromPoints(area.topLeft, area.bottomCenter),
          ),
          rendered.count(
            shows,
            within: Rect.fromPoints(area.topCenter, area.bottomRight),
          ),
        );
      }

      testWidgets('burns the text in from left to right', (tester) async {
        final start = await burnt(tester, 0);
        final middle = await burnt(tester, look.stillFrame ~/ 2);
        final end = await burnt(tester, look.stillFrame + 12);

        expect(start.$1, lessThan(20));
        expect(middle.$1, greaterThan(end.$1 * 0.5));
        expect(middle.$2, lessThan(end.$2 * 0.3));
        expect(end.$2, greaterThan(500));
      });

      testWidgets('draws nothing before the first letter shows', (
        tester,
      ) async {
        final rendered = await renderLook(tester, look, visibleLength: 0);

        expect(rendered.drawn, Rect.zero);
      });
    });
  });
}
