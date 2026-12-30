// ABOUTME: Renders effects that move, frame by frame, and checks that they
// ABOUTME: show, never flash, and leave the picture alone when off.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/divine_clip_transition.dart';

const _framesPerSecond = 30;
const _width = 36;
const _height = 64;

/// How long each effect is watched: they move alike all through their window.
const _seconds = 3;

/// The uniforms after `uSize` an effect has some seconds into its window, at an
/// intensity and at the settings that move it the most, as its native
/// `VideoEffect` works them out.
typedef _Uniforms = List<double> Function(double seconds, double intensity);

/// No fireworks: each of the twelve bursts long before its rocket rises.
final List<double> _noBursts = [
  for (var slot = 0; slot < 12; slot++) ...[-1000.0, 0.0],
];

/// Particles of [style] at their largest and fastest.
_Uniforms _particles(double style) =>
    (seconds, intensity) => [
      intensity,
      seconds,
      style,
      2.5,
      3,
      1,
      1,
      ..._noBursts,
    ];

final Map<String, (String, _Uniforms)> _effects = {
  'instant photo': ('instant_photo', (t, k) => [k, math.min(1, t / 0.2)]),
  'webcam': (
    'webcam',
    (t, k) => [k, 2, 2, (t * 12).floorToDouble()],
  ),
  'digital rain': ('digital_rain', (t, k) => [k, t, 2.5, 3, 1, 1, 1]),
  'underwater': ('underwater', (t, k) => [k, 3 * t, 0]),
  'black hole': ('black_hole', (t, k) => [k, 0.5, 0.5, 2, 2.7 * t, 1, 1, 1]),
  '3D tilt': (
    'tilt_3d',
    (t, k) {
      final phase = 2 * math.pi * 3 * t / 3.2;
      const reach = 30 * math.pi / 180;
      return [
        k,
        k * reach * math.sin(phase),
        k * reach * 0.6 * math.sin(phase + 1.2),
      ];
    },
  ),
  'streamers': ('particles', _particles(21)),
  'dandelions': ('particles', _particles(22)),
  'bats': ('particles', _particles(23)),
  'star flight': ('particles', _particles(24)),
  'color powder': ('particles', _particles(25)),
  'frozen window': ('frozen_window', (t, k) => [k, 3 * t, 2]),
  'pixel dust': ('pixel_dust', (t, k) => [k, 3 * t, 2]),
  'robot vision': (
    'robot_vision',
    (t, k) => [k, t, 2, 0.5, 0.5, 1, 0.12, 0.08],
  ),
  'funhouse mirror': ('funhouse_mirror', (t, k) => [k, 3 * t, 2]),
  'mirror lake': ('mirror_lake', (t, k) => [k, 3 * t, 0.8]),
  'frost': ('frost', (t, k) => [k, math.min(1, t / 0.2)]),
  'neon frame': ('neon_frame', (t, k) => [k, t, 2, 1, 1, 1]),
  'passing car': ('passing_car', (t, k) => [k, 3 * t, 1, 1, 1]),
  'photo rain': ('photo_rain', (t, k) => [k, 3 * t, 2]),
  // Its five turns over the window, and formed as soon as it shows.
  'vinyl': ('vinyl', (t, k) => [k, k, 2, -2 * math.pi * 5 * t / 6.3]),
  'sandstorm': ('sandstorm', (t, k) => [k, 3 * t, 1, 1, 1]),
  // Once round over a short video that loops, the fastest they go.
  'day and night': ('day_night', (t, k) => [k, t / _seconds]),
  'four seasons': ('four_seasons', (t, k) => [k, t / _seconds, 9]),
  'cube': (
    'video_cube',
    (t, k) {
      final share = t / _seconds;
      return [
        2 * math.pi * share,
        k * 0.32 * math.sin(2 * math.pi * share),
        k * 2.5 * math.sin(math.pi * share),
      ];
    },
  ),
  'sand drawing': ('sand_drawing', (t, k) => [k, 3 * t, 2]),
  'snow cover': ('snow_cover', (t, k) => [k, 3 * t, t / _seconds]),
  'sparkler': ('sparkler', (t, k) => [k, 3 * t, 2, 0, 0.5, 0.5]),
  'ghosts': ('ghosts', (t, k) => [k, 3 * t, 2]),
  // Everything moves all the time, at its highest and fastest flames.
  'burning motion': (
    'burning_motion',
    (t, k) => [k, 2 * t, 0.2, 1.5, 0.05],
  ),
  // At its fastest, a step a second, once straight and once turned as far as
  // it goes.
  'endless zoom': ('endless_zoom', (t, k) => [k, 0.6, t % 1, 0, 0.5, 0.5]),
  'turned endless zoom': (
    'endless_zoom',
    (t, k) => [k, 0.6, t % 1, math.pi / 4, 0.5, 0.5],
  ),
  // Seven of its ten pictures pass in three seconds.
  'zoetrope': (
    'zoetrope',
    (t, k) => [k, -2 * math.pi * 0.7 * t / _seconds, 0.44, 0.04, 0.07, 0.03],
  ),
  'doodle notebook': (
    'doodle_notebook',
    (t, k) => [k, (t * 8).floorToDouble(), 2, 0.09, 0.17, 0.62],
  ),
  'heart bokeh': ('heart_bokeh', (t, k) => [k, 3 * t, 2, 0.32]),
  // Two shots as close as they come on the beat.
  'confetti cannon': (
    'confetti_cannon',
    (t, k) =>
        t < 2 ? [k, t, -1, 3, 0, 0, 2, 1.3] : [k, t - 2, t, 1, 3, 1, 2, 1.3],
  ),
  'lenticular': (
    'lenticular',
    (t, k) => [k, -math.cos(2 * math.pi * 8 * t / 6.3), 2, 0.02, 3],
  ),
};

/// The uniforms of the intro of look [style] over the first second and its
/// outro over the last of a video of two seconds, as `IntroOutroVideoEffect`
/// works them out but for the swing, which only settles which way the paper
/// burns halfway through.
List<double> _introOutro(double style, double seconds) {
  final p = seconds < 1 ? seconds : seconds - 1;
  final eased = p * p * p * (p * (6 * p - 15) + 10);
  final swing = seconds < 1 ? -0.5 : 0.5;
  return [
    if (seconds < 1) 1 - eased else eased,
    0.5,
    style,
    swing,
    p,
    p,
    0,
  ];
}

/// A picture that is black over its left half and white over its right, or the
/// greys given, so each is large enough to flash on its own.
Future<ui.Image> _halves({int left = 0, int right = 255}) {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  void half(double x, int grey) => canvas.drawRect(
    ui.Rect.fromLTWH(x, 0, _width / 2, _height * 1.0),
    ui.Paint()..color = ui.Color.fromARGB(255, grey, grey, grey),
  );
  half(0, left);
  half(_width / 2, right);
  return recorder.endRecording().toImage(_width, _height);
}

/// A picture that gets lighter from row to row and redder from column to
/// column, so no part of it can stand in for another unseen.
Future<ui.Image> _slopes() {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  for (var y = 0; y < _height; y++) {
    for (var x = 0; x < _width; x++) {
      canvas.drawRect(
        ui.Rect.fromLTWH(x * 1.0, y * 1.0, 1, 1),
        ui.Paint()..color = ui.Color.fromARGB(255, 40 + 5 * x, 30 + 3 * y, 90),
      );
    }
  }
  return recorder.endRecording().toImage(_width, _height);
}

/// [image] as RGB bytes.
Future<Uint8List> _rgbOf(ui.Image image) async {
  final bytes = (await image.toByteData())!.buffer.asUint8List();
  return Uint8List.fromList([
    for (var i = 0; i < bytes.length; i += 4) ...[
      bytes[i],
      bytes[i + 1],
      bytes[i + 2],
    ],
  ]);
}

/// [picture] through [program] with [uniforms] after its size, as RGB bytes.
Future<Uint8List> _render(
  ui.FragmentProgram program,
  ui.Image picture,
  List<double> uniforms, {
  ui.Image? incoming,
}) async {
  final shader = program.fragmentShader();
  final values = [_width.toDouble(), _height.toDouble(), ...uniforms];
  for (var i = 0; i < values.length; i++) {
    shader.setFloat(i, values[i]);
  }
  shader.setImageSampler(0, picture);
  if (incoming != null) shader.setImageSampler(1, incoming);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    const ui.Rect.fromLTWH(0, 0, _width * 1.0, _height * 1.0),
    ui.Paint()..shader = shader,
  );
  final image = await recorder.endRecording().toImage(_width, _height);
  final rgb = await _rgbOf(image);
  image.dispose();
  shader.dispose();
  return rgb;
}

/// The largest difference of any channel between [a] and [b].
int _furthest(Uint8List a, Uint8List b) {
  var furthest = 0;
  for (var i = 0; i < a.length; i++) {
    furthest = math.max(furthest, (a[i] - b[i]).abs());
  }
  return furthest;
}

/// What the flash detector finds in [seconds] of video that loops, drawn over
/// [_halves] by [program], and how far its furthest frame is from its first.
/// A [transition] runs once, from [_halves] into the halves the other way round.
Future<({bool flashes, int moved})> _watch(
  ui.FragmentProgram program,
  List<double> Function(double seconds) uniforms, {
  num seconds = _seconds,
  bool transition = false,
}) async {
  final picture = await _halves();
  final incoming = transition ? await _halves(left: 255, right: 0) : null;
  final detector = FlashDetector();
  Uint8List? first;
  var moved = 0;
  for (var frame = 0; frame < seconds * _framesPerSecond; frame++) {
    final rgb = await _render(
      program,
      picture,
      uniforms(frame / _framesPerSecond),
      incoming: incoming,
    );
    first ??= rgb;
    moved = math.max(moved, _furthest(rgb, first));
    detector.addFrame(
      rgb: rgb,
      width: _width,
      height: _height,
      time: Duration(
        microseconds:
            frame * Duration.microsecondsPerSecond ~/ _framesPerSecond,
      ),
    );
  }
  if (!transition) detector.closeLoop();
  picture.dispose();
  incoming?.dispose();
  return (flashes: detector.result.exceedsThreshold, moved: moved);
}

void main() {
  group('moving effects', () {
    for (final MapEntry(key: name, value: (shader, uniforms))
        in _effects.entries) {
      group(name, () {
        late ui.FragmentProgram program;

        setUpAll(() async {
          program = await ui.FragmentProgram.fromAsset('shaders/$shader.frag');
        });

        testWidgets('moves at its fastest without flashing', (tester) async {
          await tester.runAsync(() async {
            final seen = await _watch(program, (t) => uniforms(t, 1));

            expect(seen.moved, greaterThan(20));
            expect(seen.flashes, isFalse);
          });
        });

        testWidgets('leaves the picture as it is at no intensity', (
          tester,
        ) async {
          await tester.runAsync(() async {
            final picture = await _slopes();
            final plain = await _rgbOf(picture);
            for (final seconds in const [0.0, 0.4, 1.3]) {
              final still = await _render(
                program,
                picture,
                uniforms(seconds, 0),
              );
              expect(_furthest(still, plain), lessThanOrEqualTo(1));
            }
            picture.dispose();
          });
        });
      });
    }

    for (final (name, style) in const [
      ('eyes', 11.0),
      ('a zipper', 13.0),
      ('paper', 14.0),
      ('fogged up glass', 15.0),
      ('a snowed in windshield', 16.0),
      ('a scratch card', 17.0),
      ('a wall of balloons', 18.0),
      ('a bank of clouds', 19.0),
      ('a bed of rose petals', 20.0),
    ]) {
      testWidgets(
        '$name that opens and closes a short video that loops does not '
        'flash',
        (tester) async {
          await tester.runAsync(() async {
            final program = await ui.FragmentProgram.fromAsset(
              'shaders/intro_outro.frag',
            );
            final seen = await _watch(
              program,
              (seconds) => _introOutro(style, seconds),
              seconds: 2,
            );

            // Fog is a light grey, everything else goes to black or white.
            expect(seen.moved, greaterThan(150));
            expect(seen.flashes, isFalse);
          });
        },
      );
    }

    for (final transition in DivineClipTransition.values) {
      testWidgets(
        'the ${transition.name} transition turns black into white and white '
        'into black without flashing',
        (tester) async {
          await tester.runAsync(() async {
            final program = await ui.FragmentProgram.fromAsset(
              transition.previewShader,
            );
            for (final length in const [0.3, 0.6, 1.0]) {
              final seen = await _watch(
                program,
                (seconds) => [((seconds - 0.2) / length).clamp(0, 1)],
                seconds: length + 0.4,
                transition: true,
              );

              expect(seen.moved, greaterThan(200), reason: '$length s');
              expect(seen.flashes, isFalse, reason: '$length s');
            }
          });
        },
      );
    }
  });
}
