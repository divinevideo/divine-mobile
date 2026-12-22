import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/letter_content.dart';
import '../helpers/render_look.dart';

void main() {
  group(SplitFlapTextLook, () {
    const look = DivineTextLooks.splitFlap;
    const effect = TextLayerEffect.custom('divine.splitFlap');

    /// The text after [look] has drawn it at [frame].
    LetterContent draw(String text, int frame) {
      final content = LetterContent(text);
      look.paintContent(
        effect,
        Canvas(PictureRecorder()),
        const Size(100, 40),
        fontSize: 40,
        frame: frame,
        content: content,
      );
      return content;
    }

    group('flipsFor', () {
      test('settles one letter after the other', () {
        final flips = [
          for (var i = 0; i < 6; i++) SplitFlapTextLook.flipsFor(effect, i, 6),
        ];

        expect(flips.toSet(), hasLength(6));
        expect(flips, orderedEquals([...flips]..sort()));
      });

      test('flips longer the stronger the look is', () {
        int last(double intensity) => SplitFlapTextLook.flipsFor(
          TextLayerEffect.custom('divine.splitFlap', intensity: intensity),
          5,
          6,
        );

        expect(last(1), greaterThan(last(0)));
      });
    });

    group('paintContent', () {
      test('flips through letters of the same kind', () {
        final shown = draw('A', 4).shown.whereType<String>();

        expect(shown, isNotEmpty);
        expect(shown, everyElement(matches(RegExp(r'^[A-Z]$'))));
      });

      test('starts and ends with the right letters', () {
        expect(
          draw('Hello', look.stillFrame).shown,
          [null, null, null, null, null],
        );
        // The flap that still hangs and the one falling show the letter.
        expect(draw('A', 0).shown.where((sign) => sign == null), hasLength(2));
      });

      test('draws a text it cannot take apart whole', () {
        final content = draw('', 0);

        expect(content.drawnWhole, 1);
        expect(content.shown, isEmpty);
      });

      testWidgets('shows the letters in the color of the look', (tester) async {
        for (final frame in [0, 7, look.stillFrame]) {
          final rendered = await renderLook(
            tester,
            look,
            color: const Color(0xFF00FF00),
            textColor: const Color(0xFF000000),
            frame: frame,
          );

          expect(
            rendered.count((c) => c.a > 0.9 && c.g > 0.9 && c.r < 0.1),
            greaterThan(500),
            reason: 'frame $frame',
          );
        }
      });

      testWidgets('has no flaps for letters that do not show yet', (
        tester,
      ) async {
        final all = await renderLook(tester, look);
        final some = await renderLook(tester, look, visibleLength: 2);

        expect(some.drawn.width, lessThan(all.drawn.width / 2));
      });
    });
  });
}
