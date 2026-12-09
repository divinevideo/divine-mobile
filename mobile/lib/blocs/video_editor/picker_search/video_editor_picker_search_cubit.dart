// ABOUTME: The local search of the video editor's effect and filter pickers:
// ABOUTME: whether it is open, what was typed, and what it finds, best first.

import 'package:bloc/bloc.dart';
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:openvine/utils/local_search.dart';
import 'package:openvine/utils/search_text_normalization.dart';

/// What the search of a picker of [T] shows.
class VideoEditorPickerSearchState<T> extends Equatable {
  const VideoEditorPickerSearchState({
    this.isOpen = false,
    this.query = '',
    this.entries = const [],
    this.results = const [],
  });

  /// Whether the search field shows in place of the picker's tabs.
  final bool isOpen;

  /// What was typed into the field.
  final String query;

  /// Every item the search can find, under its localized names; empty until
  /// the picker supplies them.
  final List<LocalSearchEntry<T>> entries;

  /// The items [query] finds, the best match first; see [rankLocalSearch].
  final List<T> results;

  /// Whether the picker shows [results] in place of its categories: the
  /// search is open and [query] has something to search by.
  bool get showsResults => isOpen && normalizeSearchText(query).isNotEmpty;

  @override
  List<Object?> get props => [isOpen, query, entries, results];
}

/// Searches a picker's items on the device; nothing typed leaves it.
///
/// Lives as long as the editor's bar the picker is in, so a search survives
/// the picker giving way to a pick's settings and back.
class VideoEditorPickerSearchCubit<T>
    extends Cubit<VideoEditorPickerSearchState<T>> {
  VideoEditorPickerSearchCubit() : super(VideoEditorPickerSearchState<T>());

  /// Sets the items the search finds, and finds the query among them again.
  void updateEntries(List<LocalSearchEntry<T>> entries) {
    if (ListEquality<LocalSearchEntry<T>>().equals(state.entries, entries)) {
      return;
    }
    final unmodifiable = List<LocalSearchEntry<T>>.unmodifiable(entries);
    emit(
      VideoEditorPickerSearchState<T>(
        isOpen: state.isOpen,
        query: state.query,
        entries: unmodifiable,
        results: _find(state.query, unmodifiable),
      ),
    );
  }

  /// Shows the search field in place of the picker's tabs.
  void openSearch() {
    if (state.isOpen) return;
    emit(VideoEditorPickerSearchState<T>(isOpen: true, entries: state.entries));
  }

  /// Finds [query] among the entries.
  void search(String query) {
    if (query == state.query) return;
    emit(
      VideoEditorPickerSearchState<T>(
        isOpen: state.isOpen,
        query: query,
        entries: state.entries,
        results: _find(query, state.entries),
      ),
    );
  }

  /// Puts the tabs back, forgetting the query.
  void closeSearch() {
    if (!state.isOpen && state.query.isEmpty) return;
    emit(VideoEditorPickerSearchState<T>(entries: state.entries));
  }

  List<T> _find(String query, List<LocalSearchEntry<T>> entries) =>
      List.unmodifiable(rankLocalSearch(query, entries));
}
