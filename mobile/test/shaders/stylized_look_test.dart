// ABOUTME: Renders the stylized look shader and checks that cyberpunk and
// ABOUTME: vaporwave grade shadows, highlights and contrast as each look reads.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

/// The stylized looks' picker shader, which `StylizedLookVideoEffect` copies
/// on Android, iOS and macOS; the iOS `RunnerTests` hold the Metal kernel to
/// the same formulas.
const _asset = 'shaders/stylized_look.frag';

const _cyberpunk = 0.0;
const _vaporwave = 1.0;

/// A grey of [level] filling a 32 × 32 picture.
Future<ui.Image> _grey(int level) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    const ui.Rect.fromLTWH(0, 0, 32, 32),
    ui.Paint()..color = ui.Color.fromARGB(255, level, level, level),
  );
  return recorder.endRecording().toImage(32, 32);
}

/// The centre pixel of the grey [level] graded in [style] at [intensity], as
/// red, green and blue bytes.
Future<List<int>> _graded(
  ui.FragmentProgram program,
  int level, {
  required double style,
  double intensity = 1,
}) async {
  final picture = await _grey(level);
  final shader = program.fragmentShader();
  final values = [32.0, 32.0, intensity, style];
  for (var i = 0; i < values.length; i++) {
    shader.setFloat(i, values[i]);
  }
  shader.setImageSampler(0, picture);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    const ui.Rect.fromLTWH(0, 0, 32, 32),
    ui.Paint()..shader = shader,
  );
  final image = await recorder.endRecording().toImage(32, 32);
  final bytes = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  picture.dispose();
  shader.dispose();
  const centre = (16 * 32 + 16) * 4;
  return Uint8List.sublistView(bytes, centre, centre + 3);
}

void main() {
  group('stylized_look.frag', () {
    late ui.FragmentProgram program;

    setUpAll(() async {
      program = await ui.FragmentProgram.fromAsset(_asset);
    });

    group('cyberpunk', () {
      testWidgets('keeps black deep and turns dark greys cyan', (
        tester,
      ) async {
        await tester.runAsync(() async {
          final black = await _graded(program, 0, style: _cyberpunk);
          expect(black.reduce((a, b) => a > b ? a : b), lessThan(24));

          final [r, g, b] = await _graded(program, 50, style: _cyberpunk);
          expect(g, greaterThan(r));
          expect(b, greaterThan(r));
        });
      });

      testWidgets('turns bright greys hot pink', (tester) async {
        await tester.runAsync(() async {
          final [r, g, b] = await _graded(program, 210, style: _cyberpunk);
          expect(r, greaterThan(g + 30));
          expect(b, greaterThan(g));
        });
      });
    });

    group('vaporwave', () {
      testWidgets('lifts black to a lavender and softens contrast', (
        tester,
      ) async {
        await tester.runAsync(() async {
          final [r, g, b] = await _graded(program, 0, style: _vaporwave);
          expect(r, greaterThan(40));
          expect(b, greaterThan(g));
          expect(b, greaterThan(r));

          final white = await _graded(program, 255, style: _vaporwave);
          expect(white.reduce((a, b) => a < b ? a : b), lessThan(255));
          final cyberWhite = await _graded(program, 255, style: _cyberpunk);
          final vaporBlack = [r, g, b].reduce((a, b) => a + b);
          final cyberBlack = (await _graded(
            program,
            0,
            style: _cyberpunk,
          )).reduce((a, b) => a + b);
          // Vaporwave spans less from black to white than cyberpunk does.
          expect(
            white.reduce((a, b) => a + b) - vaporBlack,
            lessThan(cyberWhite.reduce((a, b) => a + b) - cyberBlack),
          );
        });
      });

      testWidgets('turns bright greys turquoise', (tester) async {
        await tester.runAsync(() async {
          final [r, g, b] = await _graded(program, 225, style: _vaporwave);
          expect(g, greaterThan(r));
          expect(b, greaterThan(r));
        });
      });
    });

    testWidgets('leaves the picture as it is at no intensity', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (final style in const [_cyberpunk, _vaporwave]) {
          for (final level in const [0, 90, 200]) {
            final graded = await _graded(
              program,
              level,
              style: style,
              intensity: 0,
            );
            for (final channel in graded) {
              expect(
                (channel - level).abs(),
                lessThanOrEqualTo(1),
                reason: 'style $style, grey $level',
              );
            }
          }
        }
      });
    });
  });
}
