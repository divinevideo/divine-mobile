import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/letter_content.dart';
import '../helpers/render_look.dart';

void main() {
  group(ScrambleTextLook, () {
    const look = DivineTextLooks.scramble;
    const green = Color(0xFF00FF00);

    /// What stands in for each letter of [text] at [frame]; `null` for a
    /// letter that shows itself.
    List<String?> standIns(String text, int frame) {
      final content = LetterContent(text);
      look.paintContent(
        const TextLayerEffect.custom('divine.scramble'),
        Canvas(PictureRecorder()),
        const Size(100, 40),
        fontSize: 40,
        frame: frame,
        content: content,
      );
      return content.shown;
    }

    group('settlesAt', () {
      test(
        'locks the letters in one after the other, all in the same time',
        () {
          for (final count in [1, 2, 7, 40]) {
            final frames = [
              for (var index = 0; index < count; index++)
                ScrambleTextLook.settlesAt(index, count),
            ];
            expect(frames, orderedEquals([...frames]..sort()));
            expect(frames.last, ScrambleTextLook.settlesAt(0, 1));
            expect(frames.last, lessThan(look.stillFrame));
          }
        },
      );
    });

    group('paintContent', () {
      test('swaps letters for others of their kind', () {
        for (var frame = 0; frame < 4; frame++) {
          final shown = standIns('Ab1!', frame);

          expect(shown[0], matches(RegExp(r'^[A-Z]$')));
          expect(shown[1], matches(RegExp(r'^[a-z]$')));
          expect(shown[2], matches(RegExp(r'^[0-9]$')));
          expect(shown[3], isNull);
        }
      });

      test('swaps letters of another script among themselves', () {
        for (var frame = 0; frame < 4; frame++) {
          expect(standIns('日本語', frame), everyElement(isIn(['日', '本', '語'])));
        }
      });

      test('leaves punctuation and emoji where they are', () {
        for (var frame = 0; frame < 4; frame++) {
          final shown = standIns('ü!🔥é', frame);

          expect(shown[0], isIn(['ü', 'é']));
          expect(shown[1], isNull);
          expect(shown[2], isNull);
          expect(shown[3], isIn(['ü', 'é']));
        }
      });

      test('shows the text once every letter has locked in', () {
        final shown = standIns('Hello', look.stillFrame);

        expect(shown, hasLength(5));
        expect(shown, everyElement(isNull));
      });

      test('draws every letter once at any frame', () {
        for (var frame = 0; frame < look.frameCount; frame++) {
          expect(standIns('Hello', frame), hasLength(5));
        }
      });

      test('draws a text it cannot take apart as it is', () {
        final content = LetterContent('');
        look.paintContent(
          const TextLayerEffect.custom('divine.scramble'),
          Canvas(PictureRecorder()),
          const Size(100, 40),
          fontSize: 40,
          frame: 0,
          content: content,
        );

        expect(content.drawnWhole, 1);
      });
    });

    group('color', () {
      /// How many pixels show the look's color at [frame] and [intensity].
      Future<int> colored(
        WidgetTester tester, {
        required int frame,
        double intensity = 0.5,
        Color textColor = const Color(0xFFFFFFFF),
      }) async {
        final rendered = await renderLook(
          tester,
          look,
          color: green,
          textColor: textColor,
          intensity: intensity,
          frame: frame,
        );
        return rendered.count(
          (color) => color.a > 0.9 && color.g > 0.9 && color.r < 0.1,
        );
      }

      testWidgets('shows on light and on dark text', (tester) async {
        for (final textColor in const [Color(0xFFFFFFFF), Color(0xFF000000)]) {
          for (final frame in [0, look.stillFrame]) {
            expect(
              await colored(tester, frame: frame, textColor: textColor),
              greaterThan(500),
              reason: '$textColor at $frame',
            );
          }
        }
      });

      testWidgets('stays longer the stronger the look is', (tester) async {
        const last = 47;

        expect(await colored(tester, frame: last, intensity: 0), 0);
        expect(
          await colored(tester, frame: look.stillFrame + 2, intensity: 0),
          0,
        );
        expect(await colored(tester, frame: last), 0);
        expect(
          await colored(tester, frame: last, intensity: 1),
          greaterThan(500),
        );
      });
    });
  });
}
