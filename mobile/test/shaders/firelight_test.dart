// ABOUTME: Renders the firelight shader frame by frame and holds its flicker to
// ABOUTME: the flash detector's limits at the strongest and fastest settings.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show VideoEffectParams;

/// The firelight's picker shader, which `FirelightVideoEffect` copies on
/// Android, iOS and macOS; the iOS `RunnerTests` hold the Metal kernel to the
/// same formulas.
const _asset = 'shaders/firelight.frag';

const _framesPerSecond = 30;

/// The amber the catalog starts the fire at, as red, green and blue.
const List<double> _amber = [1.0, 138 / 255, 46 / 255];

/// The pictures the effect is checked on, each [width] × [height]: flat
/// greys from black to white, and a ramp across them, since the flicker
/// moves a bright pixel's luminance furthest and a dark one's least.
Future<Map<String, ui.Image>> _pictures(int width, int height) async => {
  for (final grey in const [0, 64, 128, 192, 255])
    'grey $grey': await _draw(
      width,
      height,
      ui.Paint()..color = ui.Color.fromARGB(255, grey, grey, grey),
    ),
  'ramp': await _draw(
    width,
    height,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset.zero,
        ui.Offset(width.toDouble(), height.toDouble()),
        const [ui.Color(0xFF000000), ui.Color(0xFFFFFFFF)],
      ),
  ),
};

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

/// [picture] with the firelight on it, [seconds] into a [loop] long window,
/// as RGBA bytes.
Future<Uint8List> _render(
  ui.FragmentProgram program,
  ui.Image picture, {
  required double seconds,
  required double loop,
  required double flicker,
  required double speed,
  List<double> color = _amber,
  double? reach,
  double? center,
}) async {
  final width = picture.width.toDouble();
  final height = picture.height.toDouble();
  final shader = program.fragmentShader();
  final values = [
    width,
    height,
    1.0,
    seconds,
    loop,
    center ?? _default(EffectSettingKeys.centerX),
    ...color,
    reach ?? _default(EffectSettingKeys.reach),
    flicker,
    speed,
  ];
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

EffectSliderSetting _setting(String key) =>
    effectSettingOf(EditorEffectType.firelight, key)! as EffectSliderSetting;

double _default(String key) => _setting(key).defaultValue;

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

void main() {
  group('firelight.frag', () {
    late ui.FragmentProgram program;

    setUpAll(() async {
      program = await ui.FragmentProgram.fromAsset(_asset);
    });

    group('flicker', () {
      testWidgets('never moves a pixel by the 0.1 of luminance that counts as '
          'half a flash, at the strongest and fastest flicker over the '
          'longest video, upright or wide', (tester) async {
        final threshold = const FlashThresholds().minLuminanceChange;
        final flicker = _setting(VideoEffectParams.flicker).max;
        final speed = _setting(EffectSettingKeys.speed).max;
        final loop = VideoEditorConstants.maxDuration.inMicroseconds / 1e6;
        final frames = (loop * _framesPerSecond).floor();
        var widest = 0.0;
        await tester.runAsync(() async {
          for (final (width, height) in const [(36, 64), (64, 36)]) {
            final pictures = await _pictures(width, height);
            for (final MapEntry(key: name, value: picture)
                in pictures.entries) {
              final detector = FlashDetector();
              final lowest = Float64List(width * height)
                ..fillRange(0, width * height, double.infinity);
              final highest = Float64List(width * height)
                ..fillRange(0, width * height, double.negativeInfinity);
              for (var frame = 0; frame <= frames; frame++) {
                final bytes = await _render(
                  program,
                  picture,
                  seconds: frame / _framesPerSecond,
                  loop: loop,
                  flicker: flicker,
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
                  time: Duration(
                    microseconds: frame * 1000000 ~/ _framesPerSecond,
                  ),
                );
              }
              detector.closeLoop();
              var swing = 0.0;
              for (var i = 0; i < lowest.length; i++) {
                swing = math.max(swing, highest[i] - lowest[i]);
              }
              widest = math.max(widest, swing);
              expect(
                swing,
                lessThan(threshold),
                reason: '$name, $width x $height',
              );
              expect(
                detector.result.exceedsThreshold,
                isFalse,
                reason: '$name, $width x $height',
              );
            }
          }
        });
        // The flicker shows: some pixel brightens and dims by a good share
        // of what the limit leaves it.
        expect(widest, greaterThan(threshold / 4));
      });

      testWidgets('limits saturated red flicker on red footage', (
        tester,
      ) async {
        final flicker = _setting(VideoEffectParams.flicker).max;
        final speed = _setting(EffectSettingKeys.speed).max;
        final loop = VideoEditorConstants.maxDuration.inMicroseconds / 1e6;
        const width = 64;
        const height = 36;
        await tester.runAsync(() async {
          final picture = await _draw(
            width,
            height,
            ui.Paint()..color = const ui.Color(0xFFFF0000),
          );
          try {
            final detector = FlashDetector();
            final frames = (loop * _framesPerSecond).floor();
            for (var frame = 0; frame <= frames; frame++) {
              final bytes = await _render(
                program,
                picture,
                seconds: frame / _framesPerSecond,
                loop: loop,
                flicker: flicker,
                speed: speed,
                color: const [1, 0, 0],
                center: 1,
                reach: 1,
              );
              detector.addFrame(
                rgb: _rgb(bytes),
                width: width,
                height: height,
                time: Duration(
                  microseconds: frame * 1000000 ~/ _framesPerSecond,
                ),
              );
            }
            detector.closeLoop();
            expect(detector.result.exceedsThreshold, isFalse);
          } finally {
            picture.dispose();
          }
        });
      });

      testWidgets('holds the light steady with no flicker', (tester) async {
        await tester.runAsync(() async {
          final picture = (await _pictures(36, 64))['grey 128']!;
          final first = await _render(
            program,
            picture,
            seconds: 0,
            loop: 0,
            flicker: 0,
            speed: 1,
          );
          final later = await _render(
            program,
            picture,
            seconds: 2.7,
            loop: 0,
            flicker: 0,
            speed: 1,
          );
          expect(later, first);
        });
      });

      testWidgets('ends its window as it began, so a video looping over it '
          'does not jump, and flickers in between', (tester) async {
        await tester.runAsync(() async {
          final picture = (await _pictures(36, 64))['ramp']!;
          final flicker = _setting(VideoEffectParams.flicker).max;
          Future<Uint8List> at(double seconds) => _render(
            program,
            picture,
            seconds: seconds,
            loop: 4.5,
            flicker: flicker,
            speed: 1.7,
          );
          final start = await at(0);
          final end = await at(4.5);
          final middle = await at(2.2);
          var endOff = 0;
          var middleOff = 0;
          for (var i = 0; i < start.length; i++) {
            endOff = math.max(endOff, (end[i] - start[i]).abs());
            middleOff = math.max(middleOff, (middle[i] - start[i]).abs());
          }
          expect(endOff, lessThanOrEqualTo(1));
          expect(middleOff, greaterThan(4));
        });
      });
    });
  });
}
