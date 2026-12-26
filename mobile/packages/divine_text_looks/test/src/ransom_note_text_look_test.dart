import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/letter_content.dart';
import '../helpers/render_look.dart';

void main() {
  group(RansomNoteTextLook, () {
    const look = DivineTextLooks.ransomNote;
    const effect = TextLayerEffect.custom('divine.ransomNote', intensity: 1);

    group('scrapAt', () {
      test('never cuts two neighbours out of the same page', () {
        final scraps = [
          for (var i = 0; i < 60; i++) RansomNoteTextLook.scrapAt(i),
        ];

        expect(scraps.toSet(), hasLength(7));
        for (var i = 1; i < scraps.length; i++) {
          expect(scraps[i], isNot(scraps[i - 1]), reason: 'letter $i');
        }
      });
    });

    group('poseAt', () {
      test('sticks every letter on its own way, nudged each frame', () {
        final poses = [
          for (var i = 0; i < 8; i++) look.poseAt(effect, 40, 0, i),
        ];

        expect({for (final pose in poses) pose.angle}, hasLength(8));
        for (final pose in poses) {
          expect(
            pose.angle.abs(),
            lessThanOrEqualTo(RansomNoteTextLook.tilt(effect)),
          );
          expect(
            pose.drop.abs(),
            lessThanOrEqualTo(RansomNoteTextLook.drift(effect, 40)),
          );
        }
        expect(
          look.poseAt(effect, 40, 1, 0).angle,
          isNot(closeTo(poses.first.angle, 0.0001)),
        );
      });
    });

    group('paintContent', () {
      testWidgets('looks the same for any text color', (tester) async {
        final white = await renderLook(tester, look);
        final black = await renderLook(
          tester,
          look,
          textColor: const Color(0xFF000000),
        );

        final scraps = white.count((color) => color.a > 0.9);
        expect(scraps, greaterThan(3000));
        // The edges of the letters are smoothed by how bright the text is.
        expect(black.differenceTo(white), lessThan(scraps * 0.1));
      });

      testWidgets('has no scraps for letters that do not show yet', (
        tester,
      ) async {
        final all = await renderLook(tester, look);
        final some = await renderLook(tester, look, visibleLength: 2);

        expect(some.drawn.width, lessThan(all.drawn.width / 2));
      });

      test('sticks a text it cannot take apart on in one piece', () {
        final content = LetterContent('');
        look.paintContent(
          effect,
          Canvas(PictureRecorder()),
          const Size(100, 40),
          fontSize: 40,
          frame: 0,
          content: content,
        );

        expect(content.drawnWhole, 1);
      });
    });
  });
}
