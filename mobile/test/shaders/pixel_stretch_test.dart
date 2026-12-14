// ABOUTME: Renders the pixel stretch shader frame by frame: its streaks, its
// ABOUTME: drifting cut line, its loop, and its drift against the flash limits.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';

/// The pixel stretch's picker shader, which `PixelStretchVideoEffect` copies
/// on Android, iOS and macOS; the iOS `RunnerTests` hold the Metal kernel to
/// the same formulas.
const _asset = 'shaders/pixel_stretch.frag';

const _framesPerSecond = 30;

/// How far a point lies along streaks running down, as the native effect
/// hands it over for direction 0.
const List<double> _down = [0, -1, 1];

/// Black and white stripes across the picture, [period] pixels from one white
/// stripe to the next: the detail that turns the streaks of a cut line
/// drifting over it from black to white and back.
Future<ui.Image> _stripes(int width, int height, int period) {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF000000),
    );
  final white = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
  for (var y = 0; y < height; y += period) {
    canvas.drawRect(
      ui.Rect.fromLTWH(0, y.toDouble(), width.toDouble(), period / 2),
      white,
    );
  }
  return recorder.endRecording().toImage(width, height);
}

/// A picture whose colour changes across it and down it, so each column and
/// each row has a colour of its own.
Future<ui.Image> _gradient(int width, int height) {
  final recorder = ui.PictureRecorder();
  final size = ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  ui.Canvas(recorder)
    ..drawRect(
      size,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset.zero,
          ui.Offset(width.toDouble(), 0),
          const [ui.Color(0xFF0000FF), ui.Color(0xFFFF0000)],
        ),
    )
    ..drawRect(
      size,
      ui.Paint()
        ..blendMode = ui.BlendMode.plus
        ..shader = ui.Gradient.linear(
          ui.Offset.zero,
          ui.Offset(0, height.toDouble()),
          const [ui.Color(0xFF000000), ui.Color(0xFF00FF00)],
        ),
    );
  return recorder.endRecording().toImage(width, height);
}

/// [picture] with the pixel stretch on it, [seconds] into a [loop] long
/// window, as RGBA bytes. The frame is read bilinearly, as natively.
Future<Uint8List> _render(
  ui.FragmentProgram program,
  ui.Image picture, {
  required double seconds,
  required double loop,
  required double reach,
  required double speed,
  List<double> axis = _down,
}) async {
  final width = picture.width.toDouble();
  final height = picture.height.toDouble();
  final shader = program.fragmentShader();
  final values = [width, height, 1.0, seconds, loop, reach, speed, ...axis];
  for (var i = 0; i < values.length; i++) {
    shader.setFloat(i, values[i]);
  }
  shader.setImageSampler(0, picture, filterQuality: ui.FilterQuality.low);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    ui.Rect.fromLTWH(0, 0, width, height),
    ui.Paint()..shader = shader,
  );
  final image = await recorder.endRecording().toImage(
    picture.width,
    picture.height,
  );
  final bytes = await image.toByteData();
  image.dispose();
  shader.dispose();
  return bytes!.buffer.asUint8List();
}

/// RGBA [bytes] of [picture] as it is, unstretched.
Future<Uint8List> _bytesOf(ui.Image picture) async =>
    (await picture.toByteData())!.buffer.asUint8List();

EffectSliderSetting _setting(String key) =>
    effectSettingOf(EditorEffectType.pixelStretch, key)! as EffectSliderSetting;

/// Each 8-bit sRGB value in linear light, as WCAG counts it.
final _linear = Float64List.fromList(
  List.generate(256, (value) {
    final encoded = value / 255;
    return encoded <= 0.04045
        ? encoded / 12.92
        : math.pow((encoded + 0.055) / 1.055, 2.4).toDouble();
  }),
);

/// The relative luminance of each pixel of RGBA [bytes], in linear light, as
/// WCAG and the flash detector count it.
Float64List _luminance(Uint8List bytes) => Float64List.fromList([
  for (var i = 0; i < bytes.length; i += 4)
    0.2126 * _linear[bytes[i]] +
        0.7152 * _linear[bytes[i + 1]] +
        0.0722 * _linear[bytes[i + 2]],
]);

/// RGB bytes of RGBA [bytes], as the flash detector reads a frame.
Uint8List _rgb(Uint8List bytes) {
  final rgb = Uint8List(bytes.length ~/ 4 * 3);
  for (var i = 0, j = 0; i < bytes.length; i += 4, j += 3) {
    rgb[j] = bytes[i];
    rgb[j + 1] = bytes[i + 1];
    rgb[j + 2] = bytes[i + 2];
  }
  return rgb;
}

/// Runs the pixel stretch over [picture] frame by frame across a whole
/// [loop] long window and back to its start, through the flash detector:
/// what it finds, and the widest swing of luminance any pixel made.
Future<({FlashDetectionResult result, double widest})> _flashScan(
  ui.FragmentProgram program,
  ui.Image picture, {
  required double loop,
  required double reach,
  required double speed,
}) async {
  final width = picture.width;
  final height = picture.height;
  final detector = FlashDetector();
  final lowest = Float64List(width * height)
    ..fillRange(0, width * height, double.infinity);
  final highest = Float64List(width * height)
    ..fillRange(0, width * height, double.negativeInfinity);
  final frames = (loop * _framesPerSecond).floor();
  for (var frame = 0; frame <= frames; frame++) {
    final bytes = await _render(
      program,
      picture,
      seconds: frame / _framesPerSecond,
      loop: loop,
      reach: reach,
      speed: speed,
    );
    final luminance = _luminance(bytes);
    for (var i = 0; i < luminance.length; i++) {
      lowest[i] = math.min(lowest[i], luminance[i]);
      highest[i] = math.max(highest[i], luminance[i]);
    }
    detector.addFrame(
      rgb: _rgb(bytes),
      width: width,
      height: height,
      time: Duration(microseconds: frame * 1000000 ~/ _framesPerSecond),
    );
  }
  detector.closeLoop();
  var widest = 0.0;
  for (var i = 0; i < lowest.length; i++) {
    widest = math.max(widest, highest[i] - lowest[i]);
  }
  return (result: detector.result, widest: widest);
}

/// The largest difference of a channel between RGBA [a] and [b].
int _furthest(Uint8List a, Uint8List b) {
  var furthest = 0;
  for (var i = 0; i < a.length; i++) {
    furthest = math.max(furthest, (a[i] - b[i]).abs());
  }
  return furthest;
}

void main() {
  group('pixel_stretch.frag', () {
    late ui.FragmentProgram program;

    setUpAll(() async {
      program = await ui.FragmentProgram.fromAsset(_asset);
    });

    group('streaks', () {
      testWidgets('leaves the picture above the cut line as it is and '
          'smears the cut line down to the bottom edge', (tester) async {
        await tester.runAsync(() async {
          const width = 36;
          const height = 64;
          final picture = await _gradient(width, height);
          try {
            final plain = await _bytesOf(picture);
            final stretched = await _render(
              program,
              picture,
              seconds: 0,
              loop: 0,
              reach: 0.5,
              speed: 1,
            );
            int at(Uint8List bytes, int x, int y, int channel) =>
                bytes[(y * width + x) * 4 + channel];
            for (var x = 0; x < width; x++) {
              for (var y = 0; y < height ~/ 2 - 1; y++) {
                for (var c = 0; c < 3; c++) {
                  expect(
                    at(stretched, x, y, c),
                    at(plain, x, y, c),
                    reason: 'above the cut line at $x, $y',
                  );
                }
              }
              for (var y = height ~/ 2 + 1; y < height; y++) {
                for (var c = 0; c < 3; c++) {
                  expect(
                    (at(stretched, x, y, c) - at(stretched, x, height - 1, c))
                        .abs(),
                    lessThanOrEqualTo(1),
                    reason: 'a streak at $x, $y',
                  );
                }
              }
            }
            // The streaks keep each column's own colour, and the colours the
            // cut line has, between the two rows it runs between.
            expect(
              at(stretched, 2, height - 1, 0),
              lessThan(at(stretched, width - 3, height - 1, 0) - 100),
            );
            final cutLine =
                (at(plain, 9, height ~/ 2 - 1, 1) +
                    at(plain, 9, height ~/ 2, 1)) /
                2;
            expect(
              at(stretched, 9, height - 1, 1),
              closeTo(cutLine, 2),
            );
          } finally {
            picture.dispose();
          }
        });
      });
    });

    group('drift', () {
      testWidgets('never flashes over stripes of any width under the cut '
          'line, at the fastest drift and the widest reach, over the '
          'longest video and short windows, upright or wide', (tester) async {
        final threshold = const FlashThresholds().minLuminanceChange;
        final speed = _setting(EffectSettingKeys.speed).max;
        final reach = _setting(EffectSettingKeys.reach).max;
        final longest = VideoEditorConstants.maxDuration.inMicroseconds / 1e6;
        var widest = 0.0;
        await tester.runAsync(() async {
          for (final (width, height) in const [(72, 128), (128, 72)]) {
            for (final period in const [2, 3, 4, 6, 8, 12, 16, 24, 32]) {
              final picture = await _stripes(width, height, period);
              try {
                // Without the drift shrinking in a window shorter than 3 s,
                // the 0.6 s and 1.5 s windows flash on 6, 8 and 4 px stripes.
                for (final loop in [longest, 1.5, 1.0, 0.6]) {
                  final scan = await _flashScan(
                    program,
                    picture,
                    loop: loop,
                    reach: reach,
                    speed: speed,
                  );
                  widest = math.max(widest, scan.widest);
                  expect(
                    scan.result.exceedsThreshold,
                    isFalse,
                    reason:
                        '$period px stripes, $width x $height, '
                        '$loop s window: ${scan.result}',
                  );
                }
              } finally {
                picture.dispose();
              }
            }
          }
        });
        // The cut line does drift over the stripes: some pixel turns from
        // one of them to a streak and back.
        expect(widest, greaterThan(threshold));
      });

      testWidgets('never flashes over stripes that line up with the pixels '
          'of a full-size frame, at the default drift or the fastest', (
        tester,
      ) async {
        final speed = _setting(EffectSettingKeys.speed);
        final reach = _setting(EffectSettingKeys.reach);
        final longest = VideoEditorConstants.maxDuration.inMicroseconds / 1e6;
        await tester.runAsync(() async {
          // As tall as a 1080p portrait video, and as tall as frames whose
          // averaging window is a whole number of 4 and 2 px stripes: taps
          // spread wider than a pixel would all land on one phase of such
          // stripes, and the streaks would turn from dark to light whole.
          // The stripes run across, so every column of the streaks is alike
          // and a frame 8 px wide flashes as a wide one would.
          for (final (height, period, reachOf, speedOf) in [
            (1920, 2, reach.defaultValue, speed.defaultValue),
            (1920, 4, reach.defaultValue, speed.defaultValue),
            (1920, 4, reach.max, speed.max),
            (1800, 4, reach.defaultValue, speed.defaultValue),
            (900, 2, reach.defaultValue, speed.defaultValue),
          ]) {
            final picture = await _stripes(8, height, period);
            try {
              final scan = await _flashScan(
                program,
                picture,
                loop: longest,
                reach: reachOf,
                speed: speedOf,
              );
              expect(
                scan.result.exceedsThreshold,
                isFalse,
                reason:
                    '$period px stripes, 8 x $height, reach $reachOf, '
                    'speed $speedOf: ${scan.result}',
              );
            } finally {
              picture.dispose();
            }
          }
        });
      });

      testWidgets('ends its window as it began, so a video looping over it '
          'does not jump, and drifts in between', (tester) async {
        await tester.runAsync(() async {
          final picture = await _gradient(36, 64);
          try {
            Future<Uint8List> at(double seconds) => _render(
              program,
              picture,
              seconds: seconds,
              loop: 4.5,
              reach: 0.5,
              speed: 1.7,
            );
            final start = await at(0);
            expect(_furthest(await at(4.5), start), lessThanOrEqualTo(1));
            expect(_furthest(await at(1), start), greaterThan(4));
          } finally {
            picture.dispose();
          }
        });
      });

      testWidgets('holds the cut line still at no speed', (tester) async {
        await tester.runAsync(() async {
          final picture = await _gradient(36, 64);
          try {
            Future<Uint8List> at(double seconds) => _render(
              program,
              picture,
              seconds: seconds,
              loop: 6.3,
              reach: 0.5,
              speed: 0,
            );
            expect(await at(2.7), await at(0));
          } finally {
            picture.dispose();
          }
        });
      });
    });
  });
}
