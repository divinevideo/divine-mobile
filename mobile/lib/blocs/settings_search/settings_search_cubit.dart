import 'package:bloc/bloc.dart';
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:unorm_dart/unorm_dart.dart' as unicode;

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

class SettingsSearchState extends Equatable {
  const SettingsSearchState({this.query = '', this.results = const []});

  final String query;
  final List<SettingsSearchEntry> results;

  bool get isSearching => query.trim().isNotEmpty;

  @override
  List<Object> get props => [query, results];
}

/// Filters locally; queries never leave this screen's lifetime.
class SettingsSearchCubit extends Cubit<SettingsSearchState> {
  SettingsSearchCubit() : super(const SettingsSearchState());

  List<SettingsSearchEntry> _entries = const [];

  void updateEntries(List<SettingsSearchEntry> entries) {
    if (const ListEquality().equals(_entries, entries)) return;
    _entries = List.unmodifiable(entries);
    search(state.query);
  }

  void search(String query) {
    final normalized = _normalize(query);
    if (normalized.isEmpty) {
      emit(SettingsSearchState(query: query));
      return;
    }
    final words = normalized.split(' ');
    final matches = <({SettingsSearchEntry entry, int rank, int order})>[];
    for (final (order, entry) in _entries.indexed) {
      final title = _normalize(entry.title);
      final searchable = '$title ${_normalize(entry.keywords)}';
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
        results: List.unmodifiable(matches.map((match) => match.entry)),
      ),
    );
  }

  // Decompose Latin accents without stripping vowel marks in other scripts.
  static String _normalize(String value) => unicode
      .nfd(value.toLowerCase())
      .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
