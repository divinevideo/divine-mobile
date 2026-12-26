// ABOUTME: Renders the paper planes of the particles shader frame by frame:
// ABOUTME: more intensity flies more of them, and they never flash.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';

/// The particles' picker shader, which `ParticlesVideoEffect` copies on
/// Android, iOS and macOS; the iOS `RunnerTests` hold the Metal kernel to the
/// same formulas.
const _asset = 'shaders/particles.frag';

/// The style the shader draws the paper planes in.
const _paperPlanes = 20.0;

const _framesPerSecond = 30;

Future<ui.Image> _flat(int width, int height, int grey) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = ui.Color.fromARGB(255, grey, grey, grey),
  );
  return recorder.endRecording().toImage(width, height);
}

/// [picture] with the paper planes on it, [seconds] into the effect, as RGBA
/// bytes.
Future<Uint8List> _render(
  ui.FragmentProgram program,
  ui.Image picture, {
  required double seconds,
  required double intensity,
  double size = 1,
  double speed = 1,
}) async {
  final width = picture.width.toDouble();
  final height = picture.height.toDouble();
  final shader = program.fragmentShader();
  final values = [
    width,
    height,
    intensity,
    seconds,
    _paperPlanes,
    size,
    speed,
    0.0,
    1.0,
    // No fireworks: each of the twelve bursts long before its rocket rises.
    for (var slot = 0; slot < 12; slot++) ...[-1000.0, 0.0],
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

double _max(String key) =>
    (effectSettingOf(EditorEffectType.paperPlanes, key)! as EffectSliderSetting)
        .max;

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
  group('particles.frag paper planes', () {
    late ui.FragmentProgram program;

    setUpAll(() async {
      program = await ui.FragmentProgram.fromAsset(_asset);
    });

    testWidgets('flies more planes over more of the picture the more '
        'intensity', (tester) async {
      await tester.runAsync(() async {
        const width = 72;
        const height = 128;
        final picture = await _flat(width, height, 128);
        try {
          // How many pixel-frames the planes and their shadows change, once
          // a second over the longest video.
          Future<int> covered(double intensity) async {
            var count = 0;
            for (var second = 0; second <= 6; second++) {
              final bytes = await _render(
                program,
                picture,
                seconds: second.toDouble(),
                intensity: intensity,
              );
              for (var i = 0; i < bytes.length; i += 4) {
                if (bytes[i] != 128) count++;
              }
            }
            return count;
          }

          final one = await covered(0.1);
          final two = await covered(0.5);
          final six = await covered(1);
          expect(one, greaterThan(0));
          expect(two, greaterThan(one));
          expect(six, greaterThan(2 * two));
        } finally {
          picture.dispose();
        }
      });
    });

    testWidgets('never flash, with the most, the largest and the fastest '
        'planes over the longest video, on black and on white, upright and '
        'wide', (tester) async {
      final threshold = const FlashThresholds().minLuminanceChange;
      final size = _max(EffectSettingKeys.size);
      final speed = _max(EffectSettingKeys.speed);
      final seconds = VideoEditorConstants.maxDuration.inMicroseconds / 1e6;
      final frames = (seconds * _framesPerSecond).floor();
      await tester.runAsync(() async {
        for (final (width, height) in const [(36, 64), (64, 36)]) {
          for (final grey in const [0, 255]) {
            final picture = await _flat(width, height, grey);
            try {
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
                  intensity: 1,
                  size: size,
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
              // The planes show: on black a plane lights pixels up, on white
              // its shadow and its shaded wing darken them, by more than a
              // flash's change.
              var swing = 0.0;
              for (var i = 0; i < lowest.length; i++) {
                swing = math.max(swing, highest[i] - lowest[i]);
              }
              expect(
                swing,
                greaterThan(threshold),
                reason: 'grey $grey, $width x $height',
              );
              expect(
                detector.result.exceedsThreshold,
                isFalse,
                reason: 'grey $grey, $width x $height',
              );
            } finally {
              picture.dispose();
            }
          }
        }
      });
    });
  });
}
