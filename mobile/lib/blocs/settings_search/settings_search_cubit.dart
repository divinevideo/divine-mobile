import 'package:bloc/bloc.dart';
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:openvine/utils/search_text_normalization.dart';

/// Localized, available settings supplied by the presentation layer.
class SettingsSearchEntry extends Equatable {
  const SettingsSearchEntry({
    required this.id,
    required this.title,
    required this.breadcrumb,
    this.keywords = '',
  });

  final String id;
  final String title;
  final String breadcrumb;
  final String keywords;

  @override
  List<Object> get props => [id, title, breadcrumb, keywords];
}

/// The query, the catalog it is matched against, and the ranked matches.
class SettingsSearchState extends Equatable {
  const SettingsSearchState({
    this.query = '',
    this.entries = const [],
    this.results = const [],
  });

  final String query;

  /// The searchable catalog; empty until the screen supplies one.
  final List<SettingsSearchEntry> entries;
  final List<SettingsSearchEntry> results;

  /// Whether [query] has any searchable text.
  bool get isSearching => normalizeSearchText(query).isNotEmpty;

  /// Whether empty [results] mean nothing matched, rather than that the
  /// catalog has not arrived yet.
  bool get hasEntries => entries.isNotEmpty;

  @override
  List<Object> get props => [query, entries, results];
}

/// Filters locally; queries never leave this screen's lifetime.
class SettingsSearchCubit extends Cubit<SettingsSearchState> {
  SettingsSearchCubit() : super(const SettingsSearchState());

  void updateEntries(List<SettingsSearchEntry> entries) {
    if (const ListEquality<SettingsSearchEntry>().equals(
      state.entries,
      entries,
    )) {
      return;
    }
    _match(state.query, List.unmodifiable(entries));
  }

  void search(String query) => _match(query, state.entries);

  void _match(String query, List<SettingsSearchEntry> entries) {
    final normalized = normalizeSearchText(query);
    if (normalized.isEmpty) {
      emit(SettingsSearchState(query: query, entries: entries));
      return;
    }
    final words = normalized.split(' ');
    final matches = <({SettingsSearchEntry entry, int rank, int order})>[];
    for (final (order, entry) in entries.indexed) {
      final title = normalizeSearchText(entry.title);
      final searchable = '$title ${normalizeSearchText(entry.keywords)}';
      if (!words.every(searchable.contains)) continue;
      final rank = title == normalized
          ? 0
          : title.startsWith(normalized)
          ? 1
          : words.every(title.contains)
          ? 2
          : 3;
      matches.add((entry: entry, rank: rank, order: order));
    }
    matches.sort((a, b) {
      final rank = a.rank.compareTo(b.rank);
      return rank != 0 ? rank : a.order.compareTo(b.order);
    });
    emit(
      SettingsSearchState(
        query: query,
        entries: entries,
        results: List.unmodifiable(matches.map((match) => match.entry)),
      ),
    );
  }
}
