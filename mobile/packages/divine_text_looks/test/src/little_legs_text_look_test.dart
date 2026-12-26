import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(LittleLegsTextLook, () {
    const look = DivineTextLooks.littleLegs;
    const effect = TextLayerEffect.custom('divine.littleLegs', intensity: 1);
    const clear = Color(0x00000000);

    group('footAt', () {
      test('lifts a foot on its way ahead and never both', () {
        for (var frame = 0; frame < look.frameCount; frame++) {
          final left = look.footAt(frame, 0, 0);
          final right = look.footAt(frame, 0, 1);
          final next = look.footAt(frame + 1, 0, 0);

          expect(left.ahead, closeTo(-right.ahead, 0.001));
          expect(left.lifted * right.lifted, 0);
          if (left.lifted > 0.3) {
            expect(next.ahead, greaterThan(left.ahead));
          }
        }
      });
    });

    group('legLength', () {
      test('grows with the strength', () {
        expect(
          LittleLegsTextLook.legLength(effect, 40),
          greaterThan(
            LittleLegsTextLook.legLength(
              const TextLayerEffect.custom('divine.littleLegs', intensity: 0),
              40,
            ),
          ),
        );
      });
    });

    group('paintContent', () {
      testWidgets('draws two legs in the picked color per letter', (
        tester,
      ) async {
        Future<int> legs(String text) async {
          final rendered = await renderLook(
            tester,
            look,
            text: text,
            textColor: clear,
            color: const Color(0xFF00FF00),
          );
          return rendered.count((c) => c.a > 0.8 && c.g > 0.8 && c.r < 0.3);
        }

        final one = await legs('H');
        expect(one, greaterThan(20));
        expect(await legs('H H'), greaterThan(one * 1.6));
        expect(await legs('!'), 0);
      });

      testWidgets('points the shoes the way the text runs', (tester) async {
        /// How far the shoes stick out to the right of the middle of the
        /// text, minus how far they do to its left.
        Future<double> lean(String text) async {
          final rendered = await renderLook(
            tester,
            look,
            text: text,
            textColor: clear,
            frame: 0,
          );
          return rendered.drawn.center.dx - rendered.reserved.center.dx;
        }

        // The feet of the first letter are below their hips, so only the shoes
        // stick out.
        final right = await lean('o');
        expect(right, greaterThan(1));
        expect(await lean('ש'), closeTo(-right, 0.5));
      });

      testWidgets('grows both legs out of the only foot of a letter', (
        tester,
      ) async {
        /// How far the legs are apart, and how far they are to the left of
        /// the middle of the text.
        Future<(double, double)> legs(String text) async {
          final rendered = await renderLook(
            tester,
            look,
            text: text,
            textColor: clear,
            frame: 0,
          );
          return (
            rendered.drawn.width,
            rendered.reserved.center.dx - rendered.drawn.center.dx,
          );
        }

        final (round, middle) = await legs('o');
        final (stem, left) = await legs('P');
        expect(stem, lessThan(round));
        expect(left, greaterThan(middle + 5));
      });
    });
  });
}
