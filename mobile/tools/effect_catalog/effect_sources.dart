// ABOUTME: Reads the looks and mixes Divine publishes without an app release:
// ABOUTME: effects.json and the .cube files it names. Reports every problem.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:effect_catalog_repository/effect_catalog_format.dart';
import 'package:path/path.dart' as p;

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

const _commonFields = {'id', 'kind', 'state', 'name'};

/// The languages the app has, from the names of its translation files in
/// [folder].
Set<String> appLanguages(Directory folder) => {
  if (folder.existsSync())
    for (final file in folder.listSync())
      ?RegExp(r'^app_(\w+)\.arb$').firstMatch(p.basename(file.path))?.group(1),
};

/// The looks and mixes `effects.json` in [folder] lists, in its order, which is
/// the order the app shows them in.
///
/// Throws [CatalogProblems] when any of them cannot be published.
List<EffectSource> readEffects(
  Directory folder, {
  required Set<String> languages,
}) {
  final entries = _readList(File(p.join(folder.path, 'effects.json')));
  final problems = <String>[];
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
  return effects;
}

List<dynamic> _readList(File file) {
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
  if (json
      case {
        'effects': final List<dynamic> effects,
      }
      when effects.isNotEmpty) {
    return effects;
  }
  throw CatalogProblems.single(
    '${file.path} needs a list "effects" with an entry.',
  );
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
    LookSource.kind => (CatalogLook.idPrefix, const {'version', 'cube'}),
    MixSource.kind => (CatalogMix.idPrefix, const {'effects'}),
    _ => (null, null),
  };
  if (idPrefix == null || ownFields == null) {
    problems.add('needs a "kind": ${LookSource.kind}, ${MixSource.kind}.');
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
