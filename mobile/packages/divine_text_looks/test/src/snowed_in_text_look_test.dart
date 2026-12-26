import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(SnowedInTextLook, () {
    const look = DivineTextLooks.snowedIn;
    const black = Color(0xFF000000);

    testWidgets('lays snow on top of the letters', (tester) async {
      final rendered = await renderLook(tester, look, text: 'H', color: black);

      final letter = rendered.reserved;
      bool isSnow(Color color) => color.a > 0.9 && color.r > 0.9;
      final upper = Rect.fromLTRB(
        letter.left,
        letter.top,
        letter.right,
        letter.center.dy,
      );
      final lower = Rect.fromLTRB(
        letter.left,
        letter.center.dy,
        letter.right,
        letter.bottom,
      );
      final above = rendered.count(isSnow, within: upper);
      expect(above, greaterThan(60));
      expect(above, greaterThan(rendered.count(isSnow, within: lower) * 3));
    });

    testWidgets('lies deeper at a higher strength', (tester) async {
      Future<int> snow(double intensity) async => (await renderLook(
        tester,
        look,
        color: black,
        intensity: intensity,
      )).count((color) => color.a > 0.9 && color.r > 0.9);

      expect(await snow(1), greaterThan(await snow(0) + 50));
    });
  });
}
