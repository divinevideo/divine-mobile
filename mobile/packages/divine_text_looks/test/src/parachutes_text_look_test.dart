import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/letter_content.dart';
import '../helpers/render_look.dart';

void main() {
  group(ParachutesTextLook, () {
    const look = DivineTextLooks.parachutes;
    const effect = TextLayerEffect.custom('divine.parachutes');

    group('letterAt', () {
      test('brings every letter down and folds its parachute up', () {
        for (final count in [1, 12]) {
          expect(look.letterAt(0, 0, count).opacity, greaterThan(0));
          for (var i = 0; i < count; i++) {
            final landed = look.letterAt(60, i, count);
            expect(landed.above, 0);
            expect(landed.angle, 0);
            expect(landed.folded, 1);
          }
        }
      });

      test('swings a letter to both sides in the air', () {
        final angles = [
          for (var i = 0; i < 28; i++) look.letterAt(i, 0, 5).angle,
        ];

        expect(angles.any((angle) => angle > 0.05), isTrue);
        expect(angles.any((angle) => angle < -0.05), isTrue);
      });
    });

    group('opacityAt', () {
      test('fades the text out at the end only', () {
        expect(look.opacityAt(60), 1);
        expect(look.opacityAt(look.frameCount - 4), inExclusiveRange(0, 1));
        expect(look.opacityAt(look.frameCount - 1), 0);
      });
    });

    group('paintContent', () {
      testWidgets('hangs every letter that shows from a parachute', (
        tester,
      ) async {
        Future<int> silk(int visible) async {
          final rendered = await renderLook(
            tester,
            look,
            color: const Color(0xFF00FF00),
            frame: 24,
            visibleLength: visible,
          );
          return rendered.count(
            (color) => color.a > 0.8 && color.g > 0.6 && color.r < 0.2,
          );
        }

        final one = await silk(1);
        expect(one, greaterThan(50));
        expect(await silk(3), greaterThan(one * 2));
      });

      testWidgets('keeps odd-indexed high canopies within its reserved reach', (
        tester,
      ) async {
        for (final frame in [6, 7, 8, 9, 10]) {
          final rendered = await renderLook(
            tester,
            look,
            frame: frame,
          );
          final drawn = rendered.drawn;
          expect(drawn.isEmpty, isFalse);
          expect(
            rendered.reserved.inflate(1).expandToInclude(drawn),
            rendered.reserved.inflate(1),
            reason: 'frame $frame: $drawn in ${rendered.reserved}',
          );
        }
      });

      test('draws a text it cannot take apart whole', () {
        final content = LetterContent('');

        look.paintContent(
          effect,
          Canvas(PictureRecorder()),
          content.bounds.size,
          fontSize: 30,
          frame: 0,
          content: content,
        );

        expect(content.drawnWhole, 1);
      });
    });
  });
}
