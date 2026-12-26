import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(DiscoBallTextLook, () {
    const look = DivineTextLooks.discoBall;

    group('shineAt', () {
      test('has mirrors catch the light at different times', () {
        int brightest(int index) {
          final shine = [
            for (var i = 0; i < look.frameCount; i++) look.shineAt(index, i),
          ];
          expect(shine, everyElement(inInclusiveRange(0, 1)));
          final most = shine.reduce((a, b) => a > b ? a : b);
          expect(most, greaterThan(0.98));
          return shine.indexOf(most);
        }

        final frames = {for (var i = 0; i < 12; i++) brightest(i)};
        expect(frames.length, greaterThan(6));
      });
    });

    group('outlineFor', () {
      test("keeps the user's own outline", () {
        const own = Color(0xFF0000FF);
        ({double width, Color color}) outline(double width) => look.outlineFor(
          const TextLayerEffect.custom('divine.discoBall'),
          100,
          width: width,
          color: own,
        );

        expect(outline(6), (width: 6.0, color: own));
        expect(outline(0).color, isNot(own));
        expect(outline(0).width, inExclusiveRange(0, 6));
      });
    });

    group('paintContent', () {
      testWidgets('covers the letters in mirrors of many shades', (
        tester,
      ) async {
        final rendered = await renderLook(
          tester,
          look,
          color: const Color(0xFFFF0000),
        );
        final total = rendered.count((color) => color.a > 0.9);

        bool joint(Color c) => c.a > 0.9 && brightness(c) < 0.3;
        bool glint(Color c) => c.a > 0.9 && c.r > 0.95 && c.b > 0.95;
        bool light(Color c) => c.a > 0.9 && c.r > 0.5 && c.b < 0.4;
        for (final shade in [joint, glint, light]) {
          expect(rendered.count(shade), greaterThan(total * 0.02));
        }
      });

      testWidgets('sparkles further out the stronger it is', (tester) async {
        Future<int> sparkles(double intensity) async {
          var most = 0;
          for (var frame = 0; frame < look.frameCount; frame += 5) {
            final rendered = await renderLook(
              tester,
              look,
              text: 'iiiiii',
              intensity: intensity,
              frame: frame,
            );
            final white = rendered.count((c) => c.a > 0.9 && c.g > 0.98);
            if (white > most) most = white;
          }
          return most;
        }

        expect(await sparkles(1), greaterThan(await sparkles(0)));
      });
    });
  });
}
