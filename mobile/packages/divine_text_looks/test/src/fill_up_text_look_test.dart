import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(FillUpTextLook, () {
    const look = DivineTextLooks.fillUp;
    const blue = Color(0xFF34BBF1);

    group('levelAt', () {
      test('rises from empty to full and sinks again', () {
        final half = look.frameCount ~/ 2;

        expect(look.levelAt(0), 0);
        expect(look.levelAt(half), 1);
        expect(look.levelAt(look.frameCount), look.levelAt(0));
        expect(look.levelAt(half ~/ 2), inExclusiveRange(0.2, 0.8));
      });
    });

    group('gradientAt', () {
      test('makes a gradient the editor draws at every frame', () {
        const effect = TextLayerEffect.custom('divine.fillUp', color: blue);

        for (var frame = 0; frame < look.frameCount; frame++) {
          final gradient = look.gradientAt(
            effect,
            frame,
            textColor: const Color(0xFFFFFFFF),
          )!;
          expect(gradient.isValid, isTrue, reason: 'frame $frame');
        }
      });
    });

    testWidgets('fills more of the letters as the level rises', (tester) async {
      Future<int> full(int frame) async =>
          (await renderLook(tester, look, color: blue, frame: frame)).count(
            (color) => color.a > 0.9 && color.b > 0.6 && color.r < 0.4,
          );

      final empty = await full(0);
      final some = await full(14);
      final all = await full(30);
      expect(some, greaterThan(empty + 500));
      expect(all, greaterThan(some + 500));
    });

    test('keeps the outline of the text where it is the thicker one', () {
      const effect = TextLayerEffect.custom('divine.fillUp', color: blue);

      expect(look.outlineFor(effect, 40, width: 4, color: blue).width, 4);
    });
  });
}
