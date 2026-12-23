import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(BricksTextLook, () {
    const look = DivineTextLooks.bricks;

    group('brickAt', () {
      test('has every brick in its place at the ends of the loop', () {
        for (var index = 0; index < 50; index++) {
          for (final frame in [0, look.frameCount - 1]) {
            expect(
              look.brickAt(frame, index, index / 50),
              (above: 0, opacity: 1),
            );
          }
        }
      });

      test('drops down and comes back from above', () {
        final way = [
          for (var frame = 0; frame < look.frameCount; frame++)
            ?look.brickAt(frame, 3, 0.8)?.above,
        ];

        expect(way.any((above) => above < 0), isTrue);
        expect(way.any((above) => above > 0), isTrue);
        expect(
          way.indexWhere((above) => above < 0),
          lessThan(way.indexWhere((above) => above > 0)),
        );
      });

      test('builds the text up from the bottom', () {
        int back(double height) => [
          for (var frame = 0; frame < look.frameCount; frame++) frame,
        ].lastWhere((frame) => look.brickAt(frame, 7, height)?.above != 0);

        expect(back(0), lessThan(back(1) - 10));
      });
    });

    group('shadowAt', () {
      test('goes and comes back with the wall', () {
        final shadow = [
          for (var i = 0; i < look.frameCount; i++) look.shadowAt(i),
        ];

        expect(shadow, everyElement(inInclusiveRange(0, 1)));
        expect(shadow.first, 1);
        expect(shadow.last, 1);
        expect(shadow[24], lessThan(0.3));
      });
    });

    group('paintContent', () {
      testWidgets('keeps the shadow of the text', (tester) async {
        Future<int> shadow(int frame) async {
          final rendered = await renderLook(
            tester,
            look,
            frame: frame,
            shadows: const [
              Shadow(color: Color(0xFFFF00FF), offset: Offset(0, 20)),
            ],
          );
          return rendered.count((c) => c.a > 0.8 && c.r > 0.9 && c.b > 0.9);
        }

        expect(await shadow(0), greaterThan(500));
        expect(await shadow(24), 0);
      });

      testWidgets('builds the letters from bricks in many colors', (
        tester,
      ) async {
        final rendered = await renderLook(tester, look, frame: 0);

        bool red(Color c) => c.a > 0.9 && c.r > 0.8 && c.g < 0.3;
        bool blue(Color c) => c.a > 0.9 && c.b > 0.7 && c.r < 0.3;
        bool yellow(Color c) => c.a > 0.9 && c.r > 0.9 && c.g > 0.7;
        for (final color in [red, blue, yellow]) {
          expect(rendered.count(color), greaterThan(100));
        }
      });

      testWidgets('takes the wall apart and puts it together again', (
        tester,
      ) async {
        Future<RenderedLook> at(int frame) =>
            renderLook(tester, look, frame: frame);
        int filled(RenderedLook look) => look.count((c) => c.a > 0.5);
        final whole = await at(0);

        expect(filled(await at(24)), lessThan(filled(whole) * 0.3));
        expect((await at(59)).differenceTo(whole), 0);
      });
    });
  });
}
