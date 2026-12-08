import 'dart:typed_data';

import 'package:flash_detector/flash_detector.dart';
import 'package:test/test.dart';

/// A synthetic clip at 30 fps: [colorAt] gives the RGB of each pixel of each
/// frame.
FlashDetectionResult _check(
  int frameCount,
  List<int> Function(int frame, int x, int y) colorAt, {
  int width = 32,
  int height = 56,
  int fps = 30,
  FlashThresholds thresholds = const FlashThresholds(),
}) {
  final detector = FlashDetector(thresholds: thresholds);
  for (var f = 0; f < frameCount; f++) {
    final rgb = Uint8List(width * height * 3);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final color = colorAt(f, x, y);
        final o = (y * width + x) * 3;
        rgb[o] = color[0];
        rgb[o + 1] = color[1];
        rgb[o + 2] = color[2];
      }
    }
    detector.addFrame(
      rgb: rgb,
      width: width,
      height: height,
      time: Duration(microseconds: (f * 1000000 / fps).round()),
    );
  }
  return detector.result;
}

/// Whether a square wave of [hertz] full cycles a second is in its first
/// half at [frame] of a [fps] clip.
bool _on(int frame, double hertz, {int fps = 30}) =>
    (frame * hertz * 2 / fps).floor().isEven;

const _black = [0, 0, 0];
const _white = [255, 255, 255];

/// Saturated red and a grey of the same relative luminance (0.2126), so
/// switching between them is no general flash.
const _red = [255, 0, 0];
const _greyAsBrightAsRed = [127, 127, 127];

List<int> _strobe(int frame, double hertz, [List<int> on = _white]) =>
    _on(frame, hertz) ? on : _black;

void main() {
  group(FlashDetector, () {
    group('general flashes', () {
      test('flags a full-frame strobe at 5 Hz', () {
        final result = _check(60, (f, _, _) => _strobe(f, 5));
        expect(result.exceedsThreshold, isTrue);
        expect(result.kind, FlashKind.general);
        // Changes come every 3 frames from frame 3; the seventh, the first
        // moment more than three flashes fall within a second, at 0.7 s.
        expect(result.flaggedAt, const Duration(microseconds: 700000));
      });

      test('flags a full-frame strobe at 4 Hz', () {
        expect(
          _check(60, (f, _, _) => _strobe(f, 4)).kind,
          FlashKind.general,
        );
      });

      test('flags the fastest flicker a 30 fps clip can show', () {
        expect(
          _check(30, (f, _, _) => f.isEven ? _white : _black).kind,
          FlashKind.general,
        );
      });

      test('leaves a full-frame strobe at 2 Hz alone', () {
        final result = _check(90, (f, _, _) => _strobe(f, 2));
        expect(result.exceedsThreshold, isFalse);
        expect(result.flaggedAt, isNull);
        expect(result.frameCount, 90);
      });

      test('leaves three flashes a second alone', () {
        expect(
          _check(90, (f, _, _) => _strobe(f, 3)).exceedsThreshold,
          isFalse,
        );
      });

      test('leaves a low-contrast flicker at 5 Hz alone', () {
        // Relative luminance 0.214 and 0.262: a change of 0.05.
        final result = _check(
          60,
          (f, _, _) => _on(f, 5) ? [140, 140, 140] : [128, 128, 128],
        );
        expect(result.exceedsThreshold, isFalse);
      });

      test('leaves a flicker between two bright pictures alone', () {
        // Relative luminance 0.83 and 1: the darker one is not below 0.8.
        final result = _check(
          60,
          (f, _, _) => _on(f, 5) ? _white : [235, 235, 235],
        );
        expect(result.exceedsThreshold, isFalse);
      });

      test('does not count a rise between two bright pictures', () {
        // A bright grey turning white, then three flashes: six changes.
        // Counting the first rise would make seven in under a second.
        final result = _check(60, (f, _, _) {
          if (f == 0) return [235, 235, 235];
          if (f >= 5 && f < 29) return ((f - 5) ~/ 4).isEven ? _black : _white;
          return _white;
        });
        expect(result.exceedsThreshold, isFalse);
      });

      test('leaves a slow fade alone', () {
        final result = _check(
          90,
          (f, _, _) => List.filled(3, (f * 255 / 89).round()),
        );
        expect(result.exceedsThreshold, isFalse);
      });

      test('counts a staircase up as one change', () {
        // Climbs to white in steps, holds, and drops to black, twice a
        // second. Counting each step would make five changes a cycle and
        // ten a second; it is two a cycle, two flashes a second.
        final result = _check(90, (f, _, _) {
          final phase = f % 15;
          final level = phase < 8 ? (phase < 4 ? phase : 4) * 60 : 0;
          return List.filled(3, level);
        });
        expect(result.exceedsThreshold, isFalse);
      });
    });

    group('flashing area', () {
      // The default 32 x 56 frame has a field of 24 x 24 pixels, so more
      // than 144 flashing pixels in one field exceed it.
      List<int> patch(int f, int x, int y, int size) =>
          x < size && y < size ? _strobe(f, 5) : _black;

      test('leaves a small flashing spot alone', () {
        // 6 x 6: a twentieth of the field.
        final result = _check(60, (f, x, y) => patch(f, x, y, 6));
        expect(result.exceedsThreshold, isFalse);
      });

      test('flags a compact spot covering more than a quarter of a field', () {
        // 13 x 13 = 169 pixels, under a tenth of the frame.
        final result = _check(60, (f, x, y) => patch(f, x, y, 13));
        expect(result.kind, FlashKind.general);
      });

      test('leaves the same area alone when it is spread too thin', () {
        // Four 7 x 7 spots, one in each corner: 196 pixels in all, but no
        // field reaches more than one of them.
        final result = _check(60, (f, x, y) {
          final nearX = x < 7 || x >= 25;
          final nearY = y < 7 || y >= 49;
          return nearX && nearY ? _strobe(f, 5) : _black;
        });
        expect(result.exceedsThreshold, isFalse);
      });

      // Two spots of 10 x 12, each too small alone, close enough to share a
      // field.
      bool inFirstSpot(int x, int y) => x < 10 && y < 12;
      bool inSecondSpot(int x, int y) => x >= 12 && x < 22 && y < 12;

      test('flags two spots flashing together that are too small alone', () {
        final result = _check(
          60,
          (f, x, y) =>
              inFirstSpot(x, y) || inSecondSpot(x, y) ? _strobe(f, 5) : _black,
        );
        expect(result.kind, FlashKind.general);
      });

      test('leaves the two spots alone when they flash in turn', () {
        // Each flashes for one second while the other rests.
        final result = _check(120, (f, x, y) {
          final first = inFirstSpot(x, y) && f < 30;
          final second = inSecondSpot(x, y) && f >= 60 && f < 90;
          return first || second ? _strobe(f, 5) : _black;
        });
        expect(result.exceedsThreshold, isFalse);
      });

      test('fits the field into a landscape frame', () {
        // 56 x 32: the field is 42 wide but only 32 high.
        final result = _check(
          60,
          (f, x, y) => x < 20 && y < 20 ? _strobe(f, 5) : _black,
          width: 56,
          height: 32,
        );
        expect(result.kind, FlashKind.general);
      });
    });

    group('red flashes', () {
      test('flags saturated red switching with grey at 5 Hz', () {
        final result = _check(
          60,
          (f, _, _) => _on(f, 5) ? _red : _greyAsBrightAsRed,
        );
        expect(result.kind, FlashKind.red);
      });

      test('flags saturated red as it fades to grey', () {
        // The redder side is the one the change starts from.
        final result = _check(
          60,
          (f, _, _) => _on(f, 5) ? _greyAsBrightAsRed : _red,
        );
        expect(result.kind, FlashKind.red);
      });

      test('leaves an unsaturated red switching with grey alone', () {
        // Red is 0.6 of R + G + B: not saturated.
        final result = _check(
          60,
          (f, _, _) => _on(f, 5) ? [255, 120, 120] : [170, 170, 170],
        );
        expect(result.exceedsThreshold, isFalse);
      });

      test('does not count a change from an unsaturated red', () {
        // A pinkish red fading to grey, then three red flashes: six changes.
        // Counting the fade would make seven in under a second.
        final result = _check(60, (f, _, _) {
          if (f < 5) return [255, 120, 120];
          if (f < 29) {
            return ((f - 5) ~/ 4).isEven ? _greyAsBrightAsRed : _red;
          }
          return _greyAsBrightAsRed;
        });
        expect(result.exceedsThreshold, isFalse);
      });

      test('leaves a saturated red that pulses a little alone', () {
        final result = _check(
          60,
          (f, _, _) => _on(f, 5) ? _red : [250, 0, 0],
        );
        expect(result.exceedsThreshold, isFalse);
      });

      test('leaves red switching with grey at 2 Hz alone', () {
        final result = _check(
          90,
          (f, _, _) => _on(f, 2) ? _red : _greyAsBrightAsRed,
        );
        expect(result.exceedsThreshold, isFalse);
      });
    });

    group('result', () {
      test('stays at the first flagged frame', () {
        final detector = FlashDetector();
        for (var f = 0; f < 60; f++) {
          detector.addFrame(
            rgb: Uint8List.fromList(_strobe(f, 5)),
            width: 1,
            height: 1,
            time: Duration(milliseconds: f * 33),
          );
        }
        final result = detector.result;
        expect(result.kind, FlashKind.general);
        expect(result.frameCount, 60);
        expect(result.flaggedAt, const Duration(milliseconds: 21 * 33));
        expect(result.toString(), contains('general'));
      });

      test('reports no frames before the first one', () {
        final result = FlashDetector().result;
        expect(result.frameCount, 0);
        expect(result.exceedsThreshold, isFalse);
      });
    });

    group('addFrame', () {
      late FlashDetector detector;

      setUp(() {
        detector = FlashDetector()
          ..addFrame(
            rgb: Uint8List(2 * 2 * 3),
            width: 2,
            height: 2,
            time: const Duration(milliseconds: 100),
          );
      });

      test('rejects a frame of another size', () {
        expect(
          () => detector.addFrame(
            rgb: Uint8List(3 * 2 * 3),
            width: 3,
            height: 2,
            time: const Duration(milliseconds: 133),
          ),
          throwsArgumentError,
        );
      });

      test('rejects a frame with too few bytes', () {
        expect(
          () => detector.addFrame(
            rgb: Uint8List(2 * 2),
            width: 2,
            height: 2,
            time: const Duration(milliseconds: 133),
          ),
          throwsArgumentError,
        );
      });

      test('rejects a frame that does not come later', () {
        expect(
          () => detector.addFrame(
            rgb: Uint8List(2 * 2 * 3),
            width: 2,
            height: 2,
            time: const Duration(milliseconds: 100),
          ),
          throwsArgumentError,
        );
      });
    });
  });

  group(FlashThresholds, () {
    test('needs seven changes for more than three flashes a second', () {
      expect(const FlashThresholds().hazardousChangeCount, 7);
      expect(
        const FlashThresholds(maxFlashesPerSecond: 2).hazardousChangeCount,
        5,
      );
    });
  });
}
