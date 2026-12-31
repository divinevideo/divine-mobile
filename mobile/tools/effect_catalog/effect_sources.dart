// ABOUTME: Reads the effects Divine publishes without an app release: effects.json
// ABOUTME: and the .cube files and shader folders it names. Reports every problem.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:effect_catalog_repository/effect_catalog_format.dart';
import 'package:path/path.dart' as p;

import '../check_shader_effect.dart' show readShaderEffect;
import '../generate_looks.dart' show readCube;

/// What keeps a catalog from being published, one line per problem.
class CatalogProblems implements Exception {
  const CatalogProblems(this.problems);

  CatalogProblems.single(String problem) : problems = [problem];

  final List<String> problems;

  @override
  String toString() => problems.join('\n');
}

/// One effect as its maintainer wrote it down.
sealed class EffectSource {
  const EffectSource({
    required this.id,
    required this.state,
    required this.names,
  });

  final String id;
  final CatalogEntryState state;

  /// By language code, always with an English one.
  final Map<String, String> names;
}

/// A color look.
class LookSource extends EffectSource {
  const LookSource({
    required super.id,
    required super.state,
    required super.names,
    required this.version,
    required this.pixels,
  });

  /// How the catalog names this kind.
  static const kind = 'lut33';

  final int version;

  /// The rows of its color table, as `readCube` returns them.
  final Uint8List pixels;
}

/// Several effects that go on a video in one tap.
class MixSource extends EffectSource {
  const MixSource({
    required super.id,
    required super.state,
    required super.names,
    required this.effects,
  });

  /// How the catalog names this kind.
  static const kind = 'mix1';

  /// Its effects as the catalog lists them.
  final List<Map<String, dynamic>> effects;
}

/// A shader over the picture, with a text for Android and one for iOS and
/// macOS.
class ShaderSource extends EffectSource {
  const ShaderSource({
    required super.id,
    required super.state,
    required super.names,
    required this.spec,
    required this.texts,
    required this.folder,
  });

  /// How the catalog names this kind.
  static const kind = 'shader1';

  final ShaderSpec spec;

  /// Its texts, which [spec] names by their hashes.
  final Map<CatalogFile, Uint8List> texts;

  /// Where it was read from.
  final Directory folder;
}

/// What `effects.json` says.
typedef EffectsFile = ({
  /// In its order, which is the order the app shows them in.
  List<EffectSource> effects,

  /// The platforms shader effects are switched off on.
  List<String> shadersOffOn,
});

/// What every entry has. The rest is up to its kind.
const _commonFields = {'id', 'kind', 'state'};

/// The languages the app has, from the names of its translation files in
/// [folder].
Set<String> appLanguages(Directory folder) => {
  if (folder.existsSync())
    for (final file in folder.listSync())
      ?RegExp(r'^app_(\w+)\.arb$').firstMatch(p.basename(file.path))?.group(1),
};

/// Reads `effects.json` in [folder] and the files it names.
///
/// Throws [CatalogProblems] when any of it cannot be published.
EffectsFile readEffects(
  Directory folder, {
  required Set<String> languages,
}) {
  final file = File(p.join(folder.path, 'effects.json'));
  final json = _readJson(file);
  final entries = json['effects'];
  if (entries is! List<dynamic> || entries.isEmpty) {
    throw CatalogProblems.single(
      '${file.path} needs a list "effects" with an entry.',
    );
  }
  final problems = <String>[
    // It would be lost without a word.
    for (final field in json.keys)
      if (field != 'effects' && field != _shadersOffOn)
        '${file.path} has an unknown field "$field".',
  ];
  final off = json[_shadersOffOn] ?? const <dynamic>[];
  if (off is! List<dynamic> || off.any((platform) => platform is! String)) {
    problems.add('$_shadersOffOn: needs a list of platforms.');
  }
  final effects = <EffectSource>[];
  final ids = <String>{};
  for (final (index, entry) in entries.indexed) {
    if (entry is! Map<String, dynamic>) {
      problems.add('Entry ${index + 1}: is not an object.');
      continue;
    }
    final id = entry['id'];
    final label = id is String ? id : 'Entry ${index + 1}';
    final found = <String>[];
    final effect = _readEffect(entry, folder, languages, found);
    if (id is String && !ids.add(id)) found.add('is listed twice.');
    problems.addAll(found.map((problem) => '$label: $problem'));
    if (effect != null) effects.add(effect);
  }
  if (problems.isNotEmpty) throw CatalogProblems(problems);
  return (effects: effects, shadersOffOn: (off as List<dynamic>).cast());
}

const _shadersOffOn = 'shadersOffOn';

Map<String, dynamic> _readJson(File file) {
  if (!file.existsSync()) {
    throw CatalogProblems.single(
      '${file.path} does not exist.',
    );
  }
  final Object? json;
  try {
    json = jsonDecode(file.readAsStringSync());
  } on FormatException catch (error) {
    throw CatalogProblems.single(
      '${file.path} is not JSON: ${error.message}',
    );
  }
  return json is Map<String, dynamic> ? json : const {};
}

/// Reads one [entry] and adds what is wrong with it to [problems]. Returns
/// `null` when anything is.
EffectSource? _readEffect(
  Map<String, dynamic> entry,
  Directory folder,
  Set<String> languages,
  List<String> problems,
) {
  final kind = entry['kind'];
  final (idPrefix, ownFields) = switch (kind) {
    LookSource.kind => (
      CatalogLook.idPrefix,
      const {'name', 'version', 'cube'},
    ),
    MixSource.kind => (CatalogMix.idPrefix, const {'name', 'effects'}),
    ShaderSource.kind => (CatalogShader.idPrefix, const {'folder'}),
    _ => (null, null),
  };
  if (idPrefix == null || ownFields == null) {
    problems.add(
      'needs a "kind": ${LookSource.kind}, ${MixSource.kind}, '
      '${ShaderSource.kind}.',
    );
    return null;
  }
  for (final field in entry.keys) {
    if (_commonFields.contains(field) || ownFields.contains(field)) continue;
    problems.add('has an unknown field "$field".');
  }
  final id = entry['id'];
  if (id is! String ||
      !id.startsWith(idPrefix) ||
      !_namePattern.hasMatch(id.substring(idPrefix.length))) {
    problems.add('needs an "id" of $idPrefix and a name in camel case.');
  }
  final state = CatalogEntryState.values.asNameMap()[entry['state']];
  if (state == null) {
    final states = CatalogEntryState.values.map((state) => state.name);
    problems.add('needs a "state": ${states.join(', ')}.');
  }
  if (kind == ShaderSource.kind) {
    return _readShader(entry, folder, languages, problems, state);
  }
  final names = _readNames(entry['name'], languages, problems);

  if (kind == MixSource.kind) {
    final effects = _readMixEffects(entry['effects'], problems);
    if (problems.isNotEmpty) return null;
    return MixSource(
      id: id as String,
      state: state!,
      names: names,
      effects: effects,
    );
  }
  final version = entry['version'];
  if (version is! int || version < 1) {
    problems.add('needs a "version" of 1 or more.');
  }
  final pixels = _readTable(entry['cube'], folder, problems);
  if (problems.isNotEmpty) return null;
  return LookSource(
    id: id as String,
    version: version as int,
    state: state!,
    names: names,
    pixels: pixels!,
  );
}

/// What follows the prefix of an id.
final _namePattern = RegExp(r'^[a-z][A-Za-z0-9]*$');

/// The name of a folder beside `effects.json`.
final _folderPattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]*$');

/// Reads the shader effect of [entry], whose folder says all but its [state].
ShaderSource? _readShader(
  Map<String, dynamic> entry,
  Directory folder,
  Set<String> languages,
  List<String> problems,
  CatalogEntryState? state,
) {
  final name = entry['folder'];
  if (name is! String || !_folderPattern.hasMatch(name)) {
    problems.add(
      'needs a "folder": the name of a folder beside effects.json.',
    );
    return null;
  }
  final shaderFolder = Directory(p.join(folder.path, name));
  final (:effect, problems: found) = readShaderEffect(shaderFolder);
  problems.addAll(found.map((problem) => '$problem.'));
  if (effect == null) return null;
  if (effect.json['id'] != entry['id']) {
    problems.add('$name/effect.json has the id ${effect.json['id']}.');
  }
  final names = switch (effect.json['name']) {
    final Map<String, dynamic> names
        when names[CatalogEntry.englishCode] is String &&
            names[CatalogEntry.englishCode] != '' =>
      _readNames(names, languages, problems),
    // `readShaderEffect` has said that the English one is missing.
    _ => const <String, String>{},
  };
  if (problems.isNotEmpty) return null;
  return ShaderSource(
    id: entry['id'] as String,
    state: state!,
    names: names,
    spec: effect.spec,
    texts: {
      CatalogFile.glsl: utf8.encode(effect.glslText),
      CatalogFile.metal: utf8.encode(effect.metalText),
    },
    folder: shaderFolder,
  );
}

List<Map<String, dynamic>> _readMixEffects(
  Object? json,
  List<String> problems,
) {
  if (json is! List<dynamic> || json.isEmpty) {
    problems.add('needs a list "effects" with an effect.');
    return const [];
  }
  final effects = <Map<String, dynamic>>[];
  for (final (index, effect) in json.indexed) {
    // Any other setting would be lost: the app reads only these two.
    if (effect
        case {
          'effect': final String _,
          'strength': final num strength,
        }
        when effect.length == 2 && strength >= 0 && strength <= 1) {
      effects.add(effect.cast<String, dynamic>());
    } else {
      problems.add(
        'effect ${index + 1} needs an "effect" and a "strength" from 0 to 1, '
        'and nothing else.',
      );
    }
  }
  return effects;
}

Map<String, String> _readNames(
  Object? json,
  Set<String> languages,
  List<String> problems,
) {
  if (json is! Map<String, dynamic> ||
      !json.containsKey(CatalogEntry.englishCode)) {
    problems.add('needs a "name" with an English one ("en").');
    return const {};
  }
  final names = <String, String>{};
  for (final MapEntry(key: language, value: name) in json.entries) {
    if (!languages.contains(language)) {
      problems.add('has a name in "$language", which the app does not have.');
    }
    if (name is! String || name.isEmpty || name.trim() != name) {
      problems.add('has an empty name in "$language", or spaces around it.');
    } else {
      names[language] = name;
    }
  }
  return names;
}

Uint8List? _readTable(Object? name, Directory folder, List<String> problems) {
  if (name is! String || p.basename(name) != name || !name.endsWith('.cube')) {
    problems.add(
      'needs a "cube": the name of a .cube file beside effects.json.',
    );
    return null;
  }
  final file = File(p.join(folder.path, name));
  if (!file.existsSync()) {
    problems.add('$name does not exist.');
    return null;
  }
  try {
    // Color tools write the title in whatever encoding their system has.
    return readCube(utf8.decode(file.readAsBytesSync(), allowMalformed: true));
  } on FormatException catch (error) {
    problems.add('$name: ${error.message}');
    return null;
  }
}
