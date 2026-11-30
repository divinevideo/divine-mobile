// ABOUTME: Keeps the filter sub-editor preview in timeline order as filters
// ABOUTME: are edited and playback crosses their windows.

import 'package:collection/collection.dart';
import 'package:flutter/animation.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/features/filter_editor/constants/identity_matrix_constant.dart';
import 'package:pro_image_editor/features/filter_editor/utils/lerp_color_matrix_utils.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_image_editor/shared/utils/timeline_progress.dart';

/// Shows the stack that would be present if the current edit were committed.
///
/// The SDK filter sub-editor takes a flat list of matrices. Give it the
/// already weighted stack at opacity 1 so that the edited filter's opacity
/// only changes its own matrices.
void syncVideoEditorFilterPreview(
  VideoEditorScope scope,
  VideoEditorFilterState state, {
  bool playheadOnly = false,
}) {
  final editor = scope.editor;
  final filterEditor = scope.filterEditor;
  if (editor == null || filterEditor == null) return;

  final active = editor.stateManager.activeFilters;
  if (playheadOnly &&
      active.every(
        (filter) => filter.startTime == null && filter.endTime == null,
      )) {
    return;
  }

  final edited = state.edited;
  final editedMatrices = edited?.matrices ?? const <List<double>>[];
  final editingIndex = active.indexWhere(
    (filter) => filter.id == state.editingFilterId,
  );
  final position = scope.playTimeNotifier.value;
  final matrices = [
    for (var i = 0; i < active.length; i++)
      ..._matricesAt(
        active[i],
        i == editingIndex ? editedMatrices : active[i].matrices,
        position,
      ),
    if (editingIndex < 0) ...editedMatrices,
  ];
  final name = edited?.preset.name ?? PresetFilters.none.name;
  final current = filterEditor.selectedFilter;
  if (name == current.name &&
      const DeepCollectionEquality().equals(matrices, current.filters)) {
    return;
  }
  filterEditor.setFilter(FilterModel(name: name, filters: matrices));
}

FilterMatrix _matricesAt(
  FilterState filter,
  FilterMatrix matrices,
  Duration position,
) {
  final progress = computeTimelineProgress(
    currentTime: position,
    startTime: filter.startTime,
    endTime: filter.endTime,
    enterDuration: filter.enterDuration,
    exitDuration: filter.exitDuration,
    defaultEnterCurve: Curves.easeIn,
    defaultExitCurve: Curves.easeOut,
    enterCurve: filter.enterCurve,
    exitCurve: filter.exitCurve,
  );
  if (progress <= 0) return const [];
  if (progress >= 1) return matrices;
  return [
    for (final matrix in matrices)
      lerpColorMatrix(identityMatrix, matrix, progress),
  ];
}
