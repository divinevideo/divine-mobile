// ABOUTME: Turns the filters takes were recorded with into editor filters over
// ABOUTME: those takes, and keeps each filter on its takes as the timeline changes

import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/capture_look_tune_sets.dart';
import 'package:openvine/models/video_editor/filter_settings.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show FilterModel, FilterState;

/// The filters for the looks of [clips], leaving out the takes in
/// [placedClipIds].
///
/// Each is the filter the filter editor commits when its preset is picked,
/// so it opens there like any other. Takes that follow each other on the
/// timeline with the same filter share one, so a filter kept on for a whole
/// session is one bar on the timeline. Each covers its takes' stretch of the
/// timeline and carries a [CaptureLookAnchor], so it follows them; see
/// [captureLookFiltersFollowingClips].
List<({List<String> clipIds, FilterState filter})> captureLookFilters({
  required List<DivineVideoClip> clips,
  Set<String> placedClipIds = const {},
}) => [
  for (final run in captureLookRuns<FilterModel>(
    clips: clips,
    valueOf: (look) => look.filterModel,
    placedClipIds: placedClipIds,
  ))
    (clipIds: run.clipIds, filter: _filterOf(run.value, run.anchor)),
];

/// [filters] with each filter made from a look moved along with its takes in
/// [clips], so it stays on the footage it was recorded with however the
/// timeline is edited.
///
/// Follows as the Adjust sets of looks do; see
/// [captureLookTuneSetsFollowingClips]. A filter moved or trimmed on its own
/// keeps its place and stops following. Takes pulled apart split the filter
/// into one per stretch of takes still next to each other, each after the
/// first under a new id. Takes in [removedClipIds] leave the filter, which
/// goes with its last take; the filter of the source in [copiedClipIds]
/// covers the copy too.
///
/// Returns [filters] itself when nothing moved, so a caller can tell with
/// `identical`.
List<FilterState> captureLookFiltersFollowingClips(
  List<FilterState> filters, {
  required List<DivineVideoClip> clips,
  Set<String> removedClipIds = const {},
  Map<String, String> copiedClipIds = const {},
}) {
  if (!filters.any(
    (filter) => CaptureLookAnchor.fromMeta(filter.meta) != null,
  )) {
    return filters;
  }
  final following = CaptureLookFollowing(
    clips: clips,
    removedClipIds: removedClipIds,
    copiedClipIds: copiedClipIds,
  );

  var changed = false;
  final result = <FilterState>[];
  for (final filter in filters) {
    final anchor = CaptureLookAnchor.fromMeta(filter.meta);
    if (anchor == null) {
      result.add(filter);
      continue;
    }
    final stretches = following.stretchesOf(
      anchor,
      start: filter.startTime,
      end: filter.endTime,
    );
    if (stretches == null) {
      result.add(
        filter.copyWith(
          meta: {...filter.meta}..remove(captureLookAnchorMetaKey),
        ),
      );
      changed = true;
      continue;
    }
    // None left: the filter goes with its last take.
    if (stretches.isEmpty) changed = true;
    for (final (number, stretch) in stretches.indexed) {
      if (number == 0 && stretch.matches(anchor)) {
        result.add(filter);
        continue;
      }
      final meta = {...filter.meta, captureLookAnchorMetaKey: stretch.toJson()};
      result.add(
        number == 0
            ? filter.copyWith(
                startTime: stretch.start,
                endTime: stretch.end,
                meta: meta,
              )
            // Built afresh rather than copied, so it gets an id of its own.
            : FilterState(
                name: filter.name,
                matrices: filter.matrices,
                startTime: stretch.start,
                endTime: stretch.end,
                enterDuration: filter.enterDuration,
                exitDuration: filter.exitDuration,
                enterCurve: filter.enterCurve,
                exitCurve: filter.exitCurve,
                meta: meta,
              ),
      );
      changed = true;
    }
  }
  return changed ? result : filters;
}

/// The filter showing [preset] over [anchor]'s takes, as the filter editor
/// commits a picked preset.
FilterState _filterOf(FilterModel preset, CaptureLookAnchor anchor) {
  final edited = EditedFilter(preset: preset);
  return FilterState(
    name: preset.name,
    matrices: edited.matrices,
    startTime: anchor.start,
    endTime: anchor.end,
    meta: {...edited.toMeta(), captureLookAnchorMetaKey: anchor.toJson()},
  );
}
