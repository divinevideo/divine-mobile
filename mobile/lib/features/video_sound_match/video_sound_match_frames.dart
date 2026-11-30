// ABOUTME: Reads a few frames spread over the editor's clips to find sounds
// ABOUTME: that fit them, without rendering the video.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:openvine/models/divine_video_clip.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:sounds_repository/sounds_repository.dart' show VideoLook;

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

/// How wide and high a copy of each frame [videoSoundMatchLook] averages.
const _lookSide = 24;

/// How [frames] look together: the average brightness and colour of a
/// [_lookSide]-pixel copy of each. Frames that do not decode are left out,
/// and with none the video looks plain.
Future<VideoLook> videoSoundMatchLook(List<Uint8List> frames) async {
  var luma = 0.0;
  var chroma = 0.0;
  var pixels = 0;
  for (final frame in frames) {
    final ByteData? data;
    try {
      final codec = await instantiateImageCodec(
        frame,
        targetWidth: _lookSide,
        targetHeight: _lookSide,
      );
      final image = (await codec.getNextFrame()).image;
      // Raw RGBA, the default.
      data = await image.toByteData();
      image.dispose();
      codec.dispose();
    } on Exception {
      // Not an image the engine can read; the other frames still count.
      continue;
    }
    if (data == null) continue;
    for (var i = 0; i + 3 < data.lengthInBytes; i += 4) {
      final r = data.getUint8(i) / 255;
      final g = data.getUint8(i + 1) / 255;
      final b = data.getUint8(i + 2) / 255;
      luma += 0.2126 * r + 0.7152 * g + 0.0722 * b;
      chroma += max(r, max(g, b)) - min(r, min(g, b));
      pixels++;
    }
  }
  if (pixels == 0) return VideoLook.plain;
  return VideoLook.of(luma: luma / pixels, chroma: chroma / pixels);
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
