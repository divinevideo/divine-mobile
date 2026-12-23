import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(BlownAwayTextLook, () {
    const look = DivineTextLooks.blownAway;

    group('goneAt', () {
      test('blows the text away and gathers it again', () {
        expect(look.goneAt(0), 0);
        expect(look.goneAt(19), closeTo(0.5, 0.01));
        expect(look.goneAt(31), 1);
        expect(look.goneAt(45), inExclusiveRange(0, 0.6));
        expect(look.goneAt(look.frameCount - 1), 0);
      });
    });

    group('flownAt', () {
      test('takes the right end first and leaves nothing behind', () {
        for (var index = 0; index < 50; index++) {
          expect(look.flownAt(0, index / 50, index), 0);
          expect(look.flownAt(1, index / 50, index), 1);
          expect(
            look.flownAt(0.4, 1, index),
            greaterThan(look.flownAt(0.4, 0, index)),
          );
        }
      });
    });

    group('paintContent', () {
      /// The drawn text on the left and on the right half of the room.
      Future<(int, int)> text(WidgetTester tester, int frame) async {
        final rendered = await renderLook(tester, look, frame: frame);
        final room = rendered.reserved;
        bool shows(Color color) => color.a > 0.9;
        return (
          rendered.count(
            shows,
            within: Rect.fromPoints(room.topLeft, room.bottomCenter),
          ),
          rendered.count(
            shows,
            within: Rect.fromPoints(room.topCenter, room.bottomRight),
          ),
        );
      }

      testWidgets('carries the text off from its right end', (tester) async {
        final whole = await text(tester, 0);
        final blown = await text(tester, 16);

        expect(blown.$1, greaterThan(whole.$1 * 0.8));
        expect(blown.$2, lessThan(whole.$2 * 0.6));
        expect(await text(tester, 31), (0, 0));
      });

      testWidgets('blows the grains out to the right', (tester) async {
        final whole = await renderLook(tester, look, frame: 0);
        final blown = await renderLook(tester, look, frame: 18);

        expect(blown.drawn.right, greaterThan(whole.drawn.right + 10));
        expect(blown.drawn.left, closeTo(whole.drawn.left, 2));
      });

      testWidgets('crumbles into fine grains', (tester) async {
        final rendered = await renderLook(tester, look, frame: 16);
        final room = rendered.reserved;
        // Every grain that has come loose adds edges, so finer ones add more.
        var edges = 0;
        for (var y = room.top.round(); y < room.bottom; y++) {
          for (var x = room.center.dx.round(); x < room.right; x++) {
            final here = rendered.colorAt(x, y).a > 0.4;
            if (here != rendered.colorAt(x + 1, y).a > 0.4) edges++;
          }
        }

        // About 2500, and 1800 once the grains are a third larger.
        expect(edges, greaterThan(2150));
      });

      testWidgets('keeps the text shadow when the wind starts', (tester) async {
        // App max shadow scaled to fontSize 40 (offset 4, blur 10 at 24).
        const shadows = [
          Shadow(
            color: Color(0xFFFF0000),
            offset: Offset(0, 7),
            blurRadius: 17,
          ),
        ];
        final whole = await renderLook(
          tester,
          look,
          frame: 0,
          shadows: shadows,
        );
        final starting = await renderLook(
          tester,
          look,
          frame: 11,
          shadows: shadows,
        );

        // At frame 11 the right end is in `inSquares` but has barely moved;
        // its shadow below the glyphs must not be cut off at 0.2 * fontSize.
        final rightBelow = Rect.fromLTRB(
          whole.reserved.left + whole.reserved.width * 0.65,
          whole.drawn.bottom - 16,
          whole.drawn.right,
          whole.drawn.bottom,
        );
        bool isShadow(Color c) => c.a > 0.05 && c.r > 0.5 && c.g < 0.2;
        final before = whole.count(isShadow, within: rightBelow);
        final after = starting.count(isShadow, within: rightBelow);

        expect(before, greaterThan(50));
        expect(after, greaterThan(before * 0.5));
      });
    });
  });
}
