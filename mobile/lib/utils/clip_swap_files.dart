// ABOUTME: Names the files the editor can swap in as a clip's video without
// ABOUTME: rendering, so a backup can sign, check or drop each of them.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/utils/json_tree_rewrite.dart';

/// A video the editor makes a clip's video in place of the one it plays,
/// without rendering: the other direction of a reversed clip, the footage
/// before a stabilization, a boomerang or a green screen, or the keyed file
/// a clip laid over the track takes back to it.
///
/// Once swapped in, the clip is exported as an edit of its sources, so such
/// a file has to be footage of those sources as much as the clip's video.
@immutable
class ClipSwapFile {
  /// Creates a [ClipSwapFile] for the file at [path].
  const ClipSwapFile(this.path, this.sources);

  /// The file.
  final String path;

  /// What [path] is made from, as an edit of it is signed, or `null` when it
  /// is footage itself.
  final List<C2paEditSource>? sources;

  @override
  bool operator ==(Object other) =>
      other is ClipSwapFile &&
      other.path == path &&
      listEquals(other.sources, sources);

  @override
  int get hashCode =>
      Object.hash(path, sources == null ? null : Object.hashAll(sources!));

  @override
  String toString() => 'ClipSwapFile($path)';
}

/// The files a clip's editor can swap in.
extension DivineVideoClipSwapFiles on DivineVideoClip {
  /// The files the editor can swap in as this clip's video.
  List<ClipSwapFile> get swapFiles => [
    // Reversing keeps a clip's sources, so both directions share them.
    if (forwardVideoPath case final path?) ClipSwapFile(path, derivedFrom),
    if (reversedVideoPath case final path?) ClipSwapFile(path, derivedFrom),
    if (stabilization case final record?)
      ClipSwapFile(record.rawSourcePath, record.sourceDerivedFrom),
    if (boomerang case final record?)
      ClipSwapFile(record.sourcePath, record.sourceDerivedFrom),
    if (chromaKeySourcePath case final path?)
      ClipSwapFile(path, unkeyedSources),
  ];
}

/// The clips [draft] is made of: those on its track, those undo and redo can
/// put back on it, and those laid over it anywhere in its editor history.
List<DivineVideoClip> clipsOfDraft(
  DivineVideoDraft draft,
  String documentsPath,
) => [
  ...draft.clips,
  ...trackClipsInHistory(draft.editorStateHistory, documentsPath),
  ...DetachedClipLayerData.clipsInHistory(
    draft.editorStateHistory,
    documentsPath,
  ),
];

/// The files the editor rendered on the way to [clip] that signing late may
/// sign: its video when it is an edit, those the editor can swap in, and the
/// stills it took out of a video or cropped, turned or flipped.
///
/// No video of footage someone sent or published: nothing vouches that its
/// files are what an editor rendered from the sources it names, so signing
/// them would let any video pass as an edit of those sources. A still of such
/// footage is signed all the same: a received draft arrives without the
/// sources of any still, so a still that names one was made on this device,
/// such as one turned after it arrived.
Iterable<C2paEditStep> editStepsOf(DivineVideoClip clip) sync* {
  if (clip.video?.file?.path case final path?) {
    yield* editStepOf(clip, ClipSwapFile(path, clip.derivedFrom)) ?? const [];
  }
  for (final file in clip.swapFiles) {
    yield* editStepOf(clip, file) ?? const [];
  }
  for (final frame in clip.stopMotionFrames ?? const <StopMotionClipFrame>[]) {
    final sources = frame.derivedFrom;
    if (sources == null ||
        sources.isEmpty ||
        sources.any((source) => source.path == frame.path)) {
      continue;
    }
    yield (path: frame.path, sources: sources);
  }
}

/// [file] of [clip] as an edit step signing late may sign, or null when it
/// is footage itself or [clip] is footage someone sent or published.
List<C2paEditStep>? editStepOf(DivineVideoClip clip, ClipSwapFile file) {
  final sources = file.sources;
  if (sources == null ||
      sources.isEmpty ||
      sources.any((source) => source.path == file.path) ||
      clip.importedSource ||
      clip.isImportedClip) {
    return null;
  }
  return [(path: file.path, sources: sources)];
}

/// The keyed files the clips laid over a draft anywhere in [history] take
/// back to the track, each with the clip it belongs to.
List<({DivineVideoClip clip, ClipSwapFile file})> bakedSwapFilesInHistory(
  Map<String, dynamic> history,
  String documentsPath,
) {
  final found = <({DivineVideoClip clip, ClipSwapFile file})>[];
  rewriteJsonMaps(history, (map) {
    final meta = Map<String, dynamic>.from(map);
    if (!DetachedClipLayerData.isDetachedClipMeta(meta)) return null;
    try {
      final data = DetachedClipLayerData.fromMeta(meta, documentsPath);
      if (data?.bakedChromaKey case final baked?) {
        found.add((
          clip: data!.clip,
          file: ClipSwapFile(
            baked.videoPath,
            data.clip.sourcesWithChromaKey(baked.chromaKey),
          ),
        ));
      }
    } on Object {
      // A corrupt layer renders as nothing in the editor, so it can put
      // nothing back on the track either.
    }
    return null;
  });
  return found;
}

/// Every distinct clip the timeline holds in some step of [history]: what
/// undo and redo can put back on the track.
///
/// Only identical clips are named once: two that play the same file can
/// still differ in what they show, such as a dual-camera take's second
/// camera.
List<DivineVideoClip> trackClipsInHistory(
  Map<String, dynamic> history,
  String documentsPath,
) {
  final clips = <Object, DivineVideoClip>{};
  rewriteJsonMaps(history, (map) {
    final list = map[VideoEditorConstants.clipsStateHistoryKey];
    if (list is! List) return null;
    for (final item in list) {
      if (item is! Map || item['id'] is! String) continue;
      try {
        final clip = DivineVideoClip.fromJson(
          Map<String, dynamic>.from(item),
          documentsPath,
        );
        clips.putIfAbsent(_distinctKeyOf(clip), () => clip);
      } on Object {
        // An entry that does not parse is one the editor cannot restore.
      }
    }
    return null;
  });
  return clips.values.toList();
}

/// A key equal only for identical clips, or one no other clip shares when
/// [clip] cannot be serialized.
Object _distinctKeyOf(DivineVideoClip clip) {
  try {
    return jsonEncode(clip.toJson());
  } on Object {
    return Object();
  }
}

/// Fields of a serialized clip that name a swap file.
const Set<String> _swapFileKeys = {
  'forwardVideoPath',
  'reversedVideoPath',
  'chromaKeySourcePath',
};

/// Records of a serialized clip or laid-over clip that keep a swap file, by
/// the field inside them that names it.
const Map<String, String> _swapRecordKeys = {
  'stabilization': 'rawSourcePath',
  'boomerang': 'boomerangSourcePath',
  detachedClipLayerBakedChromaKeyKey: 'video',
};

Iterable<(String key, String name)> _swapFieldsOf(
  Map<Object?, Object?> map,
) sync* {
  for (final key in _swapFileKeys) {
    if (map[key] case final String name when name.isNotEmpty) {
      yield (key, name);
    }
  }
  for (final MapEntry(:key, value: field) in _swapRecordKeys.entries) {
    if (map[key] case final Map<Object?, Object?> record) {
      if (record[field] case final String name when name.isNotEmpty) {
        yield (key, name);
      }
    }
  }
}

/// The swap files the serialized clip or draft [json] names anywhere, as it
/// stores them.
Set<String> swapFileNamesIn(Object? json) {
  final names = <String>{};
  rewriteJsonMaps(json, (map) {
    for (final (_, name) in _swapFieldsOf(map)) {
      names.add(name);
    }
    return null;
  });
  return names;
}

/// [json] without the swap files [keep] refuses, at any depth.
///
/// The field naming such a file is dropped, with the whole record for a
/// stabilization, a boomerang or a laid-over clip's baked key, so the editor
/// can no longer swap it in: the edit stays, only undoing it is lost. A
/// clip's `retainedSourcePaths` stop keeping it too. Returns [json] itself
/// when [keep] refuses nothing.
Object? withoutSwapFiles(Object? json, bool Function(String name) keep) =>
    rewriteJsonMaps(json, (map) {
      final dropped = {
        for (final (key, name) in _swapFieldsOf(map))
          if (!keep(name)) key,
      };
      final retained = map['retainedSourcePaths'];
      final keptRetained = retained is List
          ? [
              for (final name in retained)
                if (name is! String || keep(name)) name,
            ]
          : null;
      final retainedChanged =
          keptRetained != null &&
          keptRetained.length != (retained! as List).length;
      if (dropped.isEmpty && !retainedChanged) return null;
      final copy = Map<String, dynamic>.from(map);
      dropped.forEach(copy.remove);
      if (retainedChanged) copy['retainedSourcePaths'] = keptRetained;
      return copy;
    });
