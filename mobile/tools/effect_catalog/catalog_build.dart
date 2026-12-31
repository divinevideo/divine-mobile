// ABOUTME: Turns looks and mixes into the next revision of the effect catalog and
// ABOUTME: its color tables, checked against the revision that is published now.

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
    required this.tables,
    required this.changes,
    required this.warnings,
  });

  final int revision;

  /// The content of the catalog's event.
  final String content;

  /// The file of every color table the catalog names, by hash.
  final Map<String, Uint8List> tables;

  /// What it changes, one line per effect.
  final List<String> changes;

  /// What to look at although it can go out.
  final List<String> warnings;
}

/// Builds the revision after [published] out of [sources]. [publishedTables]
/// holds the color tables of [published] by hash, and [appEffects] the effects
/// of the app a mix can have.
///
/// Throws [CatalogProblems] when the app could not show it as it is meant, or
/// when it would break a draft.
CatalogBuild buildCatalog({
  required List<EffectSource> sources,
  required PublishedCatalog? published,
  required Map<String, Uint8List> publishedTables,
  required AppEffects appEffects,
}) {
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
  final tables = <String, Uint8List>{};
  final effects = <Map<String, dynamic>>[];
  final changes = <String>[];
  final warnings = <String>[];
  for (final source in sources) {
    final old = before[source.id];
    final effect = switch (source) {
      LookSource() => _lookEntry(
        source,
        old,
        publishedTables,
        tables,
        problems,
      ),
      MixSource() => _mixEntry(source),
    };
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
  final content = jsonEncode({'revision': revision, 'effects': effects});
  // The app leaves out what it cannot read or draw without a word.
  final refused = effectCatalogProblems(content, appEffects: appEffects);
  if (refused.isNotEmpty) throw CatalogProblems(refused);
  return CatalogBuild(
    revision: revision,
    content: content,
    tables: tables,
    changes: changes,
    warnings: [...warnings, ...effectCatalogWarnings(content)],
  );
}

/// The entry of [look], whose color table joins [tables]. Adds to [problems]
/// what does not fit [old], the entry that is published now.
Map<String, dynamic> _lookEntry(
  LookSource look,
  Map<String, dynamic>? old,
  Map<String, Uint8List> publishedTables,
  Map<String, Uint8List> tables,
  List<String> problems,
) {
  final oldVersion = old?['version'] as int? ?? 0;
  final oldTable = publishedTables[tableHashOf(old)];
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
  tables[hash] = table;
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

/// The hash of the color table [effect] names, or `null` without one.
String? tableHashOf(Map<String, dynamic>? effect) => switch (effect) {
  {'file': {'sha256': final String hash}} when isLookTableHash(hash) => hash,
  _ => null,
};

String _changeOf(Map<String, dynamic>? old, Map<String, dynamic> effect) {
  if (old == null) return 'new, ${effect['state']}';
  final changes = [
    for (final field in ['version', 'state'])
      if (old[field] != effect[field])
        '$field ${old[field]} to ${effect[field]}',
    if (jsonEncode(old['name']) != jsonEncode(effect['name'])) 'names',
    if (jsonEncode(old['effects']) != jsonEncode(effect['effects'])) 'effects',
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
