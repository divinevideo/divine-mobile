import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/features/video_sound_match/video_sound_match_frames.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

DivineVideoClip _clip(
  String id,
  Duration duration, {
  Duration trimStart = Duration.zero,
  Duration trimEnd = Duration.zero,
  bool hasVideo = true,
}) => DivineVideoClip(
  id: id,
  video: hasVideo ? EditorVideo.file('/$id.mp4') : null,
  stopMotionFrames: hasVideo
      ? null
      : const [
          StopMotionClipFrame(
            path: '/frame.jpg',
            duration: Duration(seconds: 4),
          ),
        ],
  duration: duration,
  recordedAt: DateTime.utc(2026),
  targetAspectRatio: .vertical,
  originalAspectRatio: 9 / 16,
  trimStart: trimStart,
  trimEnd: trimEnd,
);

void main() {
  group('videoSoundMatchSamples', () {
    test('spreads the frames evenly over one clip', () {
      final samples = videoSoundMatchSamples([
        _clip('a', const Duration(seconds: 8)),
      ]);

      expect(samples.single.clip.id, 'a');
      expect(samples.single.timestamps, const [
        Duration(seconds: 1),
        Duration(seconds: 3),
        Duration(seconds: 5),
        Duration(seconds: 7),
      ]);
    });

    test('spreads them over the part of each clip that plays', () {
      final samples = videoSoundMatchSamples([
        // Plays 2 s to 4 s of its file.
        _clip(
          'a',
          const Duration(seconds: 6),
          trimStart: const Duration(seconds: 2),
          trimEnd: const Duration(seconds: 2),
        ),
        _clip('b', const Duration(seconds: 6)),
      ]);

      expect(samples.map((sample) => sample.clip.id), ['a', 'b']);
      expect(samples[0].timestamps, const [Duration(seconds: 3)]);
      expect(samples[1].timestamps, const [
        Duration(seconds: 1),
        Duration(seconds: 3),
        Duration(seconds: 5),
      ]);
    });

    test('skips clips without a video file or trimmed to nothing', () {
      final samples = videoSoundMatchSamples([
        _clip('stop motion', const Duration(seconds: 4), hasVideo: false),
        _clip(
          'trimmed away',
          const Duration(seconds: 2),
          trimStart: const Duration(seconds: 2),
        ),
        _clip('c', const Duration(seconds: 4)),
      ]);

      expect(samples.map((sample) => sample.clip.id), ['c']);
      expect(samples.single.timestamps, hasLength(videoSoundMatchFrameCount));
    });

    test('reads nothing from a video with nothing to play', () {
      expect(videoSoundMatchSamples(const []), isEmpty);
    });
  });
}
