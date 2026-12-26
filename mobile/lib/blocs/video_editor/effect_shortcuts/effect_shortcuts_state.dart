// ABOUTME: State of the effects picker's favourite and recently used effects.

part of 'effect_shortcuts_cubit.dart';

/// The effects the effects picker shows before its categories.
class EffectShortcutsState extends Equatable {
  /// Creates the state.
  const EffectShortcutsState({
    this.favorites = const [],
    this.recent = const [],
  });

  /// The favourite effects, in the order they were added.
  final List<EditorEffectType> favorites;

  /// The effects used last, the latest first; see
  /// [EffectShortcutsRepository.maxRecent].
  final List<EditorEffectType> recent;

  /// Whether [type] is one of the [favorites].
  bool isFavorite(EditorEffectType type) => favorites.contains(type);

  /// Copy with the given fields replaced.
  EffectShortcutsState copyWith({
    List<EditorEffectType>? favorites,
    List<EditorEffectType>? recent,
  }) => EffectShortcutsState(
    favorites: favorites ?? this.favorites,
    recent: recent ?? this.recent,
  );

  @override
  List<Object?> get props => [favorites, recent];
}
