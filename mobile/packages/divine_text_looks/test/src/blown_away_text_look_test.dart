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
    });
  });
}
