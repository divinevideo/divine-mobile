import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(CloudsTextLook, () {
    const look = DivineTextLooks.clouds;

    group('swellAt', () {
      test('swells and shrinks each puff in its own time', () {
        List<double> sizes(int puff) => [
          for (var i = 0; i < look.frameCount; i++) look.swellAt(puff, i),
        ];
        int largest(int puff) {
          final all = sizes(puff);
          return all.indexOf(all.reduce((a, b) => a > b ? a : b));
        }

        final sorted = sizes(0)..sort();
        expect(sorted.first, closeTo(0, 0.01));
        expect(sorted.last, closeTo(1, 0.01));
        expect(
          {for (var puff = 0; puff < 20; puff++) largest(puff)}.length,
          greaterThan(5),
        );
      });
    });

    group('paintContent', () {
      testWidgets('puffs the letters up the stronger it is', (tester) async {
        Future<int> covered(double intensity) async {
          final rendered = await renderLook(
            tester,
            look,
            intensity: intensity,
          );
          return rendered.count((color) => color.a > 0.5);
        }

        expect(await covered(1), greaterThan(await covered(0) * 1.05));
      });

      testWidgets('shades the clouds from below', (tester) async {
        const white = Color(0xFFFFFFFF);
        final rendered = await renderLook(tester, look, color: white);
        final drawn = rendered.drawn;
        int shaded(Rect within) => rendered.count(
          (color) => color.a > 0.9 && color.r < 0.8 && color.b > color.r,
          within: within,
        );

        final below = Rect.fromLTRB(
          drawn.left,
          drawn.bottom - 8,
          drawn.right,
          drawn.bottom,
        );
        final above = Rect.fromLTWH(drawn.left, drawn.top, drawn.width, 8);
        expect(shaded(below), greaterThan(shaded(above) + 50));
      });
    });
  });
}
