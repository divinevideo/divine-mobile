import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(ShatterTextLook, () {
    const look = DivineTextLooks.shatter;
    const effect = TextLayerEffect.custom('divine.shatter');

    group('apartAt', () {
      test('bursts, hangs in the air and comes back together', () {
        final apart = [
          for (var i = 0; i < look.frameCount; i++) look.apartAt(i),
        ];

        expect(apart.first, 0);
        expect(apart[look.stillFrame], greaterThan(0));
        expect(apart[30], 1);
        expect(apart.last, 0);
        // It bursts faster than it comes back.
        expect(
          apart.take(30).where((a) => a > 0 && a < 0.8).length,
          lessThan(apart.skip(30).where((a) => a > 0 && a < 0.8).length),
        );
      });
    });

    group('flight', () {
      test('goes further the stronger the look is', () {
        const strong = TextLayerEffect.custom('divine.shatter', intensity: 1);

        expect(
          ShatterTextLook.flight(strong, 40),
          greaterThan(ShatterTextLook.flight(effect, 40)),
        );
      });
    });

    group('paintContent', () {
      bool isInk(Color color) => color.a > 0.5;

      testWidgets('spreads the shards around the text', (tester) async {
        final whole = await renderLook(tester, look, frame: 0);
        final apart = await renderLook(tester, look, frame: 30);

        expect(apart.drawn.height, greaterThan(whole.drawn.height + 10));
      });

      testWidgets('breaks the letters without losing any of them', (
        tester,
      ) async {
        final whole = await renderLook(tester, look, frame: 0);
        final almost = await renderLook(tester, look, frame: 47);

        expect(almost.differenceTo(whole), greaterThan(0));
        expect(
          almost.count(isInk),
          closeTo(whole.count(isInk), whole.count(isInk) * 0.05),
        );
      });
    });
  });
}
