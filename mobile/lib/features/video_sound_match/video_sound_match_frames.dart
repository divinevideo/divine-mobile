// ABOUTME: Reads a few frames spread over the editor's clips to find sounds
// ABOUTME: that fit them, without rendering the video.

import 'dart:typed_data';
import 'dart:ui';

import 'package:openvine/models/divine_video_clip.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

/// How many frames of a video are looked at.
const videoSoundMatchFrameCount = 4;

/// Where to read frames from [clips]: [videoSoundMatchFrameCount] points
/// spread evenly over the part of the video that plays, each as a position
/// in its clip's own file. Clips with no video file, such as stop motion
/// still being assembled, and clips trimmed to nothing are skipped.
List<({DivineVideoClip clip, List<Duration> timestamps})>
videoSoundMatchSamples(List<DivineVideoClip> clips) {
  final playing = [
    for (final clip in clips)
      if (clip.video != null && clip.trimmedDuration > Duration.zero) clip,
  ];
  final total = playing.fold(
    Duration.zero,
    (sum, clip) => sum + clip.trimmedDuration,
  );
  if (total == Duration.zero) return const [];

  final samples = <({DivineVideoClip clip, List<Duration> timestamps})>[];
  var clipStart = Duration.zero;
  var point = 0;
  for (final clip in playing) {
    final clipEnd = clipStart + clip.trimmedDuration;
    final timestamps = <Duration>[];
    while (point < videoSoundMatchFrameCount) {
      // The middle of each of the equal parts the video is cut into.
      final at = total * ((point + 0.5) / videoSoundMatchFrameCount);
      if (at >= clipEnd) break;
      timestamps.add(clip.trimStart + (at - clipStart));
      point++;
    }
    if (timestamps.isNotEmpty) {
      samples.add((clip: clip, timestamps: timestamps));
    }
    clipStart = clipEnd;
  }
  return samples;
}

/// The frames [videoSoundMatchSamples] picks, small JPEGs read from the
/// clips' files on the device.
Future<List<Uint8List>> loadVideoSoundMatchFrames(
  List<DivineVideoClip> clips,
) async => [
  for (final sample in videoSoundMatchSamples(clips))
    ...await ProVideoEditor.instance.getThumbnails(
      ThumbnailConfigs(
        video: sample.clip.video!,
        outputSize: const Size.square(384),
        jpegQuality: 70,
        timestamps: sample.timestamps,
      ),
    ),
];
