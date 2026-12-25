import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  group(FlickerTextLook, () {
    const look = DivineTextLooks.flicker;
    const effect = TextLayerEffect.custom(
      'divine.flicker',
      color: Color(0xFFD2FF40),
    );

    group('isLit', () {
      test('goes out no more than three times in any second', () {
        // More than three flashes a second can trigger a seizure.
        for (var start = 0; start < look.frameCount; start++) {
          var flashes = 0;
          for (var i = start; i < start + look.frameRate; i++) {
            if (look.isLit(i) && !look.isLit(i + 1)) flashes++;
          }
          expect(flashes, lessThanOrEqualTo(3), reason: 'from frame $start');
        }
      });

      test('goes out at some point and rests lit', () {
        final lit = [
          for (var frame = 0; frame < look.frameCount; frame++)
            look.isLit(frame),
        ];

        expect(lit, contains(false));
        expect(look.isLit(look.stillFrame), isTrue);
        expect(
          lit.where((lit) => lit).length,
          greaterThan(look.frameCount * 0.8),
        );
      });
    });

    group('shadowsAt', () {
      test('dims the glow without changing its size', () {
        final out = List.generate(
          look.frameCount,
          (frame) => frame,
        ).firstWhere((frame) => !look.isLit(frame));
        final lit = look.shadowsAt(effect, 40, 0);
        final dark = look.shadowsAt(effect, 40, out);

        expect(
          dark.map((shadow) => shadow.blurRadius),
          lit.map((shadow) => shadow.blurRadius),
        );
        expect(dark.first.color.a, lessThan(lit.first.color.a / 4));
      });
    });

    group('gradientAt', () {
      const white = Color(0xFFFFFFFF);
      final out = List.generate(
        look.frameCount,
        (frame) => frame,
      ).firstWhere((frame) => !look.isLit(frame));

      test('leaves the fill of the text alone while the tube is lit', () {
        const own = TextGradient(colors: [white, Color(0xFFFF0000)]);

        expect(look.gradientAt(effect, 0, textColor: white), isNull);
        expect(
          look.gradientAt(effect, 0, textColor: white, gradient: own),
          own,
        );
      });

      test(
        'darkens the color and the gradient of the text while it is out',
        () {
          const own = TextGradient(colors: [white, Color(0xFFFF0000)]);

          final plain = look.gradientAt(effect, out, textColor: white)!;
          final filled = look.gradientAt(
            effect,
            out,
            textColor: white,
            gradient: own,
          )!;

          expect(plain.colors.first.r, lessThan(0.5));
          expect(filled.colors, hasLength(2));
          expect(filled.colors.last.r, lessThan(0.5));
          expect(filled.colors.last.g, 0);
        },
      );
    });
  });
}
