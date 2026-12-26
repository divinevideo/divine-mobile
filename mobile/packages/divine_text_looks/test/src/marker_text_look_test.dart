import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(MarkerTextLook, () {
    const look = DivineTextLooks.marker;
    const yellow = Color(0xFFFFF140);

    bool isYellow(Color color) =>
        color.a > 0.9 && color.r > 0.9 && color.b < 0.4;
    bool isDark(Color color) => color.a > 0.9 && color.r < 0.2;

    group('markedAt', () {
      test('marks one line after the other', () {
        expect(look.markedAt(0, line: 0, count: 2), 0);
        expect(look.markedAt(9, line: 0, count: 2), 1);
        expect(look.markedAt(9, line: 1, count: 2), 0);
        expect(look.markedAt(look.stillFrame, line: 1, count: 2), 1);
      });
    });

    group('opacityAt', () {
      test('fades the stroke at the end of the loop only', () {
        expect(look.opacityAt(look.stillFrame), 1);
        expect(
          look.opacityAt(look.frameCount - 1),
          inExclusiveRange(0, 0.3),
        );
      });
    });

    testWidgets('runs over the text', (tester) async {
      Future<int> marked(int frame) async => (await renderLook(
        tester,
        look,
        color: yellow,
        frame: frame,
        text: 'a b',
      )).count(isYellow);

      final none = await marked(0);
      final some = await marked(5);
      final all = await marked(look.stillFrame);
      expect(none, 0);
      expect(some, greaterThan(50));
      expect(all, greaterThan(some + 50));
    });

    testWidgets('keeps the letters readable on a light and a dark marker', (
      tester,
    ) async {
      final light = await renderLook(tester, look, color: yellow, text: 'a b');
      final dark = await renderLook(
        tester,
        look,
        color: const Color(0xFF000080),
        text: 'a b',
      );

      expect(light.count(isDark), greaterThan(500));
      expect(
        dark.count((color) => color.a > 0.9 && color.r > 0.9),
        greaterThan(500),
      );
    });
  });
}
