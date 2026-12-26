import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(SprayPaintTextLook, () {
    const look = DivineTextLooks.sprayPaint;
    const green = Color(0xFF00FF00);
    bool isPaint(Color c) => c.a > 0.9 && c.g > 0.9 && c.r < 0.7;

    group('sprayedAt', () {
      test('sprays from the first frame on until all of it is on', () {
        expect(look.sprayedAt(0), inExclusiveRange(0, 0.1));
        expect(look.sprayedAt(13), closeTo(0.5, 0.01));
        expect(look.sprayedAt(look.stillFrame), 1);
        expect(look.sprayedAt(look.frameCount - 1), 1);
      });
    });

    group('opacityAt', () {
      test('fades the text at the end of the loop', () {
        expect(look.opacityAt(look.stillFrame), 1);
        expect(look.opacityAt(look.frameCount - 4), inExclusiveRange(0, 0.5));
        expect(look.opacityAt(look.frameCount - 1), lessThan(0.05));
      });
    });

    group('paintContent', () {
      testWidgets('sprays the text on from left to right', (tester) async {
        /// The paint on the left and on the right half of the text.
        Future<(int, int)> paint(int frame) async {
          final rendered = await renderLook(
            tester,
            look,
            frame: frame,
            color: green,
          );
          final room = rendered.reserved;
          return (
            rendered.count(
              isPaint,
              within: Rect.fromPoints(room.topLeft, room.bottomCenter),
            ),
            rendered.count(
              isPaint,
              within: Rect.fromPoints(room.topCenter, room.bottomRight),
            ),
          );
        }

        final middle = await paint(13);
        final end = await paint(look.stillFrame);

        expect(middle.$1, greaterThan(end.$1 * 0.7));
        expect(middle.$2, lessThan(end.$2 * 0.3));
        expect(end.$2, greaterThan(500));
      });

      testWidgets('sprays past the letters the stronger it is', (
        tester,
      ) async {
        Future<int> beside(double intensity) async {
          final rendered = await renderLook(
            tester,
            look,
            color: green,
            intensity: intensity,
          );
          return rendered.count((c) => c.a > 0.1 && c.a < 0.9);
        }

        expect(await beside(1), greaterThan(await beside(0) * 1.5));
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
