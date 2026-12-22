// ABOUTME: Keeps draft-local audio paths valid across iOS container changes
// ABOUTME: by persisting them relative to the app documents directory

import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/utils/json_tree_rewrite.dart';
import 'package:path/path.dart' as p;

/// Documents-relative directory that *used* to hold imported audio files.
///
/// Imports landed under `draft_audio_imports/<draftId>/` — the draft that
/// happened to be open when the user picked the file. A track saved to My
/// Sounds is a library entry that outlives that draft, so the draft was never
/// its owner; only the directory said otherwise. New imports go to
/// [libraryAudioImportsDirName] and existing trees are moved there by
/// `migrateDraftOwnedAudioImports`.
///
/// The name stays a known audio root so paths persisted before the move can be
/// recognized and rebased onto library storage.
const String draftAudioImportsDirName = 'draft_audio_imports';

/// Documents-relative directory holding audio files the user imported.
///
/// Owned by the sound library rather than by any draft: its lifetime is the
/// user's, and nothing about deleting a draft implies deleting a track the
/// user imported while that draft happened to be open (#8024).
const String libraryAudioImportsDirName = 'library_audio_imports';

/// Documents-relative directory holding committed voice-over recordings.
const String voiceOverRecordingsDirName = 'voice_over_recordings';

/// Documents-relative directory holding audio extracted from a draft's clips.
///
/// Extraction writes to the temporary directory for one-shot consumers such as
/// caption generation, but a track the user drops on the timeline is persisted
/// into the draft — and the temporary directory is both container-scoped and
/// purgeable by iOS at any moment, so that copy has to live here instead.
const String extractedClipAudioDirName = 'extracted_clip_audio';

/// Documents-relative directory holding the processed copies voice effects
/// play for sounds with no draft-local file of their own: bundled, published
/// and provider sounds.
///
/// A processed copy of a draft-local file is written beside that file
/// instead, so this only ever holds copies of sounds the device did not write.
const String voiceEffectAudioDirName = 'voice_effect_audio';

/// Every documents-relative directory this app keeps audio files in.
const Set<String> audioRootDirNames = {
  draftAudioImportsDirName,
  libraryAudioImportsDirName,
  voiceOverRecordingsDirName,
  extractedClipAudioDirName,
  voiceEffectAudioDirName,
};

/// Id prefixes of audio backed by a file this device wrote for a draft.
const Set<String> _draftLocalMarkers = {
  AudioEvent.localImportMarker,
  AudioEvent.localExtractedMarker,
};

/// Documents-relative form of an absolute draft-local audio [path].
///
/// iOS rewrites the app container path on every app update, so an absolute
/// audio path baked into a saved draft dangles from then on: the video still
/// plays — clip paths are persisted as basenames and rejoined on load — while
/// every sound goes silent. Audio paths keep their whole subpath below the
/// documents directory rather than only the basename because some audio roots
/// contain nested directories. Paths outside a known audio directory are
/// returned unchanged.
String toPortableAudioPath(String path) => _belowAudioRoot(path) ?? path;

/// Whether [path] names a file inside one of the directories this app writes
/// draft-local audio into.
///
/// Bounds what an audio-reclaim path is allowed to delete. Every producer —
/// `LocalAudioImportService`, the voice-over cubit, clip audio extraction,
/// voice effects — writes below one of those roots, so a stored `localFilePath` pointing
/// anywhere else did not come from this app's own audio storage and must not
/// be deleted on its behalf.
///
/// A `..` segment below the root is rejected: the root name matches, but the
/// path escapes upward out of app audio storage, and reclaim deletes the raw
/// path. Nothing writes such a path today, so this only keeps the delete
/// bound honest if one ever reaches the stored `localFilePath`.
bool isDraftLocalAudioPath(String path) => _belowAudioRoot(path) != null;

/// Absolute path for a persisted audio [path], rooted at [documentsPath].
///
/// Accepts the portable form as well as an absolute path from a previous
/// container, so drafts written before the portable form existed heal the
/// first time they are loaded. A path still naming the retired
/// [draftAudioImportsDirName] root is rebased onto
/// [libraryAudioImportsDirName], which is where
/// `migrateDraftOwnedAudioImports` put the file — the tail below the root is
/// preserved exactly, so basenames (which is what audio reclaim matches on)
/// do not change.
String resolveAudioPath(String path, String documentsPath) {
  final relative = _belowAudioRoot(path);
  if (relative == null) return path;
  return p.join(documentsPath, _relocateRetiredImportRoot(relative));
}

/// [relative] with a leading [draftAudioImportsDirName] segment replaced by
/// [libraryAudioImportsDirName].
String _relocateRetiredImportRoot(String relative) {
  final segments = p.split(relative);
  if (segments.first != draftAudioImportsDirName) return relative;
  return p.joinAll([libraryAudioImportsDirName, ...segments.skip(1)]);
}

/// [json] with every draft-local audio path rewritten to its portable form.
Map<String, dynamic> toPortableAudioPaths(Map<String, dynamic> json) =>
    _rewriteAudioUrls(json, toPortableAudioPath)! as Map<String, dynamic>;

/// [json] with every draft-local audio path resolved against [documentsPath].
///
/// When [useOriginalPath] is true the stored paths are returned unchanged,
/// mirroring `resolvePath`.
Map<String, dynamic> resolveAudioPaths(
  Map<String, dynamic> json,
  String documentsPath, {
  bool useOriginalPath = false,
}) {
  if (useOriginalPath) return json;
  return _rewriteAudioUrls(
        json,
        (path) => resolveAudioPath(path, documentsPath),
      )!
      as Map<String, dynamic>;
}

/// The `<audio-root>/…` tail of [path], or `null` when it has no audio root.
///
/// Matches on the segment name alone, not on whether [path] sits under the
/// documents directory, so a file placed in a `voice_over_recordings/` folder
/// anywhere else would also be rebased onto documents on load. Nothing writes
/// any of these names outside the documents directory today.
///
/// A network or asset address is never a file this device wrote, whatever
/// its path says, and a `..` below the root climbs back out of app audio
/// storage. Neither has a tail, so a draft received from someone else cannot
/// name one to reach a file of the recipient's.
String? _belowAudioRoot(String path) {
  if (path.isEmpty || _hasNonFileScheme(path)) return null;
  final segments = p.split(path);
  // Stop at the second-to-last segment: a match needs a file below the root.
  for (var i = segments.length - 2; i >= 0; i--) {
    if (audioRootDirNames.contains(segments[i])) {
      final tail = segments.sublist(i);
      return tail.contains('..') ? null : p.joinAll(tail);
    }
  }
  return null;
}

/// Whether [path] is a URI whose scheme is not `file`, such as `https:` or
/// `asset:`. A one-letter scheme is a Windows drive, not a URI.
bool _hasNonFileScheme(String path) {
  final scheme = Uri.tryParse(path)?.scheme ?? '';
  return scheme.length > 1 && scheme != 'file';
}

/// Keys of a persisted [AudioEvent] map that can hold an on-disk path: the
/// file the track plays, and the sound it was processed from when that file is
/// a processed copy.
const List<String> _audioPathKeys = ['url', 'originalUrl'];

/// Applies [transform] to every on-disk path of every [AudioEvent] map nested
/// anywhere inside [node] that names a file this device wrote, returning
/// [node] itself when nothing moved.
///
/// That is every path of a draft-local audio event, and the processed copy a
/// voice effect plays for any other sound. Network and `asset://` addresses —
/// such a sound's `originalUrl` — are left alone.
///
/// The editor persists audio in three unrelated shapes — the selected sound,
/// `editorStateHistory.history[].meta.audio[]`, and
/// `editorEditingParameters.meta.audio[]` — so this walks the whole tree
/// instead of hardcoding those routes.
Object? _rewriteAudioUrls(
  Object? node,
  String Function(String path) transform,
) => rewriteJsonMaps(node, (map) {
  final isDraftLocal = isDraftLocalAudioJson(map);
  if (!isDraftLocal && !playsProcessedCopyJson(map)) return null;
  Map<String, dynamic>? rewritten;
  for (final key in _audioPathKeys) {
    final path = map[key];
    if (path is! String || path.isEmpty) continue;
    // Any other sound's own address is remote or an asset, never a file.
    if (!isDraftLocal && path.contains('://')) continue;
    final moved = transform(path);
    if (moved == path) continue;
    (rewritten ??= Map<String, dynamic>.from(map))[key] = moved;
  }
  return rewritten;
});

/// Whether [node] is a draft-local audio event, whose paths load rebased onto
/// the documents directory.
///
/// Mirrors [AudioEvent.isDraftLocalAudio] against a raw map: the persisted
/// tree is walked without deserializing, so a malformed audio entry is
/// skipped rather than throwing. Keep the predicate in step.
bool isDraftLocalAudioJson(Map<Object?, Object?> node) {
  final id = node['id'];
  return id is String && _draftLocalMarkers.any((m) => id.startsWith('${m}_'));
}

/// Whether [node] is an audio event playing a processed copy of its sound,
/// whose local paths load rebased onto the documents directory.
///
/// Mirrors [AudioEvent.playsProcessedCopy] against a raw map, like
/// [isDraftLocalAudioJson].
bool playsProcessedCopyJson(Map<Object?, Object?> node) {
  final original = node['originalUrl'];
  return original is String && original.isNotEmpty;
}
