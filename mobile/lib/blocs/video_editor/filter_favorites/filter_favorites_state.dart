// ABOUTME: State of the filter picker's favourite filters.

part of 'filter_favorites_cubit.dart';

/// The favourite filters the filter picker shows before its categories.
class FilterFavoritesState extends Equatable {
  /// Creates the state.
  const FilterFavoritesState({this.favorites = const []});

  /// The favourite filters, in the order they were added.
  final List<FilterModel> favorites;

  /// Whether the filter called [name] is one of the [favorites].
  bool isFavorite(String name) =>
      favorites.any((filter) => filter.name == name);

  @override
  List<Object?> get props => [favorites];
}
