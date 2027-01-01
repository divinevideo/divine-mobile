// ABOUTME: A color look Divine publishes without an app release (#12572), as
// ABOUTME: an effect on the timeline stores it and as the renderers draw it.

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show CustomVideoEffect;

/// The id the native `LookVideoEffect` draws every remote look under, on
/// Android, iOS and macOS, from the file [lookTablePathParam] names.
const lookTableRendererId = 'divine.lookTable';

/// The param [lookTableRendererId] reads the path of its color table from. A
/// draft never stores it: the path changes with app updates on iOS.
const lookTablePathParam = 'tablePath';

/// Whether [id] is a remote look's, as a draft stores it. It tells without
/// the catalog, so a draft opens offline.
bool isRemoteLookId(String? id) =>
    id != null && id.startsWith(CatalogLook.idPrefix);

/// Which version of a remote look an effect shows. A draft keeps the one it
/// was made with until the look is picked again.
@immutable
class RemoteLook extends Equatable {
  /// Creates the version [version] of a look, whose color table is
  /// [tableHash].
  const RemoteLook({required this.version, required this.tableHash});

  /// The version of [look] the catalog offers.
  RemoteLook.of(CatalogLook look)
    : version = look.version,
      tableHash = look.tableHash;

  /// Reads the version [effect] shows, or `null` when it is no remote look or
  /// names no table.
  static RemoteLook? ofEffect(CustomVideoEffect effect) {
    if (!isRemoteLookId(effect.id)) return null;
    final version = effect.params[versionParam];
    final tableHash = effect.params[tableHashParam];
    return version is int && tableHash is String && isLookTableHash(tableHash)
        ? RemoteLook(version: version, tableHash: tableHash)
        : null;
  }

  /// The param an effect stores [version] under.
  static const versionParam = 'lookVersion';

  /// The param an effect stores [tableHash] under.
  static const tableHashParam = 'lookTable';

  /// Goes up when the look changes visually.
  final int version;

  /// The SHA-256 hash of its color table, in hex.
  final String tableHash;

  /// What an effect stores next to its intensity.
  Map<String, Object> get params => {
    versionParam: version,
    tableHashParam: tableHash,
  };

  @override
  List<Object?> get props => [version, tableHash];
}

/// The hashes of the color tables the remote looks among [effects] are drawn
/// from, each once.
Set<String> lookTableHashesOf(Iterable<CustomVideoEffect> effects) => {
  for (final effect in effects) ?RemoteLook.ofEffect(effect)?.tableHash,
};

/// [effects] as the renderers draw them: a remote look under
/// [lookTableRendererId] with the path of its color table, from [tablePaths]
/// by hash.
///
/// A look without one is left out, and so are the [blocked] ones, by id.
List<CustomVideoEffect> withLookTables(
  Iterable<CustomVideoEffect> effects, {
  required Map<String, String> tablePaths,
  Set<String> blocked = const {},
}) => [
  for (final effect in effects)
    if (!isRemoteLookId(effect.id))
      effect
    else if (tablePaths[RemoteLook.ofEffect(effect)?.tableHash] case final path?
        when !blocked.contains(effect.id))
      CustomVideoEffect(
        id: lookTableRendererId,
        params: {...effect.params, lookTablePathParam: path},
        startTime: effect.startTime,
        endTime: effect.endTime,
        shapeMask: effect.shapeMask,
      ),
];
