import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  group(WaveTextLook, () {
    const look = DivineTextLooks.wave;
    const effect = TextLayerEffect.custom('divine.wave');
    const fontSize = 40.0;

    /// The strips [look] draws on a canvas of [size]: where each is cut, and
    /// how far down it moves the text at `x`, which is `dy + slope * x`.
    ({List<({Rect clip, double dy, double slope})> strips, int drawn}) paint(
      Size size,
    ) {
      final canvas = TestRecordingCanvas();
      var drawn = 0;
      look.paint(
        effect,
        canvas,
        size,
        fontSize: fontSize,
        frame: 0,
        paintText: (_) => drawn++,
      );
      final strips = <({Rect clip, double dy, double slope})>[];
      var clip = Rect.zero;
      var dy = 0.0;
      var slope = 0.0;
      for (final call in canvas.invocations) {
        final arguments = call.invocation.positionalArguments;
        switch (call.invocation.memberName) {
          case #clipRect:
            clip = arguments[0] as Rect;
            dy = 0;
            slope = 0;
          case #translate:
            dy += arguments[1] as double;
          case #skew:
            slope = arguments[1] as double;
          case #drawPicture:
            strips.add((clip: clip, dy: dy, slope: slope));
        }
      }
      return (strips: strips, drawn: drawn);
    }

    test('loops for two seconds at 30 frames a second', () {
      expect(look.frameRate, 30);
      expect(look.frameCount, 60);
      expect(look.paintsText, isTrue);
    });

    group('offsetAt', () {
      test('closes its loop without a jump', () {
        for (final x in [0.0, 13.0, 57.5]) {
          expect(
            look.offsetAt(effect, fontSize, 60, x),
            closeTo(look.offsetAt(effect, fontSize, 0, x), 1e-9),
          );
        }
      });

      test('runs the wave along over the loop', () {
        expect(
          look.offsetAt(effect, fontSize, 15, 10),
          isNot(closeTo(look.offsetAt(effect, fontSize, 0, 10), 1e-3)),
        );
      });

      test('runs the wave to the right', () {
        // A quarter of the loop on, the wave has moved a quarter wavelength
        // to the right.
        final quarter = WaveTextLook.wavelength(fontSize) / 4;
        for (final x in [0.0, 10.0, 33.0]) {
          expect(
            look.offsetAt(effect, fontSize, 15, x + quarter),
            closeTo(look.offsetAt(effect, fontSize, 0, x), 1e-9),
          );
        }
      });

      test('ripples further at a higher strength', () {
        expect(
          WaveTextLook.amplitude(
            const TextLayerEffect.custom('divine.wave', intensity: 1),
            fontSize,
          ),
          greaterThan(
            WaveTextLook.amplitude(
              const TextLayerEffect.custom('divine.wave', intensity: 0),
              fontSize,
            ),
          ),
        );
      });
    });

    group('reachFor', () {
      test('reserves room for the wave alone', () {
        final reach = look.reachFor(effect, fontSize);

        expect(reach.dx, 0);
        expect(
          reach.dy,
          greaterThanOrEqualTo(WaveTextLook.amplitude(effect, fontSize)),
        );
      });

      test('reserves room for the shadows the wave moves', () {
        final plain = look.reachFor(effect, fontSize);
        final offset = look.reachFor(
          effect,
          fontSize,
          shadows: const [Shadow(offset: Offset(0, 4))],
        );
        final blurred = look.reachFor(
          effect,
          fontSize,
          shadows: const [Shadow(blurRadius: 6)],
        );

        expect(offset.dy, greaterThanOrEqualTo(plain.dy + 3));
        expect(blurred.dy, greaterThan(plain.dy));
      });
    });

    group('paint', () {
      test('draws the text once, in strips', () {
        final drawn = paint(const Size(120, 60));

        expect(drawn.drawn, 1);
        expect(drawn.strips.length, greaterThan(10));
      });

      test('joins each strip to the next on the wave, without a step', () {
        final strips = paint(const Size(120, 60)).strips;

        for (var i = 0; i < strips.length - 1; i++) {
          final edge = strips[i].clip.right;
          final onWave = look.offsetAt(effect, fontSize, 0, edge);
          expect(strips[i + 1].clip.left, closeTo(edge, 1e-9));
          expect(strips[i].dy + strips[i].slope * edge, closeTo(onWave, 1e-9));
          expect(
            strips[i + 1].dy + strips[i + 1].slope * edge,
            closeTo(onWave, 1e-9),
          );
        }
      });

      test('keeps the outer strips level and reaching past the text', () {
        // Sheared, a glow beyond the text would move further than the room
        // reachFor keeps for it.
        final strips = paint(const Size(120, 60)).strips;

        for (final outer in [strips.first, strips.last]) {
          expect(outer.slope, 0);
        }
        expect(strips.first.clip.left, lessThan(-1000));
        expect(strips.last.clip.right, greaterThan(1000));
      });

      test('draws empty text in one level strip', () {
        final drawn = paint(Size.zero);

        expect(drawn.drawn, 1);
        expect(drawn.strips, hasLength(1));
        expect(drawn.strips.single.slope, 0);
      });
    });
  });
}
