// ABOUTME: Persists the combinations of effects a user saves from the video
// ABOUTME: editor's effects editor in Drift, per signed-in account (#11695).

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/saved_effect_style.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

/// Saved effect styles for one account, backed by `saved_effect_styles`.
///
/// The picker is the only reader, and it reads the whole list, so a write
/// reports only whether it landed and the caller reloads through [getStyles].
///
/// Throws whatever the database throws; the cubit above turns that into a
/// status rather than a string.
class SavedEffectStyleRepository {
  /// Creates a repository over [dao] for [ownerPubkey].
  ///
  /// [ownerPubkey] stamps every saved row and scopes every read. A `null`
  /// owner is unscoped rather than ownerless: the DAO drops the predicate
  /// entirely, so reads return every row in the table, including other
  /// accounts'. Nothing passes null today, because
  /// `resolveLocalContentOwnerPubkey` always returns a value, falling back to
  /// the anonymous marker the next sign-in claims.
  SavedEffectStyleRepository({
    required SavedEffectStylesDao dao,
    this.ownerPubkey,
    Uuid uuid = const Uuid(),
    DateTime Function() now = DateTime.now,
  }) : _dao = dao,
       _uuid = uuid,
       _now = now;

  final SavedEffectStylesDao _dao;
  final Uuid _uuid;
  final DateTime Function() _now;

  /// Hex pubkey of the account whose styles this repository reads and
  /// writes, or `null` before an account is known.
  final String? ownerPubkey;

  /// Every saved style, in picker order.
  ///
  /// A row whose payload no longer decodes is skipped and logged rather than
  /// failing the whole list — one corrupt style must not hide the others.
  Future<List<SavedEffectStyle>> getStyles() async {
    final rows = await _dao.getStyles(ownerPubkey: ownerPubkey);
    return [for (final row in rows) ?_decode(row)];
  }

  /// Saves [style] under [rawName], appended after the existing styles.
  ///
  /// Returns the saved style, or `null` when [rawName] holds no usable text
  /// after trimming or [style] has no effect — neither is stored.
  Future<SavedEffectStyle?> save({
    required String rawName,
    required EffectStyle style,
  }) async {
    final name = SavedEffectStyle.sanitizeName(rawName);
    if (name == null || style.isEmpty) return null;

    final highest = await _dao.highestOrderIndex(ownerPubkey: ownerPubkey);
    final saved = SavedEffectStyle(
      id: _uuid.v4(),
      name: name,
      style: style,
      createdAt: _now(),
      orderIndex: (highest ?? -1) + 1,
    );
    await _dao.upsertStyle(
      id: saved.id,
      name: saved.name,
      style: jsonEncode(style.toJson()),
      createdAt: saved.createdAt,
      orderIndex: saved.orderIndex,
      ownerPubkey: ownerPubkey,
    );
    Log.debug(
      '🎨 Saved effect style: ${saved.id}',
      name: 'SavedEffectStyleRepository',
      category: LogCategory.video,
    );
    return saved;
  }

  /// Renames the style [id] to [rawName].
  ///
  /// Returns false when the style is gone or [rawName] holds no usable text
  /// after trimming.
  Future<bool> rename({required String id, required String rawName}) async {
    final name = SavedEffectStyle.sanitizeName(rawName);
    if (name == null) return false;
    return _dao.renameStyle(id: id, name: name);
  }

  /// Deletes the style [id]. Videos already using it keep their effects —
  /// the style was copied onto them when applied.
  ///
  /// Returns true if the style existed.
  Future<bool> delete(String id) async {
    final deleted = await _dao.deleteStyle(id);
    if (deleted) {
      Log.debug(
        '🎨 Deleted effect style: $id',
        name: 'SavedEffectStyleRepository',
        category: LogCategory.video,
      );
    }
    return deleted;
  }

  /// Stores [orderedIds] as the new picker order.
  Future<void> reorder(List<String> orderedIds) =>
      _dao.reorderStyles(orderedIds);

  SavedEffectStyle? _decode(SavedEffectStyleRow row) {
    Object? json;
    try {
      json = jsonDecode(row.style);
    } on FormatException {
      json = null;
    }
    final style = EffectStyle.fromJson(json);
    if (style == null) {
      Log.warning(
        '🎨 Skipping effect style with unreadable payload: ${row.id}',
        name: 'SavedEffectStyleRepository',
        category: LogCategory.video,
      );
      return null;
    }
    return SavedEffectStyle(
      id: row.id,
      name: row.name,
      style: style,
      createdAt: row.createdAt,
      orderIndex: row.orderIndex,
    );
  }
}
