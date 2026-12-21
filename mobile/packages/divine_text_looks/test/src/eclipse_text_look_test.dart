import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(EclipseTextLook, () {
    const look = DivineTextLooks.eclipse;
    const effect = TextLayerEffect.custom(
      'divine.eclipse',
      color: Color(0xFFFF7640),
    );

    test('circles the light behind the letters', () {
      Offset at(int frame) => look.shadowsAt(effect, 40, frame).first.offset;

      final start = at(0);
      final half = at(look.frameCount ~/ 2);
      expect(start.distance, closeTo(EclipseTextLook.orbit(effect, 40), 1e-9));
      expect(half.dx, closeTo(-start.dx, 1e-9));
      expect(half.dy, closeTo(-start.dy, 1e-9));
      expect(at(look.frameCount), start);
    });

    test('keeps the outline of the text where it is the thicker one', () {
      const blue = Color(0xFF0000FF);

      expect(look.outlineFor(effect, 40, width: 5, color: blue).width, 5);
      expect(
        look.outlineFor(effect, 40, width: 0, color: blue).width,
        greaterThan(0),
      );
    });

    testWidgets('draws dark letters whatever color the text has', (
      tester,
    ) async {
      final rendered = await renderLook(tester, look, text: 'H');

      final center = rendered.reserved.center;
      expect(
        brightness(rendered.colorAt(center.dx.round(), center.dy.round())),
        lessThan(0.1),
      );
    });
  });
}
