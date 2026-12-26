// ABOUTME: State for the saved effect styles list: the styles and whether
// ABOUTME: they are loading, loaded, or could not be read or written.

part of 'saved_effect_styles_cubit.dart';

/// Lifecycle of the saved-style list.
enum SavedEffectStylesStatus {
  /// Nothing requested yet.
  initial,

  /// The saved styles are being read.
  loading,

  /// The saved styles are current.
  ready,

  /// The last read or write failed; [SavedEffectStylesState.styles] holds
  /// whatever was loaded before.
  failure,
}

/// State of the saved effect styles list.
class SavedEffectStylesState extends Equatable {
  /// Creates the state.
  const SavedEffectStylesState({
    this.status = SavedEffectStylesStatus.initial,
    this.styles = const [],
  });

  /// Current lifecycle status.
  final SavedEffectStylesStatus status;

  /// The user's saved styles, in picker order.
  final List<SavedEffectStyle> styles;

  /// Copy with the given fields replaced.
  SavedEffectStylesState copyWith({
    SavedEffectStylesStatus? status,
    List<SavedEffectStyle>? styles,
  }) => SavedEffectStylesState(
    status: status ?? this.status,
    styles: styles ?? this.styles,
  );

  @override
  List<Object?> get props => [status, styles];
}
