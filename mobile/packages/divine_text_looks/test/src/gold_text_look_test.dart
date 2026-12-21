import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(GoldTextLook, () {
    const look = DivineTextLooks.gold;
    const effect = TextLayerEffect.custom('divine.gold');

    testWidgets('runs a glint across the letters and then rests', (
      tester,
    ) async {
      final resting = await renderLook(tester, look, frame: 40);
      final shining = await renderLook(tester, look);
      final early = await renderLook(tester, look, frame: 8);

      bool isGlint(Color color) => color.a > 0.9 && color.b > 0.85;
      expect(resting.count(isGlint), lessThan(shining.count(isGlint)));
      expect(early.differenceTo(shining), greaterThan(100));
      expect(
        (await renderLook(tester, look, frame: 50)).differenceTo(resting),
        0,
      );
    });

    testWidgets('keeps the glint inside the letters', (tester) async {
      final resting = await renderLook(tester, look, frame: 40);
      final shining = await renderLook(tester, look);

      expect(shining.drawn, resting.drawn);
    });

    test('adds a dark rim unless the text has an outline', () {
      const blue = Color(0xFF0000FF);

      expect(
        look.outlineFor(effect, 40, width: 3, color: blue),
        (width: 3.0, color: blue),
      );
      expect(
        look.outlineFor(effect, 40, width: 0, color: blue).color,
        isNot(blue),
      );
    });
  });
}
