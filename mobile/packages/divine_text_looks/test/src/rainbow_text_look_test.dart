import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  group(RainbowTextLook, () {
    const look = DivineTextLooks.rainbow;
    const white = Color(0xFFFFFFFF);

    List<Color> colorsAt(int frame, {double intensity = 0.5}) => look
        .gradientAt(
          TextLayerEffect.custom(look.id, intensity: intensity),
          frame,
          textColor: white,
        )!
        .colors;

    /// How far apart the strongest and the weakest channel of [color] are.
    double spread(Color color) {
      final channels = [color.r, color.g, color.b];
      return channels.reduce((a, b) => a > b ? a : b) -
          channels.reduce((a, b) => a < b ? a : b);
    }

    test('loops for two seconds at 30 frames a second', () {
      expect(look.frameRate, 30);
      expect(look.frameCount, 60);
    });

    group('gradientAt', () {
      test('runs one turn of the color wheel across the text', () {
        final colors = colorsAt(0);

        expect(colors, hasLength(13));
        expect(colors.first, colors.last);
        // Red, green and blue each lead somewhere along the way.
        expect(colors.any((c) => c.r > c.g && c.r > c.b), isTrue);
        expect(colors.any((c) => c.g > c.r && c.g > c.b), isTrue);
        expect(colors.any((c) => c.b > c.r && c.b > c.g), isTrue);
      });

      test('runs the colors along over the loop', () {
        expect(colorsAt(15), isNot(colorsAt(0)));
        expect(colorsAt(60), colorsAt(0));
      });

      test('runs the colors to the right', () {
        // The gradient runs left to right, and a twelfth of the loop on,
        // each color sits one stop further right.
        expect(
          look
              .gradientAt(
                TextLayerEffect.custom(look.id),
                0,
                textColor: white,
              )!
              .angle,
          0,
        );
        expect(colorsAt(5).sublist(1), colorsAt(0).sublist(0, 12));
      });

      test('gets more saturated at a higher strength', () {
        expect(
          spread(colorsAt(0, intensity: 1).first),
          greaterThan(spread(colorsAt(0, intensity: 0).first)),
        );
      });
    });
  });
}
