// ABOUTME: Checks a shader effect before it is published in the effect catalog
// ABOUTME: (#12856): both texts compile, look the same and do not flash.
//
// Run from mobile/, on a Mac:
//
//   dart tools/check_shader_effect.dart <folder>
//
// The folder holds the effect:
//
//   effect.json   its catalog entry without `kind`, `state` and the hashes
//   effect.glsl   the text Android draws it with
//   effect.metal  the text iOS and macOS draw it with; left out when the GLSL
//                 one compiles there as well, as it usually does
//
// `ShaderFileText`, in Kotlin and in Swift, says what a text may read. The
// check puts the same shader around the texts as the app does, from those two
// files. tools/shader_effect_check/example is an effect to start from.
//
// The last line printed is `OK`, and the exit code 0, only when everything
// passed. It signs and uploads nothing. tools/publish_effect_catalog.dart makes
// the same check of every shader effect that is new or changed.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:effect_catalog_repository/effect_catalog_format.dart';
import 'package:flash_detector/flash_detector.dart';

/// The size the texts are compared at: a quarter of a 1080p frame.
const _width = 270;
const _height = 480;

/// The size the flash check looks at, and for how many seconds: longer than a
/// video gets.
const _flashWidth = 72;
const _flashHeight = 128;
const _flashSeconds = 7;
const _framesPerSecond = 30;

/// The most the two texts may differ by, out of 255: on average over a frame,
/// and in all but one pixel of a thousand.
const maxMeanDifference = 1.0;
const maxDifference = 16;

/// The most a barely visible effect may change the frame by, out of 255 on
/// average: one that changes it more jumps into the picture when it fades in.
const maxFaintChange = 8.0;
const _faintIntensity = 0.02;

Future<void> main(List<String> args) async {
  if (args.length != 1) return _usage();
  final problems = await checkShaderEffect(
    Directory(args.single),
    log: stdout.writeln,
  );
  problems.forEach(stderr.writeln);
  if (problems.isNotEmpty) exit(1);
  stdout.writeln('OK');
}

void _usage() {
  stderr.writeln('Usage: dart tools/check_shader_effect.dart <folder>');
  exit(64);
}

/// What is wrong with the effect in [folder]; nothing when it can be
/// published. Says in [log] what it measured.
Future<List<String>> checkShaderEffect(
  Directory folder, {
  void Function(String line)? log,
}) async {
  final (:effect, :problems) = readShaderEffect(folder);
  if (effect == null) return problems;
  final (json: _, :spec, :glslText, :metalText) = effect;

  final work = Directory.systemTemp.createTempSync('shader_effect_check');
  try {
    final renderer = _Renderer(
      spec,
      fragmentShader: fragmentShaderOf(spec, glslText),
      kernel: kernelOf(spec, metalText),
      work: work,
    );
    await renderer.build();
    problems
      ..addAll(await _checkSameLook(renderer, log))
      ..addAll(await _checkFlashes(renderer, log));
  } on _DrawException catch (error) {
    problems.add('$error');
  } finally {
    work.deleteSync(recursive: true);
  }
  return problems;
}

/// What a folder with a shader effect holds: its `effect.json`, what the app
/// makes of it, and its two texts.
typedef ShaderEffect = ({
  Map<String, dynamic> json,
  ShaderSpec spec,
  String glslText,
  String metalText,
});

/// The effect in [folder], or `null` when it cannot be read, and what is wrong
/// with it as far as that shows without drawing it.
({ShaderEffect? effect, List<String> problems}) readShaderEffect(
  Directory folder,
) {
  final glsl = File('${folder.path}/effect.glsl');
  final metal = File('${folder.path}/effect.metal');
  final entry = File('${folder.path}/effect.json');
  for (final file in [entry, glsl]) {
    if (!file.existsSync()) {
      return (effect: null, problems: ['${file.path} is missing']);
    }
  }
  final Object? json;
  try {
    json = jsonDecode(entry.readAsStringSync());
  } on FormatException catch (error) {
    return (
      effect: null,
      problems: ['effect.json is not JSON: ${error.message}'],
    );
  }
  final glslText = glsl.readAsStringSync();
  final metalText = metal.existsSync() ? metal.readAsStringSync() : glslText;
  final (:spec, :problems) = readEntry(
    json,
    glslText: glslText,
    metalText: metalText,
  );
  return (
    effect: spec == null
        ? null
        : (
            json: json! as Map<String, dynamic>,
            spec: spec,
            glslText: glslText,
            metalText: metalText,
          ),
    problems: problems,
  );
}

/// The effect [json] describes with the two texts, as the catalog would hold
/// it, and what is wrong with it.
({ShaderSpec? spec, List<String> problems}) readEntry(
  Object? json, {
  required String glslText,
  required String metalText,
}) {
  final problems = <String>[];
  for (final (name, text) in [
    ('effect.glsl', glslText),
    ('effect.metal', metalText),
  ]) {
    final bytes = utf8.encode(text);
    if (bytes.isEmpty || bytes.length > CatalogFile.maxBytes) {
      problems.add(
        '$name has ${bytes.length} bytes, of ${CatalogFile.maxBytes} at '
        'most',
      );
    }
  }
  if (json is! Map<String, dynamic>) {
    return (spec: null, problems: [...problems, 'effect.json is no object']);
  }
  final id = json['id'];
  if (id is! String || !RegExp(r'^divine\.remoteShader\.\w+$').hasMatch(id)) {
    problems.add('id has to be divine.remoteShader.<name>');
  }
  if (json['name'] case {'en': final String english} when english.isNotEmpty) {
  } else {
    problems.add('name has to have an English one, under "en"');
  }
  // The app would leave them out without a word.
  for (final field in json.keys) {
    if (!_fields.contains(field)) problems.add('unknown field $field');
  }
  if (json['settings'] case final List<dynamic> settings) {
    for (final setting in settings.whereType<Map<String, dynamic>>()) {
      for (final field in setting.keys) {
        if (_settingFields.contains(field)) continue;
        problems.add('${setting['key']}: unknown field $field');
      }
    }
  }
  final spec = ShaderSpec.fromJson({
    ...json,
    'glsl': {'sha256': '${sha256.convert(utf8.encode(glslText))}'},
    'metal': {'sha256': '${sha256.convert(utf8.encode(metalText))}'},
  });
  if (spec == null) {
    problems.add('version, category, flashes or a setting cannot be read');
    return (spec: null, problems: problems);
  }
  if (spec.version < 1) problems.add('version has to be 1 or more');

  const settings = 'lib/models/video_editor/effect_setting.dart';
  final categories = enumNames(
    'lib/models/video_editor/editor_video_effect.dart',
    'EditorEffectCategory',
  );
  // These are drawn by code of their own; see `RemoteShader` in the app.
  const taken = {'time', 'intro', 'outro'};
  if (!categories.contains(spec.category) || taken.contains(spec.category)) {
    problems.add('the picker has no category ${spec.category} for it');
  }
  final labels = enumNames(settings, 'EffectSettingLabel');
  final groups = enumNames(settings, 'EffectSettingGroup');
  final units = enumNames(settings, 'EffectSliderUnit');
  for (final ShaderSetting(:key, :label, :group, :unit) in spec.settings) {
    if (!labels.contains(label)) problems.add('$key: no label $label');
    if (!groups.contains(group)) problems.add('$key: no group $group');
    // The app stores a length of time in microseconds.
    if (unit != null && (!units.contains(unit) || unit == 'seconds')) {
      problems.add('$key: no unit $unit');
    }
  }
  return (spec: spec, problems: problems);
}

const _fields = {'id', 'version', 'name', 'category', 'flashes', 'settings'};
const _settingFields = {
  'type',
  'key',
  'label',
  'group',
  'unit',
  'default',
  'min',
  'max',
};

/// The names of the values of the enum [name] in the app's source [path],
/// which needs Flutter to be imported.
Set<String> enumNames(String path, String name) {
  final body = File(path)
      .readAsStringSync()
      .split('enum $name {')[1]
      .split('\n}')
      .first
      .split(';')
      .first
      .replaceAll(RegExp('//.*'), '');
  return {
    for (final match in RegExp(r'(\w+)\s*(?:\([^)]*\))?\s*(?:,|$)').allMatches(
      body.trim(),
    ))
      match[1]!,
  };
}

const _kotlin = 'android/app/src/main/kotlin/co/openvine/app/videoeffects';

/// The text between the triple quotes after [start] in the source [path].
String _literal(String path, String start) {
  final parts = File(path).readAsStringSync().split('$start"""');
  if (parts.length != 2) throw StateError('$path has no single $start');
  return parts[1].split('"""').first;
}

/// The fragment shader Android draws [spec] with, around [text]; what the
/// Kotlin `ShaderFileText` makes of it.
String fragmentShaderOf(ShaderSpec spec, String text) {
  final prelude = _literal(
    '$_kotlin/ShaderVideoEffect.kt',
    'const val PRELUDE = ',
  );
  final template = _literal(
    '$_kotlin/ShaderFileVideoEffect.kt',
    'const val TEMPLATE = ',
  );
  return prelude +
      template
          .replaceFirst(
            '//INPUTS//',
            [
              for (final input in spec.inputs)
                if (_isColor(input))
                  'uniform vec3 ${input.inputName};'
                else
                  'uniform float ${input.inputName};',
            ].join('\n'),
          )
          .replaceFirst('//EFFECT//', text);
}

/// The name of the kernel in [kernelOf].
const kernelFunction = 'divineShaderFile_';

/// The Metal source iOS and macOS draw [spec] with, around [text]; what the
/// Swift `ShaderFileText` makes of it.
String kernelOf(ShaderSpec spec, String text) {
  final prelude = _literal(
    'ios/Runner/ShaderVideoEffect.swift',
    'static let prelude = ',
  );
  final template = _literal(
    'ios/Runner/ShaderFileVideoEffect.swift',
    'static let template = ',
  );
  return prelude +
      template
          .replaceFirst(
            '//INPUTS//',
            [
              for (final input in spec.inputs)
                '${_isColor(input) ? 'float3' : 'float'} ${input.inputName};',
            ].join('\n'),
          )
          .replaceFirst(
            '//ARGUMENTS//',
            [
              for (final (index, input) in spec.inputs.indexed)
                'u[${index + 4}].${_isColor(input) ? 'xyz' : 'x'},',
            ].join('\n'),
          )
          .replaceFirst('//EFFECT//', text);
}

bool _isColor(ShaderSetting setting) => setting.type == ShaderSettingType.color;

/// Every way the effect is looked at: its defaults, and each setting alone at
/// its lowest and at its highest.
List<Map<String, num>> settingVariants(ShaderSpec spec) => [
  const {},
  for (final setting in spec.settings)
    ...switch (setting.type) {
      ShaderSettingType.slider => [
        {setting.key: setting.min},
        {setting.key: setting.max},
      ],
      ShaderSettingType.toggle => [
        {setting.key: setting.defaultValue == 0 ? 1 : 0},
      ],
      // The most saturated red is what the flash check minds most.
      ShaderSettingType.color => [
        {setting.key: 0xffff0000},
        {setting.key: 0xffffffff},
      ],
      // The highest seed the editor draws.
      ShaderSettingType.shuffle => [
        {setting.key: 9999},
      ],
    },
];

Future<List<String>> _checkSameLook(
  _Renderer renderer,
  void Function(String line)? log,
) async {
  final problems = <String>[];
  final variants = settingVariants(renderer.spec);
  final pictures = renderer.testPictures(_width, _height).take(2).toList();
  final frames = [
    for (final values in variants)
      for (final seconds in const [0.0, 1.3, 9.7])
        for (final intensity in const [_faintIntensity, 1.0])
          (
            picture: 0,
            seconds: seconds,
            intensity: intensity,
            values: values,
          ),
  ];
  final (:glsl, :metal) = await renderer.draw(
    width: _width,
    height: _height,
    pictures: pictures,
    frames: frames,
  );
  final picture = File(pictures.first).readAsBytesSync();
  var worstMean = 0.0;
  var worstPixel = 0;
  var worstFaint = 0.0;
  var strongest = 0.0;
  for (final (index, frame) in frames.indexed) {
    final (:mean, :nearlyAll) = difference(glsl[index], metal[index]);
    worstMean = math.max(worstMean, mean);
    worstPixel = math.max(worstPixel, nearlyAll);
    if (mean > maxMeanDifference || nearlyAll > maxDifference) {
      problems.add(
        'The two texts look different at ${_describe(frame)}: '
        '${mean.toStringAsFixed(2)} of 255 on average, $nearlyAll at most',
      );
    }
    final change = difference(metal[index], picture).mean;
    if (frame.intensity == _faintIntensity) {
      worstFaint = math.max(worstFaint, change);
      if (change > maxFaintChange) {
        problems.add(
          'It does not fade in: at ${_describe(frame)} it already changes the '
          'frame by ${change.toStringAsFixed(1)} of 255',
        );
      }
    } else {
      strongest = math.max(strongest, change);
    }
  }
  if (strongest < 1) problems.add('It does not change the picture');
  log?.call(
    'Android and iOS differ by ${worstMean.toStringAsFixed(2)} of 255 on '
    'average, $worstPixel at most (${frames.length} frames)',
  );
  log?.call(
    'It changes the frame by ${strongest.toStringAsFixed(1)} of 255, and by '
    '${worstFaint.toStringAsFixed(1)} where it is barely there',
  );
  return problems;
}

String _describe(_Frame frame) => [
  '${frame.seconds} s',
  'intensity ${frame.intensity}',
  for (final MapEntry(:key, :value) in frame.values.entries) '$key $value',
].join(', ');

/// How far the RGBA frames [a] and [b] are apart, out of 255: on average, and
/// at most in all but one value of a thousand.
({double mean, int nearlyAll}) difference(Uint8List a, Uint8List b) {
  final counts = List.filled(256, 0);
  var sum = 0;
  for (var i = 0; i < a.length; i++) {
    if (i % 4 == 3) continue;
    final apart = (a[i] - b[i]).abs();
    counts[apart]++;
    sum += apart;
  }
  final values = a.length ~/ 4 * 3;
  var left = values ~/ 1000;
  var nearlyAll = 255;
  while (nearlyAll > 0 && counts[nearlyAll] <= left) {
    left -= counts[nearlyAll--];
  }
  return (mean: sum / values, nearlyAll: nearlyAll);
}

Future<List<String>> _checkFlashes(
  _Renderer renderer,
  void Function(String line)? log,
) async {
  final pictures = renderer.testPictures(_flashWidth, _flashHeight);
  final flashing = <String>{};
  for (final values in settingVariants(renderer.spec)) {
    for (final intensity in const [0.7, 1.0]) {
      final (glsl: _, :metal) = await renderer.draw(
        width: _flashWidth,
        height: _flashHeight,
        pictures: pictures,
        frames: [
          for (var picture = 0; picture < pictures.length; picture++)
            for (var i = 0; i < _flashSeconds * _framesPerSecond; i++)
              (
                picture: picture,
                seconds: i / _framesPerSecond,
                intensity: intensity,
                values: values,
              ),
        ],
      );
      for (var picture = 0; picture < pictures.length; picture++) {
        final detector = FlashDetector();
        for (var i = 0; i < _flashSeconds * _framesPerSecond; i++) {
          detector.addFrame(
            rgb: _rgbOf(
              metal[picture * _flashSeconds * _framesPerSecond + i],
            ),
            width: _flashWidth,
            height: _flashHeight,
            time: Duration(microseconds: i * 1000000 ~/ _framesPerSecond),
          );
        }
        if (detector.result.exceedsThreshold) {
          flashing.add(
            'intensity $intensity, $values, picture ${picture + 1}',
          );
        }
      }
    }
  }
  log?.call(
    flashing.isEmpty
        ? 'It does not flash'
        : 'It flashes at ${flashing.join('; ')}',
  );
  if (flashing.isEmpty || renderer.spec.flashes) return const [];
  return const ['It flashes, but "flashes" is false: posts need the warning'];
}

Uint8List _rgbOf(Uint8List rgba) {
  final rgb = Uint8List(rgba.length ~/ 4 * 3);
  for (var i = 0, o = 0; i < rgba.length; i += 4) {
    rgb[o++] = rgba[i];
    rgb[o++] = rgba[i + 1];
    rgb[o++] = rgba[i + 2];
  }
  return rgb;
}

/// A frame to draw: which picture, when, how strong and with which settings
/// other than their defaults.
typedef _Frame = ({
  int picture,
  double seconds,
  double intensity,
  Map<String, num> values,
});

class _DrawException implements Exception {
  const _DrawException(this.message);

  final String message;

  @override
  String toString() => message.trim();
}

/// Draws an effect with both of its texts through
/// `shader_effect_check/main.swift`.
class _Renderer {
  _Renderer(
    this.spec, {
    required this.fragmentShader,
    required this.kernel,
    required this.work,
  });

  final ShaderSpec spec;
  final String fragmentShader;
  final String kernel;
  final Directory work;

  String get _helper => '${work.path}/draw';

  Future<void> build() async {
    final ProcessResult built;
    try {
      built = await Process.run('swiftc', [
        '-O',
        '-suppress-warnings',
        '-o',
        _helper,
        'tools/shader_effect_check/main.swift',
      ]);
    } on ProcessException catch (error) {
      throw _DrawException('Drawing it needs a Mac with Xcode: $error');
    }
    if (built.exitCode != 0) throw _DrawException('${built.stderr}');
  }

  /// Files of pictures [width] by [height] pixels large that a flash would
  /// show on: a colourful one, a dark one with lights, white, red and grey.
  List<String> testPictures(int width, int height) {
    final colors = <(int, int, int) Function(double x, double y)>[
      (x, y) => (
        (255 * x).round(),
        (255 * y).round(),
        (127 + 127 * math.sin(20 * x) * math.cos(26 * y)).round(),
      ),
      (x, y) => (x * 6 % 1 < 0.25 && y * 9 % 1 < 0.25)
          ? (255, 230, 170)
          : (18, 20, 34),
      (x, y) => (255, 255, 255),
      (x, y) => (220, 20, 20),
      (x, y) => (128, 128, 128),
    ];
    return [
      for (final (index, color) in colors.indexed)
        _writePicture('$index-$width.rgba', width, height, color),
    ];
  }

  String _writePicture(
    String name,
    int width,
    int height,
    (int, int, int) Function(double x, double y) color,
  ) {
    final file = File('${work.path}/$name');
    if (file.existsSync()) return file.path;
    final bytes = Uint8List(width * height * 4);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final (r, g, b) = color(x / width, y / height);
        bytes.setRange((y * width + x) * 4, (y * width + x + 1) * 4, [
          r,
          g,
          b,
          255,
        ]);
      }
    }
    file.writeAsBytesSync(bytes);
    return file.path;
  }

  /// The [frames] over [pictures] as RGBA pixels, drawn with either text.
  Future<({List<Uint8List> glsl, List<Uint8List> metal})> draw({
    required int width,
    required int height,
    required List<String> pictures,
    required List<_Frame> frames,
  }) async {
    final glslOutput = File('${work.path}/glsl.out');
    final metalOutput = File('${work.path}/metal.out');
    final job = File('${work.path}/job.json')
      ..writeAsStringSync(
        jsonEncode({
          'width': width,
          'height': height,
          'pictures': pictures,
          'frames': [
            for (final frame in frames)
              {'picture': frame.picture, 'values': _valuesOf(frame)},
          ],
          'inputs': [
            for (final input in spec.inputs)
              {'name': input.inputName, 'count': _isColor(input) ? 3 : 1},
          ],
          'glsl': fragmentShader,
          'metal': kernel,
          'function': kernelFunction,
          'glslOutput': glslOutput.path,
          'metalOutput': metalOutput.path,
        }),
      );
    final drawn = await Process.run(_helper, [job.path]);
    if (drawn.exitCode != 0) throw _DrawException('${drawn.stderr}');
    List<Uint8List> framesOf(File file) {
      final bytes = file.readAsBytesSync();
      final size = width * height * 4;
      return [
        for (var i = 0; i < frames.length; i++)
          Uint8List.sublistView(bytes, i * size, (i + 1) * size),
      ];
    }

    return (glsl: framesOf(glslOutput), metal: framesOf(metalOutput));
  }

  /// The values the kernel reads for [frame] after the frame's layout.
  List<double> _valuesOf(_Frame frame) {
    num valueOf(ShaderSetting setting) =>
        frame.values[setting.key] ?? setting.defaultValue;
    double center(String key) => [
      for (final setting in spec.settings)
        if (setting.key == key) valueOf(setting).toDouble(),
      0.5,
    ].first;
    return [
      frame.intensity,
      frame.seconds,
      center('centerX'),
      center('centerY'),
      for (final input in spec.inputs)
        ...[...input.inputValuesOf(valueOf(input)), 0.0, 0.0, 0.0].take(4),
    ];
  }
}
