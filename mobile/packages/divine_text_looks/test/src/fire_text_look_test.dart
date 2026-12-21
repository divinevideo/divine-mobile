import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(FireTextLook, () {
    const look = DivineTextLooks.fire;
    const effect = TextLayerEffect.custom('divine.fire', intensity: 1);

    group('flameAt', () {
      test('closes its loop without a jump', () {
        for (final column in [0, 3, 17]) {
          expectClosedLoop(
            look.frameCount,
            (from, to) =>
                (look.flameAt(column, to) - look.flameAt(column, from)).abs(),
          );
        }
      });

      test('gives neighbouring flames heights of their own', () {
        final heights = {
          for (var column = 0; column < 12; column++)
            look.flameAt(column, 0).toStringAsFixed(3),
        };

        expect(heights.length, greaterThan(8));
      });
    });

    testWidgets('burns above the letters, higher at a higher strength', (
      tester,
    ) async {
      Future<double> flames(double intensity) async {
        final rendered = await renderLook(
          tester,
          look,
          text: 'H',
          intensity: intensity,
        );
        // Flames only reach up, so the foot of the letter is where it ends.
        final reach = look.reachFor(effect.copyWith(intensity: intensity), 40);
        final top = rendered.reserved.top + reach.dy;
        return top - rendered.drawn.top;
      }

      final low = await flames(0);
      final high = await flames(1);
      expect(low, greaterThan(2));
      expect(high, greaterThan(low + 4));
    });
  });
}
