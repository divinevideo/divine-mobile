import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/providers/recorder_start_frame_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group(RecorderStartFrame, () {
    final video = EditorVideo.file('/take.mp4');
    final frame = Uint8List.fromList([1, 2, 3]);

    DivineVideoClip clip({
      EditorVideo? video,
      Duration trimStart = Duration.zero,
      List<StopMotionClipFrame>? stopMotionFrames,
    }) => DivineVideoClip(
      id: 'clip',
      video: video,
      stopMotionFrames: stopMotionFrames,
      duration: const Duration(seconds: 2),
      recordedAt: DateTime(2026),
      targetAspectRatio: .vertical,
      originalAspectRatio: 9 / 16,
      trimStart: trimStart,
    );

    group('prepare', () {
      test('has the frame ready before anyone asks for it', () async {
        var extractions = 0;
        final first = clip(video: video);
        final startFrame = RecorderStartFrame(
          extract: (_) async {
            extractions++;
            return frame;
          },
        )..prepare(first);
        expect(startFrame.readyFor(first), isNull);

        await pumpEventQueue();

        expect(startFrame.readyFor(first), same(frame));
        expect(await startFrame.of(first), same(frame));
        expect(extractions, equals(1));
      });

      test('leaves a stop motion alone', () {
        RecorderStartFrame(
          extract: (_) => fail('has no video to extract from'),
        ).prepare(
          clip(
            stopMotionFrames: const [
              StopMotionClipFrame(
                path: '/still.jpg',
                duration: Duration(milliseconds: 100),
              ),
            ],
          ),
        );
      });
    });

    group('of', () {
      test('extracts anew for a clip that starts elsewhere', () async {
        final extracted = <Duration>[];
        final startFrame = RecorderStartFrame(
          extract: (clip) async {
            extracted.add(clip.trimStart);
            return frame;
          },
        );
        final trimmed = clip(
          video: video,
          trimStart: const Duration(seconds: 1),
        );
        await startFrame.of(clip(video: video));

        await startFrame.of(trimmed);

        expect(extracted, [Duration.zero, const Duration(seconds: 1)]);
        expect(startFrame.readyFor(clip(video: video)), isNull);
        expect(startFrame.readyFor(trimmed), same(frame));
      });

      test('tries again after a failure nobody listened to', () async {
        var attempts = 0;
        final first = clip(video: video);
        final startFrame = RecorderStartFrame(
          extract: (_) async =>
              ++attempts == 1 ? throw StateError('no frame') : frame,
        )..prepare(first);
        // An unhandled error would fail this test here.
        await pumpEventQueue();
        expect(startFrame.readyFor(first), isNull);

        expect(await startFrame.of(first), same(frame));
      });

      test('ignores a frame that comes after the first clip changed', () async {
        final slow = Completer<Uint8List?>();
        final old = clip(video: video);
        final current = clip(video: EditorVideo.file('/other.mp4'));
        final startFrame = RecorderStartFrame(
          extract: (clip) =>
              identical(clip, old) ? slow.future : Future.value(frame),
        )..prepare(old);
        await startFrame.of(current);

        slow.complete(Uint8List.fromList([9]));
        await pumpEventQueue();

        expect(startFrame.readyFor(current), same(frame));
      });
    });
  });
}
