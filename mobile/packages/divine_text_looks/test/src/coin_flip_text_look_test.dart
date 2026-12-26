import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/letter_content.dart';
import '../helpers/render_look.dart';

void main() {
  group(CoinFlipTextLook, () {
    const look = DivineTextLooks.coinFlip;
    const green = Color(0xFF00FF00);

    group('angleAt', () {
      test('turns every letter around once, one after the other', () {
        for (final count in [1, 3, 40]) {
          for (final index in [0, count - 1]) {
            expect(look.angleAt(0, index, count), 0);
            expect(
              look.angleAt(look.frameCount - 1, index, count),
              closeTo(2 * math.pi, 0.001),
            );
          }
        }
        expect(look.angleAt(12, 0, 5), greaterThan(look.angleAt(12, 1, 5)));
      });
    });

    group('paintContent', () {
      testWidgets('shows the back in the color of the look', (tester) async {
        bool isBack(Color c) => c.a > 0.9 && c.g > 0.9 && c.r < 0.1;
        final front = await renderLook(tester, look, color: green, frame: 0);
        final back = await renderLook(
          tester,
          look,
          text: 'H',
          color: green,
          frame: 14,
        );

        expect(front.count(isBack), 0);
        expect(back.count(isBack), greaterThan(200));
      });

      testWidgets('shows a thicker edge the stronger the look is', (
        tester,
      ) async {
        Future<double> width(double intensity) async {
          final side = await renderLook(
            tester,
            look,
            text: 'H',
            intensity: intensity,
            frame: 8,
          );
          return side.drawn.width;
        }

        expect(await width(1), greaterThan(await width(0) + 3));
      });

      test('draws a text it cannot take apart as it is', () {
        final content = LetterContent('');
        look.paintContent(
          const TextLayerEffect.custom('divine.coinFlip'),
          Canvas(PictureRecorder()),
          const Size(100, 40),
          fontSize: 40,
          frame: 12,
          content: content,
        );

        expect(content.drawnWhole, 1);
      });
    });
  });
}
