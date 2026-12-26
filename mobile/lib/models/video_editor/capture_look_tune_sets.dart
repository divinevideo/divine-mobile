// ABOUTME: Turns the looks takes were recorded with into Adjust sets over
// ABOUTME: those takes, and keeps each set on its takes as the timeline changes

import 'package:collection/collection.dart' show ListEquality;
import 'package:openvine/extensions/tune_adjustment_matrix_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show TuneAdjustmentMatrix;

/// The `meta` key under which every member of a look's Adjust set, and the
/// filter made from a look's filter, records the takes it follows; see
/// [CaptureLookAnchor].
const captureLookAnchorMetaKey = 'captureLookAnchor';

/// The takes an Adjust set or a filter made from their look follows, and
/// where following last put it.
class CaptureLookAnchor {
  /// Creates an anchor to [clipIds], last placed over [start] to [end].
  const CaptureLookAnchor({
    required this.clipIds,
    required this.start,
    required this.end,
  });

  /// Ids of the takes the set covers, in timeline order when it was placed.
  final List<String> clipIds;

  /// Where following last started the set on the timeline.
  final Duration start;

  /// Where following last ended the set on the timeline.
  final Duration end;

  /// Whether a set over [start] to [end] still sits where following put it.
  bool isAt(Duration? start, Duration? end) =>
      start == this.start && end == this.end;

  /// In whole milliseconds, which is how the history stores an adjustment's
  /// window.
  Map<String, dynamic> toJson() => {
    'clipIds': clipIds,
    'startMs': start.inMilliseconds,
    'endMs': end.inMilliseconds,
  };

  /// Reads an anchor written by [toJson], or returns null for anything else:
  /// a set whose anchor cannot be read just keeps its place.
  static CaptureLookAnchor? fromJson(Object? json) {
    if (json is! Map) return null;
    final clipIds = json['clipIds'];
    final start = json['startMs'];
    final end = json['endMs'];
    if (clipIds is! List || start is! int || end is! int) return null;
    final ids = clipIds.whereType<String>().toList();
    if (ids.isEmpty) return null;
    return CaptureLookAnchor(
      clipIds: ids,
      start: Duration(milliseconds: start),
      end: Duration(milliseconds: end),
    );
  }

  /// The anchor [adjustment] carries, or null.
  static CaptureLookAnchor? of(TuneAdjustmentMatrix adjustment) =>
      fromMeta(adjustment.meta);

  /// The anchor stored in [meta], the `meta` of an adjustment or a filter,
  /// or null.
  static CaptureLookAnchor? fromMeta(Map<String, dynamic> meta) =>
      fromJson(meta[captureLookAnchorMetaKey]);

  /// Whether [other] follows the same takes and sits at the same place.
  bool matches(CaptureLookAnchor other) =>
      other.isAt(start, end) &&
      const ListEquality<String>().equals(other.clipIds, clipIds);
}

/// The stretches of [clips] that follow each other on the timeline with the
/// same value of their looks, as [valueOf] reads it, each with an anchor
/// over its stretch. Takes in [placedClipIds], and takes whose look
/// [valueOf] reads as null, belong to none.
List<({T value, List<String> clipIds, CaptureLookAnchor anchor})>
captureLookRuns<T extends Object>({
  required List<DivineVideoClip> clips,
  required T? Function(CaptureLook look) valueOf,
  Set<String> placedClipIds = const {},
}) {
  final runs = <({T value, List<String> clipIds, CaptureLookAnchor anchor})>[];
  T? runValue;
  var runIds = <String>[];
  var runStart = Duration.zero;
  var slotStart = Duration.zero;

  void closeRun(Duration end) {
    final value = runValue;
    if (value != null && runIds.isNotEmpty) {
      runs.add((
        value: value,
        clipIds: runIds,
        anchor: CaptureLookAnchor(
          clipIds: runIds,
          start: _wholeMilliseconds(runStart),
          end: _wholeMilliseconds(end),
        ),
      ));
    }
    runValue = null;
    runIds = [];
  }

  for (final clip in clips) {
    final look = placedClipIds.contains(clip.id) ? null : clip.captureLook;
    final value = look == null ? null : valueOf(look);
    if (value != runValue) {
      closeRun(slotStart);
      if (value != null) {
        runValue = value;
        runStart = slotStart;
      }
    }
    if (value != null) runIds.add(clip.id);
    slotStart += clip.playbackDuration;
  }
  closeRun(slotStart);
  return runs;
}

/// Where the takes of a timeline sit after an edit, for moving what was
/// placed from their looks along with them; see
/// [captureLookTuneSetsFollowingClips].
class CaptureLookFollowing {
  /// Lays out [clips]. Takes in [removedClipIds] left the timeline;
  /// [copiedClipIds] maps each clip the edit duplicated to its source.
  CaptureLookFollowing({
    required List<DivineVideoClip> clips,
    Set<String> removedClipIds = const {},
    Map<String, String> copiedClipIds = const {},
  }) : _clips = clips,
       _removedClipIds = removedClipIds {
    var slotStart = Duration.zero;
    for (final (index, clip) in clips.indexed) {
      _indexById[clip.id] = index;
      final end = slotStart + clip.playbackDuration;
      _slots.add((start: slotStart, end: end));
      slotStart = end;
    }
    for (final MapEntry(key: copy, value: source) in copiedClipIds.entries) {
      (_copiesBySource[source] ??= []).add(copy);
    }
  }

  final List<DivineVideoClip> _clips;
  final Set<String> _removedClipIds;
  final _indexById = <String, int>{};
  final _slots = <({Duration start, Duration end})>[];
  final _copiesBySource = <String, List<String>>{};

  /// Where what [anchor] placed between [start] and [end] goes: one anchor
  /// per stretch of its takes still next to each other, in timeline order,
  /// with the copies of its takes among them.
  ///
  /// Empty when none of its takes is left, so it goes too. Null when it no
  /// longer follows: it does not sit where following last put it, because
  /// the creator moved or trimmed it, or one of its takes is gone from the
  /// timeline without having been removed, as a split take is.
  List<CaptureLookAnchor>? stretchesOf(
    CaptureLookAnchor anchor, {
    required Duration? start,
    required Duration? end,
  }) {
    if (!anchor.isAt(start, end)) return null;
    final ids = [
      for (final id in anchor.clipIds)
        if (!_removedClipIds.contains(id)) ...[id, ...?_copiesBySource[id]],
    ];
    if (ids.isEmpty) return const [];
    final indices = [for (final id in ids) ?_indexById[id]]..sort();
    if (indices.length != ids.length) return null;
    final stretches = <List<int>>[];
    for (final index in indices) {
      if (stretches.isNotEmpty && stretches.last.last == index - 1) {
        stretches.last.add(index);
      } else {
        stretches.add([index]);
      }
    }
    return [
      for (final stretch in stretches)
        CaptureLookAnchor(
          clipIds: [for (final index in stretch) _clips[index].id],
          start: _wholeMilliseconds(_slots[stretch.first].start),
          end: _wholeMilliseconds(_slots[stretch.last].end),
        ),
    ];
  }
}

/// The Adjust sets for the looks of [clips], leaving out the takes in
/// [placedClipIds].
///
/// Takes that follow each other on the timeline with the same contrast,
/// saturation and sharpness share one set, whatever their filters, so a look
/// set once for a whole session is one bar on the timeline and one edit in
/// the Adjust editor. Each set covers its takes' stretch of the timeline and
/// carries a [CaptureLookAnchor], so it follows them; see
/// [captureLookTuneSetsFollowingClips]. [newSetId] names each set. A look
/// with only a filter makes no set; see `captureLookFilters`.
List<({List<String> clipIds, List<TuneAdjustmentMatrix> members})>
captureLookTuneSets({
  required List<DivineVideoClip> clips,
  required String Function() newSetId,
  Set<String> placedClipIds = const {},
}) => [
  for (final run in captureLookRuns(
    clips: clips,
    valueOf: (look) => look.adjustLook,
    placedClipIds: placedClipIds,
  ))
    (
      clipIds: run.clipIds,
      members: _members(run.value, setId: newSetId(), anchor: run.anchor),
    ),
];

/// [tunes] with each Adjust set made from a look moved along with its takes
/// in [clips], so the look stays on the footage it was recorded with however
/// the timeline is edited.
///
/// A set follows while it still sits where following last put it. One the
/// creator moved or trimmed on its own, or one of whose takes was split (a
/// split gives the pieces new ids), keeps its place and stops following.
/// Takes pulled apart, by moving one of them or another clip between them,
/// split the set into one per stretch of takes still next to each other;
/// [newSetId] names the sets after the first. Takes in [removedClipIds]
/// leave the set; a set left with none is removed. [copiedClipIds] maps each
/// clip duplicated by the edit to its source, and the source's set covers
/// the copy too, which plays the same footage.
///
/// Returns [tunes] itself when nothing moved, so a caller can tell with
/// `identical`.
List<TuneAdjustmentMatrix> captureLookTuneSetsFollowingClips(
  List<TuneAdjustmentMatrix> tunes, {
  required List<DivineVideoClip> clips,
  Set<String> removedClipIds = const {},
  Map<String, String> copiedClipIds = const {},
  String Function() newSetId = TuneSet.newId,
}) {
  if (!tunes.any((tune) => CaptureLookAnchor.of(tune) != null)) return tunes;

  final following = CaptureLookFollowing(
    clips: clips,
    removedClipIds: removedClipIds,
    copiedClipIds: copiedClipIds,
  );

  // Every member of a set shares its window and anchor, so the first one
  // decides for the set. A followed set gets one anchor per stretch of its
  // takes, and the set id each stretch goes under.
  final followed =
      <String, List<({String setId, CaptureLookAnchor anchor})>?>{};
  final removedSets = <String>{};
  for (final tune in tunes) {
    final setId = tune.tuneSetId;
    if (followed.containsKey(setId) || removedSets.contains(setId)) continue;
    final anchor = CaptureLookAnchor.of(tune);
    if (anchor == null) continue;
    final stretches = following.stretchesOf(
      anchor,
      start: tune.startTime,
      end: tune.endTime,
    );
    if (stretches == null) {
      followed[setId] = null;
    } else if (stretches.isEmpty) {
      removedSets.add(setId);
    } else {
      followed[setId] = [
        for (final (number, stretch) in stretches.indexed)
          (setId: number == 0 ? setId : newSetId(), anchor: stretch),
      ];
    }
  }

  var changed = false;
  final result = <TuneAdjustmentMatrix>[];
  for (final tune in tunes) {
    final setId = tune.tuneSetId;
    if (removedSets.contains(setId)) {
      changed = true;
      continue;
    }
    if (!followed.containsKey(setId)) {
      result.add(tune);
      continue;
    }
    final stretches = followed[setId];
    if (stretches == null) {
      result.add(
        tune.copyWith(meta: {...tune.meta}..remove(captureLookAnchorMetaKey)),
      );
      changed = true;
      continue;
    }
    for (final (setId: stretchSetId, :anchor) in stretches) {
      final current = CaptureLookAnchor.of(tune);
      final isOwnSet = stretchSetId == setId;
      if (isOwnSet && current != null && current.matches(anchor)) {
        result.add(tune);
        continue;
      }
      final kind = tune.tuneKind;
      result.add(
        tune.copyWith(
          id: isOwnSet
              ? null
              : TuneSet.memberId(kind: kind, setId: stretchSetId),
          startTime: anchor.start,
          endTime: anchor.end,
          meta: {
            ...tune.meta,
            if (!isOwnSet) ...TuneSet.metaFor(setId: stretchSetId, kind: kind),
            captureLookAnchorMetaKey: anchor.toJson(),
          },
        ),
      );
      changed = true;
    }
  }
  return changed ? result : tunes;
}

/// The members of one Adjust set showing [look], as the Adjust editor builds
/// a set it commits: one per value set, each with its slider's colour matrix.
List<TuneAdjustmentMatrix> _members(
  CaptureLook look, {
  required String setId,
  required CaptureLookAnchor anchor,
}) => [
  for (final MapEntry(key: kind, :value) in look.adjustValues.entries)
    TuneAdjustmentMatrix(
      id: TuneSet.memberId(kind: kind, setId: setId),
      value: value,
      matrix: CaptureLook.adjustmentOf(kind).toMatrix(value),
      startTime: anchor.start,
      endTime: anchor.end,
      meta: {
        ...TuneSet.metaFor(setId: setId, kind: kind),
        captureLookAnchorMetaKey: anchor.toJson(),
      },
    ),
];

/// [duration] cut to whole milliseconds, as an adjustment's window comes
/// back from the history.
Duration _wholeMilliseconds(Duration duration) =>
    Duration(milliseconds: duration.inMilliseconds);
