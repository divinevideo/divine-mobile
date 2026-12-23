import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(SynthwaveTextLook, () {
    const look = DivineTextLooks.synthwave;

    group('stripeAt', () {
      test('sinks and hands over to the next stripe at the end', () {
        expect(look.stripeAt(0, 0), 0);
        expect(look.stripeAt(0, 15), greaterThan(0));
        final step = look.stripeAt(0, 1) - look.stripeAt(0, 0);
        expect(
          look.stripeAt(0, look.frameCount - 1) + step,
          closeTo(look.stripeAt(1, 0), 0.001),
        );
      });
    });

    group('outlineFor', () {
      test("keeps the user's own outline", () {
        const own = Color(0xFF0000FF);
        ({double width, Color color}) outline(double width) => look.outlineFor(
          const TextLayerEffect.custom('divine.synthwave'),
          100,
          width: width,
          color: own,
        );

        expect(outline(6), (width: 6.0, color: own));
        expect(outline(0).color, isNot(own));
      });
    });

    group('paintContent', () {
      testWidgets('cuts dark stripes into the lower half alone', (
        tester,
      ) async {
        final rendered = await renderLook(tester, look);
        final room = rendered.reserved;
        bool dark(Color c) => c.a > 0.9 && brightness(c) < 0.4;

        expect(
          rendered.count(
            dark,
            within: Rect.fromPoints(
              room.topLeft,
              room.centerRight - const Offset(0, 4),
            ),
          ),
          0,
        );
        expect(
          rendered.count(
            dark,
            within: Rect.fromPoints(room.centerLeft, room.bottomRight),
          ),
          greaterThan(300),
        );
      });
    });
  });
}
