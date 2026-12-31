import 'package:equatable/equatable.dart';

/// What the app does with an entry of the catalog.
enum CatalogEntryState {
  /// The effects editor offers it.
  listed,

  /// Nothing offers it any more; drafts that already use it keep it.
  retired,

  /// Nothing draws it any more, not even a draft that uses it.
  blocked,
}

/// What every entry of the catalog has, whatever its kind.
abstract class CatalogEntry extends Equatable {
  /// Creates an entry.
  const CatalogEntry({
    required this.id,
    required this.state,
    required this.names,
  });

  /// Its id, which never changes.
  final String id;

  /// Whether the app offers it, only drafts keep it, or nothing draws it.
  final CatalogEntryState state;

  /// Its name by language code, always with an English one.
  final Map<String, String> names;

  /// Its name in [languageCode], or in English.
  String nameIn(String languageCode) =>
      names[languageCode] ?? names[englishCode]!;

  /// The language every entry has a name in.
  static const englishCode = 'en';

  @override
  List<Object?> get props => [id, state, names];
}
