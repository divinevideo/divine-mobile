// ABOUTME: Turns the looks into the next revision of the effect catalog and its
// ABOUTME: color tables, checked against the revision that is published now.

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:effect_catalog_repository/effect_catalog_format.dart';
import 'package:image/image.dart' as img;

import '../generate_looks.dart' show encodePng;
import 'look_sources.dart';
import 'published_catalog.dart';

/// The next revision, ready to be signed.
class CatalogBuild {
  const CatalogBuild({
    required this.revision,
    required this.content,
    required this.tables,
    required this.changes,
  });

  final int revision;

  /// The content of the catalog's event.
  final String content;

  /// The file of every color table the catalog names, by hash.
  final Map<String, Uint8List> tables;

  /// What it changes, one line per look.
  final List<String> changes;
}

/// Builds the revision after [published] out of [looks]. [publishedTables]
/// holds the color tables of [published] by hash.
///
/// Throws [CatalogProblems] when it would break a draft that uses a look.
CatalogBuild buildCatalog({
  required List<LookSource> looks,
  required PublishedCatalog? published,
  required Map<String, Uint8List> publishedTables,
}) {
  final before = {
    for (final effect in published?.effects ?? const <Map<String, dynamic>>[])
      effect['id'] as String: effect,
  };
  final problems = <String>[];
  for (final id in before.keys) {
    if (looks.any((look) => look.id == id)) continue;
    problems.add(
      '$id: is published, and drafts use it, so it stays in effects.json. '
      'Set its state to retired or blocked.',
    );
  }
  final tables = <String, Uint8List>{};
  final effects = <Map<String, dynamic>>[];
  final changes = <String>[];
  for (final look in looks) {
    final old = before[look.id];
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
    final effect = {
      'id': look.id,
      'version': look.version,
      'kind': lookKind,
      'state': look.state.name,
      'name': look.names,
      'file': {'sha256': hash, 'bytes': table.length},
    };
    effects.add(effect);
    changes.add('${look.id}: ${_changeOf(old, effect)}');
  }
  if (problems.isNotEmpty) throw CatalogProblems(problems);

  final revision = (published?.revision ?? 0) + 1;
  final content = jsonEncode({'revision': revision, 'effects': effects});
  _checkAsApp(content, looks);
  return CatalogBuild(
    revision: revision,
    content: content,
    tables: tables,
    changes: changes,
  );
}

/// The hash of the color table [effect] names, or `null` without one.
String? tableHashOf(Map<String, dynamic>? effect) => switch (effect) {
  {'file': {'sha256': final String hash}} when isLookTableHash(hash) => hash,
  _ => null,
};

/// Reads [content] with the app's own code, which leaves out every look it
/// cannot read without a word.
void _checkAsApp(String content, List<LookSource> looks) {
  final catalog = EffectCatalog.fromContent(content);
  final skipped = [
    for (final look in looks)
      if (catalog.lookById(look.id) == null) '${look.id}: the app skips it.',
  ];
  if (skipped.isNotEmpty) throw CatalogProblems(skipped);
}

String _changeOf(Map<String, dynamic>? old, Map<String, dynamic> effect) {
  if (old == null) return 'new, ${effect['state']}';
  final changes = [
    for (final field in ['version', 'state'])
      if (old[field] != effect[field])
        '$field ${old[field]} to ${effect[field]}',
    if (jsonEncode(old['name']) != jsonEncode(effect['name'])) 'names',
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
