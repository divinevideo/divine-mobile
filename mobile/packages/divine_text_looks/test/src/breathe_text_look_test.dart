import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  group(BreatheTextLook, () {
    const look = DivineTextLooks.breathe;
    const effect = TextLayerEffect.custom(
      'divine.breathe',
      color: Color(0xFFA3A9FF),
    );

    List<Shadow> glowAt(int frame) => look.shadowsAt(effect, 40, frame);

    test('loops for two seconds at 30 frames a second', () {
      expect(look.frameRate, 30);
      expect(look.frameCount, 60);
    });

    group('shadowsAt', () {
      test('changes its brightness but not its size', () {
        final dim = glowAt(0);
        final bright = glowAt(30);

        expect(
          [for (final shadow in dim) shadow.blurRadius],
          [for (final shadow in bright) shadow.blurRadius],
        );
        expect(bright.first.color.a, greaterThan(dim.first.color.a));
      });

      test('glows wider at a higher strength', () {
        double widest(double intensity) => look
            .shadowsAt(
              TextLayerEffect.custom(look.id, intensity: intensity),
              40,
              0,
            )
            .last
            .blurRadius;

        expect(widest(1), greaterThan(widest(0)));
      });
    });

    group('stillFrame', () {
      test('stands still at its brightest', () {
        expect(look.stillFrame, 30);
        expect(
          glowAt(look.stillFrame).first.color.a,
          greaterThan(glowAt(10).first.color.a),
        );
      });
    });
  });
}
