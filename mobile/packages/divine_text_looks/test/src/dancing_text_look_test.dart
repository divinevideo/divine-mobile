import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(DancingTextLook, () {
    const look = DivineTextLooks.dancing;
    const effect = TextLayerEffect.custom('divine.dancing', intensity: 1);

    group('stepAt', () {
      test('lifts each letter off the line and sets it down again', () {
        final hops = [
          for (var frame = 0; frame < look.frameCount; frame++)
            look.stepAt(effect, 40, frame, 0).hop,
        ];

        expect(hops.first, 0);
        expect(
          hops.reduce((a, b) => a > b ? a : b),
          closeTo(DancingTextLook.height(effect, 40), 0.5),
        );
        expect(hops.every((hop) => hop >= 0), isTrue);
      });

      test('has the letters take turns', () {
        final hops = {
          for (var index = 0; index < 5; index++)
            look.stepAt(effect, 40, 6, index).hop.toStringAsFixed(3),
        };

        expect(hops.length, greaterThan(2));
      });

      test('tilts neighbours against each other', () {
        final first = look.stepAt(effect, 40, 0, 0).angle;
        final second = look.stepAt(effect, 40, 0, 1).angle;

        expect(first, isNot(0));
        expect(first.sign, -second.sign);
      });
    });

    testWidgets('lifts the letter that hops', (tester) async {
      final down = await renderLook(tester, look, text: 'H', frame: 0);
      final up = await renderLook(tester, look, text: 'H', frame: 6);

      expect(up.drawn.bottom, lessThan(down.drawn.bottom - 6));
    });
  });
}
