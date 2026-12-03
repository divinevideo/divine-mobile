import 'package:models/models.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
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
  ) {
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
          meta: {
            ...entry.meta,
            VideoEditorConstants.placedSecondaryCameraTakesStateHistoryKey: {
              ...placedSecondaryCameraTakeIdsOf(entry.meta),
              ...takeIds,
            }.toList(),
          },
        ),
        index: index,
        skipUpdateActiveItems: true,
      );
    }
    updateActiveItems();
  }

  /// The ids of the clips whose recorded look any history entry records as
  /// placed.
  Set<String> get placedCaptureLookClipIds => {
    for (final entry in stateHistory) ...placedCaptureLookClipIdsOf(entry.meta),
  };

  /// Adds [members], the Adjust sets made from the looks of the clips
  /// [clipIds], to every history entry, and records those clips as placed in
  /// each entry's metadata.
  ///
  /// Like [adoptSecondaryCameraLayers], this makes them part of the
  /// session's starting state rather than an edit: undo never takes the look
  /// away, and a session the creator has not touched is not treated as
  /// edited. Later entries inherit the record, so a set the creator removed
  /// stays removed when the editor opens again.
  void adoptCaptureLookTuneSets(
    List<TuneAdjustmentMatrix> members,
    Iterable<String> clipIds,
  ) {
    for (var index = 0; index < stateHistory.length; index++) {
      final entry = stateHistory[index];
      replaceHistory(
        entry.copyWith(
          tuneAdjustments: [
            ...entry.tuneAdjustments,
            for (final member in members) member.copy(),
          ],
          meta: {
            ...entry.meta,
            VideoEditorConstants.placedCaptureLooksStateHistoryKey: {
              ...placedCaptureLookClipIdsOf(entry.meta),
              ...clipIds,
            }.toList(),
          },
        ),
        index: index,
        skipUpdateActiveItems: true,
      );
    }
    updateActiveItems();
  }
}

/// The ids of the clips whose look a history entry's [meta] records as
/// placed; see [VideoEditorHistoryExtensions.adoptCaptureLookTuneSets].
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
  final effects = <EditorVideoEffect>[];
  for (final (index, entry) in raw.indexed) {
    if (entry is! Map) continue;
    try {
      effects.add(
        EditorVideoEffect.fromMap(
          Map<String, dynamic>.from(entry),
          fallbackId: 'effect_$index',
        ),
      );
    } on Object {
      // Unknown or malformed entry; skip it.
      continue;
    }
  }
  return effects;
}
