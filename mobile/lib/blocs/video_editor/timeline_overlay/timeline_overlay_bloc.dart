// ABOUTME: BLoC for managing overlay items (layers, filters, sounds) on the
// ABOUTME: video editor timeline. Handles add/remove/move/trim/select/drag
// ABOUTME: and collapse state for all three strip types.

import 'dart:typed_data';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_row_layout.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/audio_event_speed.dart';
import 'package:openvine/extensions/layer_keyframes.dart';
import 'package:openvine/extensions/tune_adjustment_matrix_extensions.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/caption_layer_mapping.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/layer_style.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show LayerShapeMaskKeyframe;

part 'timeline_overlay_event.dart';
part 'timeline_overlay_state.dart';

/// Manages overlay items (layers, filters, sounds) on the timeline.
///
/// Each item lives in a typed strip and can be repositioned in time
/// (horizontal) and in z-order / row (vertical). Rows are created
/// dynamically when items are dragged beyond existing rows.
///
/// **Transition seam**: Waveform extraction is currently triggered from the
/// widget layer (which calls into [ProVideoEditor] and dispatches
/// [TimelineOverlayWaveformLoaded]). The target architecture moves this
/// I/O behind an injected service so the BLoC owns the full lifecycle.
/// See the follow-up migration issue.
class TimelineOverlayBloc
    extends Bloc<TimelineOverlayEvent, TimelineOverlayState> {
  TimelineOverlayBloc() : super(const TimelineOverlayState()) {
    on<TimelineOverlayItemsUpdate>(_onUpdateItems);
    on<TimelineOverlayItemMoved>(_onItemMoved);
    on<TimelineOverlayItemTrimmed>(_onItemTrimmed);
    on<TimelineOverlayItemSelected>(_onItemSelected);
    on<TimelineOverlayDragStarted>(_onDragStarted);
    on<TimelineOverlayDragMoved>(_onDragMoved);
    on<TimelineOverlayDragEnded>(_onDragEnded);
    on<TimelineOverlayTrimStarted>(_onTrimStarted);
    on<TimelineOverlayTrimEnded>(_onTrimEnded);
    on<TimelineOverlayCollapseToggled>(_onCollapseToggled);
    on<TimelineOverlayTotalDurationChanged>(_onTotalDurationChanged);
    on<TimelineMarkerAdded>(_onMarkerAdded);
    on<TimelineMarkerRemoved>(_onMarkerRemoved);
    on<TimelineMarkersRebased>(_onMarkersRebased);
    on<TimelineOverlayWaveformLoaded>(_onWaveformLoaded);
    on<TimelineOverlayAnchoredAudioRebased>(_onAnchoredAudioRebased);
    on<TimelineOverlayAudioVolumeChanged>(
      _onAudioVolumeChanged,
      transformer: sequential(),
    );
    on<TimelineOverlayAllAudioVolumeChanged>(
      _onAllAudioVolumeChanged,
      transformer: sequential(),
    );
    on<TimelineOverlayLayerMultiSelectStarted>(_onLayerMultiSelectStarted);
    on<TimelineOverlayLayerMultiSelectToggled>(_onLayerMultiSelectToggled);
    on<TimelineOverlayLayerMultiSelectCancelled>(_onLayerMultiSelectCancelled);
  }

  /// A playhead within this distance of a marker counts as "on" that marker.
  ///
  /// Shared with the marker-mode controls so the UI's add/delete affordance
  /// matches the dedup/removal behaviour here.
  static const markerMatchTolerance = Duration(milliseconds: 50);

  /// Index of the marker within [markerMatchTolerance] of [position], or `-1`
  /// when the playhead is not on any marker.
  ///
  /// The single source of truth for "is the playhead on a marker" — used by
  /// add dedup and removal here and by the marker-mode add/delete gating.
  static int markerIndexAt(List<Duration> markers, Duration position) {
    return markers.indexWhere(
      (marker) => (marker - position).abs() <= markerMatchTolerance,
    );
  }

  /// Adjustment kind → display label for tune timeline bars. Uses the same
  /// English names the (non-localized) filter bars use; the tune editor's
  /// bottom bar shows the localized names.
  static final Map<String, String> _tuneLabels = {
    for (final t in VideoEditorConstants.tuneAdjustments) t.id: t.label,
  };

  /// Label for a single tune adjustment, resolved from its recorded kind.
  static String _tuneKindLabel(TuneAdjustmentMatrix matrix) =>
      _tuneLabels[matrix.tuneKind] ?? matrix.tuneKind;

  void _onUpdateItems(
    TimelineOverlayItemsUpdate event,
    Emitter<TimelineOverlayState> emit,
  ) {
    // Cache waveform data from previous state so we don't lose it
    // when items are rebuilt.
    final leftCache = <String, Float32List>{
      for (final item in state.items)
        if (item.waveformLeftChannel != null)
          item.id: item.waveformLeftChannel!,
    };
    final rightCache = <String, Float32List>{
      for (final item in state.items)
        if (item.waveformRightChannel != null)
          item.id: item.waveformRightChannel!,
    };

    // Same for a source duration the extractor measured (see
    // _onWaveformLoaded). A track that reaches _soundItem without a duration
    // would otherwise drop that basis on every rebuild and re-flatten its
    // waveform.
    final sourceDurationCache = <String, Duration>{
      for (final item in state.items)
        if (item.sourceDuration != null) item.id: item.sourceDuration!,
    };

    // Clips may not be measured yet during a draft load, surfacing a transient
    // totalVideoDuration of zero. Clamping every item's end to zero would
    // collapse the whole timeline — sounds, layers, filters and markers — and
    // _onTotalDurationChanged would then drop the zero-length items. Fall back
    // to the session's maxOutputDuration (its hard duration ceiling, so
    // nothing real is truncated) until a valid total arrives via
    // TimelineOverlayTotalDurationChanged, which re-clamps every item.
    final total = event.totalVideoDuration > Duration.zero
        ? event.totalVideoDuration
        : event.maxOutputDuration;

    final sounds = <TimelineOverlayItem>[
      for (final track in event.audioTracks)
        _soundItem(
          track,
          total: total,
          maxOutputDuration: event.maxOutputDuration,
          leftChannel: leftCache[track.id],
          rightChannel: rightCache[track.id],
          measuredSourceDuration: sourceDurationCache[track.id],
        ),
    ];

    final filters = <TimelineOverlayItem>[
      for (var i = 0; i < event.filters.length; i++)
        // Skip no-op FilterStates (empty matrices) that are inserted by
        // _removeFilter to "clear" the filter in the editor history.
        if (event.filters[i].isNotEmpty)
          TimelineOverlayItem(
            id: event.filters[i].id,
            type: .filter,
            startTime: event.filters[i].startTime ?? .zero,
            endTime: _clampEnd(event.filters[i].endTime ?? total, total),
            label: event.filters[i].name,
            runsToVideoEnd: event.filters[i].endTime == null,
          ),
    ];

    // One bar per Adjust set. Insertion order is preserved so existing sets
    // keep their rows and a new set lands last.
    final tunes = <TimelineOverlayItem>[
      for (final entry in TuneSet.groupBySet(event.tuneAdjustments).entries)
        TimelineOverlayItem(
          id: entry.key,
          type: .tune,
          // All members of a set share the same window (timeline trims apply to
          // every member), so the first member is representative.
          startTime: entry.value.first.startTime ?? .zero,
          endTime: _clampEnd(entry.value.first.endTime ?? total, total),
          runsToVideoEnd: entry.value.first.endTime == null,
          // Every Color and Curve value shares its section's label, which
          // the bar names once.
          label: entry.value.map(_tuneKindLabel).toSet().join(', '),
        ),
    ];

    // Burned-in caption cues are real layers but live in their own captions
    // strip, so they are partitioned out of the layer strip here.
    final layers = <TimelineOverlayItem>[
      for (final layer in event.layers)
        if (!isCaptionCueLayer(layer))
          TimelineOverlayItem(
            id: layer.id,
            type: .layer,
            startTime: layer.startTime ?? .zero,
            endTime: _clampEnd(
              layer.endTime ?? _defaultLayerEnd(layer, total),
              total,
            ),
            label: _labelForLayer(layer),
            layer: layer,
            runsToVideoEnd: layer.endTime == null,
            keyframeTimes: [for (final k in layer.keyframes) k.time],
            maskKeyframeTimes: [
              for (final k
                  in layer.mask?.keyframes ?? const <LayerMaskKeyframe>[])
                k.time,
            ],
            // A detached clip is real footage of a fixed length; stretching its
            // bar past that would promise frames the file does not have. Every
            // other layer is a drawing that can be held for as long as the user
            // likes, so it stays unbounded.
            maxDuration: DetachedClipLayerData.remainingPlaybackOf(
              DetachedClipLayerData.metaOf(layer),
            ),
          ),
    ];

    // Caption cues are always addressed by cue id from the track meta — the
    // single source of truth. When burned in, the matching text layers are a
    // derived render (excluded from the layer strip above) kept in time-sync
    // by `setCaptionCueTimeline`; they are never separate timeline items.
    final captions = <TimelineOverlayItem>[
      for (final cue in event.captionTrack?.cues ?? const <CaptionCue>[])
        TimelineOverlayItem(
          id: cue.id,
          type: .captions,
          startTime: cue.start,
          endTime: _clampEnd(cue.end, total),
          label: cue.text,
        ),
    ];

    // A new effect covers the whole video (null window) until it is trimmed
    // or moved, like a filter.
    final effects = <TimelineOverlayItem>[
      for (final entry in event.effects)
        TimelineOverlayItem(
          id: entry.id,
          type: .effect,
          startTime: entry.startTime ?? .zero,
          endTime: _clampEnd(entry.endTime ?? total, total),
          runsToVideoEnd: entry.endTime == null,
          label: entry.type.name,
          effectType: entry.type,
          effectOnBeat: entry.onBeat,
          fadeIn: entry.fadeIn,
          fadeOut: entry.fadeOut,
          maskKeyframeTimes: [
            for (final keyframe
                in entry.shapeMask?.keyframes ??
                    const <LayerShapeMaskKeyframe>[])
              keyframe.time,
          ]..sort(),
        ),
    ];

    final newItems = [
      ...TimelineOverlayRowLayout.assignRows(sounds),
      ...TimelineOverlayRowLayout.assignRows(filters),
      ...TimelineOverlayRowLayout.assignRows(tunes),
      ...TimelineOverlayRowLayout.assignRows(effects),
      ...TimelineOverlayRowLayout.assignRows(layers),
      ...TimelineOverlayRowLayout.assignRows(captions),
    ];

    // Only clear selection if the selected item no longer exists.
    final selectedStillExists =
        state.selectedItemId != null &&
        newItems.any((i) => i.id == state.selectedItemId);

    // Detect volume-only differences from undo/redo restores.
    // AudioEvent.== excludes volume, so Equatable would otherwise suppress the
    // emit when only volumes changed. Incrementing audioTracksPlayerRevision
    // makes the state distinct without touching audioTracksRevision (which
    // would trigger the write-to-history listener and corrupt the undo stack).
    final currentVolumes = {
      for (final t in state.audioTracks) t.id: t.volume,
    };
    final volumeRestoredByUndo = event.audioTracks.any(
      (t) =>
          currentVolumes.containsKey(t.id) && currentVolumes[t.id] != t.volume,
    );

    // Drop multi-selected layer ids that no longer exist or can no longer be
    // selected (e.g. after a combine, or an undo that turned a layer back into
    // a detached clip) and exit multi-select mode once nothing valid remains
    // selected.
    final prunedMultiSelect = state.isLayerMultiSelectMode
        ? state.multiSelectedLayerIds
              .where(
                (id) => newItems.any(
                  (i) => i.id == id && canCopyLayerStyle(i.layer),
                ),
              )
              .toSet()
        : state.multiSelectedLayerIds;
    final keepsMultiSelect =
        state.isLayerMultiSelectMode && prunedMultiSelect.isNotEmpty;

    emit(
      state.copyWith(
        items: newItems,
        audioTracks: event.audioTracks,
        clearSelectedItemId: !selectedStillExists,
        // Preserve draggingItemId/trimmingItemId when active so the
        // BlocListener in the canvas doesn't fire mid-gesture.
        clearDraggingItemId: state.draggingItemId == null,
        clearTrimmingItemId: state.trimmingItemId == null,
        audioTracksPlayerRevision: volumeRestoredByUndo
            ? state.audioTracksPlayerRevision + 1
            : state.audioTracksPlayerRevision,
        timelineMarkers: _clampMarkers(event.timelineMarkers, total),
        isLayerMultiSelectMode: keepsMultiSelect,
        multiSelectedLayerIds: prunedMultiSelect,
        captionsBurnIn: event.captionTrack?.burnIn ?? false,
      ),
    );
  }

  /// Builds the timeline item for one audio [track].
  ///
  /// [TimelineOverlayItem.maxDuration] (remaining audio after
  /// [TimelineOverlayItem.startOffset], on the timeline at the track's speed)
  /// is derived from the same full-source basis as
  /// [TimelineOverlayItem.sourceDuration] so the two never drift — the same
  /// `(sourceDuration - startOffset) / averageSpeed` relationship
  /// [_onItemTrimmed] applies live during a trim drag.
  ///
  /// [measuredSourceDuration] is the basis the waveform extractor reported for
  /// this track (see [_onWaveformLoaded]). It only fills in for a track whose
  /// own duration never resolved; a track that carries one keeps it, so the
  /// item's basis stays the same value the trim clamps read.
  static TimelineOverlayItem _soundItem(
    AudioEvent track, {
    required Duration total,
    required Duration maxOutputDuration,
    Float32List? leftChannel,
    Float32List? rightChannel,
    Duration? measuredSourceDuration,
  }) {
    // Treat a non-positive duration as "unknown" — matching
    // _resolveSoundDurationSecs / _healMissingAudioDurations, which key off
    // `(duration ?? 0) <= 0`. A persisted-but-zero duration must NOT become a
    // zero-length sourceDuration: that would drive maxDuration to <= 0 and let
    // a trim gesture immediately collapse the now-visible bar back to nothing.
    // Falling through to the measured basis (or null) gives it the maxDuration
    // fallback below instead.
    final hasDuration = (track.duration ?? 0) > 0;
    final sourceDuration = hasDuration
        ? Duration(milliseconds: (track.duration! * 1000).round())
        : _positiveOrNull(measuredSourceDuration);

    // A persisted track can carry an invalid composition window — e.g. a sound
    // added before its duration was known ends up with endTime=0 (see
    // _openMusicLibrary), or a probe that never resolved leaves endTime null.
    // Mirror the render-path heal in audioTrackFromMetaForRender: treat any
    // missing/inverted window as "play across the whole video" so the bar
    // spans [0, total] instead of collapsing to an invisible zero-width strip.
    final endTime = track.endTime;
    final hasWindow = endTime != null && endTime > track.startTime;

    return TimelineOverlayItem(
      id: track.id,
      type: .sound,
      startTime: hasWindow ? track.startTime : .zero,
      // No valid window → span the whole video. [total] is guaranteed > 0 by
      // _onUpdateItems (transient-zero is substituted with the session's
      // maxOutputDuration there).
      endTime: _clampEnd(_soundWindowEnd(track, total), total),
      label: track.title ?? track.pubkey,
      maxDuration: sourceDuration != null
          ? track.timelineSpanOf(sourceDuration - track.startOffset)
          : maxOutputDuration,
      sourceDuration: sourceDuration,
      startOffset: track.startOffset,
      waveformLeftChannel: leftChannel,
      waveformRightChannel: rightChannel,
      audioSource: track.isOriginalSound
          ? AudioSource.original
          : AudioSource.custom,
      fadeIn: track.fadeInDuration,
      fadeOut: track.fadeOutDuration,
      playbackSpeed: track.playbackSpeed,
      speedRamp: track.speedRamp,
    );
  }

  /// Where a layer with no explicit window ends.
  ///
  /// Layers run to the end of the composition by default. A detached clip
  /// instead ends where its own footage does — beyond that there is nothing to
  /// show, and the export stops drawing it there too.
  static Duration _defaultLayerEnd(Layer layer, Duration total) {
    final clipLength = DetachedClipLayerData.playbackDurationOf(
      DetachedClipLayerData.metaOf(layer),
    );
    if (clipLength == null) return total;
    final end = (layer.startTime ?? Duration.zero) + clipLength;
    return end < total ? end : total;
  }

  static String _labelForLayer(Layer layer) => switch (layer) {
    TextLayer(:final text) => text,
    PaintLayer() => 'Drawing',
    EmojiLayer(:final emoji) => emoji,
    WidgetLayer() when AudioVisualizerLayerData.isAudioVisualizerLayer(layer) =>
      'Visualizer',
    WidgetLayer() => 'Sticker',
    _ => 'Layer',
  };

  void _onItemMoved(
    TimelineOverlayItemMoved event,
    Emitter<TimelineOverlayState> emit,
  ) {
    var items = List<TimelineOverlayItem>.from(state.items);
    final idx = items.indexWhere((i) => i.id == event.itemId);
    if (idx == -1) return;

    final old = items[idx];
    final newStartTime = event.startTime ?? old.startTime;
    final endTimeShift = newStartTime - old.startTime;

    final moved = old.copyWith(
      startTime: newStartTime,
      endTime: old.endTime + endTimeShift,
      row: event.row ?? old.row,
      // The move gave the editor's overlay an end of its own.
      runsToVideoEnd: false,
    );

    final hasOverlap = items.any(
      (i) =>
          i.id != moved.id &&
          i.type == moved.type &&
          i.row == moved.row &&
          i.startTime < moved.endTime &&
          moved.startTime < i.endTime,
    );

    if (hasOverlap) {
      if (event.insertAbove) {
        // Keep the moved item at its row; push existing items down.
        items = TimelineOverlayRowLayout.shiftRowsDown(
          items,
          moved.type,
          moved.row,
          moved.id,
        );
        items[idx] = moved;
      } else {
        // Place the moved item one row below; push existing items down.
        final targetRow = moved.row + 1;
        items = TimelineOverlayRowLayout.shiftRowsDown(
          items,
          moved.type,
          targetRow,
          moved.id,
        );
        items[idx] = moved.copyWith(row: targetRow);
      }
    } else {
      items[idx] = moved;
    }

    emit(state.copyWith(items: items));
  }

  void _onItemTrimmed(
    TimelineOverlayItemTrimmed event,
    Emitter<TimelineOverlayState> emit,
  ) {
    final items = List<TimelineOverlayItem>.from(state.items);
    final idx = items.indexWhere((i) => i.id == event.itemId);
    if (idx == -1) return;

    final item = items[idx];

    final newStart = event.startTime ?? item.startTime;
    final newEnd = event.endTime ?? item.endTime;
    final newStartOffset = event.startOffset ?? item.startOffset;

    // A left-trim advances the source offset. The full item refresh from
    // editor history (which recomputes maxDuration) does not run mid-drag, so
    // keep maxDuration in step here too — otherwise the live waveform window
    // (and the trim move-conversion) would read a stale remaining-audio value.
    final newMaxDuration =
        event.startOffset != null && item.sourceDuration != null
        ? item.timelineSpanOf(item.sourceDuration! - newStartOffset)
        : item.maxDuration;

    items[idx] = item.copyWith(
      startTime: newStart,
      endTime: newEnd,
      startOffset: newStartOffset,
      maxDuration: newMaxDuration,
      // The trim gave the editor's overlay an end of its own.
      runsToVideoEnd: false,
      // A trimmed start leaves keyframes where they are on the video (see
      // `LayerKeyframeTimeline.keyframesFrom`), so they move against the new
      // start until the item is rebuilt from the editor on release. The end
      // handle leaves them alone even when it pushes a capped bar along, and
      // so does a detached clip's start, as in the editor.
      keyframeTimes:
          event.isStart && (item.layer?.keepsMotionOnStartTrim ?? true)
          ? [
              for (final time in item.keyframeTimes)
                time - (newStart - item.startTime),
            ]
          : null,
      // So do the keyframes of its mask.
      maskKeyframeTimes:
          event.isStart && (item.layer?.keepsMotionOnStartTrim ?? true)
          ? [
              for (final time in item.maskKeyframeTimes)
                time - (newStart - item.startTime),
            ]
          : null,
    );

    // Only re-assign rows for the changed type; other types are unaffected.
    final changedType = item.type;
    final unchanged = items.where((el) => el.type != changedType).toList();
    final reassigned = TimelineOverlayRowLayout.assignRows(
      items.where((el) => el.type == changedType).toList(),
    );

    emit(
      state.copyWith(
        items: [...unchanged, ...reassigned],
        // The end handle parks the playhead just inside the window: the item
        // no longer shows at its end, and the trim should preview its last
        // frame.
        trimPosition: event.isStart ? newStart : items[idx].lastShownTime,
      ),
    );
  }

  void _onItemSelected(
    TimelineOverlayItemSelected event,
    Emitter<TimelineOverlayState> emit,
  ) {
    if (event.itemId == null) {
      emit(state.copyWith(clearSelectedItemId: true));
    } else {
      emit(state.copyWith(selectedItemId: event.itemId));
    }
  }

  void _onLayerMultiSelectStarted(
    TimelineOverlayLayerMultiSelectStarted event,
    Emitter<TimelineOverlayState> emit,
  ) {
    final seed = state.items
        .where((i) => i.id == event.initialLayerId)
        .firstOrNull;
    emit(
      state.copyWith(
        isLayerMultiSelectMode: true,
        clearSelectedItemId: true,
        multiSelectedLayerIds: canCopyLayerStyle(seed?.layer)
            ? {event.initialLayerId}
            : const <String>{},
      ),
    );
  }

  void _onLayerMultiSelectToggled(
    TimelineOverlayLayerMultiSelectToggled event,
    Emitter<TimelineOverlayState> emit,
  ) {
    if (!state.isLayerMultiSelectMode) return;
    final item = state.items.where((i) => i.id == event.layerId).firstOrNull;
    // Every layer a style can be pasted onto joins, whatever its kind; the
    // control bar offers Combine only for a selection that can be combined.
    if (!canCopyLayerStyle(item?.layer)) return;

    final selected = Set<String>.of(state.multiSelectedLayerIds);
    if (!selected.remove(event.layerId)) {
      selected.add(event.layerId);
    }
    emit(state.copyWith(multiSelectedLayerIds: selected));
  }

  void _onLayerMultiSelectCancelled(
    TimelineOverlayLayerMultiSelectCancelled event,
    Emitter<TimelineOverlayState> emit,
  ) {
    emit(
      state.copyWith(
        isLayerMultiSelectMode: false,
        multiSelectedLayerIds: const <String>{},
      ),
    );
  }

  void _onDragStarted(
    TimelineOverlayDragStarted event,
    Emitter<TimelineOverlayState> emit,
  ) {
    emit(state.copyWith(draggingItemId: event.itemId));
  }

  void _onDragMoved(
    TimelineOverlayDragMoved event,
    Emitter<TimelineOverlayState> emit,
  ) {
    if (state.draggingItemId == null) return;
    emit(state.copyWith(dragPosition: event.position));
  }

  void _onDragEnded(
    TimelineOverlayDragEnded event,
    Emitter<TimelineOverlayState> emit,
  ) {
    // Compact rows so there are no empty gaps.
    emit(
      state.copyWith(
        items: TimelineOverlayRowLayout.recalculateRows(state.items),
        clearDraggingItemId: true,
        clearDragPosition: true,
      ),
    );
  }

  void _onTrimStarted(
    TimelineOverlayTrimStarted event,
    Emitter<TimelineOverlayState> emit,
  ) {
    emit(state.copyWith(trimmingItemId: event.itemId));
  }

  void _onTrimEnded(
    TimelineOverlayTrimEnded event,
    Emitter<TimelineOverlayState> emit,
  ) {
    emit(
      state.copyWith(
        items: TimelineOverlayRowLayout.recalculateRows(state.items),
        clearTrimmingItemId: true,
        clearTrimPosition: true,
      ),
    );
  }

  void _onCollapseToggled(
    TimelineOverlayCollapseToggled event,
    Emitter<TimelineOverlayState> emit,
  ) {
    final types = Set<TimelineOverlayType>.from(state.collapsedTypes);
    if (types.contains(event.type)) {
      types.remove(event.type);
    } else {
      types.add(event.type);
    }
    emit(state.copyWith(collapsedTypes: types));
  }

  /// Clamp every overlay item so its visible region fits within
  /// [0, totalDuration]. Items that end up with zero visible duration
  /// are removed.
  ///
  /// A sound bar is re-derived from its [AudioEvent] rather than only clamped,
  /// because a clamp cannot undo itself. Undo/redo builds the bars against the
  /// total that was current *before* the navigation — the restored clips only
  /// reach [ClipEditorBloc] afterwards — so redoing an edit that lengthened the
  /// composition hands this handler a bar already truncated to the old, shorter
  /// end. Clamping it again would leave the sound playing short under a longer
  /// video (#6401).
  ///
  /// A layer, filter, Adjust set or effect with no end of its own
  /// ([TimelineOverlayItem.runsToVideoEnd]) is re-derived the same way: it
  /// runs to the end of the video, so its bar follows the new end instead of
  /// keeping the stale one. An interactive card has no trim handles to pull
  /// its bar back out.
  void _onTotalDurationChanged(
    TimelineOverlayTotalDurationChanged event,
    Emitter<TimelineOverlayState> emit,
  ) {
    final totalDuration = event.totalDuration;
    if (totalDuration <= Duration.zero) return;

    final tracksById = {for (final track in state.audioTracks) track.id: track};

    // The preview player builds each sound's window from the overlay item, and
    // only re-reads it when audioTracksPlayerRevision moves — the track list
    // itself is untouched here, so Equatable would otherwise let the player
    // keep the window it was handed before this re-clamp.
    var soundWindowChanged = false;
    final updated = <TimelineOverlayItem>[];
    for (final item in state.items) {
      final isSound = item.type == TimelineOverlayType.sound;
      if (item.startTime >= totalDuration) {
        soundWindowChanged = soundWindowChanged || isSound;
        continue;
      }

      final track = isSound ? tracksById[item.id] : null;
      final layer = item.layer;
      final clampedEnd = _clampEnd(
        track != null
            ? _soundWindowEnd(track, totalDuration)
            : !item.runsToVideoEnd
            ? item.endTime
            : layer != null
            ? _defaultLayerEnd(layer, totalDuration)
            : totalDuration,
        totalDuration,
      );
      if (clampedEnd <= item.startTime) {
        soundWindowChanged = soundWindowChanged || isSound;
        continue;
      }

      if (clampedEnd == item.endTime) {
        updated.add(item);
        continue;
      }
      soundWindowChanged = soundWindowChanged || isSound;
      updated.add(item.copyWith(endTime: clampedEnd));
    }

    emit(
      state.copyWith(
        items: TimelineOverlayRowLayout.recalculateRows(updated),
        timelineMarkers: _clampMarkers(state.timelineMarkers, totalDuration),
        audioTracksPlayerRevision:
            soundWindowChanged && !event.isClipTrimDragging
            ? state.audioTracksPlayerRevision + 1
            : state.audioTracksPlayerRevision,
      ),
    );
  }

  void _onMarkerAdded(
    TimelineMarkerAdded event,
    Emitter<TimelineOverlayState> emit,
  ) {
    if (event.totalDuration <= Duration.zero) return;

    final clampedPosition = _clampDuration(
      event.position,
      event.totalDuration,
    );
    final markers = List<Duration>.from(state.timelineMarkers);
    if (markerIndexAt(markers, clampedPosition) != -1) return;

    markers.add(clampedPosition);
    markers.sort();
    emit(
      state.copyWith(
        timelineMarkers: markers,
        timelineMarkersRevision: state.timelineMarkersRevision + 1,
      ),
    );
  }

  void _onMarkerRemoved(
    TimelineMarkerRemoved event,
    Emitter<TimelineOverlayState> emit,
  ) {
    final markers = List<Duration>.from(state.timelineMarkers);
    final existingIndex = markerIndexAt(markers, event.position);

    if (existingIndex == -1) return;

    markers.removeAt(existingIndex);
    markers.sort();
    emit(
      state.copyWith(
        timelineMarkers: markers,
        timelineMarkersRevision: state.timelineMarkersRevision + 1,
      ),
    );
  }

  void _onMarkersRebased(
    TimelineMarkersRebased event,
    Emitter<TimelineOverlayState> emit,
  ) {
    final markers = event.markers.toSet().toList()..sort();
    emit(state.copyWith(timelineMarkers: markers));
  }

  static List<Duration> _clampMarkers(
    List<Duration> markers,
    Duration totalDuration,
  ) {
    final clamped = {
      for (final marker in markers) _clampDuration(marker, totalDuration),
    }.toList()..sort();
    return clamped;
  }

  static Duration _clampDuration(Duration value, Duration max) {
    if (value < Duration.zero) return Duration.zero;
    if (value > max) return max;
    return value;
  }

  /// Returns [endTime] clamped to [totalDuration].
  static Duration _clampEnd(Duration endTime, Duration totalDuration) =>
      endTime > totalDuration ? totalDuration : endTime;

  /// Unclamped end a sound bar for [track] should span to: the track's own
  /// composition window, or the whole video when that window is missing or
  /// inverted (see [_soundItem] for why a persisted track can carry one).
  static Duration _soundWindowEnd(AudioEvent track, Duration total) {
    final endTime = track.endTime;
    return endTime != null && endTime > track.startTime ? endTime : total;
  }

  /// [duration] when it is positive, otherwise `null`.
  static Duration? _positiveOrNull(Duration? duration) =>
      duration != null && duration > Duration.zero ? duration : null;

  /// Adopts the extractor's measured basis for an item that has none.
  ///
  /// A sound whose `AudioEvent.duration` never resolved reaches the painter
  /// without a way to map full-source samples to time, so the whole file gets
  /// squeezed into the visible bar. The extraction covers the whole source, so
  /// its measured duration is exactly the missing basis.
  /// [TimelineOverlayItem.maxDuration] moves with it to keep the
  /// `(sourceDuration - startOffset) / playbackSpeed` relationship
  /// [_onItemTrimmed] and [_soundItem] rely on.
  static TimelineOverlayItem _withMeasuredBasis(
    TimelineOverlayItem item,
    Duration? measured,
  ) {
    if (item.sourceDuration != null) return item;
    final basis = _positiveOrNull(measured);
    if (basis == null) return item;

    return item.copyWith(
      sourceDuration: basis,
      // Derived exactly as [_soundItem] does, so the next rebuild recomputes
      // the same value instead of flip-flopping the bar's trim ceiling.
      maxDuration: item.timelineSpanOf(basis - item.startOffset),
    );
  }

  void _onWaveformLoaded(
    TimelineOverlayWaveformLoaded event,
    Emitter<TimelineOverlayState> emit,
  ) {
    final updated = [
      for (final item in state.items)
        if (item.id == event.itemId)
          _withMeasuredBasis(
            item.copyWith(
              waveformLeftChannel: event.leftChannel,
              waveformRightChannel: event.rightChannel,
            ),
            event.sourceDuration,
          )
        else
          item,
    ];
    emit(state.copyWith(items: updated));
  }

  void _onAnchoredAudioRebased(
    TimelineOverlayAnchoredAudioRebased event,
    Emitter<TimelineOverlayState> emit,
  ) {
    final byId = {for (final track in event.audioTracks) track.id: track};

    var changed = false;
    final updatedItems = <TimelineOverlayItem>[];
    for (final item in state.items) {
      final track = item.type == TimelineOverlayType.sound
          ? byId[item.id]
          : null;
      if (track == null) {
        updatedItems.add(item);
        continue;
      }
      final newEnd = track.endTime ?? item.endTime;
      if (item.startTime == track.startTime && item.endTime == newEnd) {
        updatedItems.add(item);
        continue;
      }
      changed = true;
      updatedItems.add(
        item.copyWith(startTime: track.startTime, endTime: newEnd),
      );
    }

    // Visual-only live update: positions move with the trim, but rows,
    // audioTracks, history, and the native player are left untouched and
    // reconciled on release. Skip the emit when nothing moved.
    if (!changed) return;
    emit(state.copyWith(items: updatedItems));
  }

  void _onAudioVolumeChanged(
    TimelineOverlayAudioVolumeChanged event,
    Emitter<TimelineOverlayState> emit,
  ) {
    final index = state.audioTracks.indexWhere(
      (track) => track.id == event.trackId,
    );
    if (index == -1) return;
    final nextVolume = event.volume.clamp(0.0, VideoEditorConstants.volumeMax);
    if (state.audioTracks[index].volume == nextVolume) return;
    final updated = List<AudioEvent>.of(state.audioTracks);
    updated[index] = updated[index].copyWith(volume: nextVolume);
    emit(
      state.copyWith(
        audioTracks: updated,
        audioTracksRevision: state.audioTracksRevision + 1,
      ),
    );
  }

  void _onAllAudioVolumeChanged(
    TimelineOverlayAllAudioVolumeChanged event,
    Emitter<TimelineOverlayState> emit,
  ) {
    final nextVolume = event.volume.clamp(0.0, VideoEditorConstants.volumeMax);
    final affected = state.audioTracks.where(
      (t) => !t.isClipAnchoredOriginalSound,
    );
    if (affected.isEmpty) return;
    if (affected.every((t) => t.volume == nextVolume)) return;
    final updated = state.audioTracks
        .map(
          (t) => t.isClipAnchoredOriginalSound
              ? t
              : t.copyWith(volume: nextVolume),
        )
        .toList(growable: false);
    emit(
      state.copyWith(
        audioTracks: updated,
        audioTracksRevision: state.audioTracksRevision + 1,
      ),
    );
  }
}
