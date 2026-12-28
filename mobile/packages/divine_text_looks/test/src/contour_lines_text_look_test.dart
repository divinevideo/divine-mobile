import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(ContourLinesTextLook, () {
    const look = DivineTextLooks.contourLines;
    const green = Color(0xFF00FF00);

    group('outlineFor', () {
      test("keeps the text's own outline", () {
        const effect = TextLayerEffect.custom(
          'divine.contourLines',
          color: green,
        );
        const black = Color(0xFF000000);

        expect(
          look.outlineFor(effect, 40, width: 2, color: black),
          (width: 2.0, color: black),
        );
        expect(
          look.outlineFor(effect, 40, width: 0, color: black).color,
          green,
        );
      });
    });

    group('paintContent', () {
      Future<int> lines(WidgetTester tester, double intensity) async {
        final rendered = await renderLook(
          tester,
          look,
          color: green,
          intensity: intensity,
        );
        return rendered.count(
          (color) => color.a > 0.9 && color.g > 0.9 && color.r < 0.3,
        );
      }

      testWidgets('draws more lines the stronger it is', (tester) async {
        expect(
          await lines(tester, 1),
          greaterThan(await lines(tester, 0) + 50),
        );
      });

      testWidgets('leaves the letters their color', (tester) async {
        final rendered = await renderLook(
          tester,
          look,
          color: green,
          textColor: const Color(0xFFFF0000),
        );

        expect(
          rendered.count((color) => color.r > 0.9 && color.g < 0.1),
          greaterThan(500),
        );
      });
    });
  });
}
