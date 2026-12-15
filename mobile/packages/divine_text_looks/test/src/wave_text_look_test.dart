import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  group(WaveTextLook, () {
    const look = DivineTextLooks.wave;
    const effect = TextLayerEffect.custom('divine.wave');
    const fontSize = 40.0;

    /// The downward shifts of the strips [look] draws on a canvas of [size].
    ({List<double> shifts, int pictures, int drawn}) paint(Size size) {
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
      return (
        shifts: [
          for (final call in canvas.invocations)
            if (call.invocation.memberName == #translate)
              call.invocation.positionalArguments[1] as double,
        ],
        pictures: canvas.invocations
            .where((call) => call.invocation.memberName == #drawPicture)
            .length,
        drawn: drawn,
      );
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
      test('draws the text once and places it in strips along the wave', () {
        final drawn = paint(const Size(120, 60));
        const amplitude = fontSize * 0.15;

        expect(drawn.drawn, 1);
        expect(drawn.pictures, drawn.shifts.length);
        expect(drawn.shifts.length, greaterThan(10));
        expect(
          drawn.shifts,
          everyElement(inInclusiveRange(-amplitude, amplitude)),
        );
        expect(drawn.shifts.toSet().length, greaterThan(3));
      });

      test('draws empty text in one strip', () {
        final drawn = paint(Size.zero);

        expect(drawn.drawn, 1);
        expect(drawn.shifts, hasLength(1));
      });
    });
  });
}
