import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(ZoomTrailTextLook, () {
    const look = DivineTextLooks.zoomTrail;
    const effect = TextLayerEffect.custom('divine.zoomTrail', intensity: 1);

    testWidgets('flies further out at a higher strength', (tester) async {
      Future<Rect> drawn(double intensity) async =>
          (await renderLook(tester, look, intensity: intensity)).drawn;

      final near = await drawn(0);
      final far = await drawn(1);
      expect(far.width, greaterThan(near.width + 10));
      expect(far.height, greaterThan(near.height + 10));
    });

    testWidgets('keeps the letters themselves clear', (tester) async {
      final rendered = await renderLook(tester, look, text: 'H');

      final center = rendered.reserved.center;
      expect(
        rendered.colorAt(center.dx.round(), center.dy.round()),
        const Color(0xFFFFFFFF),
      );
    });

    testWidgets('draws nothing for a text without letters', (tester) async {
      final rendered = await renderLook(tester, look, text: '');

      expect(rendered.drawn, Rect.zero);
    });

    test('keeps the outline of the text', () {
      const blue = Color(0xFF0000FF);

      expect(
        look.outlineFor(effect, 40, width: 3, color: blue),
        (width: 3.0, color: blue),
      );
    });
  });
}
