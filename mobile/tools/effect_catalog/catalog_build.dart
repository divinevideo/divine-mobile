// ABOUTME: Turns looks, mixes and shader effects into the next revision of the
// ABOUTME: effect catalog and its files, checked against the published revision.

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:effect_catalog_repository/effect_catalog_check.dart';
import 'package:effect_catalog_repository/effect_catalog_format.dart';
import 'package:image/image.dart' as img;

import '../generate_looks.dart' show encodePng;
import 'effect_sources.dart';
import 'published_catalog.dart';

/// The next revision, ready to be signed.
class CatalogBuild {
  const CatalogBuild({
    required this.revision,
    required this.content,
    required this.files,
    required this.changes,
    required this.warnings,
    required this.shadersToDraw,
  });

  final int revision;

  /// The content of the catalog's event.
  final String content;

  /// Every file the catalog names, by its [CatalogAsset.path].
  final Map<String, Uint8List> files;

  /// What it changes, one line per effect.
  final List<String> changes;

  /// What to look at although it can go out.
  final List<String> warnings;

  /// The shader effects nobody has drawn yet the way they go out now. A blocked
  /// one is not among them: nothing draws it, and a block must not wait.
  final List<ShaderSource> shadersToDraw;
}

/// Builds the revision after [published] out of [source]. [publishedTables]
/// holds the color tables of [published] by hash, and [appEffects] the effects
/// of the app a mix can have.
///
/// Throws [CatalogProblems] when the app could not show it as it is meant, or
/// when it would break a draft.
CatalogBuild buildCatalog({
  required EffectsFile source,
  required PublishedCatalog? published,
  required Map<String, Uint8List> publishedTables,
  required AppEffects appEffects,
}) {
  final (effects: sources, :shadersOffOn) = source;
  final before = {
    for (final effect in published?.effects ?? const <Map<String, dynamic>>[])
      effect['id'] as String: effect,
  };
  final problems = <String>[];
  for (final id in before.keys) {
    if (sources.any((source) => source.id == id)) continue;
    problems.add(
      '$id: is published, so it stays in effects.json. Set its state to '
      'retired or blocked.',
    );
  }
  final files = <String, Uint8List>{};
  final effects = <Map<String, dynamic>>[];
  final changes = <String>[
    ?_changeOfShadersOffOn(published?.shadersOffOn ?? const [], shadersOffOn),
  ];
  final warnings = <String>[];
  final shadersToDraw = <ShaderSource>[];
  for (final source in sources) {
    final old = before[source.id];
    final effect = switch (source) {
      LookSource() => _lookEntry(
        source,
        old,
        publishedTables,
        files,
        problems,
      ),
      MixSource() => _mixEntry(source),
      ShaderSource() => _shaderEntry(source, old, files, problems),
    };
    if (source is ShaderSource && _needsDrawing(old, effect)) {
      shadersToDraw.add(source);
    }
    effects.add(effect);
    changes.add('${source.id}: ${_changeOf(old, effect)}');
    if (published != null &&
        old == null &&
        source.state == CatalogEntryState.blocked) {
      warnings.add(
        '${source.id}: is blocked but was never published here. Is the id '
        'right?',
      );
    }
  }
  if (problems.isNotEmpty) throw CatalogProblems(problems);

  final revision = (published?.revision ?? 0) + 1;
  final content = jsonEncode({
    'revision': revision,
    if (shadersOffOn.isNotEmpty) 'shadersOffOn': shadersOffOn,
    'effects': effects,
  });
  // The app leaves out what it cannot read or draw without a word.
  final refused = effectCatalogProblems(content, appEffects: appEffects);
  if (refused.isNotEmpty) throw CatalogProblems(refused);
  return CatalogBuild(
    revision: revision,
    content: content,
    files: files,
    changes: changes,
    warnings: [...warnings, ...effectCatalogWarnings(content)],
    shadersToDraw: shadersToDraw,
  );
}

/// The entry of [look], whose color table joins [files]. Adds to [problems]
/// what does not fit [old], the entry that is published now.
Map<String, dynamic> _lookEntry(
  LookSource look,
  Map<String, dynamic>? old,
  Map<String, Uint8List> publishedTables,
  Map<String, Uint8List> files,
  List<String> problems,
) {
  final oldVersion = old?['version'] as int? ?? 0;
  final oldTable = publishedTables[assetsOf(old).firstOrNull?.hash];
  // Compares the colors and not the files: another version of the Dart SDK
  // may pack the same colors into another file.
  final sameColors = oldTable != null && _samePixels(oldTable, look.pixels);
  if (look.version < oldVersion) {
    problems.add('${look.id}: version $oldVersion is already published.');
  } else if (old != null && !sameColors && look.version == oldVersion) {
    problems.add(
      '${look.id}: its colors changed, so it needs version '
      '${oldVersion + 1}.',
    );
  }
  final table = sameColors ? oldTable : encodePng(look.pixels);
  final hash = sha256.convert(table).toString();
  files[CatalogAsset.table(hash).path] = table;
  return {
    'id': look.id,
    'version': look.version,
    'kind': LookSource.kind,
    'state': look.state.name,
    'name': look.names,
    'file': {'sha256': hash, 'bytes': table.length},
  };
}

Map<String, dynamic> _mixEntry(MixSource mix) => {
  'id': mix.id,
  'kind': MixSource.kind,
  'state': mix.state.name,
  'name': mix.names,
  'effects': mix.effects,
};

/// The entry of [shader], whose texts join [files]. Adds to [problems] what
/// does not fit [old], the entry that is published now.
Map<String, dynamic> _shaderEntry(
  ShaderSource shader,
  Map<String, dynamic>? old,
  Map<String, Uint8List> files,
  List<String> problems,
) {
  final entry = <String, dynamic>{
    'id': shader.id,
    'kind': ShaderSource.kind,
    'state': shader.state.name,
    'name': shader.names,
    ...shader.spec.toJson(),
  };
  final version = shader.spec.version;
  final oldVersion = old?['version'] as int? ?? 0;
  if (version < oldVersion) {
    problems.add('${shader.id}: version $oldVersion is already published.');
  } else if (version == oldVersion && !_drawsTheSame(old, entry)) {
    problems.add(
      '${shader.id}: its shader or its settings changed, so it needs version '
      '${oldVersion + 1}.',
    );
  }
  for (final asset in assetsOf(entry)) {
    files[asset.path] = shader.texts[asset.text]!;
  }
  return entry;
}

/// Whether two entries of a shader effect have the same texts and settings.
bool _drawsTheSame(Map<String, dynamic>? a, Map<String, dynamic>? b) => [
  for (final text in CatalogFile.values) text.name,
  'settings',
].every((field) => jsonEncode(a?[field]) == jsonEncode(b?[field]));

/// Whether [effect] has to be drawn before it goes out: nobody did for [old],
/// the entry that is published now, or not like this.
bool _needsDrawing(Map<String, dynamic>? old, Map<String, dynamic> effect) {
  final blocked = CatalogEntryState.blocked.name;
  if (effect['state'] == blocked) return false;
  return old == null ||
      old['state'] == blocked ||
      old['flashes'] != effect['flashes'] ||
      !_drawsTheSame(old, effect);
}

String? _changeOfShadersOffOn(List<String> old, List<String> now) {
  if (jsonEncode(old) == jsonEncode(now)) return null;
  String list(List<String> platforms) =>
      platforms.isEmpty ? 'no platform' : platforms.join(', ');
  return 'Shader effects off on ${list(now)}, before on ${list(old)}';
}

String _changeOf(Map<String, dynamic>? old, Map<String, dynamic> effect) {
  if (old == null) return 'new, ${effect['state']}';
  final changes = [
    for (final field in ['version', 'state', 'category', 'flashes'])
      if (old[field] != effect[field])
        '$field ${old[field]} to ${effect[field]}',
    if (jsonEncode(old['name']) != jsonEncode(effect['name'])) 'names',
    if (jsonEncode(old['effects']) != jsonEncode(effect['effects'])) 'effects',
    if (!_drawsTheSame(old, effect)) 'shader or settings',
  ];
  return changes.isEmpty ? 'unchanged' : changes.join(', ');
}

bool _samePixels(Uint8List png, Uint8List pixels) {
  final decoded = img.decodePng(png);
  if (decoded == null) return false;
  final published = decoded
      .convert(format: img.Format.uint8, numChannels: 3)
      .getBytes(order: img.ChannelOrder.rgb);
  if (published.length != pixels.length) return false;
  for (var i = 0; i < pixels.length; i++) {
    if (published[i] != pixels[i]) return false;
  }
  return true;
}
