import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(SpotlightTextLook, () {
    const look = DivineTextLooks.spotlight;

    group('paintContent', () {
      /// How many bright pixels lie in each quarter of a text of two lines
      /// at [frame]: top left, top right, bottom left, bottom right.
      Future<List<int>> lit(WidgetTester tester, int frame) async {
        final rendered = await renderLook(
          tester,
          look,
          text: 'HHHHHH\nHHHHHH',
          color: const Color(0xFFFFFFFF),
          frame: frame,
        );
        final area = rendered.reserved;
        return [
          for (final corner in [
            area.topLeft,
            area.topRight,
            area.bottomLeft,
            area.bottomRight,
          ])
            rendered.count(
              (color) => brightness(color) > 0.8,
              within: Rect.fromPoints(corner, area.center),
            ),
        ];
      }

      testWidgets('lights up one end of a line after the other', (
        tester,
      ) async {
        // Half a line apart: the ends of both lines, one after the other.
        final quarter = look.frameCount ~/ 8;

        final topRight = await lit(tester, quarter);
        final bottomRight = await lit(tester, quarter * 3);
        final bottomLeft = await lit(tester, quarter * 5);

        expect(topRight[1], greaterThan(100));
        expect(topRight[0], 0);
        expect(bottomRight[3], greaterThan(100));
        expect(bottomLeft[2], greaterThan(100));
        expect(bottomLeft[3], 0);
      });

      testWidgets('leaves the rest darker the stronger the look is', (
        tester,
      ) async {
        Future<int> dark(double intensity) async {
          final rendered = await renderLook(
            tester,
            look,
            text: 'HHHHHH',
            intensity: intensity,
          );
          return rendered.count(
            (color) => color.a > 0.9 && brightness(color) < 0.3,
          );
        }

        expect(await dark(0), 0);
        expect(await dark(1), greaterThan(500));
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
