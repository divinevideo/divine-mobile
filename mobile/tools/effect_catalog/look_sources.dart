// ABOUTME: Reads the looks Divine publishes without an app release: effects.json
// ABOUTME: and the .cube files it names. Reports every problem in one go.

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

/// One look as its maintainer wrote it down.
class LookSource {
  const LookSource({
    required this.id,
    required this.version,
    required this.state,
    required this.names,
    required this.pixels,
  });

  final String id;
  final int version;
  final CatalogLookState state;

  /// By language code, always with an English one.
  final Map<String, String> names;

  /// The rows of its color table, as `readCube` returns them.
  final Uint8List pixels;
}

const _fields = {'id', 'kind', 'version', 'state', 'name', 'cube'};

/// The kind of a color look, the only one this tool can publish so far.
const lookKind = 'lut33';

final _idPattern = RegExp(
  '^${RegExp.escape(CatalogLook.idPrefix)}[a-z][A-Za-z0-9]*\$',
);

/// The languages the app has, from the names of its translation files in
/// [folder].
Set<String> appLanguages(Directory folder) => {
  if (folder.existsSync())
    for (final file in folder.listSync())
      ?RegExp(r'^app_(\w+)\.arb$').firstMatch(p.basename(file.path))?.group(1),
};

/// The looks `effects.json` in [folder] lists, in its order, which is the order
/// in the picker.
///
/// Throws [CatalogProblems] when any of them cannot be published.
List<LookSource> readLooks(Directory folder, {required Set<String> languages}) {
  final entries = _readList(File(p.join(folder.path, 'effects.json')));
  final problems = <String>[];
  final looks = <LookSource>[];
  final ids = <String>{};
  for (final (index, entry) in entries.indexed) {
    if (entry is! Map<String, dynamic>) {
      problems.add('Entry ${index + 1}: is not an object.');
      continue;
    }
    final id = entry['id'];
    final label = id is String ? id : 'Entry ${index + 1}';
    final found = <String>[];
    final look = _readLook(entry, folder, languages, found);
    if (id is String && !ids.add(id)) found.add('is listed twice.');
    problems.addAll(found.map((problem) => '$label: $problem'));
    if (look != null) looks.add(look);
  }
  if (problems.isNotEmpty) throw CatalogProblems(problems);
  return looks;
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
LookSource? _readLook(
  Map<String, dynamic> entry,
  Directory folder,
  Set<String> languages,
  List<String> problems,
) {
  for (final field in entry.keys.toSet().difference(_fields)) {
    problems.add('has an unknown field "$field".');
  }
  if (entry['kind'] != lookKind) {
    problems.add('needs the "kind" $lookKind, the only one so far.');
  }
  final id = entry['id'];
  if (id is! String || !_idPattern.hasMatch(id)) {
    problems.add(
      'needs an "id" of ${CatalogLook.idPrefix} and a name in camel case.',
    );
  }
  final version = entry['version'];
  if (version is! int || version < 1) {
    problems.add('needs a "version" of 1 or more.');
  }
  final state = CatalogLookState.values.asNameMap()[entry['state']];
  if (state == null) {
    final states = CatalogLookState.values.map((state) => state.name);
    problems.add('needs a "state": ${states.join(', ')}.');
  }
  final names = _readNames(entry['name'], languages, problems);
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

Map<String, String> _readNames(
  Object? json,
  Set<String> languages,
  List<String> problems,
) {
  if (json is! Map<String, dynamic> ||
      !json.containsKey(CatalogLook.englishCode)) {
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
