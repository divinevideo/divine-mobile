import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(ComicTextLook, () {
    const look = DivineTextLooks.comic;
    const effect = TextLayerEffect.custom('divine.comic');
    const red = Color(0xFFFF0000);

    testWidgets('prints dots in its color over the color of the text', (
      tester,
    ) async {
      final rendered = await renderLook(tester, look, text: 'H', color: red);

      final upper = Rect.fromLTRB(
        rendered.reserved.left,
        rendered.reserved.top,
        rendered.reserved.right,
        rendered.reserved.center.dy - 8,
      );
      final lower = Rect.fromLTRB(
        rendered.reserved.left,
        rendered.reserved.center.dy + 4,
        rendered.reserved.right,
        rendered.reserved.bottom,
      );
      bool isRed(Color color) =>
          color.a > 0.9 && color.r > 0.9 && color.g < 0.2;
      bool isWhite(Color color) => color.a > 0.9 && color.g > 0.9;
      expect(rendered.count(isRed, within: upper), lessThan(20));
      expect(rendered.count(isWhite, within: upper), greaterThan(100));
      expect(rendered.count(isRed, within: lower), greaterThan(100));
    });

    test('draws a black outline unless the text has one', () {
      const blue = Color(0xFF0000FF);

      expect(
        look.outlineFor(effect, 40, width: 0, color: blue),
        (width: 40 * 0.06, color: const Color(0xFF000000)),
      );
      expect(
        look.outlineFor(effect, 40, width: 6, color: blue),
        (width: 6.0, color: blue),
      );
    });
  });
}
