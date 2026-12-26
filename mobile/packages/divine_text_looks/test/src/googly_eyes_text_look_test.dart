import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(GooglyEyesTextLook, () {
    const look = DivineTextLooks.googlyEyes;
    const effect = TextLayerEffect.custom('divine.googlyEyes', intensity: 1);

    group('eyeRadius', () {
      test('fits the letter, but never gets too small or too large', () {
        double radius(double width) =>
            GooglyEyesTextLook.eyeRadius(effect, 100, width);

        expect(radius(50), closeTo(15, 0.01));
        expect(radius(5), radius(0));
        expect(radius(0), greaterThan(5));
        expect(radius(400), radius(200));
      });
    });

    group('lookAt', () {
      test('rolls every pupil around once', () {
        final start = look.lookAt(0, 2, 0);
        final step = look.lookAt(look.frameCount - 1, 2, 0) - start;

        expect(step, closeTo(2 * 3.14159, 0.6));
      });
    });

    group('bobAt', () {
      test('has the letters hop one after the other', () {
        final first = [
          for (var i = 0; i < look.frameCount; i++) look.bobAt(i, 0).up,
        ];

        expect(first, everyElement(inInclusiveRange(0, 1)));
        expect(first.any((up) => up > 0.95), isTrue);
        expect(look.bobAt(0, 1).up, isNot(closeTo(look.bobAt(0, 0).up, 0.1)));
      });
    });

    group('paintContent', () {
      /// How much of the white of the eyes shows, over see-through letters.
      Future<int> eyes(WidgetTester tester, String text) async {
        final rendered = await renderLook(
          tester,
          look,
          text: text,
          textColor: const Color(0x00000000),
        );
        return rendered.count((c) => c.a > 0.9 && c.r > 0.9 && c.b > 0.9);
      }

      testWidgets('gives every letter a pair of eyes', (tester) async {
        final one = await eyes(tester, 'H');

        expect(one, greaterThan(50));
        expect(await eyes(tester, 'H H'), closeTo(one * 2, one * 0.3));
      });

      testWidgets('gives commas and other signs none', (tester) async {
        expect(await eyes(tester, '.,!?'), 0);
      });

      testWidgets('puts them lower on low letters', (tester) async {
        Future<double> top(String text) async {
          final rendered = await renderLook(
            tester,
            look,
            text: text,
            textColor: const Color(0x00000000),
          );
          return rendered.drawn.top;
        }

        expect(await top('a'), greaterThan(await top('H') + 3));
      });
    });
  });
}
