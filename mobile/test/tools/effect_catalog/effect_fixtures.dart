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

void writeEffects(Directory folder, List<Object?> entries) =>
    File('${folder.path}/effects.json')
        .writeAsStringSync(jsonEncode({'effects': entries}));

void writeCube(Directory folder, String name, Rgb Function(Rgb) look) =>
    File('${folder.path}/$name.cube').writeAsStringSync(cubeOf(look));
