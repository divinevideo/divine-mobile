import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/features/video_sound_match/video_sound_match_frames.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:sounds_repository/sounds_repository.dart' show VideoLook;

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

/// A PNG of [color] filling 48 by 48 pixels, as a frame would arrive.
Future<Uint8List> _frame(Color color) async {
  final recorder = PictureRecorder();
  Canvas(recorder).drawColor(color, BlendMode.src);
  final image = await recorder.endRecording().toImage(48, 48);
  final data = await image.toByteData(format: ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  group('videoSoundMatchLook', () {
    testWidgets('reads dim frames as dark', (tester) async {
      final look = await tester.runAsync(
        () async => videoSoundMatchLook([
          await _frame(const Color(0xFF202020)),
          await _frame(const Color(0xFF303030)),
        ]),
      );

      expect(look, VideoLook.dark);
    });

    testWidgets('reads bright, colourful frames as vivid', (tester) async {
      final look = await tester.runAsync(
        () async =>
            videoSoundMatchLook([await _frame(const Color(0xFFFFB020))]),
      );

      expect(look, VideoLook.vivid);
    });

    testWidgets('reads bright grey frames as plain', (tester) async {
      final look = await tester.runAsync(
        () async =>
            videoSoundMatchLook([await _frame(const Color(0xFFB0B0B0))]),
      );

      expect(look, VideoLook.plain);
    });

    testWidgets('leaves out a frame that is not an image', (tester) async {
      final look = await tester.runAsync(
        () async => videoSoundMatchLook([
          Uint8List.fromList([1, 2, 3]),
          await _frame(const Color(0xFF202020)),
        ]),
      );

      expect(look, VideoLook.dark);
    });

    testWidgets('reads no frames as plain', (tester) async {
      final look = await tester.runAsync(
        () => videoSoundMatchLook([
          Uint8List.fromList([1, 2, 3]),
        ]),
      );

      expect(look, VideoLook.plain);
    });
  });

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
