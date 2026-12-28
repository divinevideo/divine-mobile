import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(PopcornTextLook, () {
    const look = DivineTextLooks.popcorn;
    const effect = TextLayerEffect.custom('divine.popcorn');

    group('letterAt', () {
      test('pops every letter in its own time', () {
        final pops = {
          for (var i = 0; i < 20; i++) PopcornTextLook.popsAt(i).round(),
        };

        expect(pops.length, greaterThan(8));
        for (var i = 0; i < 20; i++) {
          expect(look.letterAt(0, i).size, 0);
          expect(
            look.letterAt(look.stillFrame, i),
            (size: 1.0, up: 0.0, angle: 0.0),
          );
        }
      });

      test('throws the letter up on its way', () {
        final pop = PopcornTextLook.popsAt(3).ceil();

        expect(look.letterAt(pop + 5, 3).up, greaterThan(0.5));
      });
    });

    group('kernelAt', () {
      test('shows a kernel or its letter at every frame', () {
        for (var frame = 0; frame < look.frameCount; frame++) {
          expect(
            look.kernelAt(frame, 0).size + look.letterAt(frame, 0).size,
            greaterThan(0),
            reason: '$frame',
          );
        }
      });

      test('shakes harder just before it pops', () {
        double most(int from) => [
          for (var i = from; i < from + 4; i++) look.kernelAt(i, 2).shake.abs(),
        ].reduce((a, b) => a > b ? a : b);
        final pop = PopcornTextLook.popsAt(2).floor();

        expect(pop, greaterThan(8));
        expect(most(pop - 4), greaterThan(most(0)));
      });
    });

    group('outlineFor', () {
      test("keeps the text's own outline", () {
        const blue = Color(0xFF0000FF);

        expect(
          look.outlineFor(effect, 40, width: 2, color: blue),
          (width: 2.0, color: blue),
        );
        expect(
          look.outlineFor(effect, 40, width: 0, color: blue).width,
          greaterThan(0),
        );
      });
    });

    group('paintContent', () {
      testWidgets('puts puffs in the picked color behind the letters', (
        tester,
      ) async {
        Future<int> puffs(String text) async {
          final rendered = await renderLook(
            tester,
            look,
            text: text,
            color: const Color(0xFF00FF00),
            textColor: const Color(0x00000000),
          );
          return rendered.count((c) => c.a > 0.8 && c.g > 0.9 && c.b < 0.7);
        }

        final one = await puffs('H');
        expect(one, greaterThan(300));
        expect(await puffs('H H'), greaterThan(one * 1.6));
      });

      testWidgets('throws the letters higher the stronger it is', (
        tester,
      ) async {
        final pop = PopcornTextLook.popsAt(0).ceil();
        Future<double> above(double intensity) async {
          final rendered = await renderLook(
            tester,
            look,
            text: 'H',
            intensity: intensity,
            frame: pop + 5,
          );
          return rendered.reserved.bottom - rendered.drawn.top;
        }

        expect(await above(1), greaterThan(await above(0) + 10));
      });
    });
  });
}
