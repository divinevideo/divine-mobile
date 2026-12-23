import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(WatercolorTextLook, () {
    const look = DivineTextLooks.watercolor;

    group('dropAt', () {
      test('spreads and then fades before the drop falls again', () {
        final life = [
          for (var i = 0; i < look.frameCount; i++) look.dropAt(i, 0),
        ];

        expect(life.first.spread, 0);
        expect(life.first.opacity, 0);
        for (var i = 1; i < life.length; i++) {
          expect(life[i].spread, greaterThan(life[i - 1].spread));
        }
        expect(life[look.frameCount ~/ 2].opacity, 1);
        expect(life.last.opacity, lessThan(0.1));
      });
    });

    group('outlineFor', () {
      test("keeps the user's own outline", () {
        const own = Color(0xFF0000FF);
        ({double width, Color color}) outline(double width) => look.outlineFor(
          const TextLayerEffect.custom('divine.watercolor'),
          100,
          width: width,
          color: own,
        );

        expect(outline(6), (width: 6.0, color: own));
        expect(outline(0).color, isNot(own));
      });
    });

    group('paintContent', () {
      testWidgets('leaves less of the paper to be seen the stronger it is', (
        tester,
      ) async {
        Future<int> paper(double intensity) async {
          final rendered = await renderLook(
            tester,
            look,
            textColor: const Color(0xFF000000),
            intensity: intensity,
          );
          return rendered.count(
            (c) => c.a > 0.9 && c.r > 0.7 && c.g > 0.7 && c.b > 0.7,
          );
        }

        final light = await paper(0);
        expect(light, greaterThan(200));
        expect(await paper(1), lessThan(light * 0.7));
      });
    });
  });
}
