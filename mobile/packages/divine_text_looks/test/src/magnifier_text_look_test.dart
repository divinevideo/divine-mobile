import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(MagnifierTextLook, () {
    const look = DivineTextLooks.magnifier;
    const green = Color(0xFF00FF00);

    group('paintContent', () {
      /// How many pixels of the letters show under the glass in the middle of
      /// the text.
      Future<int> under(WidgetTester tester, double intensity) async {
        final rendered = await renderLook(
          tester,
          look,
          // The test font draws this one down to the line only.
          text: 'É',
          textColor: green,
          intensity: intensity,
        );
        return rendered.count(
          (c) => c.a > 0.9 && c.g > 0.7 && c.r < 0.3,
          within: Rect.fromCircle(center: rendered.reserved.center, radius: 20),
        );
      }

      testWidgets('enlarges the letters more the stronger the look is', (
        tester,
      ) async {
        final weak = await under(tester, 0);

        expect(weak, greaterThan(50));
        expect(await under(tester, 1), greaterThan(weak + 80));
      });

      testWidgets('moves on to the end of the line and back', (tester) async {
        Future<double> glass(int frame) async {
          final rendered = await renderLook(
            tester,
            look,
            text: 'HHHHHH',
            // Only the glass is left to be seen.
            textColor: const Color(0x00000000),
            frame: frame,
          );
          return rendered.drawn.center.dx - rendered.reserved.center.dx;
        }

        final quarter = look.frameCount ~/ 4;
        expect(await glass(0), closeTo(0, 10));
        expect(await glass(quarter), greaterThan(30));
        expect(await glass(quarter * 3), lessThan(-30));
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
