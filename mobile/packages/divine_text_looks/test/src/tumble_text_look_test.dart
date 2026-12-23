import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(TumbleTextLook, () {
    const look = DivineTextLooks.tumble;
    const effect = TextLayerEffect.custom('divine.tumble', intensity: 1);

    group('letterAt', () {
      test('has every letter in the line at the ends of the loop', () {
        for (var index = 0; index < 30; index++) {
          for (final frame in [0, look.frameCount - 1]) {
            final letter = look.letterAt(frame, index);

            expect(letter.below, closeTo(0, 0.05));
            expect(letter.angle, 0);
            expect(letter.opacity, 1);
          }
        }
      });

      test('drops a letter and has it come back from above', () {
        for (var index = 0; index < 30; index++) {
          final way = [
            for (var frame = 0; frame < look.frameCount; frame++)
              look.letterAt(frame, index),
          ];
          final gone = way.indexWhere((letter) => letter.opacity == 0);

          expect(gone, greaterThan(0));
          expect(
            way.take(gone).map((letter) => letter.below),
            everyElement(greaterThanOrEqualTo(0)),
          );
          expect(
            way.skip(gone + 1).any((letter) => letter.below < -0.5),
            isTrue,
          );
        }
      });

      test('bounces on the line before it rests', () {
        final heights = [
          for (var frame = 0; frame < look.frameCount; frame++)
            -look.letterAt(frame, 0).below,
        ];
        // From the frame on it first touches the line again.
        final back = heights.skipWhile((height) => height < 0.5);
        final after = back.skipWhile((height) => height > 0.05).toList();

        expect(after, isNotEmpty);
        expect(
          after.reduce((a, b) => a > b ? a : b),
          inExclusiveRange(0.08, 0.3),
        );
        expect(after.last, closeTo(0, 0.05));
      });
    });

    group('fall', () {
      test('is deeper the stronger it is', () {
        expect(
          TumbleTextLook.fall(effect, 40),
          greaterThan(
            TumbleTextLook.fall(
              const TextLayerEffect.custom('divine.tumble', intensity: 0),
              40,
            ),
          ),
        );
      });
    });

    group('paintContent', () {
      testWidgets('shows letters below the line and then above it', (
        tester,
      ) async {
        final still = await renderLook(tester, look, frame: 0);
        final falling = await renderLook(tester, look, frame: 18);
        final landing = await renderLook(tester, look, frame: 36);

        expect(falling.drawn.bottom, greaterThan(still.drawn.bottom + 8));
        expect(landing.drawn.top, lessThan(still.drawn.top - 8));
      });
    });
  });
}
