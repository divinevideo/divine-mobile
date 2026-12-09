// ABOUTME: Sheet-local cubit for the saved effect styles list: loads the
// ABOUTME: styles and applies save, rename, delete and reorder to them.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/saved_effect_style.dart';
import 'package:openvine/repositories/saved_effect_style_repository.dart';

part 'saved_effect_styles_state.dart';

/// Manages the saved effect styles shown by the saved-styles sheet.
///
/// Created per sheet visit, like `SavedTitleStylesCubit`. Every write goes to
/// the repository and then reloads the list, so the picker never shows an
/// order or a name the database does not hold.
class SavedEffectStylesCubit extends Cubit<SavedEffectStylesState>
    with CloseGuardedEmit<SavedEffectStylesState> {
  /// Creates the cubit over [repository].
  SavedEffectStylesCubit({required SavedEffectStyleRepository repository})
    : _repository = repository,
      super(const SavedEffectStylesState());

  final SavedEffectStyleRepository _repository;

  /// Reads the saved styles.
  Future<void> load() async {
    emit(state.copyWith(status: SavedEffectStylesStatus.loading));
    await _reload();
  }

  /// Saves [style] under [name]. A blank name is ignored.
  Future<void> save({
    required String name,
    required EffectStyle style,
  }) => _write(() => _repository.save(rawName: name, style: style));

  /// Renames the style [id] to [name]. A blank name is ignored.
  Future<void> rename({required String id, required String name}) =>
      _write(() => _repository.rename(id: id, rawName: name));

  /// Deletes the style [id].
  Future<void> delete(String id) => _write(() => _repository.delete(id));

  /// Moves the style at [oldIndex] so it ends up at [newIndex] — the
  /// position it lands on once removed, as `ReorderableListView.onReorderItem`
  /// reports it.
  ///
  /// The new order is shown at once and persisted behind it, so a drag does
  /// not snap back while the database catches up.
  Future<void> reorder(int oldIndex, int newIndex) async {
    final styles = List<SavedEffectStyle>.of(state.styles);
    if (oldIndex < 0 || oldIndex >= styles.length) return;
    final target = newIndex.clamp(0, styles.length - 1);
    if (target == oldIndex) return;

    final moved = styles.removeAt(oldIndex);
    styles.insert(target, moved);
    emit(
      state.copyWith(
        styles: [
          for (var index = 0; index < styles.length; index++)
            styles[index].copyWith(orderIndex: index),
        ],
      ),
    );
    await _write(
      () => _repository.reorder([for (final style in styles) style.id]),
    );
  }

  Future<void> _write(Future<void> Function() write) async {
    try {
      await write();
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emitIfOpen(state.copyWith(status: SavedEffectStylesStatus.failure));
      return;
    }
    await _reload();
  }

  Future<void> _reload() async {
    try {
      final styles = await _repository.getStyles();
      emitIfOpen(
        state.copyWith(
          status: SavedEffectStylesStatus.ready,
          styles: styles,
        ),
      );
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emitIfOpen(state.copyWith(status: SavedEffectStylesStatus.failure));
    }
  }
}
