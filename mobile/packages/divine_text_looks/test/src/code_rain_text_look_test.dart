import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(CodeRainTextLook, () {
    const look = DivineTextLooks.codeRain;
    const effect = TextLayerEffect.custom('divine.codeRain');

    group('outlineFor', () {
      test('keeps the outline the user picked', () {
        const blue = Color(0xFF0000FF);

        expect(look.outlineFor(effect, 40, width: 7, color: blue), (
          width: 7.0,
          color: blue,
        ));
        expect(
          look.outlineFor(effect, 40, width: 0, color: blue).color,
          isNot(blue),
        );
      });
    });

    group('brightnessAt', () {
      /// The rows of the first period of [column] with the tip of a drop in
      /// them at [frame].
      List<int> tips(int column, int frame) => [
        for (var row = 0; row < 11; row++)
          if (look.brightnessAt(effect, column, row, frame) == 1) row,
      ];

      test('has a drop fall down every column', () {
        for (var column = 0; column < 5; column++) {
          final path = [
            for (var frame = 0; frame < look.frameCount; frame++)
              tips(column, frame).single,
          ];

          for (var frame = 1; frame < path.length; frame++) {
            expect((path[frame] - path[frame - 1]) % 11, lessThan(2));
          }
          expect(path.toSet(), hasLength(11));
        }
      });

      test('fades behind the drop, later the stronger the look is', () {
        final tip = tips(0, 20).single + 11;
        double behind(int rows, double intensity) => look.brightnessAt(
          TextLayerEffect.custom('divine.codeRain', intensity: intensity),
          0,
          tip - rows,
          20,
        );

        expect(behind(2, 0.5), lessThan(1));
        expect(behind(5, 0.5), lessThan(behind(2, 0.5)));
        expect(behind(5, 1), greaterThan(behind(5, 0)));
      });
    });

    group('paintContent', () {
      testWidgets('darkens letters of any color', (tester) async {
        for (final textColor in const [Color(0xFFFFFFFF), Color(0xFF000000)]) {
          final rendered = await renderLook(
            tester,
            look,
            textColor: textColor,
            color: const Color(0xFF00FF00),
          );

          expect(
            rendered.count((c) => c.a > 0.9 && c.g < 0.3 && c.r < 0.1),
            greaterThan(500),
            reason: '$textColor',
          );
        }
      });

      testWidgets('lights the tips of the drops up', (tester) async {
        final rendered = await renderLook(
          tester,
          look,
          color: const Color(0xFF00FF00),
        );

        expect(rendered.count((c) => c.a > 0.9 && c.r > 0.6), greaterThan(5));
      });
    });
  });
}
