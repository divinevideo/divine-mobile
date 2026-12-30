import 'package:equatable/equatable.dart';

/// What the app does with a look of the catalog.
enum CatalogLookState {
  /// The effects picker offers it.
  listed,

  /// Only drafts that already use it show it.
  retired,

  /// Nothing draws it any more, not even a draft that uses it.
  blocked,
}

/// A color look of the catalog: every color of the picture is mapped through
/// its table.
class CatalogLook extends Equatable {
  /// Creates a look.
  const CatalogLook({
    required this.id,
    required this.version,
    required this.state,
    required this.names,
    required this.tableHash,
  });

  /// Its id, which starts with [idPrefix] and never changes.
  final String id;

  /// What every [id] starts with, so the app can tell a look without the
  /// catalog.
  static const idPrefix = 'divine.remoteLook.';

  /// Goes up when the look changes visually.
  final int version;

  /// Whether the picker offers it, only drafts keep it, or nothing draws it.
  final CatalogLookState state;

  /// Its name by language code, always with an English one.
  final Map<String, String> names;

  /// The SHA-256 hash of its color table, in lower-case hex, which also names
  /// the file.
  final String tableHash;

  /// Its name in [languageCode], or in English.
  String nameIn(String languageCode) =>
      names[languageCode] ?? names[englishCode]!;

  /// The language every look has a name in.
  static const englishCode = 'en';

  @override
  List<Object?> get props => [id, version, state, names, tableHash];
}
