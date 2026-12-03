import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/emoji_picture.dart';

void main() {
  group('emojiPictureOf', () {
    // The test font draws every glyph as a filled square, which is enough to
    // check where the picture puts what the emoji draws.
    Future<(int, int, ByteData)> decode(String base64) async {
      final codec = await ui.instantiateImageCodec(base64Decode(base64));
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final pixels = await image.toByteData();
      final size = (image.width, image.height, pixels!);
      image.dispose();
      codec.dispose();
      return size;
    }

    testWidgets('draws the emoji centred, filling the square inside its edge', (
      tester,
    ) async {
      final (width, height, pixels) = (await tester.runAsync(() async {
        final picture = await emojiPictureOf('😂');
        return decode(picture!);
      }))!;

      expect((width, height), equals((emojiPictureSize, emojiPictureSize)));
      var left = width;
      var top = height;
      var right = -1;
      var bottom = -1;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          if (pixels.getUint8((y * width + x) * 4 + 3) < 128) continue;
          left = min(left, x);
          right = max(right, x);
          top = min(top, y);
          bottom = max(bottom, y);
        }
      }
      expect(right, greaterThan(left));
      final drawnWidth = right - left + 1;
      final drawnHeight = bottom - top + 1;
      expect(max(drawnWidth, drawnHeight), inInclusiveRange(118, 121));
      expect(left + right, closeTo(emojiPictureSize - 1, 2));
      expect(top + bottom, closeTo(emojiPictureSize - 1, 2));
      expect(pixels.getUint8(3), isZero);
    });

    testWidgets('returns null when there is no emoji to draw', (tester) async {
      final picture = await tester.runAsync(() => emojiPictureOf(''));

      expect(picture, isNull);
    });
  });
}
