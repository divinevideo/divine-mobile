import 'package:effect_catalog_repository/src/catalog_entry.dart';

/// A color look of the catalog: every color of the picture is mapped through
/// its table.
class CatalogLook extends CatalogEntry {
  /// Creates a look, whose [id] starts with [idPrefix].
  const CatalogLook({
    required super.id,
    required this.version,
    required super.state,
    required super.names,
    required this.tableHash,
  });

  /// What every [id] starts with, so the app can tell a look without the
  /// catalog.
  static const idPrefix = 'divine.remoteLook.';

  /// Goes up when the look changes visually.
  final int version;

  /// The SHA-256 hash of its color table, in lower-case hex, which also names
  /// the file.
  final String tableHash;

  @override
  List<Object?> get props => [...super.props, version, tableHash];
}
