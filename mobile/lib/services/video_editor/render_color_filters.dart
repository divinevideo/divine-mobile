// ABOUTME: Maps the editor's tune adjustments and filters onto the color
// ABOUTME: filters of an export, on the export's own timeline

import 'package:openvine/extensions/tune_adjustment_matrix_extensions.dart';
import 'package:openvine/models/video_editor/adjust_video_effect.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show FilterState, TuneAdjustmentMatrix;
import 'package:pro_video_editor/pro_video_editor.dart' show ColorFilter;

/// Builds the [ColorFilter]s applied to the exported video from the tune
/// adjustments and filter states.
///
/// Each filter's editor-timeline window is mapped onto the output axis via
/// [timelineMap] — the same mapping `VideoEditorRenderService.buildImageLayers`
/// applies — so an overlap transition can't push a filter (or its leave
/// animation) past the real video end. A `null` start/end stays un-anchored
/// (spans the whole video). One [ColorFilter] is emitted per filter matrix.
/// Highlights, shadows, vibrance and sharpening are left out: their matrix is
/// the identity, and `adjustVideoEffectsOf` draws them.
List<ColorFilter> buildRenderColorFilters({
  required List<TuneAdjustmentMatrix> tuneAdjustments,
  required List<FilterState> filterStates,
  required TransitionTimelineMap timelineMap,
}) {
  return [
    for (final tune in tuneAdjustments)
      if (!adjustVideoEffectKinds.contains(tune.tuneKind))
        ColorFilter(
          matrix: tune.matrix,
          startTime: timelineMap.editorToOutputOrNull(tune.startTime),
          endTime: timelineMap.editorToOutputOrNull(tune.endTime),
        ),
    for (final filter in filterStates)
      for (final matrix in filter.matrices)
        ColorFilter(
          matrix: matrix,
          startTime: timelineMap.editorToOutputOrNull(filter.startTime),
          endTime: timelineMap.editorToOutputOrNull(filter.endTime),
        ),
  ];
}
