// ABOUTME: Holds the three copies of an effect's shader together: the Android
// ABOUTME: GLSL, the Metal kernel and the picker's fragment shader.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/divine_clip_transition.dart';
import 'package:openvine/utils/emoji_atlas.dart';

/// The effects whose three shaders are one text but for each language's names,
/// by the name of their picker shader.
const _effects = {
  'instant_photo': 'InstantPhoto',
  'webcam': 'Webcam',
  'broken_screen': 'BrokenScreen',
  'digital_rain': 'DigitalRain',
  'chalkboard': 'Chalkboard',
  'underwater': 'Underwater',
  'black_hole': 'BlackHole',
  'insect_eye': 'InsectEye',
  'star_glint': 'StarGlint',
  'tilt_3d': 'Tilt3d',
  'frozen_window': 'FrozenWindow',
  'pixel_dust': 'PixelDust',
  'robot_vision': 'RobotVision',
  'knitted': 'Knitted',
  'line_relief': 'LineRelief',
  'funhouse_mirror': 'FunhouseMirror',
  'mirror_lake': 'MirrorLake',
  'frost': 'Frost',
  'neon_frame': 'NeonFrame',
  'passing_car': 'PassingCar',
  'photo_rain': 'PhotoRain',
  'scratch_art': 'ScratchArt',
  'vinyl': 'Vinyl',
  'sandstorm': 'Sandstorm',
  'day_night': 'DayNight',
  'four_seasons': 'FourSeasons',
  'video_cube': 'VideoCube',
  'sand_drawing': 'SandDrawing',
  'snow_cover': 'SnowCover',
  'sparkler': 'Sparkler',
  'ghosts': 'Ghosts',
  'endless_zoom': 'EndlessZoom',
  'doodle_notebook': 'DoodleNotebook',
  'heart_bokeh': 'HeartBokeh',
  'confetti_cannon': 'ConfettiCannon',
};

String _kotlin(String effect) {
  final file = File(
    'android/app/src/main/kotlin/co/openvine/app/videoeffects/'
    '${effect}VideoEffect.kt',
  ).readAsStringSync();
  return file.split('ShaderVideoEffect.PRELUDE + """')[1].split('"""').first;
}

String _swift(String effect) => File(
  'ios/Runner/${effect}VideoEffect.swift',
).readAsStringSync().split('static let source = """')[1].split('"""').first;

String _picker(String shader) =>
    File('shaders/$shader.frag').readAsStringSync();

/// [source] without comments and line breaks. The Android shader goes through
/// nothing else, so another language's name in it does not pass for its own.
String _plain(String source) => source
    .replaceAll(RegExp('//.*'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// The picker's [source], [_plain] and with its name for the colour it draws
/// put back to the Android one.
String _fromFlutter(String source) => _plain(
  source.replaceAll(RegExp(r'\bfragColor\b'), 'gl_FragColor'),
);

/// The Metal [source], [_plain] and with its names for what the Android GLSL
/// calls something else put back.
String _fromMetal(String source) => _plain(
  source
      .replaceAll('texture2d<float, access::sample> frame, Frame f0, ', '')
      .replaceAll('texture2d<float, access::sample> frame, Frame f, ', '')
      .replaceAll('frame, f0, ', '')
      .replaceAll('frame, f, ', '')
      .replaceAllMapped(RegExp(r'\bfloat([234])\b'), (m) => 'vec${m[1]}')
      .replaceAll('atan2(', 'atan(')
      .replaceAll('static ', '')
      .replaceAll('constant ', 'const ')
      .replaceAllMapped(
        RegExp(r'target\.write\((.*), gid\);'),
        (m) => 'gl_FragColor = ${m[1]};',
      ),
);

/// How each copy gets to its pixel, before the text they share.
const _kotlinPixel = 'vec2 p = vTexCoord * uSize; ';
const _pickerPixel =
    'vec2 fragCoord = FlutterFragCoord().xy; '
    'vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y); ';
const _metalPixel = 'vec2 p = pixelOf(u, gid, target.get_height()); ';

/// The function [name] of [glsl], from its return type to its last brace.
String _functionOf(String glsl, String name) {
  final start = RegExp('(float|vec[234]) $name\\(').firstMatch(glsl)!.start;
  var depth = 0;
  for (var i = glsl.indexOf('{', start); i < glsl.length; i++) {
    if (glsl[i] == '{') depth++;
    if (glsl[i] == '}' && --depth == 0) return glsl.substring(start, i + 1);
  }
  throw StateError('$name never ends');
}

void main() {
  group('effect shader copies', () {
    for (final MapEntry(key: shader, value: effect) in _effects.entries) {
      test('$effect draws the same on Android, on iOS and in the picker', () {
        final kotlin = _plain(_kotlin(effect));
        final picker = _fromFlutter(_picker(shader));
        final swift = _fromMetal(_swift(effect));

        final uniform = RegExp(r'uniform \w+ (u\w+);');
        final uniforms = [
          for (final match in uniform.allMatches(kotlin)) match[1],
        ];
        // The helpers, then what `main` does once it has its pixel.
        final [helpers, body] = kotlin
            .replaceAll(uniform, '')
            .trim()
            .split('void main() { $_kotlinPixel');

        // The picker's own way to a pixel and to the picture comes first.
        final tap = _functionOf(picker, 'tap');
        final afterTap = picker.substring(picker.indexOf(tap) + tap.length);
        expect(afterTap.split('void main() {').map((part) => part.trim()), [
          helpers.trim(),
          '$_pickerPixel$body',
        ]);
        expect(
          [for (final match in uniform.allMatches(picker)) match[1]],
          ['uSize', ...uniforms, 'uTexture'],
        );

        final [swiftHelpers, kernel] = swift.split('kernel void ');
        expect(swiftHelpers.trim(), helpers.trim());
        final [setUp, swiftBody] = kernel.split(_metalPixel);
        expect(swiftBody, body);
        expect([
          for (final match in RegExp(
            r'\w+ (u\w+) = (?:u\[|vec\d\(u\[)',
          ).allMatches(setUp))
            match[1],
        ], uniforms);
      });
    }

    test('draw the streamers, the dandelions, the bats, the star flight and '
        'the colour powder alike', () {
      final kotlin = _plain(_kotlin('Particles'));
      final picker = _fromFlutter(_picker('particles'));
      final swift = _fromMetal(_swift('Particles'));
      for (final particle in [
        'streamers',
        'dandelion',
        'bat',
        'starFlight',
        'colorPowder',
        'lookOf',
      ]) {
        final drawn = _functionOf(kotlin, particle);
        expect(_functionOf(picker, particle), drawn, reason: particle);
        expect(_functionOf(swift, particle), drawn, reason: particle);
      }
      // Which of them a style draws.
      final body = kotlin.split(_kotlinPixel)[1];
      expect(picker.split(_pickerPixel)[1], body);
      expect(swift.split(_metalPixel)[1], body);
    });

    test('draw the emoji mosaic alike', () {
      final kotlin = _plain(_kotlin('EmojiMosaic'));
      final picker = _fromFlutter(_picker('emoji_mosaic'));
      final swift = _fromMetal(_swift('EmojiMosaic'));

      final body = kotlin.split(_kotlinPixel)[1];
      expect(picker.split(_pickerPixel)[1], body);
      expect(
        swift
            .split(_metalPixel)[1]
            .replaceAll('atlas(emoji, ', 'atlas(')
            .replaceAll('vec4 seen = ', 'vec4 emoji = ')
            .replaceAll('seen.', 'emoji.'),
        body,
      );

      // The same emoji in the same order, so a tile shows what the effect does.
      List<String> emoji(String path, String start) =>
          File(path)
              .readAsStringSync()
              .split(start)[1]
              .split(RegExp("""\"\"\"|'''"""))[1]
              .trim()
              .split(RegExp(r'\s+'));
      expect(
        emoji(
          'android/app/src/main/kotlin/co/openvine/app/videoeffects/'
              'EmojiMosaicVideoEffect.kt',
          'val EMOJI: List<String> = ',
        ),
        emojiAtlasEmoji,
      );
      expect(
        emoji(
          'ios/Runner/EmojiMosaicVideoEffect.swift',
          'static let emoji: [String] = ',
        ),
        emojiAtlasEmoji,
      );
    });

    test('draw the burning motion alike', () {
      // Each copy has a way of its own to the earlier frames, `earlier`.
      String own(String glsl) =>
          glsl.replaceFirst(_functionOf(glsl, 'earlier'), '');
      const earlier = 'earlier0, earlier1, earlier2, f0, ';
      final kotlin = own(
        _plain(
          File(
                'android/app/src/main/kotlin/co/openvine/app/videoeffects/'
                'BurningMotionVideoEffect.kt',
              )
              .readAsStringSync()
              .split('EarlierFramesShaderEffect.prelude(3) + """')[1]
              .split('"""')
              .first,
        ),
      );
      final picker = own(_fromFlutter(_picker('burning_motion')));
      final swift = own(
        _fromMetal(_swift('BurningMotion'))
            .replaceAll(earlier, '')
            .replaceAll(
              RegExp(
                r'(texture2d<float, access::sample> earlier\d, )+Frame f0, ',
              ),
              '',
            ),
      );

      for (final helper in ['noise', 'moved']) {
        final drawn = _functionOf(kotlin, helper);
        expect(_functionOf(picker, helper), drawn, reason: helper);
        expect(_functionOf(swift, helper), drawn, reason: helper);
      }
      final body = kotlin.split(_kotlinPixel)[1];
      expect(picker.split(_pickerPixel)[1], body);
      expect(swift.split(_metalPixel)[1], body);
    });

    test('draw the zoetrope alike', () {
      // Each copy has a way of its own to the earlier frames, `earlier`, and
      // the picker, which has none, shifts the picture by `uShift` instead.
      String own(String glsl) =>
          glsl.replaceFirst(_functionOf(glsl, 'earlier'), '');
      const frames = 'earlier0, earlier1, earlier2, earlier3, earlier4, ';
      final kotlin = own(
        _plain(
          File(
                'android/app/src/main/kotlin/co/openvine/app/videoeffects/'
                'ZoetropeVideoEffect.kt',
              )
              .readAsStringSync()
              .split('EarlierFramesShaderEffect.prelude(5) + """')[1]
              .split('"""')
              .first,
        ),
      );
      final picker = own(_fromFlutter(_picker('zoetrope')));
      final swift = own(
        _fromMetal(
          _swift('Zoetrope').replaceAll('earlier(frame, $frames', 'earlier('),
        ).replaceAll('earlier(f0, ', 'earlier('),
      );

      for (final helper in ['cylinder', 'slit']) {
        final drawn = _functionOf(kotlin, helper);
        expect(_functionOf(picker, helper), drawn, reason: helper);
        expect(_functionOf(swift, helper), drawn, reason: helper);
      }
      final size = RegExp(r'const float (k\w+) = ([\d.]+);');
      Map<String, String> sizes(String glsl) => {
        for (final match in size.allMatches(glsl)) match[1]!: match[2]!,
      };
      expect(sizes(kotlin).keys, ['kHigh', 'kStrip', 'kSlit']);
      expect(sizes(picker), sizes(kotlin));
      expect(sizes(swift), sizes(kotlin));
      final body = kotlin.split(_kotlinPixel)[1];
      expect(picker.split(_pickerPixel)[1], body);
      expect(swift.split(_metalPixel)[1], body);
    });

    test('draw the opening eyes, the spreading ink, the zipper, the burning '
        'paper, the fogged up glass, the wiped snow, the scratch card, the '
        'balloons, the clouds and the rose petals alike', () {
      // These looks are the last branches before the colour is written.
      String looks(String glsl) => glsl
          .replaceAllMapped(
            RegExp(r'\b(style|shape|swing|progress|time)\b'),
            (m) => 'u${m[1]![0].toUpperCase()}${m[1]!.substring(1)}',
          )
          .replaceAll('f.size', 'uSize')
          .split('if (uStyle > 10.5 && uStyle < 11.5) {')[1]
          .split('gl_FragColor')
          .first
          .trim();

      final drawn = looks(_plain(_kotlin('IntroOutro')));
      expect(drawn, contains('float open = '));
      expect(drawn, contains('vec3 ink = '));
      expect(drawn, contains('vec3 denim = '));
      expect(drawn, contains('float burnt = '));
      expect(drawn, contains('uStyle > 14.5'));
      expect(drawn, contains('uStyle > 15.5'));
      expect(drawn, contains('vec3 silver = '));
      expect(drawn, contains('float knot = '));
      expect(drawn, contains('vec3 puff = '));
      expect(drawn, contains('vec3 skin = hue * cup'));
      expect(looks(_fromFlutter(_picker('intro_outro'))), drawn);
      expect(looks(_fromMetal(_swift('IntroOutro'))), drawn);
    });

    test('draw the lenticular card alike', () {
      String card(String source) {
        final body = source.substring(source.indexOf('float s = min('));
        final end = body.indexOf('gl_FragColor = vec4(color, 1.0);');
        return body.substring(0, end);
      }

      String native(String path, String effect) =>
          File(path)
              .readAsStringSync()
              .split(RegExp('(final )?class $effect\\b'))
              .last;

      final drawn = card(
        _plain(
          native(
            'android/app/src/main/kotlin/co/openvine/app/videoeffects/'
                'TimeVideoEffects.kt',
            'LenticularVideoEffect',
          ),
        ),
      );
      expect(drawn, contains('float lens = '));
      expect(card(_fromFlutter(_picker('lenticular'))), drawn);
      expect(
        card(
          _fromMetal(
            native(
              'ios/Runner/TimeVideoEffects.swift',
              'LenticularVideoEffect',
            ),
          ).replaceAll('earlierAt(earlier0, f0, ', 'earlier('),
        ),
        drawn,
      );
    });

    for (final transition in DivineClipTransition.values) {
      test('draw the ${transition.name} transition alike', () {
        final name = transition.name.toUpperCase();
        final kotlin = _plain(
          File(
                'android/app/src/main/kotlin/co/openvine/app/videoeffects/'
                'DivineClipTransitions.kt',
              )
              .readAsStringSync()
              .split('${name}_SHADER = PRELUDE + """')[1]
              .split(
                '"""',
              )
              .first,
        );
        final [helpers, body] = kotlin.split('void main() { $_kotlinPixel');

        final picker = _fromFlutter(
          File(transition.previewShader).readAsStringSync(),
        );
        final incoming = _functionOf(picker, 'incoming');
        expect(
          picker
              .substring(picker.indexOf(incoming) + incoming.length)
              .split('void main() {')
              .map((part) => part.trim()),
          [helpers.trim(), '$_pickerPixel$body'],
        );

        final swift = _fromMetal(
          File('ios/Runner/DivineClipTransitions.swift')
              .readAsStringSync()
              .split('let ${transition.name}Source = """')[1]
              .split('"""')
              .first
              .replaceAll(
                'texture2d<float, access::sample> from, Frame f0, ',
                '',
              )
              .replaceAll('from, f0, ', '')
              .replaceAll('to, f0, ', '')
              .replaceAll('outgoingAt(', 'outgoing(')
              .replaceAll('incomingAt(', 'incoming('),
        );
        final [swiftHelpers, kernel] = swift.split('kernel void ');
        expect(swiftHelpers.trim(), helpers.trim());
        expect(kernel.split(_metalPixel)[1], body);
      });
    }
  });
}
