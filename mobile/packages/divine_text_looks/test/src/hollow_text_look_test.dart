import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  group(HollowTextLook, () {
    const look = DivineTextLooks.hollow;
    const pink = Color(0xFFFF7FAF);
    const white = Color(0xFFFFFFFF);
    const effect = TextLayerEffect.custom('divine.hollow', color: pink);

    group('outlineFor', () {
      test('draws the outline in the look color', () {
        final outline = look.outlineFor(effect, 40, width: 0, color: white);

        expect(outline.color, pink);
        expect(outline.width, greaterThanOrEqualTo(40 * 0.025));
      });

      test('keeps a thicker outline of the text', () {
        final outline = look.outlineFor(effect, 40, width: 9, color: white);

        expect(outline.width, 9);
      });

      test('draws a thicker outline at a higher strength', () {
        double width(double intensity) => look
            .outlineFor(
              TextLayerEffect.custom(look.id, intensity: intensity),
              40,
              width: 0,
              color: white,
            )
            .width;

        expect(width(1), greaterThan(width(0)));
      });
    });

    group('gradientAt', () {
      test('clears the fill of the letters', () {
        final fill = look.gradientAt(effect, 0, textColor: white);

        expect(fill!.colors, everyElement(const Color(0x00000000)));
      });
    });
  });
}
