import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(SparklerTextLook, () {
    const look = DivineTextLooks.sparkler;

    group('writtenAt', () {
      test('writes on until the whole text is there', () {
        expect(look.writtenAt(0), inExclusiveRange(0, 0.1));
        expect(look.writtenAt(10), greaterThan(look.writtenAt(9)));
        expect(look.writtenAt(look.stillFrame), 1);
      });
    });

    group('opacityAt', () {
      test('fades the light out at the end only', () {
        expect(look.opacityAt(look.stillFrame), 1);
        expect(
          look.opacityAt(look.frameCount - 1),
          inExclusiveRange(0, 0.1),
        );
      });
    });

    group('outlineFor', () {
      test('keeps an outline that is wider than its own', () {
        const effect = TextLayerEffect.custom('divine.sparkler');
        const black = Color(0xFF000000);

        expect(
          look.outlineFor(effect, 40, width: 5, color: black).width,
          5,
        );
        expect(
          look.outlineFor(effect, 40, width: 0, color: black).width,
          inExclusiveRange(0, 5),
        );
      });
    });

    group('paintContent', () {
      testWidgets('writes from left to right', (tester) async {
        Future<int> onTheRight(int frame) async {
          final rendered = await renderLook(tester, look, frame: frame);
          final right = Rect.fromLTRB(
            rendered.reserved.center.dx + 40,
            0,
            rendered.image.width.toDouble(),
            rendered.image.height.toDouble(),
          );
          return rendered.count((color) => color.a > 0.3, within: right);
        }

        expect(await onTheRight(5), 0);
        expect(await onTheRight(look.stillFrame), greaterThan(300));
      });

      testWidgets('throws sparks further the stronger it is', (tester) async {
        Future<double> height(double intensity) async {
          final rendered = await renderLook(
            tester,
            look,
            frame: 0,
            intensity: intensity,
          );
          return rendered.drawn.height;
        }

        expect(await height(1), greaterThan(await height(0) + 10));
      });

      testWidgets('draws nothing where no text shows yet', (tester) async {
        final rendered = await renderLook(tester, look, visibleLength: 0);

        expect(rendered.drawn, Rect.zero);
      });
    });
  });
}
