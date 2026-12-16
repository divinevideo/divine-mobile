import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  group(ChromeTextLook, () {
    const look = DivineTextLooks.chrome;
    const white = Color(0xFFFFFFFF);

    TextGradient fill(double intensity) => look.gradientAt(
      TextLayerEffect.custom(look.id, intensity: intensity),
      0,
      textColor: white,
    )!;

    group('gradientAt', () {
      test('fills the letters top to bottom, sky above ground', () {
        final vivid = fill(1);

        expect(vivid.colors, hasLength(5));
        expect(vivid.stops, hasLength(5));
        // Straight down: the first color at the top.
        expect(vivid.angle, closeTo(math.pi / 2, 1e-9));
        // A horizon below the middle splits a light sky from dark ground.
        expect(
          vivid.colors[1].computeLuminance(),
          greaterThan(vivid.colors[2].computeLuminance()),
        );
      });

      test('turns from silver to vivid with strength', () {
        expect(fill(1).colors, isNot(fill(0).colors));
      });
    });
  });
}
