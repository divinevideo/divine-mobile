import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/letter_content.dart';
import '../helpers/render_look.dart';

void main() {
  group(WordTilesTextLook, () {
    const look = DivineTextLooks.wordTiles;
    const effect = TextLayerEffect.custom('divine.wordTiles');

    group('tileAt', () {
      test('lays the first tile at once and the last in time', () {
        for (final count in [1, 13, 200]) {
          expect(look.tileAt(0, 0, count).opacity, greaterThan(0));
          final last = look.tileAt(look.stillFrame, count - 1, count);
          expect(last.above, 0, reason: '$count');
          expect(last.opacity, 1, reason: '$count');
        }
      });

      test('lays one tile after the other', () {
        expect(look.tileAt(4, 0, 5).above, 0);
        expect(look.tileAt(4, 1, 5).above, inExclusiveRange(0, 1));
        expect(look.tileAt(4, 4, 5).opacity, 0);
      });
    });

    group('opacityAt', () {
      test('fades the tiles out at the end only', () {
        expect(look.opacityAt(look.stillFrame), 1);
        expect(look.opacityAt(look.frameCount - 4), inExclusiveRange(0, 1));
        expect(look.opacityAt(look.frameCount - 1), 0);
      });
    });

    group('pointsFor', () {
      test('gives a letter the same points in both cases', () {
        expect(WordTilesTextLook.pointsFor('E'), 1);
        expect(WordTilesTextLook.pointsFor('e'), 1);
        expect(WordTilesTextLook.pointsFor('q'), greaterThan(1));
        expect(
          WordTilesTextLook.pointsFor('Q'),
          WordTilesTextLook.pointsFor('q'),
        );
      });
    });

    group('tilesFor', () {
      /// A letter [width] wide at [left].
      TextLayerEffectLetter letter(int index, double left, double width) =>
          TextLayerEffectLetter(
            index: index,
            text: 'a',
            rect: Rect.fromLTWH(left, 0, width, 40),
            baseline: 30,
          );

      test('makes the tiles of a word the same size, whatever the letter', () {
        final tiles = WordTilesTextLook.tilesFor([
          letter(0, 0, 10),
          letter(1, 10, 30),
          // After a space.
          letter(2, 60, 15),
        ], 30);

        expect(tiles[0]!.size, tiles[1]!.size);
        expect(tiles[0]!.right, lessThan(tiles[1]!.left));
        expect(tiles[2]!.width, lessThan(tiles[1]!.width));
        expect(tiles[2]!.center.dx, 67.5);
      });

      test('ignores whitespace pieces and keeps tile widths positive', () {
        final tiles = WordTilesTextLook.tilesFor([
          letter(0, 0, 10),
          const TextLayerEffectLetter(
            index: 1,
            text: ' ',
            rect: Rect.fromLTWH(10, 0, 10, 40),
            baseline: 30,
          ),
          letter(2, 20, 30),
          // Overlapping right edge where an earlier glyph extends further.
          letter(3, 80, 20),
          letter(4, 85, 5),
          // Standalone ultra-narrow punctuation.
          letter(5, 130, 0.5),
        ], 30);

        expect(tiles.containsKey(1), isFalse);
        expect(tiles[0]!.width, lessThan(tiles[2]!.width));
        expect(tiles[3]!.width, greaterThan(0));
        expect(tiles[4]!.width, greaterThan(0));
        expect(tiles[5]!.width, greaterThan(0));
      });
    });

    group('paintContent', () {
      testWidgets('writes dark on light wood and light on dark', (
        tester,
      ) async {
        Future<RenderedLook> on(Color wood) => renderLook(
          tester,
          look,
          color: wood,
          textColor: const Color(0xFF00FF00),
        );
        int dark(RenderedLook look) =>
            look.count((color) => color.a > 0.9 && brightness(color) < 0.25);
        int light(RenderedLook look) =>
            look.count((color) => color.a > 0.9 && color.g > 0.8);

        expect(dark(await on(WordTilesTextLook.wood)), greaterThan(300));
        expect(light(await on(const Color(0xFF3A1A6A))), greaterThan(300));
      });

      testWidgets('gives a tile its size before the whole word is typed', (
        tester,
      ) async {
        // The test font makes every letter as wide as the next, but draws an
        // Arabic word whole, so the letter before it shares a wider tile.
        const text = 'aسلام';
        final all = await renderLook(tester, look, text: text);
        final first = await renderLook(
          tester,
          look,
          text: text,
          visibleLength: 1,
        );

        expect(first.drawn.left, closeTo(all.drawn.left, 2));
        expect(first.drawn.width, closeTo(all.drawn.width / 2, 6));
      });

      test('writes a text it cannot take apart on one board', () {
        final content = LetterContent('');

        look.paintContent(
          effect,
          Canvas(PictureRecorder()),
          content.bounds.size,
          fontSize: 30,
          frame: 0,
          content: content,
        );

        expect(content.drawnWhole, 1);
      });
    });
  });
}
