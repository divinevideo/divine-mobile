// ABOUTME: Reads the editor metadata a draft's edit renders and publishes
// ABOUTME: with (effects, timeline sounds, captions), however it was saved.

import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/divine_video_draft.dart';

/// The editor metadata of a draft's edit.
extension DraftEditMeta on DivineVideoDraft {
  /// The editor metadata of the draft's edit: its video effects, timeline
  /// sounds and caption track, under the `*StateHistoryKey` keys of
  /// `VideoEditorConstants`.
  ///
  /// The active entry of [DivineVideoDraft.editorStateHistory] decides. The
  /// editor stores its history on every edit but its parameters only on
  /// Next, when it hands them that entry's metadata: a draft saved by
  /// backing out of the editor has no parameters at all, and one reopened
  /// and backed out of again keeps the parameters of its last Next. The
  /// metadata of [DivineVideoDraft.editorEditingParameters] answers only for
  /// a draft whose history has no active entry, such as a session that
  /// changed nothing.
  Map<String, dynamic> get editMeta {
    if (activeEditorHistoryMeta(editorStateHistory) case final meta?) {
      return meta;
    }
    final meta = editorEditingParameters['meta'];
    return meta is Map ? Map<String, dynamic>.from(meta) : const {};
  }
}
