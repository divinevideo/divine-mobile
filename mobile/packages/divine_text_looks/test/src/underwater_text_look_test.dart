import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(UnderwaterTextLook, () {
    const look = DivineTextLooks.underwater;
    const effect = TextLayerEffect.custom('divine.underwater', intensity: 1);

    group('offsetAt', () {
      test('closes its loop without a jump', () {
        for (final y in [0.0, 13.0, 57.5]) {
          double at(int frame) => look.offsetAt(effect, 40, frame, y);
          expectClosedLoop(
            look.frameCount,
            (from, to) => (at(to) - at(from)).abs(),
          );
        }
      });

      test('sways to both sides, no further than its amplitude', () {
        final offsets = [
          for (var y = 0.0; y < 40; y++) look.offsetAt(effect, 40, 0, y),
        ];

        expect(offsets.any((offset) => offset > 1), isTrue);
        expect(offsets.any((offset) => offset < -1), isTrue);
        for (final offset in offsets) {
          expect(
            offset.abs(),
            lessThanOrEqualTo(UnderwaterTextLook.amplitude(effect, 40)),
          );
        }
      });
    });

    testWidgets('lets bubbles rise', (tester) async {
      // The letters stay grey, so whatever is white is a bubble.
      Future<Rect> bubbles(int frame) async {
        final rendered = await renderLook(
          tester,
          look,
          color: const Color(0xFF000000),
          frame: frame,
        );
        Rect? box;
        for (var y = 0; y < rendered.image.height; y++) {
          for (var x = 0; x < rendered.image.width; x++) {
            final color = rendered.colorAt(x, y);
            if (color.a < 0.3 || color.r < 0.87) continue;
            final pixel = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
            box = box?.expandToInclude(pixel) ?? pixel;
          }
        }
        return box ?? Rect.zero;
      }

      final boxes = [
        for (final frame in [0, 15, 30, 45]) await bubbles(frame),
      ];
      expect(boxes, everyElement(isNot(Rect.zero)));
      expect(boxes.toSet(), hasLength(4));
    });
  });
}
