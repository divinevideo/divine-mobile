import 'dart:convert';
import 'dart:io';

import '../../../tools/generate_looks.dart';

/// A `.cube` file of [look] with 33 points a side.
String cubeOf(Rgb Function(Rgb) look, {String header = 'LUT_3D_SIZE 33'}) {
  const last = lutSize - 1;
  final cube = StringBuffer('TITLE "A look"\n# made up\n$header\n');
  for (var b = 0; b < lutSize; b++) {
    for (var g = 0; g < lutSize; g++) {
      for (var r = 0; r < lutSize; r++) {
        final c = look((r: r / last, g: g / last, b: b / last));
        cube.writeln('${c.r} ${c.g} ${c.b}');
      }
    }
  }
  return '$cube';
}

/// Swaps red and blue, so a table read the wrong way round shows.
Rgb swapped(Rgb c) => (r: c.b, g: c.g, b: c.r);

Rgb inverted(Rgb c) => (r: 1 - c.r, g: 1 - c.g, b: 1 - c.b);

/// An entry of `effects.json`. Its table is `<name>.cube`.
Map<String, Object?> lookEntry(
  String name, {
  int version = 1,
  String state = 'listed',
  Map<String, Object?>? names,
}) => {
  'id': 'divine.remoteLook.$name',
  'kind': 'lut33',
  'version': version,
  'state': state,
  'name': names ?? {'en': name},
  'cube': '$name.cube',
};

/// An entry of `effects.json` that mixes [effects], each with its strength.
Map<String, Object?> mixEntry(
  String name,
  Map<String, num> effects, {
  String state = 'listed',
}) => {
  'id': 'divine.mix.$name',
  'kind': 'mix1',
  'state': state,
  'name': {'en': name},
  'effects': [
    for (final MapEntry(key: effect, value: strength) in effects.entries)
      {'effect': effect, 'strength': strength},
  ],
};

/// An entry of `effects.json` for a shader effect. Its folder is [name].
Map<String, Object?> shaderEntry(String name, {String state = 'listed'}) => {
  'id': 'divine.remoteShader.$name',
  'kind': 'shader1',
  'state': state,
  'folder': name,
};

/// Writes the folder of a shader effect, with [changes] to its `effect.json`.
void writeShader(
  Directory folder,
  String name, {
  String glsl = 'vec3 effect(vec2 p) { return tap(p); }',
  String? metal,
  Map<String, Object?> changes = const {},
}) {
  final shader = Directory('${folder.path}/$name')..createSync();
  void write(String file, String content) =>
      File('${shader.path}/$file').writeAsStringSync(content);
  write('effect.glsl', glsl);
  if (metal != null) write('effect.metal', metal);
  write(
    'effect.json',
    jsonEncode({
      'id': 'divine.remoteShader.$name',
      'version': 1,
      'name': {'en': name},
      'category': 'art',
      'flashes': false,
      ...changes,
    }),
  );
}

/// Writes `effects.json` with [entries], and with [fields] beside them.
void writeEffects(
  Directory folder,
  List<Object?> entries, {
  Map<String, Object?> fields = const {},
}) =>
    File('${folder.path}/effects.json')
        .writeAsStringSync(jsonEncode({...fields, 'effects': entries}));

void writeCube(Directory folder, String name, Rgb Function(Rgb) look) =>
    File('${folder.path}/$name.cube').writeAsStringSync(cubeOf(look));
