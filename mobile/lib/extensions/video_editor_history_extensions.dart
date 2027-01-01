import 'package:models/models.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/capture_look_filters.dart';
import 'package:openvine/models/video_editor/capture_look_tune_sets.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:path/path.dart' as p;
import 'package:pro_image_editor/features/main_editor/services/layer_copy_manager.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show CustomVideoEffect, VideoEffect;

extension VideoEditorHistoryExtensions on StateManager {
  List<AudioEvent> get audioTracks {
    final raw = activeMeta[VideoEditorConstants.audioStateHistoryKey];
    if (raw is! List) return [];
    return raw.cast<Map<String, dynamic>>().map(AudioEvent.fromJson).toList();
  }

  /// Whether any history entry has the audio track [id] on its timeline.
  bool everHeldAudioTrack(String id) => stateHistory.any((entry) {
    final raw = entry.meta[VideoEditorConstants.audioStateHistoryKey];
    return raw is List && raw.any((track) => track is Map && track['id'] == id);
  });

  /// Puts [track] on the timeline of every history entry that stores no
  /// sounds, not even an empty list, which says they were deleted.
  ///
  /// This completes the state the session starts from and is not an edit, so
  /// it adds no undo step and reports no history change, which would save a
  /// draft that was only opened.
  void addStartingAudioTrack(AudioEvent track) {
    for (final (index, entry) in stateHistory.indexed) {
      if (entry.meta[VideoEditorConstants.audioStateHistoryKey] is List) {
        continue;
      }
      final meta = {
        ...entry.meta,
        VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
      };
      replaceHistory(
        entry.copyWith(meta: meta),
        index: index,
        skipUpdateActiveItems: true,
      );
      if (index == historyPointer) activeMeta = meta;
    }
  }

  /// Restores the caption track from the current history metadata, or `null`
  /// when the session has no captions (or the stored value is malformed).
  CaptionTrack? get captionTrack {
    final raw = activeMeta[VideoEditorConstants.captionsStateHistoryKey];
    if (raw is! Map<Object?, Object?>) return null;
    try {
      return CaptionTrack.fromJson(raw);
    } on Object {
      // A stale or malformed draft must never crash editor loading. Normalize
      // every parse failure — FormatException, or a TypeError from a bad nested
      // cue/style cast — to "no captions".
      return null;
    }
  }

  /// Restores the video effects from the current history metadata, with the
  /// ids the timeline addresses them by; empty when the session has none. An
  /// entry that cannot be read is skipped.
  List<EditorVideoEffect> get videoEffectEntries => videoEffectEntriesFromMeta(
    activeMeta[VideoEditorConstants.effectsStateHistoryKey],
  );

  /// Restores timeline marker positions from the current history metadata.
  List<Duration> get timelineMarkers {
    final raw = activeMeta[VideoEditorConstants.timelineMarkersStateHistoryKey];
    if (raw is! List) return [];

    return raw
        .whereType<num>()
        .map((value) => Duration(milliseconds: value.round()))
        .toList()
      ..sort();
  }

  /// Where the current history entry cuts a 60s recording into its parts,
  /// or null when no entry of the session has edited a cut yet.
  List<Duration>? get seriesCuts {
    final raw = activeMeta[VideoEditorConstants.seriesCutsStateHistoryKey];
    if (raw is! List) return null;
    return raw
        .whereType<num>()
        .map((value) => Duration(milliseconds: value.round()))
        .toList()
      ..sort();
  }

  /// The shape of the video in the current history entry: its first clip's
  /// target aspect ratio, or `null` when the entry holds no clips.
  ///
  /// The clip manager mirrors an entry's clips only after the frame it was
  /// written in, so code that runs in that frame, after a switch between
  /// square and 9:16 or its undo, reads the shape here. A clip stored without
  /// one is square, as [DivineVideoClip.fromJson] reads it.
  AspectRatio? get compositionAspectRatio {
    final raw = activeMeta[VideoEditorConstants.clipsStateHistoryKey];
    if (raw is! List || raw.isEmpty || raw.first is! Map) return null;
    final first = raw.first as Map;
    final name = first['targetAspectRatio'] ?? first['aspectRatio'];
    return AspectRatio.values.asNameMap()[name] ?? AspectRatio.square;
  }

  /// Restores [DivineVideoClip] objects from the current history entry's
  /// metadata.
  ///
  /// [documentsPath] is required to resolve relative file paths stored in
  /// the serialized JSON back to absolute paths.
  /// The list order represents the clip playback order.
  List<DivineVideoClip> clipSnapshots(String documentsPath) {
    final raw = activeMeta[VideoEditorConstants.clipsStateHistoryKey];
    if (raw is! List) return [];
    return raw
        .cast<Map<String, dynamic>>()
        .map((json) => DivineVideoClip.fromJson(json, documentsPath))
        .toList();
  }

  /// Writes [keyed], the bakes of keys takes were recorded with, into every
  /// history entry that still holds the raw take.
  ///
  /// This makes the bake part of the session's starting state rather than an
  /// edit. Undo can never bring the raw take back, where an export would drop
  /// its key, and a session the user has not touched is not treated as
  /// edited. Everything else in an entry, such as a clip's trims, stays.
  ///
  /// Returns whether any entry changed.
  bool adoptCapturedChromaKeyBakes(
    List<DivineVideoClip> keyed,
    String documentsPath,
  ) {
    final bakesByRawFile = {
      for (final clip in keyed)
        if (clip.chromaKeySourcePath case final source?)
          (clip.id, p.basename(source)): clip,
    };
    var changed = false;
    for (var index = 0; index < stateHistory.length; index++) {
      final entry = stateHistory[index];
      final raw = entry.meta[VideoEditorConstants.clipsStateHistoryKey];
      if (raw is! List) continue;
      var entryChanged = false;
      final clips = <Map<String, dynamic>>[];
      for (final json in raw.cast<Map<String, dynamic>>()) {
        final isPending =
            json['chromaKey'] == null && json['captureChromaKey'] != null;
        final bake = isPending
            ? bakesByRawFile[(json['id'], json['filePath'])]
            : null;
        if (bake == null) {
          clips.add(json);
          continue;
        }
        entryChanged = true;
        clips.add(
          DivineVideoClip.fromJson(
            json,
            documentsPath,
          ).withCapturedChromaKeyBake(bake).toJson(),
        );
      }
      if (!entryChanged) continue;
      changed = true;
      replaceHistory(
        entry.copyWith(
          meta: {
            ...entry.meta,
            VideoEditorConstants.clipsStateHistoryKey: clips,
          },
        ),
        index: index,
        skipUpdateActiveItems: true,
      );
    }
    if (changed) updateActiveItems();
    return changed;
  }

  /// The ids of the dual-camera takes whose picture-in-picture layer any
  /// history entry records as placed.
  Set<String> get placedSecondaryCameraTakeIds => {
    for (final entry in stateHistory)
      ...placedSecondaryCameraTakeIdsOf(entry.meta),
  };

  /// Adds [layers], the picture-in-picture layers of the dual-camera takes
  /// [takeIds], to every history entry, and records those takes as placed in
  /// each entry's metadata.
  ///
  /// Like [adoptCapturedChromaKeyBakes], this makes them part of the session's
  /// starting state rather than an edit: undo never takes the second camera
  /// away, and a session the creator has not touched is not treated as edited.
  /// Later entries inherit the record, so a layer the creator removed stays
  /// removed when the editor opens again.
  void adoptSecondaryCameraLayers(
    List<Layer> layers,
    Iterable<String> takeIds,
  ) => _adoptLayers(
    layers,
    metaOf: (meta) => {
      ...meta,
      VideoEditorConstants.placedSecondaryCameraTakesStateHistoryKey: {
        ...placedSecondaryCameraTakeIdsOf(meta),
        ...takeIds,
      }.toList(),
    },
  );

  /// Adds [layers] to every history entry, so they are what the session
  /// starts with rather than an edit: undo never removes them, and a session
  /// the creator has not touched is not treated as edited.
  void adoptStartingLayers(List<Layer> layers) => _adoptLayers(layers);

  void _adoptLayers(
    List<Layer> layers, {
    Map<String, dynamic> Function(Map<String, dynamic> meta)? metaOf,
  }) {
    final copier = LayerCopyManager();
    for (var index = 0; index < stateHistory.length; index++) {
      final entry = stateHistory[index];
      replaceHistory(
        entry.copyWith(
          // Each entry gets copies of its own: the editor moves the active
          // entry's layers in place, which must not move them in the others.
          layers: [
            ...entry.layers,
            for (final layer in layers) copier.copyLayer(layer),
          ],
          meta: metaOf?.call(entry.meta),
        ),
        index: index,
        skipUpdateActiveItems: true,
      );
    }
    updateActiveItems();
  }

  /// Places the looks clips were recorded with in each history entry that
  /// holds those clips and does not record them as placed yet, and records
  /// them as placed there: their filters as filters (see
  /// [captureLookFilters]) and the rest as Adjust sets (see
  /// [captureLookTuneSets]).
  ///
  /// Each entry gets the looks of its own clips, so an entry from before a
  /// take joined gets none: undo takes a joined take away together with its
  /// look. Like [adoptSecondaryCameraLayers], the looks are part of the
  /// session's starting state rather than an edit: undo never takes the look
  /// off a take, and a session the creator has not touched is not treated as
  /// edited. Later entries inherit the record, so a filter or set the creator
  /// removed stays removed when the editor opens again. [newSetId] names each
  /// set, and [documentsPath] resolves the clips' files.
  ///
  /// An entry with no clip list, which an imported history starts with,
  /// holds the clips of the next entry that has one: undo leaves those on
  /// the timeline there. With none after it, it holds [liveClips], the clips
  /// on the timeline as the session opens; leave them out once the session
  /// is open, since the camera may add takes the history has not taken yet.
  ///
  /// Returns the ids of the clips it placed, empty when it changed nothing.
  Set<String> placeCaptureLooks({
    required String documentsPath,
    required String Function() newSetId,
    List<DivineVideoClip> liveClips = const [],
  }) {
    // The clip list each entry holds, its own or the next one's; null when
    // neither it nor any entry after it has one.
    final heldClips = List<List<Map<String, dynamic>>?>.filled(
      stateHistory.length,
      null,
    );
    List<Map<String, dynamic>>? next;
    for (var index = stateHistory.length - 1; index >= 0; index--) {
      final raw =
          stateHistory[index].meta[VideoEditorConstants.clipsStateHistoryKey];
      if (raw is List) next = raw.cast<Map<String, dynamic>>();
      heldClips[index] = next;
    }

    final placedNow = <String>{};
    for (var index = 0; index < stateHistory.length; index++) {
      final entry = stateHistory[index];
      final placed = placedCaptureLookClipIdsOf(entry.meta);
      final json = heldClips[index];
      // Every history change asks, so the common entry is ruled out without
      // reading its clips.
      final List<DivineVideoClip> clips;
      if (json != null) {
        if (!json.any(
          (clip) =>
              clip[DivineVideoClip.captureLookJsonKey] != null &&
              !placed.contains(clip['id']),
        )) {
          continue;
        }
        clips = [
          for (final clip in json)
            DivineVideoClip.fromJson(clip, documentsPath),
        ];
      } else {
        clips = liveClips;
      }
      final filters = captureLookFilters(clips: clips, placedClipIds: placed);
      final sets = captureLookTuneSets(
        clips: clips,
        newSetId: newSetId,
        placedClipIds: placed,
      );
      if (filters.isEmpty && sets.isEmpty) continue;
      final clipIds = {
        for (final filter in filters) ...filter.clipIds,
        for (final set in sets) ...set.clipIds,
      };
      placedNow.addAll(clipIds);
      replaceHistory(
        entry.copyWith(
          filters: [
            ...entry.filters,
            for (final filter in filters) filter.filter,
          ],
          tuneAdjustments: [
            ...entry.tuneAdjustments,
            for (final set in sets) ...set.members,
          ],
          meta: {
            ...entry.meta,
            VideoEditorConstants.placedCaptureLooksStateHistoryKey: {
              ...placed,
              ...clipIds,
            }.toList(),
          },
        ),
        index: index,
        skipUpdateActiveItems: true,
      );
    }
    if (placedNow.isNotEmpty) updateActiveItems();
    return placedNow;
  }
}

/// Whether [history], an editor history as the editor exports it, holds any
/// entry.
///
/// A session without edits exports none: its only entry is the starting
/// state, which the export leaves out.
bool editorHistoryHasEntries(Map<String, dynamic> history) {
  final entries = history['history'];
  return entries is List && entries.isNotEmpty;
}

/// The metadata of the entry the user last had active in [history], an
/// editor history as the editor exports it, or `null` when the position it
/// stores names no entry.
///
/// This is the metadata the editor hands its complete callback as
/// `CompleteParameters.meta`. An active entry without metadata has none, so
/// it reads as empty rather than `null`.
Map<String, dynamic>? activeEditorHistoryMeta(Map<String, dynamic> history) {
  final entries = history['history'];
  final position = history['position'];
  if (entries is! List || position is! num) return null;
  final index = position.toInt();
  if (index < 0 || index >= entries.length) return null;
  final entry = entries[index];
  if (entry is! Map) return null;
  final meta = entry['meta'];
  return meta is Map ? Map<String, dynamic>.from(meta) : const {};
}

/// The ids of the clips whose look a history entry's [meta] records as
/// placed; see [VideoEditorHistoryExtensions.placeCaptureLooks].
Set<String> placedCaptureLookClipIdsOf(Map<String, dynamic> meta) {
  final raw = meta[VideoEditorConstants.placedCaptureLooksStateHistoryKey];
  return raw is List ? raw.whereType<String>().toSet() : const {};
}

/// The ids of the dual-camera takes a history entry's [meta] records as
/// placed; see [VideoEditorHistoryExtensions.adoptSecondaryCameraLayers].
Set<String> placedSecondaryCameraTakeIdsOf(Map<String, dynamic> meta) {
  final raw =
      meta[VideoEditorConstants.placedSecondaryCameraTakesStateHistoryKey];
  return raw is List ? raw.whereType<String>().toSet() : const {};
}

/// Reads the video effects stored under
/// [VideoEditorConstants.effectsStateHistoryKey].
///
/// A draft written by a newer app can carry an effect type this build does
/// not know; that entry is skipped rather than failing the whole list.
List<VideoEffect> videoEffectsFromMeta(Object? raw) => [
  for (final entry in videoEffectEntriesFromMeta(raw)) ?entry.effect,
];

/// The effects Divine renders itself, like [videoEffectsFromMeta] does for
/// the built-in ones.
List<CustomVideoEffect> customVideoEffectsFromMeta(Object? raw) => [
  for (final entry in videoEffectEntriesFromMeta(raw)) ?entry.custom,
];

/// Like [videoEffectsFromMeta], with each effect's timeline id. An entry
/// stored without one is named after its position.
List<EditorVideoEffect> videoEffectEntriesFromMeta(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final (index, entry) in raw.indexed)
      ?_videoEffectEntryFrom(entry, index),
  ];
}

/// The value to store [effects] as, in place of [previous], the one stored
/// under [VideoEditorConstants.effectsStateHistoryKey] until now.
///
/// Keeps the entries of [previous] this build cannot read, unchanged, so a
/// newer build that added such an effect still finds it. Each stays behind
/// the last effect before it that is still there, or in front of all.
List<Map<String, dynamic>> videoEffectEntriesToMeta(
  List<EditorVideoEffect> effects, {
  required Object? previous,
}) {
  final ids = {for (final effect in effects) effect.id};
  final unreadableAfter = <String?, List<Map<String, dynamic>>>{};
  if (previous is List) {
    String? lastKeptId;
    for (final (index, entry) in previous.indexed) {
      if (entry is! Map) continue;
      final effect = _videoEffectEntryFrom(entry, index);
      if (effect == null) {
        (unreadableAfter[lastKeptId] ??= []).add(
          Map<String, dynamic>.from(entry),
        );
      } else if (ids.contains(effect.id)) {
        lastKeptId = effect.id;
      }
    }
  }
  return [
    ...?unreadableAfter[null],
    for (final effect in effects) ...[
      effect.toMap(),
      ...?unreadableAfter[effect.id],
    ],
  ];
}

/// Reads the stored effect [entry] at [index], or `null` when it is malformed
/// or an effect this build does not know.
EditorVideoEffect? _videoEffectEntryFrom(Object? entry, int index) {
  if (entry is! Map) return null;
  try {
    return EditorVideoEffect.fromMap(
      Map<String, dynamic>.from(entry),
      fallbackId: 'effect_$index',
    );
  } on Object {
    // One unreadable entry must not cost the others.
    return null;
  }
}
