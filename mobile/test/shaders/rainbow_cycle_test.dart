// ABOUTME: Renders the rainbow cycle shader frame by frame at its fastest turn
// ABOUTME: and holds saturated full-screen pictures to the flash detector's limits.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';

/// The rainbow cycle's picker shader, which `RainbowCycleVideoEffect` copies on
/// Android, iOS and macOS; the iOS `RunnerTests` hold the Metal kernel to the
/// same formulas.
const _asset = 'shaders/rainbow_cycle.frag';

const _framesPerSecond = 30;

/// Turns a second at Speed 1, as `RainbowCycle.TURNS_PER_SECOND` (Android)
/// and `RainbowCycle.turnsPerSecond` (iOS, macOS) set it. The native code
/// never turns faster than the catalog's top speed allows, 0.6 turns a
/// second, even when it fits whole turns into the window.
const _turnsPerSecond = 0.2;

/// How far round the hues stand in a window too short to turn them, as
/// `RainbowCycle.STILL_TURN` (Android) and `RainbowCycle.stillTurn` (iOS,
/// macOS) hold them below `MIN_CYCLE_SECONDS`, a second and two thirds.
const double _stillTurn = 1 / 3;

/// The turns a second the native effects make at [speed] over a window
/// [loopSeconds] long, as `RainbowCycle.turnsPerSecond` fits them: a whole
/// number of turns, at least one, no faster than 0.6 a second, and none in a
/// window too short for a whole turn at that pace.
double _fittedTurnsPerSecond(double speed, double loopSeconds) {
  final fastest = _speed.max * _turnsPerSecond;
  final wanted = (speed * _turnsPerSecond).clamp(0.0, fastest);
  if (loopSeconds < 1 / fastest) return 0;
  final nearest = (loopSeconds * wanted).roundToDouble();
  final turns = nearest / loopSeconds <= fastest
      ? nearest
      : (loopSeconds * wanted).floorToDouble();
  return math.max(1, turns) / loopSeconds;
}

/// The pictures the effect is checked on, each [width] × [height]: the six
/// saturated primaries and secondaries filling the frame, a ramp round the
/// colour wheel, a grey, which has no hue to turn, and frames split into
/// saturated halves or thirds, whose parts the flash detector counts
/// together.
Future<Map<String, ui.Image>> _pictures(int width, int height) async => {
  for (final (name, color) in const [
    ('red', ui.Color(0xFFFF0000)),
    ('yellow', ui.Color(0xFFFFFF00)),
    ('green', ui.Color(0xFF00FF00)),
    ('cyan', ui.Color(0xFF00FFFF)),
    ('blue', ui.Color(0xFF0000FF)),
    ('magenta', ui.Color(0xFFFF00FF)),
    ('grey', ui.Color(0xFF808080)),
  ])
    name: await _draw(width, height, ui.Paint()..color = color),
  'hue ramp': await _draw(
    width,
    height,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset.zero,
        ui.Offset(width.toDouble(), height.toDouble()),
        const [
          ui.Color(0xFFFF0000),
          ui.Color(0xFFFFFF00),
          ui.Color(0xFF00FF00),
          ui.Color(0xFF00FFFF),
          ui.Color(0xFF0000FF),
          ui.Color(0xFFFF00FF),
          ui.Color(0xFFFF0000),
        ],
        const [0, 1 / 6, 2 / 6, 3 / 6, 4 / 6, 5 / 6, 1],
      ),
  ),
  for (final (name, colors) in const [
    ('red | magenta', [ui.Color(0xFFFF0000), ui.Color(0xFFFF00FF)]),
    ('red | yellow', [ui.Color(0xFFFF0000), ui.Color(0xFFFFFF00)]),
    (
      'red | magenta | blue',
      [ui.Color(0xFFFF0000), ui.Color(0xFFFF00FF), ui.Color(0xFF0000FF)],
    ),
  ])
    name: await _drawStripes(width, height, colors),
};

/// A [width] × [height] frame of upright stripes of [colors], side by side.
Future<ui.Image> _drawStripes(int width, int height, List<ui.Color> colors) {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final stripe = width / colors.length;
  for (var i = 0; i < colors.length; i++) {
    canvas.drawRect(
      ui.Rect.fromLTWH(stripe * i, 0, stripe, height.toDouble()),
      ui.Paint()..color = colors[i],
    );
  }
  return recorder.endRecording().toImage(width, height);
}

Future<ui.Image> _draw(int width, int height, ui.Paint paint) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(
    recorder,
  ).drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    paint,
  );
  return recorder.endRecording().toImage(width, height);
}

/// [picture] with its hues turned by [angle] radians at [intensity], as RGBA
/// bytes.
Future<Uint8List> _render(
  ui.FragmentProgram program,
  ui.Image picture, {
  required double angle,
  double intensity = 1,
}) async {
  final width = picture.width.toDouble();
  final height = picture.height.toDouble();
  final shader = program.fragmentShader();
  final values = [width, height, intensity, angle];
  for (var i = 0; i < values.length; i++) {
    shader.setFloat(i, values[i]);
  }
  shader.setImageSampler(0, picture);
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

/// The bytes of [picture] itself, as RGBA.
Future<Uint8List> _bytesOf(ui.Image picture) async =>
    (await picture.toByteData())!.buffer.asUint8List();

/// The angle the hues stand at [seconds] in, turning [turnsPerSecond], as
/// the native effects compute it.
double _angleAt(double seconds, double turnsPerSecond) {
  final turns = seconds * turnsPerSecond;
  return 2 * math.pi * (turns - turns.floorToDouble());
}

/// How much of the effect's strength shows [seconds] into a window faded in
/// over [fadeInSeconds], with the eased ramp `EffectFade` gives the native
/// effects.
double _fadedIn(double seconds, double fadeInSeconds) {
  if (fadeInSeconds <= 0) return 1;
  final x = (seconds / fadeInSeconds).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

EffectSliderSetting get _speed =>
    effectSettingOf(EditorEffectType.rainbowCycle, EffectSettingKeys.speed)!
        as EffectSliderSetting;

/// The relative luminance of each pixel of RGBA [bytes], in linear light, as
/// WCAG and the flash detector count it.
Float64List _luminance(Uint8List bytes) {
  double linear(int value) {
    final encoded = value / 255;
    return encoded <= 0.04045
        ? encoded / 12.92
        : math.pow((encoded + 0.055) / 1.055, 2.4).toDouble();
  }

  return Float64List.fromList([
    for (var i = 0; i < bytes.length; i += 4)
      0.2126 * linear(bytes[i]) +
          0.7152 * linear(bytes[i + 1]) +
          0.0722 * linear(bytes[i + 2]),
  ]);
}

/// RGB bytes of RGBA [bytes], as the flash detector reads a frame.
Uint8List _rgb(Uint8List bytes) => Uint8List.fromList([
  for (var i = 0; i < bytes.length; i += 4) ...[
    bytes[i],
    bytes[i + 1],
    bytes[i + 2],
  ],
]);

/// Plays [picture] through the cycle at [turnsPerSecond] over [seconds] at
/// 30 frames a second, looping as a video does, and returns the detector's
/// verdict with the widest luminance swing and colour change any pixel
/// showed. A rate of 0 holds the hues [_stillTurn] round, as the native
/// effects do.
///
/// The effect fades in over [fadeInSeconds] at the start of each loop where
/// its hues turn; held still it shows at full strength, as
/// `RainbowCycle.strengthAt` (Android) and `RainbowCycle.strength` (iOS,
/// macOS) show it, unless [fadesWhenStill] fades it in there too. A [level]
/// scales its strength at each second of the loop, as the sound would if the
/// effect followed it.
Future<({bool flashes, double swing, int colorChange})> _play(
  ui.FragmentProgram program,
  ui.Image picture, {
  required double turnsPerSecond,
  required double seconds,
  double fadeInSeconds = 0,
  bool fadesWhenStill = false,
  double Function(double seconds)? level,
}) async {
  final pixels = picture.width * picture.height;
  final detector = FlashDetector();
  final lowest = Float64List(pixels)..fillRange(0, pixels, double.infinity);
  final highest = Float64List(pixels)
    ..fillRange(0, pixels, double.negativeInfinity);
  final original = await _bytesOf(picture);
  var colorChange = 0;
  final frames = (seconds * _framesPerSecond).round();
  for (var frame = 0; frame < frames; frame++) {
    final time = frame / _framesPerSecond;
    final bytes = await _render(
      program,
      picture,
      angle: turnsPerSecond > 0
          ? _angleAt(time, turnsPerSecond)
          : 2 * math.pi * _stillTurn,
      intensity:
          (turnsPerSecond > 0 || fadesWhenStill
              ? _fadedIn(time, fadeInSeconds)
              : 1) *
          (level?.call(time) ?? 1),
    );
    final luminance = _luminance(bytes);
    for (var i = 0; i < pixels; i++) {
      lowest[i] = math.min(lowest[i], luminance[i]);
      highest[i] = math.max(highest[i], luminance[i]);
    }
    for (var i = 0; i < bytes.length; i++) {
      if (i % 4 != 3) {
        colorChange = math.max(colorChange, (bytes[i] - original[i]).abs());
      }
    }
    detector.addFrame(
      rgb: _rgb(bytes),
      width: picture.width,
      height: picture.height,
      time: Duration(microseconds: frame * 1000000 ~/ _framesPerSecond),
    );
  }
  detector.closeLoop();
  var swing = 0.0;
  for (var i = 0; i < pixels; i++) {
    swing = math.max(swing, highest[i] - lowest[i]);
  }
  return (
    flashes: detector.result.exceedsThreshold,
    swing: swing,
    colorChange: colorChange,
  );
}

void main() {
  group('rainbow_cycle.frag', () {
    late ui.FragmentProgram program;

    setUpAll(() async {
      program = await ui.FragmentProgram.fromAsset(_asset);
    });

    group('flash safety', () {
      testWidgets('turns saturated full-screen colours at its fastest over the '
          'longest video without a flash, keeping every pixel within the 0.1 '
          'of luminance that counts as half a flash, upright or wide', (
        tester,
      ) async {
        final threshold = const FlashThresholds().minLuminanceChange;
        final fastest = _speed.max * _turnsPerSecond;
        final seconds = VideoEditorConstants.maxDuration.inMicroseconds / 1e6;
        await tester.runAsync(() async {
          for (final (width, height) in const [(36, 64), (64, 36)]) {
            final pictures = await _pictures(width, height);
            for (final MapEntry(key: name, value: picture)
                in pictures.entries) {
              final played = await _play(
                program,
                picture,
                turnsPerSecond: fastest,
                seconds: seconds,
              );
              picture.dispose();
              expect(
                played.flashes,
                isFalse,
                reason: '$name, $width x $height',
              );
              expect(
                played.swing,
                lessThan(threshold / 4),
                reason: '$name, $width x $height',
              );
              // A grey has no hue to turn; every colour visibly changes.
              expect(
                played.colorChange,
                name == 'grey' ? lessThanOrEqualTo(1) : greaterThan(100),
                reason: '$name, $width x $height',
              );
            }
          }
        });
        expect(fastest, closeTo(0.6, 1e-9));
      });

      testWidgets('would flash saturated red if it turned five times a '
          'second, so the detector is watching what the cap prevents', (
        tester,
      ) async {
        await tester.runAsync(() async {
          final picture = (await _pictures(64, 36))['red']!;
          try {
            // Five turns a second lands a 30 fps frame on pure red every
            // turn; the red rule only counts a rise that ends on a red
            // within about 13 degrees of it.
            final played = await _play(
              program,
              picture,
              turnsPerSecond: 5,
              seconds: 3,
            );
            expect(played.flashes, isTrue);
          } finally {
            picture.dispose();
          }
        });
      });

      testWidgets('turns only in whole turns, since a turn cut short jumps '
          'back at its loop and a frame half red and half magenta then '
          'flashes', (tester) async {
        final fastest = _speed.max * _turnsPerSecond;
        await tester.runAsync(() async {
          final pictures = await _pictures(64, 36);
          try {
            // Cut short at the fastest pace, one half turns away from red as
            // the other turns into it and out again, and the first jumps back
            // at the loop: four red changes a loop of the whole frame.
            for (final seconds in const [0.5, 0.6, 0.7]) {
              final cut = await _play(
                program,
                pictures['red | magenta']!,
                turnsPerSecond: fastest,
                seconds: seconds,
              );
              expect(cut.flashes, isTrue, reason: '$seconds s');
              expect(_fittedTurnsPerSecond(_speed.max, seconds), 0);
            }
            // The whole turns the native effects fit into a window never
            // flash, from the shortest one they turn in up to the longest
            // video, at every speed.
            for (final name in const [
              'red',
              'hue ramp',
              'red | magenta',
              'red | yellow',
              'red | magenta | blue',
            ]) {
              for (final seconds in [
                1 / fastest,
                1.7,
                2.0,
                2.5,
                3.2,
                5.0,
                6.3,
              ]) {
                for (final speed in const [0.25, 1.0, 2.0, 3.0]) {
                  final rate = _fittedTurnsPerSecond(speed, seconds);
                  expect(rate, greaterThan(0));
                  expect(rate, lessThanOrEqualTo(fastest + 1e-12));
                  // A whole number of turns over the window.
                  final turns = rate * seconds;
                  expect(turns, closeTo(turns.roundToDouble(), 1e-9));
                  final played = await _play(
                    program,
                    pictures[name]!,
                    turnsPerSecond: rate,
                    seconds: seconds,
                  );
                  expect(
                    played.flashes,
                    isFalse,
                    reason: '$name, $seconds s at $speed',
                  );
                }
              }
            }
          } finally {
            for (final picture in pictures.values) {
              picture.dispose();
            }
          }
        });
      });

      testWidgets('holds the hues still on a video too short to loop a turning '
          'red safely, which turning would flash', (tester) async {
        await tester.runAsync(() async {
          final picture = (await _pictures(64, 36))['red']!;
          try {
            // Nine frames, looping more than three times a second: the hue
            // swings back at every loop.
            final turning = await _play(
              program,
              picture,
              turnsPerSecond: _speed.max * _turnsPerSecond,
              seconds: 0.3,
            );
            expect(turning.flashes, isTrue);
            final still = await _play(
              program,
              picture,
              turnsPerSecond: 0,
              seconds: 0.3,
            );
            expect(still.flashes, isFalse);
            expect(still.colorChange, greaterThan(100));
          } finally {
            picture.dispose();
          }
        });
      });

      testWidgets('shows the hues held still on a video too short to turn at '
          'full strength, since fading them in at every loop would flash a '
          'red', (tester) async {
        await tester.runAsync(() async {
          final picture = (await _pictures(64, 36))['red']!;
          try {
            // Each loop would start on the red and turn away from it within
            // a tenth of a second, a red change at every loop.
            final faded = await _play(
              program,
              picture,
              turnsPerSecond: 0,
              seconds: 0.3,
              fadeInSeconds: 0.1,
              fadesWhenStill: true,
            );
            expect(faded.flashes, isTrue);
            final held = await _play(
              program,
              picture,
              turnsPerSecond: 0,
              seconds: 0.3,
              fadeInSeconds: 0.1,
            );
            expect(held.flashes, isFalse);
            expect(held.colorChange, greaterThan(100));
          } finally {
            picture.dispose();
          }
        });
      });

      testWidgets('fades a turning red in over the shortest window it turns '
          'in at its fastest without a flash', (tester) async {
        await tester.runAsync(() async {
          final picture = (await _pictures(64, 36))['red']!;
          try {
            // A second and two thirds holds one whole turn at the fastest
            // pace, which starts and ends on the picture as it is, where the
            // fade in starts.
            final fastest = _speed.max * _turnsPerSecond;
            expect(
              _fittedTurnsPerSecond(_speed.max, 1 / fastest),
              closeTo(fastest, 1e-12),
            );
            final played = await _play(
              program,
              picture,
              turnsPerSecond: fastest,
              seconds: 1 / fastest,
              fadeInSeconds: 0.1,
            );
            expect(played.flashes, isFalse);
          } finally {
            picture.dispose();
          }
        });
      });

      testWidgets('does not follow the sound, whose pulses on top of a turn '
          'would flash a red', (tester) async {
        expect(EditorEffectType.rainbowCycle.canFollowSound, isFalse);
        await tester.runAsync(() async {
          final picture = (await _pictures(64, 36))['red']!;
          try {
            // Two seconds at the top speed hold one whole turn. A sound loud
            // at the start of every half second, sinking over 0.4 s and
            // rising again just before the next, as the envelope allows,
            // swings the turned colours out and back in twice a second, a
            // red change at each rise and fall.
            double sound(double seconds) {
              final into = seconds % 0.5;
              return into < 0.4
                  ? 1 - into / 0.4
                  : into < 0.43
                  ? 0
                  : 1;
            }

            final rate = _fittedTurnsPerSecond(_speed.max, 2);
            expect(rate, closeTo(0.5, 1e-12));
            final followed = await _play(
              program,
              picture,
              turnsPerSecond: rate,
              seconds: 2,
              level: sound,
            );
            expect(followed.flashes, isTrue);
            final unfollowed = await _play(
              program,
              picture,
              turnsPerSecond: rate,
              seconds: 2,
            );
            expect(unfollowed.flashes, isFalse);
          } finally {
            picture.dispose();
          }
        });
      });
    });

    group('cycle', () {
      testWidgets('leaves the picture as it is at no angle and after a whole '
          'turn, so the window loops without a jump', (tester) async {
        await tester.runAsync(() async {
          final picture = (await _pictures(36, 64))['hue ramp']!;
          try {
            final original = await _bytesOf(picture);
            for (final angle in const [0.0, 2 * math.pi]) {
              final bytes = await _render(program, picture, angle: angle);
              var off = 0;
              for (var i = 0; i < bytes.length; i++) {
                off = math.max(off, (bytes[i] - original[i]).abs());
              }
              expect(off, lessThanOrEqualTo(1), reason: 'angle $angle');
            }
          } finally {
            picture.dispose();
          }
        });
      });

      testWidgets('leaves the picture as it is at no intensity', (
        tester,
      ) async {
        await tester.runAsync(() async {
          final picture = (await _pictures(36, 64))['hue ramp']!;
          try {
            final original = await _bytesOf(picture);
            final bytes = await _render(
              program,
              picture,
              angle: math.pi,
              intensity: 0,
            );
            var off = 0;
            for (var i = 0; i < bytes.length; i++) {
              off = math.max(off, (bytes[i] - original[i]).abs());
            }
            expect(off, lessThanOrEqualTo(1));
          } finally {
            picture.dispose();
          }
        });
      });

      testWidgets('turns red away from red half a turn on', (tester) async {
        await tester.runAsync(() async {
          final picture = (await _pictures(36, 64))['red']!;
          try {
            final bytes = await _render(program, picture, angle: math.pi);
            // Half a turn from red is a cyan of the same luminance.
            expect(bytes[0], lessThan(bytes[1]));
            expect(bytes[0], lessThan(bytes[2]));
          } finally {
            picture.dispose();
          }
        });
      });
    });
  });
}
