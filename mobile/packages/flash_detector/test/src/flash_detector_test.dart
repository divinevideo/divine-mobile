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
        // Relative luminance 0.216 and 0.262: a change of 0.046.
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
      // The default 32 x 56 frame is averaged in spots of 2 x 2 pixels, 16 x
      // 28 of them, and has a field of 12 x 12 spots, which changes once
      // more than 36 of its spots change together.
      List<int> patch(int f, int x, int y, int size) =>
          x < size && y < size ? _strobe(f, 5) : _black;

      test('leaves a small flashing patch alone', () {
        // 6 x 6 pixels: 9 spots.
        final result = _check(60, (f, x, y) => patch(f, x, y, 6));
        expect(result.exceedsThreshold, isFalse);
      });

      test('flags a compact patch covering more than a quarter of a field', () {
        // 13 x 13 pixels, under a tenth of the frame, reach 7 x 7 spots. The
        // spots at its edge are half lit and still flash.
        final result = _check(60, (f, x, y) => patch(f, x, y, 13));
        expect(result.kind, FlashKind.general);
      });

      test('leaves the same area alone when it is spread too thin', () {
        // Four 7 x 7 patches, one in each corner, 16 spots each. A field
        // reaching both top patches takes only part of each, so no field
        // holds more than 16 of their spots.
        final result = _check(60, (f, x, y) {
          final nearX = x < 7 || x >= 25;
          final nearY = y < 7 || y >= 49;
          return nearX && nearY ? _strobe(f, 5) : _black;
        });
        expect(result.exceedsThreshold, isFalse);
      });

      // Two patches of 10 x 12 pixels, 30 spots each, too small alone and
      // close enough to share a field.
      bool inFirstPatch(int x, int y) => x < 10 && y < 12;
      bool inSecondPatch(int x, int y) => x >= 12 && x < 22 && y < 12;

      test('flags two patches flashing together that are too small alone', () {
        final result = _check(
          60,
          (f, x, y) => inFirstPatch(x, y) || inSecondPatch(x, y)
              ? _strobe(f, 5)
              : _black,
        );
        expect(result.kind, FlashKind.general);
      });

      test('leaves the two patches alone when they flash in turn', () {
        // Each flashes for one second while the other rests.
        final result = _check(120, (f, x, y) {
          final first = inFirstPatch(x, y) && f < 30;
          final second = inSecondPatch(x, y) && f >= 60 && f < 90;
          return first || second ? _strobe(f, 5) : _black;
        });
        expect(result.exceedsThreshold, isFalse);
      });

      test('fits the field into a landscape frame', () {
        // 56 x 32 in spots of 4 pixels: the field is 11 spots wide but only
        // the 8 the frame is high.
        final result = _check(
          60,
          (f, x, y) => x < 20 && y < 20 ? _strobe(f, 5) : _black,
          width: 56,
          height: 32,
        );
        expect(result.kind, FlashKind.general);
      });

      test('averages a spot the frame cuts short over its own pixels', () {
        // 3 x 1 pixels in spots of 2: the second spot is the last pixel
        // alone. Grey 108 has a relative luminance of 0.15, so its flicker
        // counts only when that pixel is not averaged with a missing one.
        final result = _check(
          60,
          (f, x, _) => x == 2 && _on(f, 5) ? [108, 108, 108] : _black,
          width: 3,
          height: 1,
          thresholds: const FlashThresholds(spotWidthShare: 0.5),
        );
        expect(result.kind, FlashKind.general);
      });
    });

    group('flashing together', () {
      // Strips of 3 x 12 spots: 36, as many as may change together in a
      // field without the field changing.
      bool inFirstStrip(int x, int y) => x < 6 && y < 24;
      bool inSecondStrip(int x, int y) => x >= 6 && x < 12 && y < 24;

      test('leaves a slow strobe alone when parts flicker out of step', () {
        // A strobe twice a second, and two strips that each flash twice more
        // in every strobe cycle, at other moments than each other. Every spot
        // of the strips changes twelve times a second, but only the strobe
        // changes more than a quarter of a field at once, four times a
        // second.
        final result = _check(90, (f, x, y) {
          final phase = f % 15;
          final strobe = phase < 8 ? _white : _black;
          final inverted = phase < 8 ? _black : _white;
          if (inFirstStrip(x, y) && const {2, 3, 9, 10}.contains(phase)) {
            return inverted;
          }
          if (inSecondStrip(x, y) && const {5, 6, 12, 13}.contains(phase)) {
            return inverted;
          }
          return strobe;
        });
        expect(result.exceedsThreshold, isFalse);
      });

      test('leaves two strips alone that flash two frames apart', () {
        // Each strip is 36 spots, as many as may change together; the second
        // follows the first by 67 ms, more than the 50 ms spread.
        final result = _check(
          60,
          (f, x, y) => inFirstStrip(x, y)
              ? _strobe(f, 5)
              : inSecondStrip(x, y)
              ? (f < 2 ? _white : _strobe(f - 2, 5))
              : _black,
        );
        expect(result.exceedsThreshold, isFalse);
      });

      test('flags two strips whose flashes are a frame apart', () {
        // A light reaching one part of the picture a frame later than the
        // other still flashes both together.
        final result = _check(
          60,
          (f, x, y) => inFirstStrip(x, y)
              ? _strobe(f, 5)
              : inSecondStrip(x, y)
              ? _strobe(f == 0 ? 0 : f - 1, 5)
              : _black,
        );
        expect(result.kind, FlashKind.general);
      });

      // A checkerboard of squares of 4 x 4 spots: every change brightens
      // half of each field and darkens the other half.
      List<int> checkerboard(int f, int x, int y, double hertz) =>
          ((x ~/ 8 + y ~/ 8).isEven == _on(f, hertz)) ? _white : _black;

      test('counts an inverting checkerboard once a change', () {
        final result = _check(90, (f, x, y) => checkerboard(f, x, y, 2));
        expect(result.exceedsThreshold, isFalse);
      });

      test('flags the checkerboard inverting five times a second', () {
        final result = _check(60, (f, x, y) => checkerboard(f, x, y, 5));
        expect(result.kind, FlashKind.general);
      });
    });

    group('fine detail', () {
      // Lines one pixel high, white and black in turn, that move down a
      // pixel every tenth of a second, as text on a screen does when the
      // camera filming it shakes. Every pixel turns five times a second,
      // while each 2 x 2 spot stays half white.
      List<int> stripes(int f, int x, int y) =>
          (y + f ~/ 3).isEven ? _white : _black;

      test('leaves fine stripes shaking with the camera alone', () {
        final result = _check(60, stripes);
        expect(result.exceedsThreshold, isFalse);
      });

      test('flags the same stripes when every pixel is a spot of its own', () {
        final result = _check(
          60,
          stripes,
          thresholds: const FlashThresholds(spotWidthShare: 0),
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
        // Red is about 0.73 of R + G + B in linear light: not saturated.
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

    // Each would go unflagged if its limit were looser than WCAG 2.3.1's.
    group('just past a limit', () {
      test('flags a strobe at 3.3 Hz', () {
        final result = _check(60, (f, x, y) => _strobe(f, 3.3));
        expect(result.kind, FlashKind.general);
      });

      test('flags a flicker whose darker picture is a luminance of 0.75', () {
        final result = _check(
          60,
          (f, x, y) => _on(f, 5) ? _white : const [224, 224, 224],
        );
        expect(result.kind, FlashKind.general);
      });

      test('flags a red flicker of a little more than 20', () {
        // Linear red of 0.20 and 0.12, (R - G - B) * 320 of 64 and 38.
        final result = _check(
          60,
          (f, x, y) => _on(f, 5) ? const [124, 0, 0] : const [97, 0, 0],
        );
        expect(result.kind, FlashKind.red);
      });

      test('flags a red of 85 percent switching with a grey as bright', () {
        final result = _check(
          60,
          (f, x, y) => _on(f, 5) ? const [203, 64, 64] : const [114, 114, 114],
        );
        expect(result.kind, FlashKind.red);
      });
    });

    group('loop point', () {
      /// A clip of one-pixel frames, 30 a second, white where [isOn].
      FlashDetector clip(int frameCount, bool Function(int frame) isOn) {
        final detector = FlashDetector();
        for (var f = 0; f < frameCount; f++) {
          detector.addFrame(
            rgb: Uint8List.fromList(isOn(f) ? _white : _black),
            width: 1,
            height: 1,
            time: Duration(microseconds: (f * 1000000 / 30).round()),
          );
        }
        return detector;
      }

      /// Two flashes, three frames each, starting [at] a frame.
      bool twoFlashes(int frame, {required int at}) {
        final since = frame - at;
        return since >= 0 && since < 12 && since % 6 < 3;
      }

      test('flags flashes at the end and the start that add up', () {
        final detector = clip(
          180,
          (f) => twoFlashes(f, at: 3) || twoFlashes(f, at: 165),
        );
        expect(detector.result.exceedsThreshold, isFalse);

        detector.closeLoop();

        expect(detector.result.kind, FlashKind.general);
        expect(
          detector.result.flaggedAt,
          greaterThan(const Duration(seconds: 6)),
        );
        expect(detector.result.frameCount, 180);
      });

      test('leaves flashes a second apart across the loop point alone', () {
        final detector = clip(
          180,
          (f) => twoFlashes(f, at: 20) || twoFlashes(f, at: 150),
        )..closeLoop();

        expect(detector.result.exceedsThreshold, isFalse);
        expect(detector.result.frameCount, 180);
      });

      test('flags a clip too short to flash four times in one pass', () {
        final detector = clip(6, (f) => f < 3);
        expect(detector.result.exceedsThreshold, isFalse);

        detector.closeLoop();

        expect(detector.result.kind, FlashKind.general);
      });

      test('leaves a short clip that loops three flashes a second alone', () {
        final detector = clip(10, (f) => f < 5)..closeLoop();

        expect(detector.result.exceedsThreshold, isFalse);
        expect(detector.result.frameCount, 10);
      });

      test('keeps the first flagged frame', () {
        final detector = clip(60, (f) => f % 6 < 3);
        final flaggedAt = detector.result.flaggedAt;

        detector.closeLoop();

        expect(flaggedAt, isNotNull);
        expect(detector.result.flaggedAt, flaggedAt);
        expect(detector.result.frameCount, 60);
      });

      test('finds nothing in a single frame or none', () {
        for (final frameCount in [0, 1]) {
          final detector = clip(frameCount, (_) => true)..closeLoop();

          expect(detector.result.exceedsThreshold, isFalse);
          expect(detector.result.frameCount, frameCount);
        }
      });

      test('takes no frames and changes nothing once closed', () {
        final detector = clip(6, (f) => f < 3)..closeLoop();
        final flaggedAt = detector.result.flaggedAt;

        expect(
          () => detector.addFrame(
            rgb: Uint8List(3),
            width: 1,
            height: 1,
            time: const Duration(seconds: 9),
          ),
          throwsStateError,
        );
        detector.closeLoop();
        expect(detector.result.flaggedAt, flaggedAt);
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
