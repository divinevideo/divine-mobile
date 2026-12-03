// ABOUTME: Cubit of the effects the effects picker shows first: the creator's
// ABOUTME: favourites, starred or long-pressed, and the effects used last.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/repositories/effect_shortcuts_repository.dart';

part 'effect_shortcuts_state.dart';

/// Manages the favourite and recently used effects of the effects picker.
///
/// Created with the video editor and kept while it is open. The lists are
/// read when it is created, so the picker shows them from its first frame.
/// After each write the state is read back from the repository, so it shows
/// what is stored, a failed write included.
class EffectShortcutsCubit extends Cubit<EffectShortcutsState>
    with CloseGuardedEmit<EffectShortcutsState> {
  /// Creates the cubit over [repository].
  EffectShortcutsCubit({required EffectShortcutsRepository repository})
    : _repository = repository,
      super(
        EffectShortcutsState(
          favorites: repository.favorites,
          recent: repository.recent,
        ),
      );

  final EffectShortcutsRepository _repository;

  /// Stars [type], or takes it out of the favourites when it is one already.
  Future<void> toggleFavorite(EditorEffectType type) async {
    try {
      await _repository.toggleFavorite(type);
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
    }
    emitIfOpen(state.copyWith(favorites: _repository.favorites));
  }

  /// Records that the creator put [type] on their video, which moves it to
  /// the front of the recent effects.
  Future<void> recordUse(EditorEffectType type) async {
    try {
      await _repository.recordUse(type);
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
    }
    emitIfOpen(state.copyWith(recent: _repository.recent));
  }
}
