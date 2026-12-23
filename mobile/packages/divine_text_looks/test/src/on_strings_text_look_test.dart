import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(OnStringsTextLook, () {
    const look = DivineTextLooks.onStrings;
    const effect = TextLayerEffect.custom('divine.onStrings', intensity: 1);
    const green = Color(0xFF00FF00);
    bool isString(Color c) => c.a > 0.3 && c.g > 0.9 && c.r < 0.1;

    group('angleAt', () {
      test('swings to both sides, the letters one after the other', () {
        final angles = [
          for (var i = 0; i < look.frameCount; i++) look.angleAt(effect, i, 0),
        ]..sort();
        final most = OnStringsTextLook.swing(effect);

        expect(angles.first, closeTo(-most, 0.01));
        expect(angles.last, closeTo(most, 0.01));
        expect(
          look.angleAt(effect, 0, 0),
          isNot(closeTo(look.angleAt(effect, 0, 1), 0.01)),
        );
      });
    });

    group('paintContent', () {
      testWidgets('hangs every letter that shows from a string', (
        tester,
      ) async {
        Future<int> strings(int visible) async {
          final rendered = await renderLook(
            tester,
            look,
            color: green,
            visibleLength: visible,
          );
          return rendered.count(isString);
        }

        final one = await strings(1);
        expect(one, greaterThan(10));
        expect(await strings(3), greaterThan(one * 2));
      });

      testWidgets('ties low letters on further down', (tester) async {
        Future<double> longest(String text) async {
          final rendered = await renderLook(
            tester,
            look,
            text: text,
            color: green,
            // See-through letters leave the whole string to be seen.
            textColor: const Color(0x00000000),
          );
          return rendered.drawn.height;
        }

        final capital = await longest('T');
        final low = await longest('o');
        expect(low, greaterThan(capital + 3));
        expect(await longest('u'), greaterThan(low + 3));
      });
    });
  });
}
