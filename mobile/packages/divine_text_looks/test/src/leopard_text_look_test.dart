import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(LeopardTextLook, () {
    const look = DivineTextLooks.leopard;
    const effect = TextLayerEffect.custom('divine.leopard');

    group('outlineFor', () {
      test('keeps the outline the user picked', () {
        const blue = Color(0xFF0000FF);

        expect(look.outlineFor(effect, 40, width: 7, color: blue), (
          width: 7.0,
          color: blue,
        ));
        expect(
          look.outlineFor(effect, 40, width: 0, color: blue).color,
          isNot(blue),
        );
      });
    });

    group('spacing', () {
      test('grows with the strength of the look', () {
        const strong = TextLayerEffect.custom('divine.leopard', intensity: 1);

        expect(
          LeopardTextLook.spacing(strong, 40),
          greaterThan(LeopardTextLook.spacing(effect, 40)),
        );
      });
    });

    group('paintContent', () {
      testWidgets('spots a coat of the color of the look', (tester) async {
        final rendered = await renderLook(
          tester,
          look,
          text: 'HHH',
          color: const Color(0xFFFF0000),
          intensity: 0.5,
        );

        expect(
          rendered.count((c) => c.a > 0.9 && c.r > 0.8 && c.g < 0.5),
          greaterThan(500),
        );
        expect(
          rendered.count((c) => c.a > 0.9 && c.r < 0.3),
          greaterThan(300),
        );
      });
    });
  });
}
