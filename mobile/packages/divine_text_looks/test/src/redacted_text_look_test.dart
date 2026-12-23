import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/letter_content.dart';
import '../helpers/render_look.dart';

void main() {
  group(RedactedTextLook, () {
    const look = DivineTextLooks.redacted;
    TextLayerEffect effect(double intensity) =>
        TextLayerEffect.custom('divine.redacted', intensity: intensity);
    const green = Color(0xFF00FF00);
    bool isBar(Color c) => c.a > 0.9 && c.g > 0.9 && c.r < 0.1;

    group('barAt', () {
      test('slides over the word and off again on the other side', () {
        expect(look.barAt(0, 0, 3), (from: 0.0, to: 0.0));
        expect(look.barAt(look.stillFrame, 0, 3).to, inExclusiveRange(0, 1));
        expect(look.barAt(34, 0, 3), (from: 0.0, to: 1.0));
        final leaving = look.barAt(44, 0, 3);
        expect(leaving.from, inExclusiveRange(0, 1));
        expect(leaving.to, 1);
        expect(look.barAt(look.frameCount - 1, 2, 3), (from: 1.0, to: 1.0));
      });

      test('has the bars start one after the other', () {
        final bars = [
          for (var i = 0; i < 3; i++) look.barAt(look.stillFrame, i, 3).to,
        ];

        expect(bars[0], greaterThan(bars[1]));
        expect(bars[1], greaterThan(bars[2]));
      });
    });

    group('covered', () {
      test('covers more words the stronger it is, one at least', () {
        expect(RedactedTextLook.covered(effect(1), 6), [0, 1, 2, 3, 4, 5]);
        expect(RedactedTextLook.covered(effect(0), 6), hasLength(3));
        expect(RedactedTextLook.covered(effect(0), 1), [0]);
        expect(RedactedTextLook.covered(effect(1), 0), isEmpty);
      });
    });

    group('paintContent', () {
      testWidgets('leaves a gap between two words', (tester) async {
        final rendered = await renderLook(
          tester,
          look,
          text: 'aa bb',
          color: green,
          frame: 34,
        );
        final middle = rendered.reserved.center;

        expect(rendered.count(isBar), greaterThan(1000));
        expect(isBar(rendered.colorAt(middle.dx.round(), 50)), isFalse);
      });

      testWidgets('comes from the side the text starts on', (tester) async {
        Future<double> middle(String text) async {
          final rendered = await renderLook(
            tester,
            look,
            text: text,
            color: green,
          );
          final room = rendered.reserved;
          final left = rendered.count(
            isBar,
            within: Rect.fromPoints(room.topLeft, room.bottomCenter),
          );
          return left / rendered.count(isBar);
        }

        expect(await middle('aaaa'), greaterThan(0.8));
        expect(await middle('שלום'), lessThan(0.2));
      });

      test('covers the lines of a text that cannot be taken apart', () async {
        final recorder = PictureRecorder();
        final content = LetterContent('');
        expect(content.letters, isEmpty);

        look.paintContent(
          effect(1),
          Canvas(recorder),
          const Size(100, 40),
          fontSize: 40,
          frame: 34,
          content: content,
        );

        final picture = recorder.endRecording();
        addTearDown(picture.dispose);
        final image = await picture.toImage(100, 40);
        addTearDown(image.dispose);
        final bytes = await image.toByteData();
        // How strongly the middle of the line is covered.
        expect(bytes!.getUint8((20 * 100 + 50) * 4 + 3), 255);
      });
    });
  });
}
