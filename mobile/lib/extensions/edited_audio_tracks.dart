// ABOUTME: Reads which sounds an edit left on the timeline, telling an edit
// ABOUTME: whose sounds were all deleted from one that stores no sounds.

import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/draft_edit_meta_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:unified_logger/unified_logger.dart';

/// The timeline sounds stored in the editor metadata [meta], or `null` when it
/// stores none.
///
/// An empty list means every sound was deleted. `null` means the timeline never
/// held one, as in a draft that was not opened in the editor: a song picked in
/// the camera is then known only as the selected sound. A list that cannot be
/// read counts as `null` too.
List<AudioEvent>? storedAudioTracks(Map<String, dynamic> meta) {
  final raw = meta[VideoEditorConstants.audioStateHistoryKey];
  if (raw is! List) return null;
  try {
    return raw.cast<Map<String, dynamic>>().map(AudioEvent.fromJson).toList();
  } catch (e, stackTrace) {
    Log.error(
      'Failed to parse audioTracks from meta',
      name: 'EditedAudioTracks',
      category: LogCategory.video,
      error: e,
      stackTrace: stackTrace,
    );
    return null;
  }
}

/// Whether [editorStateHistory] is a non-empty export with every edit undone
/// (back at the starting entry, which the editor omits on export).
bool isEditorHistoryBackAtStart(Map<String, dynamic> editorStateHistory) =>
    editorStateHistory.isNotEmpty &&
    !editorHistoryHasEntries(editorStateHistory);

/// The timeline sounds of the edit that [editMeta] belongs to, like
/// [storedAudioTracks].
///
/// Undoing every edit leaves an [editorStateHistory] without entries, and
/// [editMeta] is then what the editor handed over on the last Next. That Next
/// may have come after an edit (a deletion or a swap) that is undone by now,
/// so its stored tracks say nothing about the current edit.
List<AudioEvent>? editedAudioTracks({
  required Map<String, dynamic> editMeta,
  required Map<String, dynamic> editorStateHistory,
}) {
  if (isEditorHistoryBackAtStart(editorStateHistory)) return null;
  return storedAudioTracks(editMeta);
}

/// [selectedSound], or `null` when the timeline [tracks] no longer play it.
///
/// The editor turns a song picked in the camera into a timeline track, and
/// only the track goes when the song is deleted or swapped there. Without
/// tracks to go by the song is still in the video.
AudioEvent? selectedSoundIn(
  List<AudioEvent>? tracks,
  AudioEvent? selectedSound,
) {
  if (tracks == null || selectedSound == null) return selectedSound;
  return tracks.any((track) => _playsSameSound(track, selectedSound))
      ? selectedSound
      : null;
}

/// Whether [track] plays [sound], whatever id the timeline gave it. A voice
/// effect plays a new file, so this compares the unprocessed sound.
bool _playsSameSound(AudioEvent track, AudioEvent sound) {
  if (track.id == sound.id) return true;
  final source = track.originalUrl ?? track.url;
  return source != null && source == (sound.originalUrl ?? sound.url);
}

/// The sounds a draft's edit plays.
extension DraftEditedAudioTracks on DivineVideoDraft {
  /// The timeline sounds of the draft's edit; see [editedAudioTracks].
  List<AudioEvent>? get timelineAudioTracks => editedAudioTracks(
    editMeta: editMeta,
    editorStateHistory: editorStateHistory,
  );

  /// [DivineVideoDraft.selectedSound] while the video still plays it, which is
  /// the only time the post may credit it.
  ///
  /// The field itself keeps a deleted song, so undoing the deletion in a
  /// restored session brings it back.
  AudioEvent? get playedSelectedSound =>
      selectedSoundIn(timelineAudioTracks, selectedSound);
}
