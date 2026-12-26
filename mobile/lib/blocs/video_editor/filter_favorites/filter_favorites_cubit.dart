// ABOUTME: Cubit of the filters the filter picker shows first: the creator's
// ABOUTME: favourites, starred over the preview or by holding a tile.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/video_editor/favorite_toggle_result.dart';
import 'package:openvine/repositories/filter_favorites_repository.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show FilterModel;

part 'filter_favorites_state.dart';

/// Manages the favourite filters of the filter picker.
///
/// Created with the video editor and kept while it is open. The favourites
/// are read when it is created, so the picker shows them from its first
/// frame. After each write the state is read back from the repository, so it
/// shows what is saved: a failed write leaves it as it was.
class FilterFavoritesCubit extends Cubit<FilterFavoritesState>
    with CloseGuardedEmit<FilterFavoritesState> {
  /// Creates the cubit over [repository].
  FilterFavoritesCubit({required FilterFavoritesRepository repository})
    : _repository = repository,
      super(FilterFavoritesState(favorites: repository.favorites));

  final FilterFavoritesRepository _repository;

  /// Stars the filter called [name], or takes it out of the favourites when
  /// it is one already, and completes with what that did once it is saved.
  ///
  /// Overlapping toggles take turns, each deciding from what the one before
  /// saved, so each result says what that toggle itself did.
  Future<FavoriteToggleResult> toggleFavorite(String name) async {
    try {
      final starred = await _repository.toggleFavorite(name);
      return starred
          ? FavoriteToggleResult.added
          : FavoriteToggleResult.removed;
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      return FavoriteToggleResult.failed;
    } finally {
      emitIfOpen(FilterFavoritesState(favorites: _repository.favorites));
    }
  }
}
