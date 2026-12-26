import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(VhsTextLook, () {
    const look = DivineTextLooks.vhs;

    testWidgets('pulls the colors apart at the sides of the letters', (
      tester,
    ) async {
      // The torn band is above the text at the first frame.
      final rendered = await renderLook(tester, look, text: 'H', frame: 0);

      final left = rendered.count(
        (color) => color.a > 0.3 && color.r > 0.5 && color.g < 0.2,
      );
      final right = rendered.count(
        (color) => color.a > 0.3 && color.b > 0.5 && color.g < 0.2,
      );
      expect(left, greaterThan(20));
      expect(right, greaterThan(20));
      final center = rendered.reserved.center;
      // Between the lines, the channels add up to the color of the text.
      final whitest = [
        for (var dy = 0; dy < 4; dy++)
          rendered.colorAt(center.dx.round(), center.dy.round() + dy),
      ].map((color) => color.g).reduce((a, b) => a > b ? a : b);
      expect(whitest, greaterThan(0.95));
    });

    testWidgets('tears a band of the text apart', (tester) async {
      final whole = await renderLook(tester, look, frame: 0);
      final torn = await renderLook(tester, look, frame: 23);

      expect(torn.drawn.width, greaterThan(whole.drawn.width + 2));
    });
  });
}
