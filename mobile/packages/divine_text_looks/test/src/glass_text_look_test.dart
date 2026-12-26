import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show TextLayerEffect;

import '../helpers/render_look.dart';

void main() {
  group(GlassTextLook, () {
    const look = DivineTextLooks.glass;

    test('bends the video more the stronger it is and the larger the text', () {
      double refraction(double intensity, double fontSize) =>
          TextLayerEffect.custom(
            look.id,
            intensity: intensity,
          ).glassFor(fontSize)!.refraction;
      TextLayerEffect.registerCustom(look);
      addTearDown(() => TextLayerEffect.unregisterCustom(look.id));

      // Below zero, the edges show what lies beyond them.
      expect(refraction(0, 40), lessThan(0));
      expect(refraction(1, 40), lessThan(refraction(0, 40)));
      expect(refraction(0.5, 80), closeTo(refraction(0.5, 40) * 2, 1e-9));
    });

    testWidgets('lets the video through the letters', (tester) async {
      final rendered = await renderLook(tester, look, text: 'H');

      final center = rendered.reserved.center;
      expect(
        rendered.colorAt(center.dx.round(), center.dy.round() + 4).a,
        inExclusiveRange(0.1, 0.3),
      );
    });

    testWidgets('catches the light at the upper edge', (tester) async {
      final rendered = await renderLook(tester, look, text: 'H');

      bool isLit(Color color) => color.a > 0.6 && color.r > 0.85;
      final letter = rendered.reserved;
      expect(
        rendered.count(
          isLit,
          within: Rect.fromLTRB(
            letter.left,
            letter.top,
            letter.right,
            letter.center.dy,
          ),
        ),
        greaterThan(20),
      );
    });

    testWidgets('casts its shadow around the glass, not through it', (
      tester,
    ) async {
      final rendered = await renderLook(tester, look, text: 'H');

      final center = rendered.reserved.center;
      // A shadow behind the white glass would darken it.
      expect(
        rendered.colorAt(center.dx.round(), center.dy.round() + 4).r,
        greaterThan(0.9),
      );
      expect(
        rendered.count((color) => color.a > 0.1 && color.r < 0.1),
        greaterThan(50),
      );
    });
  });
}
