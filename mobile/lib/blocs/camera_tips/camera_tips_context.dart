// ABOUTME: Context mapping and contextual tutorial ranking for the camera and
// ABOUTME: editor 6-second How-To tips sheet.

import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart'
    show SubEditorType;
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';

/// The camera mode or editor tool currently active when the user opens tips.
///
/// Used both to pick the offline quick-tip banner and to prioritize live
/// `@howtodivine` tutorials whose tags match what the user is doing right now.
enum CameraTipsContext {
  recorderCapture,
  recorderStopMotion,
  recorderTogether,
  recorderClassic,
  recorderUpload,
  editorMain,
  editorText,
  editorDraw,
  editorFilter,
  editorTune,
  editorEffects,
  editorStickers,
  editorMusic,
  editorClips,
  editorCaptions,
  editorLayout,
  editorVoiceOver;

  /// Maps a [VideoRecorderMode] to its [CameraTipsContext].
  static CameraTipsContext fromRecorderMode(VideoRecorderMode mode) =>
      switch (mode) {
        VideoRecorderMode.capture => CameraTipsContext.recorderCapture,
        VideoRecorderMode.stopMotion => CameraTipsContext.recorderStopMotion,
        VideoRecorderMode.together => CameraTipsContext.recorderTogether,
        VideoRecorderMode.classic => CameraTipsContext.recorderClassic,
        VideoRecorderMode.upload => CameraTipsContext.recorderUpload,
      };

  /// Maps an open [SubEditorType] (or `null` for the main editor) to its
  /// [CameraTipsContext].
  static CameraTipsContext fromSubEditor(SubEditorType? subEditor) =>
      switch (subEditor) {
        null => CameraTipsContext.editorMain,
        SubEditorType.text => CameraTipsContext.editorText,
        SubEditorType.draw => CameraTipsContext.editorDraw,
        SubEditorType.filter => CameraTipsContext.editorFilter,
        SubEditorType.tune => CameraTipsContext.editorTune,
        SubEditorType.effects => CameraTipsContext.editorEffects,
        SubEditorType.stickers => CameraTipsContext.editorStickers,
        SubEditorType.music => CameraTipsContext.editorMusic,
        SubEditorType.clips => CameraTipsContext.editorClips,
        SubEditorType.captions => CameraTipsContext.editorCaptions,
        SubEditorType.layout => CameraTipsContext.editorLayout,
        SubEditorType.voiceOver => CameraTipsContext.editorVoiceOver,
      };

  /// Specific `#t` tags (lowercase, without `#`) that identify tutorials
  /// directly relevant to this context.
  ///
  /// Generic account-wide tags such as `howto`, `tutorial`, and `divine` are
  /// intentionally excluded so only genuinely contextual tips are pinned into
  /// the "For this tool" section.
  Set<String> get priorityTags => switch (this) {
    CameraTipsContext.recorderCapture => const {
      'camera',
      'capture',
      'record',
      'recording',
      'filming',
      'timer',
      'ghost',
      'dualcamera',
      'chromakey',
      'stabilization',
    },
    CameraTipsContext.recorderStopMotion => const {
      'stopmotion',
      'stop-motion',
      'frames',
      'ghost',
      'animation',
    },
    CameraTipsContext.recorderTogether => const {
      'together',
      'collab',
      'collabroom',
      'duet',
      'splitscreen',
      'layout',
    },
    CameraTipsContext.recorderClassic => const {
      'classic',
      'vine',
      'camera',
      'ghost',
      'recording',
    },
    CameraTipsContext.recorderUpload => const {
      'upload',
      'proofmode',
      'verification',
      'humanmade',
      'camera',
    },
    CameraTipsContext.editorMain => const {
      'editing',
      'overlay',
      'detach',
      'layout',
      'splitscreen',
      'audio',
      'visualizer',
      'drawing',
      'censor',
      'stickers',
    },
    CameraTipsContext.editorText => const {
      'text',
      'captions',
      'subtitles',
      'mention',
      'tag',
    },
    CameraTipsContext.editorDraw => const {
      'drawing',
      'draw',
      'censor',
      'paint',
      'blur',
    },
    CameraTipsContext.editorFilter => const {
      'filter',
      'filters',
      'color',
      'effects',
    },
    CameraTipsContext.editorTune => const {
      'tune',
      'color',
      'brightness',
      'contrast',
      'filter',
    },
    CameraTipsContext.editorEffects => const {
      'effects',
      'censor',
      'visualizer',
      'blur',
      'overlay',
    },
    CameraTipsContext.editorStickers => const {
      'stickers',
      'mention',
      'tag',
      'addyours',
      'replies',
    },
    CameraTipsContext.editorMusic => const {
      'audio',
      'music',
      'sound',
      'sounds',
      'visualizer',
    },
    CameraTipsContext.editorClips => const {
      'clips',
      'trim',
      'layout',
      'splitscreen',
      'overlay',
      'detach',
    },
    CameraTipsContext.editorCaptions => const {
      'captions',
      'subtitles',
      'text',
    },
    CameraTipsContext.editorLayout => const {
      'layout',
      'splitscreen',
      'overlay',
      'detach',
    },
    CameraTipsContext.editorVoiceOver => const {
      'voiceover',
      'audio',
      'visualizer',
      'sound',
    },
  };
}

/// Partitioned tutorial list ranked for a specific [CameraTipsContext].
typedef RankedTutorials = ({
  List<VideoEvent> recommended,
  List<VideoEvent> more,
});

/// Partitions and ranks [videos] so tutorials matching [context] come first.
///
/// Only videos with a playable [VideoEvent.videoUrl] are included. Videos
/// matching more of [CameraTipsContext.priorityTags] are placed ahead of weaker
/// matches while preserving the source order on ties.
RankedTutorials rankTutorialsForContext(
  List<VideoEvent> videos,
  CameraTipsContext context,
) {
  final playable = [
    for (final video in videos)
      if (video.videoUrl != null && video.videoUrl!.isNotEmpty) video,
  ];
  final tags = context.priorityTags;
  if (tags.isEmpty || playable.isEmpty) {
    return (recommended: const [], more: playable);
  }

  final scoredMatches = <(VideoEvent video, int score, int originalIndex)>[];
  final others = <VideoEvent>[];

  for (var i = 0; i < playable.length; i++) {
    final video = playable[i];
    final score = _matchScore(video, tags);
    if (score > 0) {
      scoredMatches.add((video, score, i));
    } else {
      others.add(video);
    }
  }

  scoredMatches.sort((a, b) {
    final scoreCmp = b.$2.compareTo(a.$2);
    if (scoreCmp != 0) return scoreCmp;
    return a.$3.compareTo(b.$3);
  });

  return (
    recommended: [for (final entry in scoredMatches) entry.$1],
    more: others,
  );
}

int _matchScore(VideoEvent video, Set<String> priorityTags) {
  var score = 0;
  for (final rawTag in video.hashtags) {
    final normalized = rawTag.trim().toLowerCase().replaceFirst('#', '');
    if (priorityTags.contains(normalized)) {
      score += 2;
    }
  }
  return score;
}

final RegExp _inlineHashtagPattern = RegExp(r'(?:^|\s)#[a-zA-Z0-9_]+');
final RegExp _multiSpacePattern = RegExp(r'\s+');

/// Returns a clean human-readable title for a tutorial [video].
String tutorialDisplayTitle(VideoEvent video) {
  final rawTitle = video.title?.trim();
  if (rawTitle != null && rawTitle.isNotEmpty) {
    return rawTitle;
  }
  final firstLine = _cleanCaptionLines(video.content).firstOrNull;
  if (firstLine != null && firstLine.isNotEmpty) {
    return firstLine;
  }
  return '';
}

/// Returns a concise, hashtag-free summary caption for a tutorial [video],
/// or an empty string if the caption only repeats the title or hashtags.
String tutorialSummaryCaption(VideoEvent video) {
  final title = tutorialDisplayTitle(video).toLowerCase();
  final lines = _cleanCaptionLines(video.content);
  final usefulLines = <String>[];
  for (final line in lines) {
    if (line.toLowerCase() == title) continue;
    usefulLines.add(line);
  }
  return usefulLines.join(' ');
}

List<String> _cleanCaptionLines(String content) {
  final result = <String>[];
  for (final rawLine in content.split('\n')) {
    final withoutTags = rawLine
        .replaceAll(_inlineHashtagPattern, ' ')
        .replaceAll(_multiSpacePattern, ' ')
        .trim();
    if (withoutTags.isNotEmpty) {
      result.add(withoutTags);
    }
  }
  return result;
}
