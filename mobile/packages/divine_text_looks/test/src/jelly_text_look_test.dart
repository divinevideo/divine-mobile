import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(JellyTextLook, () {
    const look = DivineTextLooks.jelly;
    const effect = TextLayerEffect.custom('divine.jelly', intensity: 1);

    group('wobbleAt', () {
      test('swings both ways, less and less, and comes to rest', () {
        final swings = [
          for (var frame = 0; frame < look.frameCount; frame++)
            look.wobbleAt(effect, frame, 0),
        ];

        expect(swings.reduce((a, b) => a > b ? a : b), greaterThan(0.1));
        expect(swings.reduce((a, b) => a < b ? a : b), lessThan(-0.1));
        expect(swings.last.abs(), lessThan(0.01));
        for (final swing in swings) {
          expect(swing.abs(), lessThanOrEqualTo(JellyTextLook.squash(effect)));
        }
      });

      test('nudges each letter a little after the one before it', () {
        expect(look.wobbleAt(effect, 3, 0), isNot(0));
        expect(
          look.wobbleAt(effect, 3, 1),
          isNot(closeTo(look.wobbleAt(effect, 3, 0), 1e-3)),
        );
      });
    });

    testWidgets('keeps the letters on their line', (tester) async {
      final resting = await renderLook(tester, look, frame: 0, text: 'H');
      final squashed = await renderLook(tester, look, frame: 3, text: 'H');

      expect(squashed.drawn.height, isNot(resting.drawn.height));
      // Squashed around the baseline, so only a little below it moves.
      expect(
        squashed.drawn.bottom,
        closeTo(resting.drawn.bottom, 4),
      );
    });
  });
}
