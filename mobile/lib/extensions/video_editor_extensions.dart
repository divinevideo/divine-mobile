import 'package:collection/collection.dart' show DeepCollectionEquality;
import 'package:flutter/foundation.dart';
import 'package:loop_alignment_repository/loop_alignment_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/edited_audio_tracks.dart';
import 'package:openvine/extensions/song_tracks_extensions.dart';
import 'package:openvine/extensions/tune_adjustment_matrix_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/caption_layer_mapping.dart';
import 'package:openvine/models/video_editor/caption_style.dart';
import 'package:openvine/models/video_editor/caption_style_preset.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/capture_look_filters.dart';
import 'package:openvine/models/video_editor/capture_look_tune_sets.dart';
import 'package:openvine/models/video_editor/composition_duration.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_censor_area.dart';
import 'package:openvine/models/video_editor/editor_overlay_snapshot.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/loop_repair_input.dart';
import 'package:openvine/widgets/video_editor/secondary_camera_layers.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline_geometry.dart';
import 'package:pro_image_editor/features/main_editor/services/layer_copy_manager.dart';
import 'package:pro_image_editor/pro_image_editor.dart' hide AudioTrack;
import 'package:uuid/uuid.dart';

/// Builds the editor history meta for appending [newTracks] after the audio
/// tracks already present in [existingTracks].
///
/// Merges over [activeMeta] and serializes both lists into the audio-state
/// key. Pure so the music-library and voice-over commit paths share one merge
/// instead of each duplicating the spread-and-serialize.
Map<String, dynamic> buildAppendedAudioMeta({
  required Map<String, dynamic> activeMeta,
  required Iterable<AudioEvent> existingTracks,
  required Iterable<AudioEvent> newTracks,
}) {
  return {
    ...activeMeta,
    VideoEditorConstants.audioStateHistoryKey: [
      ...existingTracks.map((track) => track.toJson()),
      ...newTracks.map((track) => track.toJson()),
    ],
  };
}

/// Where [sound], added from the music library, ends on the timeline: where
/// the first of the sound itself ([audioDuration]), the clips
/// ([clipDuration]) and the longest video ([maxDuration]) end, or sooner
/// where a loop the timing screen made shorter ends.
Duration appendedSoundEndTime({
  required AudioEvent sound,
  required Duration audioDuration,
  required Duration clipDuration,
  Duration maxDuration = VideoEditorConstants.maxDuration,
}) {
  final loopEnd = sound.endTime;
  final loopLength = loopEnd != null && loopEnd > sound.startTime
      ? loopEnd - sound.startTime
      : null;
  return [
    audioDuration,
    clipDuration,
    maxDuration,
    ?loopLength,
  ].reduce((a, b) => a < b ? a : b);
}

/// The style the cues of [track] are burned in with.
///
/// A retime reads what follows the spoken words from it rather than from a
/// layer, whose highlights are empty whenever a retime leaves no word to
/// light.
CaptionStyle _burnInStyle(CaptionTrack track) =>
    track.customStyle?.resolve() ??
    CaptionStylePreset.byId(track.presetId).style;

extension VideoEditorExtensions on ProImageEditorState {
  /// Serializes every relevant edit at the moment a repair is requested or
  /// checked. Playback position and selection deliberately do not enter it.
  ///
  /// [maxOutputDuration] is where the session's export stops; see
  /// `ClipEditorState.maxOutputDuration`.
  LoopRepairInput loopRepairInput(
    List<DivineVideoClip> clips, {
    List<AudioEvent>? audioTracks,
    List<Duration>? timelineMarkers,
    Duration maxOutputDuration = VideoEditorConstants.maxDuration,
  }) => LoopRepairInputMapper.fromComposition(
    clips,
    maxOutputDuration: maxOutputDuration,
    composition: {
      'layers': [for (final layer in activeLayers) layer.toMap()],
      'filters': [
        for (final filter in stateManager.activeFilters) filter.toMap(),
      ],
      'tune': [
        for (final tune in stateManager.activeTuneAdjustments) tune.toMap(),
      ],
      'blur': stateManager.activeBlur,
      'transform': stateManager.transformConfigs.toMap(),
      'meta': stateManager.activeMeta,
      'audio': [
        for (final audio in audioTracks ?? stateManager.audioTracks)
          audio.toJson(),
      ],
      'markers': [
        for (final marker in timelineMarkers ?? stateManager.timelineMarkers)
          marker.inMicroseconds,
      ],
    },
    // Object following is persisted as ordinary keyframes, with no separate
    // source-binding marker. Decline keyframed layers until that distinction
    // can be established instead of moving their tracked objects underneath.
    platformSupported:
        !kIsWeb &&
        switch (defaultTargetPlatform) {
          TargetPlatform.android ||
          TargetPlatform.iOS ||
          TargetPlatform.macOS => true,
          _ => false,
        },
    hasSourceTrackedLayers: activeLayers.any(
      (layer) =>
          layer.hasKeyframes ||
          DetachedClipLayerData.isDetachedClipLayer(layer),
    ),
  );

  /// Captures the overlays currently over the composition — layers, colour
  /// filters, tune adjustments, video effects and blur — so they can be baked
  /// into a render mid-session.
  ///
  /// The export path gets the same data handed to it in `CompleteParameters`,
  /// but only once the user taps Done; anything that renders *during* editing
  /// (saving a single clip to the library) has to ask for it.
  ///
  /// Rasterizing the layers costs a frame, so only call this when a render is
  /// actually about to run.
  ///
  /// Passes the same `basePixelRatio` the Done/export path uses
  /// (`configs.imageGeneration.customPixelRatio`, the export-resolution ratio)
  /// so a layer baked into a saved clip is captured at the same resolution it
  /// would be in a full export, not the lower device pixel ratio the bare call
  /// would fall back to. Global transforms are deliberately *not* applied — a
  /// clip's own geometry is already baked into its file (#5322).
  Future<EditorOverlaySnapshot> captureOverlaySnapshot() async {
    final capturedLayers = await captureAllLayersWithMeta(
      basePixelRatio: configs.imageGeneration.customPixelRatio,
    );
    return EditorOverlaySnapshot(
      // An audio visualizer follows everything that plays in this video,
      // music and voice-over included, which a saved clip does not take
      // along, so it is left out like an effect on the beat.
      capturedLayers: [
        for (final item in withCensorLayers(activeLayers, capturedLayers))
          if (!AudioVisualizerLayerData.isAudioVisualizerLayer(item.layer))
            item,
      ],
      filterStates: List.of(stateManager.activeFilters),
      tuneAdjustments: List.of(stateManager.activeTuneAdjustments),
      // An effect on the beat follows this video's music, which a saved clip
      // does not take along: in another video it would miss the beat.
      effects: [
        for (final entry in stateManager.videoEffectEntries)
          if (!entry.onBeat) ?entry.effect,
      ],
      customEffects: [
        for (final entry in stateManager.videoEffectEntries)
          if (!entry.onBeat) ?entry.custom,
      ],
      blur: stateManager.activeBlur,
      bodySize: sizesManager.bodySize,
    );
  }

  void setSoundTimeline({
    required int index,
    Duration? startTime,
    Duration? endTime,
    Duration? startOffset,
    Map<String, dynamic>? meta,
    bool skipUpdateHistory = false,
    bool clearAnchor = false,
  }) {
    final audioTracks = skipUpdateHistory
        ? stateManager.audioTracks
        : List<AudioEvent>.from(stateManager.audioTracks);
    if (index < 0 || index >= audioTracks.length) return;

    audioTracks[index] = audioTracks[index].copyWith(
      startTime: startTime,
      endTime: endTime ?? Duration.zero,
      startOffset: startOffset,
      // A manual move detaches the track from its source clip so it stops
      // following clip trims and behaves as an independent track.
      clearAnchorClipId: clearAnchor,
    );

    if (!skipUpdateHistory) {
      addHistory(
        meta: {
          ...stateManager.activeMeta,
          VideoEditorConstants.audioStateHistoryKey: audioTracks
              .map((e) => e.toJson())
              .toList(),
        },
      );
    } else {
      // Mutate the meta map in-place so the current history entry is updated
      // directly — matching how setLayerTimeline mutates activeLayers
      // in-place when skipUpdateHistory is true.
      stateManager.activeMeta[VideoEditorConstants.audioStateHistoryKey] =
          audioTracks.map((e) => e.toJson()).toList();
    }
    setState(() {});
  }

  /// Persists [effects] in the editor's history metadata as one undo point.
  ///
  /// Does nothing when they equal the current ones, so confirming the effects
  /// editor without a change leaves no empty undo step behind.
  ///
  /// Effects this build cannot read stay (see [videoEffectEntriesToMeta]),
  /// unless [replacesAll] says that [effects] take the place of every one.
  void setVideoEffectEntries(
    List<EditorVideoEffect> effects, {
    bool replacesAll = false,
  }) {
    if (listEquals(effects, stateManager.videoEffectEntries)) return;
    addHistory(meta: _metaWithVideoEffects(effects, replacesAll: replacesAll));
    setState(() {});
  }

  /// Removes the effect with [id] as one undo point; no-op when it is gone.
  void removeVideoEffect(String id) {
    final effects = stateManager.videoEffectEntries;
    final remaining = [
      for (final entry in effects)
        if (entry.id != id) entry,
    ];
    if (remaining.length == effects.length) return;
    setVideoEffectEntries(remaining);
  }

  /// Moves or trims the effect with [id] to [startTime] until [endTime].
  ///
  /// Mirrors [setSoundTimeline]: with [skipUpdateHistory] the current meta is
  /// updated in place (an ongoing drag, whose undo point was taken when it
  /// started), otherwise a new undo point is created. [listIndex] moves the
  /// effect to that position in the list, which is the order overlapping
  /// effects combine in and the timeline stacks them in. A [trimmedStart]
  /// leaves the motion of the effect's shape mask, and the path its centre
  /// follows, on the frames they were set on; see [EditorVideoEffect.retimed].
  /// No-op when [id] is unknown.
  void setVideoEffectTimeline({
    required String id,
    required Duration startTime,
    required Duration endTime,
    int? listIndex,
    bool trimmedStart = false,
    bool skipUpdateHistory = false,
  }) {
    final effects = stateManager.videoEffectEntries;
    final index = effects.indexWhere((entry) => entry.id == id);
    if (index < 0) return;

    final entry = effects.removeAt(index);
    effects.insert(
      (listIndex ?? index).clamp(0, effects.length),
      entry.retimed(
        startTime: startTime,
        endTime: endTime,
        keepsMaskOnFrames: trimmedStart,
      ),
    );

    if (skipUpdateHistory) {
      _setVideoEffectsInPlace(effects);
    } else {
      addHistory(meta: _metaWithVideoEffects(effects));
    }
    setState(() {});
  }

  /// Cuts the other effects of its [EditorEffectExclusiveGroup] out of the
  /// window of the effect with [id], in place in the current history entry,
  /// so the timeline gesture that put them on top of each other stays one
  /// undo step. Returns the group whose effects were cut, or `null` when
  /// nothing was; see [withoutExclusiveOverlaps].
  EditorEffectExclusiveGroup? separateExclusiveVideoEffects(String id) {
    final effects = stateManager.videoEffectEntries;
    final separated = withoutExclusiveOverlaps(
      effects,
      keepId: id,
      createId: () => '${id}_${const Uuid().v4()}',
    );
    if (separated == null) return null;
    _setVideoEffectsInPlace(separated);
    setState(() {});
    return effects.firstWhere((effect) => effect.id == id).type.exclusiveGroup;
  }

  /// Writes [effects] into the current history entry, without an undo point.
  void _setVideoEffectsInPlace(List<EditorVideoEffect> effects) {
    final meta = stateManager.activeMeta;
    meta[VideoEditorConstants.effectsStateHistoryKey] =
        videoEffectEntriesToMeta(
          effects,
          previous: meta[VideoEditorConstants.effectsStateHistoryKey],
        );
  }

  Map<String, dynamic> _metaWithVideoEffects(
    List<EditorVideoEffect> effects, {
    bool replacesAll = false,
  }) {
    final meta = {...stateManager.activeMeta};
    final previous = meta.remove(VideoEditorConstants.effectsStateHistoryKey);
    final entries = videoEffectEntriesToMeta(
      effects,
      previous: replacesAll ? null : previous,
    );
    if (entries.isNotEmpty) {
      meta[VideoEditorConstants.effectsStateHistoryKey] = entries;
    }
    return meta;
  }

  /// Persists the caption track in the editor's history metadata.
  ///
  /// Creates a new undo point. Passing `null` removes the track (the user
  /// deleted their captions).
  void setCaptionState(CaptionTrack? track) {
    final meta = {...stateManager.activeMeta};
    if (track == null) {
      meta.remove(VideoEditorConstants.captionsStateHistoryKey);
    } else {
      meta[VideoEditorConstants.captionsStateHistoryKey] = track.toJson();
    }
    addHistory(meta: meta);
    setState(() {});
  }

  /// Commits a whole captions session as one history entry (one undo step):
  /// replaces all existing caption layers with [captionLayers] and stores
  /// [track] in the `captions` meta key (`null` removes the track).
  ///
  /// Overlay sessions pass no layers; burn-in sessions pass one layer per
  /// cue; delete passes neither.
  void commitCaptionState({
    required CaptionTrack? track,
    List<Layer> captionLayers = const [],
  }) {
    final meta = {...stateManager.activeMeta};
    if (track == null) {
      meta.remove(VideoEditorConstants.captionsStateHistoryKey);
    } else {
      meta[VideoEditorConstants.captionsStateHistoryKey] = track.toJson();
    }
    addHistory(
      layers: [
        ...activeLayers.where((layer) => !isCaptionCueLayer(layer)),
        ...captionLayers,
      ],
      meta: meta,
    );
    setState(() {});
  }

  /// Shows [captionLayers] on the canvas instead of the committed caption
  /// layers, without a history entry: undo, drafts and exports keep what is
  /// committed. [endCaptionPreview] brings that back.
  void previewCaptionLayers(List<Layer> captionLayers) {
    stateManager.activeLayers = [
      ..._committedLayers.where((layer) => !isCaptionCueLayer(layer)),
      ...captionLayers,
    ];
    setState(() {});
  }

  /// Shows the committed layers again after [previewCaptionLayers].
  void endCaptionPreview() {
    stateManager.activeLayers = _committedLayers;
    setState(() {});
  }

  /// Lets [addEntry] add a history entry that keeps the committed captions,
  /// while [previewCaptionLayers] may be showing others.
  ///
  /// [addHistory] copies the layers on the canvas. Work that finishes with the
  /// captions editor open would save captions nobody has confirmed.
  void addHistoryBehindCaptionPreview(VoidCallback addEntry) {
    if (identical(activeLayers, _committedLayers)) {
      addEntry();
      return;
    }
    final preview = activeLayers.where(isCaptionCueLayer).toList();
    endCaptionPreview();
    addEntry();
    previewCaptionLayers(preview);
  }

  /// Adds [song] to the timeline in one history entry, in the place of
  /// [replacing] when that is given; see [SongTracksExtensions.withoutSong].
  void addSong(AudioEvent song, {AudioEvent? replacing}) {
    final tracks = stateManager.audioTracks;
    addHistoryBehindCaptionPreview(
      () => addHistory(
        meta: buildAppendedAudioMeta(
          activeMeta: stateManager.activeMeta,
          existingTracks: replacing == null
              ? tracks
              : tracks.withoutSong(replacing),
          newTracks: [song],
        ),
      ),
    );
  }

  /// The caption layers in the current history entry, whatever
  /// [previewCaptionLayers] shows meanwhile. The editor rescales these with
  /// the canvas.
  List<Layer> get committedCaptionLayers =>
      _committedLayers.where(isCaptionCueLayer).toList();

  List<Layer> get _committedLayers =>
      stateManager.stateHistory[stateManager.historyPointer].layers;

  /// Removes one caption cue and, when it's burned in, its matching text layer
  /// — in a single history entry, so the track metadata and the
  /// rendered/exported layers can never drift apart. Callable from either the
  /// timeline (by cue id) or the canvas (by the removed layer's cue id).
  ///
  /// With [skipUpdateHistory] the current entry is changed in place instead;
  /// see [removeDroppedLayer].
  ///
  /// No-op when there is no caption track or nothing matches [cueId].
  void removeCaptionCue(String cueId, {bool skipUpdateHistory = false}) {
    final track = stateManager.captionTrack;
    if (track == null) return;

    final remainingCues = [
      for (final cue in track.cues)
        if (cue.id != cueId) cue,
    ];
    final remainingLayers = [
      for (final layer in activeLayers)
        if (captionCueIdOf(layer) != cueId) layer,
    ];
    final removedCue = remainingCues.length != track.cues.length;
    final removedLayer = remainingLayers.length != activeLayers.length;
    if (!removedCue && !removedLayer) return;

    final updated = track.copyWith(cues: remainingCues).toJson();
    if (skipUpdateHistory) {
      stateManager.activeMeta[VideoEditorConstants.captionsStateHistoryKey] =
          updated;
      activeLayers.removeWhere((layer) => captionCueIdOf(layer) == cueId);
    } else {
      addHistory(
        layers: remainingLayers,
        meta: {
          ...stateManager.activeMeta,
          VideoEditorConstants.captionsStateHistoryKey: updated,
        },
      );
    }
    setState(() {});
  }

  /// Takes [layer], dropped on the trash, off the video within the history
  /// entry its drag added, so a single undo puts it back where it was. A
  /// burned-in caption takes its cue along; see [removeCaptionCue].
  void removeDroppedLayer(Layer layer) {
    final captionCueId = captionCueIdOf(layer);
    if (captionCueId == null) {
      activeLayers.remove(layer);
    } else {
      removeCaptionCue(captionCueId, skipUpdateHistory: true);
    }
  }

  /// Updates one caption cue's timing.
  ///
  /// Mirrors [setSoundTimeline]: with [skipUpdateHistory] the current meta is
  /// mutated in-place (ongoing trim drag), otherwise a new undo point is
  /// created. The given range is stored verbatim — cues may freely overlap;
  /// the interaction layer owns the minimum-duration policy. When the track
  /// is burned in, the matching caption layer is retimed in the same step so
  /// the canvas render and the exported video stay in sync, including its
  /// word highlights. Pass [moved] for a drag of the whole cue, which moves
  /// its words along; a trim leaves them where they are spoken (see
  /// [CaptionCue.withTiming]). No-op when the session has no caption track or
  /// [cueId] is unknown.
  void setCaptionCueTimeline({
    required String cueId,
    Duration? startTime,
    Duration? endTime,
    bool moved = false,
    bool skipUpdateHistory = false,
  }) {
    final track = stateManager.captionTrack;
    if (track == null) return;
    final index = track.cues.indexWhere((cue) => cue.id == cueId);
    if (index < 0) return;

    final cue = track.cues[index];
    final newStart = startTime ?? cue.start;
    final newEnd = endTime ?? cue.end;
    final retimed = cue.withTiming(start: newStart, end: newEnd, moved: moved);
    final style = _burnInStyle(track);
    final cues = List<CaptionCue>.from(track.cues);
    cues[index] = retimed;
    final updated = track.copyWith(cues: cues).toJson();

    final layerIndex = activeLayers.indexWhere(
      (layer) =>
          isCaptionCueLayer(layer) &&
          layer.meta?[VideoEditorConstants.captionCueIdMetaKey] == cueId,
    );

    if (!skipUpdateHistory) {
      final meta = {
        ...stateManager.activeMeta,
        VideoEditorConstants.captionsStateHistoryKey: updated,
      };
      if (layerIndex >= 0) {
        // Build the retimed layers list without mutating the current history
        // entry, then write layers + meta as one atomic undo point — like
        // [removeCaptionCue]. Pre-mutating the shared layer via
        // setLayerTimeline(skipUpdateHistory: true) would retime the previous
        // entry's burn-in layer while leaving its caption meta stale, so undo
        // would drift the CC track and the burned-in text apart.
        final layers = [...activeLayers];
        final layer = activeLayers[layerIndex];
        layers[layerIndex] = layer is TextLayer
            ? layer.copyWith(
                startTime: newStart,
                endTime: newEnd,
                highlights: style.highlightsWords
                    ? style.wordHighlights(retimed)
                    : null,
                animations: style.fitAnimations(layer.animations, retimed),
              )
            : layer.copyWith(startTime: newStart, endTime: newEnd);
        addHistory(layers: layers, meta: meta);
      } else {
        addHistory(meta: meta);
      }
    } else {
      // Mutate the meta map in-place so the current history entry is updated
      // directly — matching setSoundTimeline's drag behavior.
      stateManager.activeMeta[VideoEditorConstants.captionsStateHistoryKey] =
          updated;
      if (layerIndex >= 0) {
        setLayerTimeline(
          index: layerIndex,
          startTime: newStart,
          endTime: newEnd,
          skipUpdateHistory: true,
        );
        // setLayerTimeline swapped in a copy of the layer, so updating it in
        // place leaves the history entries alone.
        final layer = activeLayers[layerIndex];
        if (layer is TextLayer) {
          if (style.highlightsWords) {
            layer.highlights = style.wordHighlights(retimed);
          }
          layer.animations = style.fitAnimations(layer.animations, retimed);
        }
      }
    }
    setState(() {});
  }

  /// Persists updated audio track volumes in the editor's history metadata.
  ///
  /// Creates a new undo point with the given [audioTracks] list.  Use this
  /// when only volume has changed and no start/end-time move is in progress.
  void setSoundVolumes(List<AudioEvent> audioTracks) {
    addHistory(
      meta: {
        ...stateManager.activeMeta,
        VideoEditorConstants.audioStateHistoryKey: audioTracks
            .map((e) => e.toJson())
            .toList(),
      },
    );
    setState(() {});
  }

  /// Persists timeline marker positions in the editor's history metadata.
  void setTimelineMarkers(List<Duration> markers) {
    addHistory(
      meta: {
        ...stateManager.activeMeta,
        VideoEditorConstants.timelineMarkersStateHistoryKey: markers
            .map((marker) => marker.inMilliseconds)
            .toList(),
      },
    );
    setState(() {});
  }

  /// Persists where a 60s recording is cut into its parts in the editor's
  /// history metadata, so undo puts the cuts before it back.
  void setSeriesCuts(List<Duration> cuts) {
    addHistory(
      meta: {
        ...stateManager.activeMeta,
        VideoEditorConstants.seriesCutsStateHistoryKey: [
          for (final cut in cuts) cut.inMilliseconds,
        ],
      },
    );
    setState(() {});
  }

  /// Persists both clip and audio-track volumes in a single history entry.
  ///
  /// Canonical history write for volume changes. Creates one undo point that
  /// captures both tracks, whether a single volume source changed or clips and
  /// audio volumes were updated together (e.g. mute-all toggle). Pass
  /// [layers] to replace the canvas layers in the same entry, as mute-all
  /// does for clips detached onto the canvas.
  ///
  /// Without [layers], writes nothing when the current entry already holds
  /// exactly these clips and sounds. Mute-all writes its entry itself and also
  /// updates the clip and sound blocs, which write the same volumes again a
  /// frame later; that second entry would be an undo step that undoes nothing.
  void setVolumeState({
    required List<DivineVideoClip> clips,
    required List<AudioEvent> audioTracks,
    List<Layer>? layers,
  }) {
    if (layers == null && _holdsVolumeState(clips, audioTracks)) return;
    setClipAndAudioState(
      clips: clips,
      audioTracks: audioTracks,
      layers: layers,
    );
  }

  /// Whether the current history entry already records [clips] and
  /// [audioTracks] exactly as [setVolumeState] would write them.
  bool _holdsVolumeState(
    List<DivineVideoClip> clips,
    List<AudioEvent> audioTracks,
  ) {
    final meta = stateManager.activeMeta;
    const equality = DeepCollectionEquality();
    return equality.equals(
          meta[VideoEditorConstants.clipsStateHistoryKey],
          clips.map((c) => c.toJson()).toList(),
        ) &&
        equality.equals(
          meta[VideoEditorConstants.audioStateHistoryKey] ?? const <Object>[],
          audioTracks.map((e) => e.toJson()).toList(),
        );
  }

  /// Persists clips and audio tracks in a single history entry.
  ///
  /// Use this when an edit changes both the clip list and the sound timeline
  /// so undo/redo restores the full timeline atomically. [layers], when given,
  /// replace the canvas layers in the same entry.
  ///
  /// Writes no list for a timeline that never held a sound: an empty one says
  /// its sounds were deleted (see [storedAudioTracks]).
  void setClipAndAudioState({
    required List<DivineVideoClip> clips,
    required List<AudioEvent> audioTracks,
    List<Duration>? timelineMarkers,
    List<Layer>? layers,
    Map<String, String> copiedClipIds = const {},
  }) {
    addHistory(
      layers: _layersFollowing(clips, layers: layers),
      filters: _filtersFollowing(clips, copiedClipIds: copiedClipIds),
      tuneAdjustments: _tunesFollowing(clips, copiedClipIds: copiedClipIds),
      meta: {
        ..._clipHistoryMeta(clips, timelineMarkers: timelineMarkers),
        if (audioTracks.isNotEmpty ||
            stateManager.activeMeta.containsKey(
              VideoEditorConstants.audioStateHistoryKey,
            ))
          VideoEditorConstants.audioStateHistoryKey: audioTracks
              .map((e) => e.toJson())
              .toList(),
      },
    );
    setState(() {});
  }

  /// Persists a clip-list change that can make the composition longer, growing
  /// any audio window that covered the old end onto the new one (#6401), and
  /// any layer window too (see [growLayersToCompositionEnd]).
  ///
  /// [previousClips] is the composition as it stood *before* the edit, so the
  /// grow can tell a window that ran to the end from one the user trimmed
  /// short. Falls back to a plain [setClipState] when no window moved, so an
  /// edit over a soundless composition does not start writing an audio key
  /// into every history entry.
  ///
  /// Use this from every commit that can lengthen the composition — the
  /// stop-motion frame-list commit, the camera/clips-picker sync, duplicating
  /// a clip, slowing a clip down, and dragging a trim handle back out. The
  /// grow is one-way: a later shrink leaves the window overhanging, and the
  /// sound strip's trim handle is the affordance for pulling it back.
  /// Deliberately *not* folded into [setClipState] itself: that is the
  /// generic clip writer with no previous-clip list to compare against, and
  /// the transition path measures its output with `TransitionTimelineMap`
  /// rather than a plain sum of playback durations.
  ///
  /// [addedAudioTracks] are sounds that arrived *with* the edit — the audio
  /// of a clip sampled into stills — and land in the same entry after the
  /// grown ones, so one undo takes the sound away together with the stills
  /// it belongs to. They are not grown: their windows were cut to the new
  /// footage in the first place.
  ///
  /// [replacedClipIds] are clips the edit rendered into new files under the
  /// same ids; sounds anchored to them are released rather than rebased (see
  /// [releaseAudioAnchors]). [copiedClipIds] maps each clip the edit
  /// duplicated to its source; see [setClipState].
  ///
  /// A grown sound stops where the export does, [maxOutputDuration]; see
  /// `ClipEditorState.maxOutputDuration`.
  void setLengthenedClipState({
    required List<DivineVideoClip> previousClips,
    required List<DivineVideoClip> clips,
    List<AudioEvent> addedAudioTracks = const [],
    List<Duration>? timelineMarkers,
    Set<String> replacedClipIds = const {},
    Map<String, String> copiedClipIds = const {},
    Duration maxOutputDuration = VideoEditorConstants.maxDuration,
  }) {
    final currentTracks = stateManager.audioTracks;
    final grownTracks = _grownAudioTracks(
      currentTracks: currentTracks,
      previousClips: previousClips,
      clips: clips,
      replacedClipIds: replacedClipIds,
      maxOutputDuration: maxOutputDuration,
    );
    final currentLayers = activeLayers;
    final grownLayers = growLayersToCompositionEnd(
      currentLayers,
      previousDuration: compositionDuration(previousClips),
      duration: compositionDuration(clips),
    );
    final layers = identical(grownLayers, currentLayers) ? null : grownLayers;

    if (identical(grownTracks, currentTracks) && addedAudioTracks.isEmpty) {
      if (layers == null) {
        setClipState(
          clips,
          timelineMarkers: timelineMarkers,
          copiedClipIds: copiedClipIds,
        );
      } else {
        setClipStateWithLayers(
          clips: clips,
          layers: layers,
          timelineMarkers: timelineMarkers,
          copiedClipIds: copiedClipIds,
        );
      }
      return;
    }
    setClipAndAudioState(
      clips: clips,
      audioTracks: [...grownTracks, ...addedAudioTracks],
      timelineMarkers: timelineMarkers,
      layers: layers,
      copiedClipIds: copiedClipIds,
    );
  }

  /// The sounds after an edit that turns [previousClips] into [clips]: anchored
  /// sounds follow their clip, those of [replacedClipIds] are released, and a
  /// window that covered the old end grows onto the new one (#6401).
  ///
  /// Returns [currentTracks] itself when nothing moved, so a caller can tell
  /// that from a change with `identical`. Pass the list it already holds — the
  /// state manager builds a fresh one on every read.
  List<AudioEvent> _grownAudioTracks({
    required List<AudioEvent> currentTracks,
    required List<DivineVideoClip> previousClips,
    required List<DivineVideoClip> clips,
    required Duration maxOutputDuration,
    Set<String> replacedClipIds = const {},
  }) => growAudioToCompositionEnd(
    rebaseAnchoredAudioForClipState(
      clips,
      releaseAudioAnchors(currentTracks, replacedClipIds),
    ),
    previousDuration: compositionDuration(previousClips),
    duration: compositionDuration(clips),
    maxDuration: maxOutputDuration,
  );

  /// Persists a new [layer] and a clip-list change as **one** history entry.
  ///
  /// Detaching a clip is a single user action that changes both halves of the
  /// composition at once: the clip leaves the track and arrives on the canvas.
  /// Calling `addLayer` and [setClipState] in sequence would record it as two,
  /// so one undo would put the clip back on the timeline while its layer stayed
  /// on the canvas — the same clip twice.
  ///
  /// [addHistory] takes both in one entry: `newLayer` is appended to the active
  /// layers, and `meta` carries the clips. The layer is left unselected, like
  /// the sticker path's `blockSelectLayer: true`.
  ///
  /// [detachedClipId] is the clip that left the track for [layer]. A filter
  /// or an Adjust set made from its recorded look drops it, since either
  /// colours the whole frame and would land on the footage that took the
  /// clip's place. Its picture-in-picture layer keeps its place, beside the
  /// layer that now plays the clip over the same stretch.
  void setClipStateWithNewLayer({
    required List<DivineVideoClip> clips,
    required Layer layer,
    String? detachedClipId,
    List<Duration>? timelineMarkers,
  }) {
    final followed = _layersFollowing(clips);
    addHistory(
      layers: followed == null ? null : [...followed, layer],
      newLayer: followed == null ? layer : null,
      filters: _filtersFollowing(clips, removedClipIds: {?detachedClipId}),
      tuneAdjustments: _tunesFollowing(
        clips,
        removedClipIds: {?detachedClipId},
      ),
      meta: _clipHistoryMeta(clips, timelineMarkers: timelineMarkers),
    );
    setState(() {});
  }

  /// Persists a clip-list change and the canvas [layers] as **one** history
  /// entry.
  ///
  /// Switching the video between square and 9:16 crops every clip differently
  /// and moves the layers the new frame would cut off; one undo puts both
  /// back. [layers] must be copies the entry before does not share (see
  /// `LayerCopyManager`).
  void setClipStateWithLayers({
    required List<DivineVideoClip> clips,
    required List<Layer> layers,
    List<Duration>? timelineMarkers,
    Map<String, String> copiedClipIds = const {},
  }) {
    addHistory(
      layers: _layersFollowing(clips, layers: layers),
      filters: _filtersFollowing(clips, copiedClipIds: copiedClipIds),
      tuneAdjustments: _tunesFollowing(clips, copiedClipIds: copiedClipIds),
      meta: _clipHistoryMeta(clips, timelineMarkers: timelineMarkers),
    );
    setState(() {});
  }

  /// Places [layers], the picture-in-picture layers of the dual-camera takes
  /// [takeIds], in the session's starting state and shows them; see
  /// [VideoEditorHistoryExtensions.adoptSecondaryCameraLayers].
  void placeSecondaryCameraLayers(
    List<Layer> layers,
    Iterable<String> takeIds,
  ) {
    stateManager.adoptSecondaryCameraLayers(layers, takeIds);
    setState(() {});
  }

  /// Places [layers] as part of what the session starts with, and shows them;
  /// see [VideoEditorHistoryExtensions.adoptStartingLayers].
  void placeStartingLayers(List<Layer> layers) {
    stateManager.adoptStartingLayers(layers);
    setState(() {});
  }

  /// Places the filters and Adjust sets of the looks clips were recorded
  /// with in each history entry that holds the clips and has not placed them
  /// yet, and shows them; see
  /// [VideoEditorHistoryExtensions.placeCaptureLooks].
  ///
  /// Returns the ids of the clips it placed.
  Set<String> placeCaptureLooks(
    String documentsPath, {
    List<DivineVideoClip> liveClips = const [],
  }) {
    final placed = stateManager.placeCaptureLooks(
      documentsPath: documentsPath,
      newSetId: TuneSet.newId,
      liveClips: liveClips,
    );
    if (placed.isNotEmpty) setState(() {});
    return placed;
  }

  /// Removes the layer [layerId] and persists a clip-list change as **one**
  /// history entry — the reverse of [setClipStateWithNewLayer], for putting a
  /// detached clip back onto the timeline.
  ///
  /// The clip list can come out longer than [previousClips], so a sound or a
  /// layer that covered the old end grows onto the new one, as in
  /// [setLengthenedClipState].
  void setClipStateRemovingLayer({
    required List<DivineVideoClip> previousClips,
    required List<DivineVideoClip> clips,
    required String layerId,
    List<Duration>? timelineMarkers,
    Duration maxOutputDuration = VideoEditorConstants.maxDuration,
  }) {
    final currentTracks = stateManager.audioTracks;
    final tracks = _grownAudioTracks(
      currentTracks: currentTracks,
      previousClips: previousClips,
      clips: clips,
      maxOutputDuration: maxOutputDuration,
    );

    addHistory(
      layers: _layersFollowing(
        clips,
        layers: growLayersToCompositionEnd(
          [
            for (final layer in activeLayers)
              if (layer.id != layerId) layer,
          ],
          previousDuration: compositionDuration(previousClips),
          duration: compositionDuration(clips),
        ),
      ),
      filters: _filtersFollowing(clips),
      tuneAdjustments: _tunesFollowing(clips),
      meta: _clipHistoryMeta(
        clips,
        serializedAudio: identical(tracks, currentTracks)
            ? null
            : tracks.map((e) => e.toJson()).toList(),
        timelineMarkers: timelineMarkers,
      ),
    );
    setState(() {});
  }

  /// Persists clip trim and order state in the editor's history metadata.
  ///
  /// When [skipUpdateHistory] is `false` (default), creates a new history
  /// entry (undo point). When `true`, mutates the current meta in-place
  /// — use this during ongoing drags to keep the meta current without
  /// polluting the undo stack.
  ///
  /// [replacedClipIds] are clips the edit rendered into new files under the
  /// same ids; sounds anchored to them are released rather than rebased (see
  /// [releaseAudioAnchors]). [removedClipIds] are clips the edit deleted; the
  /// picture-in-picture layers following them go with them, and a filter or
  /// an Adjust set made from a recorded look drops them and goes only with
  /// its last take. [copiedClipIds] maps each clip the edit duplicated to its
  /// source; a filter or an Adjust set made from the source's recorded look
  /// covers the copy too.
  void setClipState(
    List<DivineVideoClip> clips, {
    bool skipUpdateHistory = false,
    List<Duration>? timelineMarkers,
    Set<String> replacedClipIds = const {},
    Set<String> removedClipIds = const {},
    Map<String, String> copiedClipIds = const {},
  }) {
    final serialized = clips.map((c) => c.toJson()).toList();

    // Keep anchored (extracted, not-yet-moved) audio aligned to its source
    // clip after this clip edit, so trimming a clip's left edge produces a
    // J-Cut without losing sync. Only rewrite the audio key when a track
    // actually moved - `rebaseAnchoredAudioForClipState` returns the same
    // list instance otherwise.
    final currentTracks = stateManager.audioTracks;
    final rebasedTracks = rebaseAnchoredAudioForClipState(
      clips,
      releaseAudioAnchors(currentTracks, replacedClipIds),
    );
    final audioChanged = !identical(rebasedTracks, currentTracks);
    final serializedAudio = audioChanged
        ? rebasedTracks.map((e) => e.toJson()).toList()
        : null;

    final meta = _clipHistoryMeta(
      clips,
      serializedClips: serialized,
      serializedAudio: serializedAudio,
      timelineMarkers: timelineMarkers,
    );

    if (!skipUpdateHistory) {
      addHistory(
        layers: _layersFollowing(clips, removedClipIds: removedClipIds),
        filters: _filtersFollowing(
          clips,
          removedClipIds: removedClipIds,
          copiedClipIds: copiedClipIds,
        ),
        tuneAdjustments: _tunesFollowing(
          clips,
          removedClipIds: removedClipIds,
          copiedClipIds: copiedClipIds,
        ),
        meta: meta,
      );
    } else {
      stateManager.activeMeta[VideoEditorConstants.clipsStateHistoryKey] =
          serialized;
      if (serializedAudio != null) {
        stateManager.activeMeta[VideoEditorConstants.audioStateHistoryKey] =
            serializedAudio;
      }
      stateManager.activeMeta[VideoEditorConstants
              .timelineMarkersStateHistoryKey] =
          meta[VideoEditorConstants.timelineMarkersStateHistoryKey];
    }
    setState(() {});
  }

  /// [layers], or the active ones when `null`, with the picture-in-picture
  /// layers moved along with their clips in [clips]; see
  /// [secondaryCameraLayersFollowingClips].
  ///
  /// Returns [layers] unchanged when no layer moved, so an entry written
  /// without layers keeps the active ones. `addHistory` stores the layers it
  /// is handed as they are, so the active ones are copied: the entry before
  /// must not share them.
  List<Layer>? _layersFollowing(
    List<DivineVideoClip> clips, {
    List<Layer>? layers,
    Set<String> removedClipIds = const {},
  }) {
    final source = layers ?? activeLayers;
    final followed = secondaryCameraLayersFollowingClips(
      source,
      clips: clips,
      removedClipIds: removedClipIds,
    );
    if (identical(followed, source)) return layers;
    return layers == null
        ? LayerCopyManager().copyLayerList(followed)
        : followed;
  }

  /// The active filters with those made from a recorded look moved along
  /// with their clips in [clips], or null when none moved, so the entry
  /// keeps the active ones; see [captureLookFiltersFollowingClips].
  List<FilterState>? _filtersFollowing(
    List<DivineVideoClip> clips, {
    Set<String> removedClipIds = const {},
    Map<String, String> copiedClipIds = const {},
  }) {
    final current = stateManager.activeFilters;
    final followed = captureLookFiltersFollowingClips(
      current,
      clips: clips,
      removedClipIds: removedClipIds,
      copiedClipIds: copiedClipIds,
    );
    return identical(followed, current) ? null : followed;
  }

  /// The active Adjust sets with those made from a recorded look moved
  /// along with their clips in [clips], or null when none moved, so the
  /// entry keeps the active ones; see [captureLookTuneSetsFollowingClips].
  List<TuneAdjustmentMatrix>? _tunesFollowing(
    List<DivineVideoClip> clips, {
    Set<String> removedClipIds = const {},
    Map<String, String> copiedClipIds = const {},
  }) {
    final current = stateManager.activeTuneAdjustments;
    final followed = captureLookTuneSetsFollowingClips(
      current,
      clips: clips,
      removedClipIds: removedClipIds,
      copiedClipIds: copiedClipIds,
    );
    return identical(followed, current) ? null : followed;
  }

  Map<String, dynamic> _clipHistoryMeta(
    List<DivineVideoClip> clips, {
    List<Map<String, dynamic>>? serializedClips,
    List<Map<String, dynamic>>? serializedAudio,
    List<Duration>? timelineMarkers,
  }) {
    final markers = timelineMarkers ?? stateManager.timelineMarkers;
    final placedLooks = placedCaptureLookClipIdsOf(stateManager.activeMeta);
    final clipIds = {for (final clip in clips) clip.id};
    return {
      ...stateManager.activeMeta,
      // A take that leaves the timeline leaves the record too, so the look
      // of one put back, from the clip picker say, is placed again.
      if (placedLooks.isNotEmpty)
        VideoEditorConstants.placedCaptureLooksStateHistoryKey: [
          for (final id in placedLooks)
            if (clipIds.contains(id)) id,
        ],
      VideoEditorConstants.clipsStateHistoryKey:
          serializedClips ?? clips.map((c) => c.toJson()).toList(),
      VideoEditorConstants.audioStateHistoryKey: ?serializedAudio,
      VideoEditorConstants.timelineMarkersStateHistoryKey: markers
          .map((marker) => marker.inMilliseconds)
          .toList(),
    };
  }
}
