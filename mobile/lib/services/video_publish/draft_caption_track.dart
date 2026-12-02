// ABOUTME: Reads the caption track a draft's editor session stored, which a
// ABOUTME: publish sends out as a closed-caption track beside the video.

import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:unified_logger/unified_logger.dart';

/// The draft's caption track for CC publishing, or `null` when the session
/// has no captions or the stored value is malformed. Captions are always
/// published as CC — whether or not they are also burned in.
CaptionTrack? draftCaptionTrack(DivineVideoDraft draft) {
  try {
    final meta = draft.editorEditingParameters['meta'];
    if (meta is! Map) return null;
    final raw = meta[VideoEditorConstants.captionsStateHistoryKey];
    if (raw is! Map<Object?, Object?>) return null;
    final track = CaptionTrack.fromJson(raw);
    if (track.cues.isEmpty) return null;
    return track;
  } catch (e, stackTrace) {
    Log.error(
      'Failed to parse caption track from draft',
      category: LogCategory.video,
      error: e,
      stackTrace: stackTrace,
    );
    return null;
  }
}
