import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(PixelTextLook, () {
    const look = DivineTextLooks.pixel;
    const effect = TextLayerEffect.custom('divine.pixel', intensity: 1);

    testWidgets('draws every pixel of the text whole', (tester) async {
      final rendered = await renderLook(tester, look, pixelRatio: 4);

      final partly = rendered.count((color) => color.a > 0.1 && color.a < 0.9);
      final whole = rendered.count((color) => color.a >= 0.9);
      expect(whole, greaterThan(1000));
      // Only the anti-aliased edge of the whole picture is left.
      expect(partly, lessThan(whole * 0.02));
    });

    testWidgets('keeps the color of the text, with a dark edge below', (
      tester,
    ) async {
      final rendered = await renderLook(
        tester,
        look,
        textColor: const Color(0xFFFF0000),
      );

      bool isRed(Color color) => color.a > 0.9 && color.r > 0.9;
      bool isDark(Color color) => color.a > 0.9 && color.r < 0.4;
      expect(rendered.count(isRed), greaterThan(1000));
      expect(rendered.count(isDark), greaterThan(50));
    });

    test('gets coarser at a higher strength', () {
      expect(
        PixelTextLook.pixelSize(effect, 40),
        greaterThan(
          PixelTextLook.pixelSize(effect.copyWith(intensity: 0), 40),
        ),
      );
    });
  });
}
