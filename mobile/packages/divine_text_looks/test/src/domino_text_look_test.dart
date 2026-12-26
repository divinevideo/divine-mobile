import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_look.dart';

void main() {
  group(DominoTextLook, () {
    const look = DivineTextLooks.domino;

    group('fallenAt', () {
      test('has every letter stand at the ends of the loop', () {
        for (final count in [1, 4, 40]) {
          for (final index in [0, count - 1]) {
            expect(look.fallenAt(0, index, count), 0);
            expect(
              look.fallenAt(look.frameCount - 1, index, count),
              closeTo(0, 0.001),
            );
            expect(look.fallenAt(37, index, count), 1);
          }
        }
      });

      test('starts with the first letter and stands up from the last', () {
        expect(look.fallenAt(14, 0, 4), greaterThan(look.fallenAt(14, 1, 4)));
        expect(look.fallenAt(43, 0, 4), greaterThan(look.fallenAt(43, 3, 4)));
      });
    });

    group('paintContent', () {
      /// How far the text leans over its right end once it has fallen, minus
      /// how far it leans over its left end.
      Future<double> lean(WidgetTester tester, String text) async {
        final standing = await renderLook(tester, look, text: text, frame: 0);
        final fallen = await renderLook(tester, look, text: text, frame: 37);
        return (fallen.drawn.right - standing.drawn.right) -
            (standing.drawn.left - fallen.drawn.left);
      }

      testWidgets('falls the way the text runs', (tester) async {
        expect(await lean(tester, 'HHH'), greaterThan(3));
        expect(await lean(tester, 'שלום'), lessThan(-3));
      });
    });
  });
}
