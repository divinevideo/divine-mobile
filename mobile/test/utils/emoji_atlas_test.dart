import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/emoji_atlas.dart';

void main() {
  group('emojiAtlasEmoji', () {
    test('fills the atlas, each emoji once', () {
      expect(emojiAtlasEmoji, hasLength(emojiAtlasSide * emojiAtlasSide));
      expect(emojiAtlasEmoji.toSet(), hasLength(emojiAtlasEmoji.length));
    });
  });

  group('drawEmojiAtlas', () {
    // The test font draws every emoji as a box, which is enough to see that
    // each lies in its cell.
    testWidgets('draws every emoji into its cell, with the table below them', (
      tester,
    ) async {
      final (width, height, pixels) = (await tester.runAsync(() async {
        final atlas = await drawEmojiAtlas();
        final bytes = await atlas.toByteData();
        final size = (atlas.width, atlas.height, bytes!);
        atlas.dispose();
        return size;
      }))!;
      const side = emojiAtlasSide * emojiAtlasGlyph;
      int alphaAt(int x, int y) => pixels.getUint8((y * width + x) * 4 + 3);

      expect((width, height), (side, side + emojiAtlasShades));
      for (var index = 0; index < emojiAtlasEmoji.length; index++) {
        final left = index % emojiAtlasSide * emojiAtlasGlyph;
        final top = index ~/ emojiAtlasSide * emojiAtlasGlyph;
        var drawn = 0;
        for (var y = top; y < top + emojiAtlasGlyph; y++) {
          for (var x = left; x < left + emojiAtlasGlyph; x++) {
            if (alphaAt(x, y) == 0) continue;
            drawn++;
            // None reaches the edge, where it could show in the next cell.
            expect(x, isNot(left), reason: emojiAtlasEmoji[index]);
          }
        }
        expect(drawn, greaterThan(400), reason: emojiAtlasEmoji[index]);
      }
      expect(alphaAt(0, side), 255);
      expect(alphaAt(emojiAtlasShades * emojiAtlasShades - 1, height - 1), 255);
      expect(alphaAt(emojiAtlasShades * emojiAtlasShades, height - 1), 0);
    });
  });

  group('emojiColoursOf', () {
    test('takes the colour of an emoji from what it covers, not the empty '
        'rest of its cell', () {
      const width = emojiAtlasSide * emojiAtlasGlyph;
      final pixels = Uint8List(width * width * 4);
      // The top half of the second emoji's cell, in orange.
      for (var y = 0; y < emojiAtlasGlyph ~/ 2; y++) {
        for (var x = emojiAtlasGlyph; x < 2 * emojiAtlasGlyph; x++) {
          pixels.setAll((y * width + x) * 4, const [255, 102, 0, 255]);
        }
      }

      final colours = emojiColoursOf(pixels);

      expect(colours, hasLength(emojiAtlasSide * emojiAtlasSide));
      expect(colours[1].red, 1);
      expect(colours[1].green, closeTo(0.4, 1e-9));
      expect(colours[1].blue, 0);
      expect(colours[1].cover, 0.5);
      expect(colours[0].cover, 0);
    });
  });

  group('closestEmoji', () {
    const red = (red: 1.0, green: 0.0, blue: 0.0, cover: 1.0);
    const orange = (red: 1.0, green: 0.5, blue: 0.0, cover: 1.0);
    const blue = (red: 0.0, green: 0.0, blue: 1.0, cover: 1.0);
    const black = (red: 0.0, green: 0.0, blue: 0.0, cover: 1.0);

    test('names the three closest, the closest first', () {
      expect(closestEmoji(1, 0.1, 0, const [blue, black, orange, red]), [
        3,
        2,
        1,
      ]);
    });

    test('leaves out an emoji that hardly covers its cell, and prefers the '
        'fuller of two alike', () {
      const thin = (red: 1.0, green: 0.0, blue: 0.0, cover: 0.2);
      const half = (red: 1.0, green: 0.0, blue: 0.0, cover: 0.5);

      expect(closestEmoji(1, 0, 0, const [thin, half, red, blue]), [2, 1, 3]);
    });
  });

  group('emojiTableOf', () {
    test('goes through red along a row, then blue, then green down', () {
      const colours = [
        (red: 0.0, green: 0.0, blue: 0.0, cover: 1.0),
        (red: 1.0, green: 0.0, blue: 0.0, cover: 1.0),
        (red: 0.0, green: 0.0, blue: 1.0, cover: 1.0),
        (red: 0.0, green: 1.0, blue: 0.0, cover: 1.0),
      ];
      const shades = emojiAtlasShades;

      final table = emojiTableOf(colours);

      expect(table, hasLength(shades * shades * shades));
      expect(table[0].first, 0);
      expect(table[shades - 1].first, 1);
      expect(table[(shades - 1) * shades].first, 2);
      expect(table[(shades - 1) * shades * shades].first, 3);
    });
  });
}
