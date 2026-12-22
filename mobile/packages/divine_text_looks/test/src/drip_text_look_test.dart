import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(DripTextLook, () {
    const look = DivineTextLooks.drip;

    /// How much [look] draws below the letter at [frame].
    Future<int> below(
      WidgetTester tester, {
      int frame = 0,
      double intensity = 1,
    }) async {
      final effect = TextLayerEffect.custom(look.id, intensity: intensity);
      final rendered = await renderLook(
        tester,
        look,
        frame: frame,
        intensity: intensity,
      );
      final foot = rendered.reserved.bottom - look.reachFor(effect, 40).dy;
      return rendered.count(
        (color) => color.a > 0.5,
        within: Rect.fromLTRB(
          rendered.reserved.left,
          foot + 2,
          rendered.reserved.right,
          rendered.reserved.bottom,
        ),
      );
    }

    testWidgets('runs down below the letters, further at a higher strength', (
      tester,
    ) async {
      final short = await below(tester, intensity: 0);
      final long = await below(tester);

      expect(short, greaterThan(20));
      expect(long, greaterThan(short + 20));
    });

    testWidgets('lets drops fall', (tester) async {
      final frames = [
        for (var frame = 0; frame < look.frameCount; frame += 6)
          (await renderLook(tester, look, frame: frame)).drawn.bottom,
      ];

      expect(frames.toSet().length, greaterThan(2));
    });
  });
}
