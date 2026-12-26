import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(LavaTextLook, () {
    const look = DivineTextLooks.lava;
    const effect = TextLayerEffect.custom('divine.lava');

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

    group('glowAt', () {
      test('has the cracks glow at times of their own', () {
        final glows = [for (var i = 0; i < 6; i++) look.glowAt(i, 0)];

        expect(glows.toSet().length, greaterThan(2));
        expect(glows, everyElement(inInclusiveRange(0, 1)));
      });

      test('swells and cools over the loop', () {
        final glows = [
          for (var i = 0; i < look.frameCount; i++) look.glowAt(0, i),
        ]..sort();

        expect(glows.first, lessThan(0.05));
        expect(glows.last, greaterThan(0.95));
      });
    });

    group('paintContent', () {
      /// How many pixels glow yellow at [intensity].
      Future<int> glowing(WidgetTester tester, double intensity) async {
        final rendered = await renderLook(tester, look, intensity: intensity);
        return rendered.count((c) => c.a > 0.9 && c.r > 0.9 && c.g > 0.55);
      }

      testWidgets('cracks open wider the stronger the look is', (tester) async {
        final weak = await glowing(tester, 0);

        expect(weak, greaterThan(20));
        expect(await glowing(tester, 1), greaterThan(weak * 1.5));
      });

      testWidgets('leaves dark rock between the cracks', (tester) async {
        final rendered = await renderLook(tester, look, intensity: 0.5);

        expect(
          rendered.count((c) => c.a > 0.9 && c.r < 0.5 && c.g < 0.25),
          greaterThan(500),
        );
      });
    });
  });
}
