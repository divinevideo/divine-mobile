import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(HologramTextLook, () {
    const look = DivineTextLooks.hologram;

    testWidgets('lets the video through in lines that run down', (
      tester,
    ) async {
      /// The rows down the middle of the letter that let the video through.
      Future<List<int>> lines(int frame) async {
        final rendered = await renderLook(
          tester,
          look,
          text: 'H',
          frame: frame,
        );
        final x = rendered.reserved.center.dx.round();
        final middle = rendered.reserved.center.dy.round();
        return [
          for (var y = middle - 12; y < middle + 12; y++)
            if (rendered.colorAt(x, y).a < 0.6) y,
        ];
      }

      final first = await lines(0);
      final later = await lines(7);
      expect(first.length, inInclusiveRange(4, 18));
      expect(later, isNot(first));
    });

    testWidgets('jolts sideways for a moment', (tester) async {
      Future<double> left(int frame) async =>
          (await renderLook(tester, look, frame: frame)).drawn.left;

      expect(await left(38), greaterThan(await left(30) + 1));
      expect(await left(39), lessThan(await left(30) - 1));
    });
  });
}
