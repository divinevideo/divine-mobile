import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_recorder/loop_start_frame/loop_start_frame_cubit.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  DivineVideoClip clip({String path = '/path/to/first.mp4'}) => DivineVideoClip(
    id: 'first',
    video: EditorVideo.file(path),
    duration: const Duration(seconds: 3),
    recordedAt: DateTime(2026),
    targetAspectRatio: .vertical,
    originalAspectRatio: 9 / 16,
    trimStart: const Duration(milliseconds: 400),
  );

  final frame = Uint8List.fromList(const [0xFF, 0xD8, 0xFF]);

  group(LoopStartFrameCubit, () {
    test('starts without a frame', () {
      final cubit = LoopStartFrameCubit(
        clip: clip(),
        frameExtractor: (_) => Completer<Uint8List?>().future,
      );
      addTearDown(cubit.close);

      expect(cubit.state, isA<LoopStartFrameExtracting>());
    });

    blocTest<LoopStartFrameCubit, LoopStartFrameState>(
      'extracts the frame of the clip it was made for',
      build: () => LoopStartFrameCubit(
        clip: clip(),
        frameExtractor: (clip) async =>
            clip.id == 'first' && clip.trimStart.inMilliseconds == 400
            ? frame
            : null,
      ),
      expect: () => [
        isA<LoopStartFrameExtracted>().having(
          (state) => state.bytes,
          'bytes',
          frame,
        ),
      ],
    );

    blocTest<LoopStartFrameCubit, LoopStartFrameState>(
      'has none when nothing could be extracted',
      build: () => LoopStartFrameCubit(
        clip: clip(),
        frameExtractor: (_) async => null,
      ),
      expect: () => [isA<LoopStartFrameUnavailable>()],
    );

    blocTest<LoopStartFrameCubit, LoopStartFrameState>(
      'has none when the frame has no bytes',
      build: () => LoopStartFrameCubit(
        clip: clip(),
        frameExtractor: (_) async => Uint8List(0),
      ),
      expect: () => [isA<LoopStartFrameUnavailable>()],
    );

    blocTest<LoopStartFrameCubit, LoopStartFrameState>(
      'reports a failed extraction and has none',
      build: () => LoopStartFrameCubit(
        clip: clip(),
        frameExtractor: (_) async =>
            throw const FileSystemException('video gone'),
      ),
      expect: () => [isA<LoopStartFrameUnavailable>()],
      errors: () => [isA<FileSystemException>()],
    );

    test('drops a frame that arrives after close', () async {
      final extraction = Completer<Uint8List?>();
      final cubit = LoopStartFrameCubit(
        clip: clip(),
        frameExtractor: (_) => extraction.future,
      );

      await cubit.close();
      extraction.complete(frame);
      await pumpEventQueue();

      expect(cubit.state, isA<LoopStartFrameExtracting>());
    });

    group('startsLike', () {
      late LoopStartFrameCubit cubit;

      setUp(() {
        cubit = LoopStartFrameCubit(
          clip: clip(),
          frameExtractor: (_) async => null,
        );
      });

      tearDown(() => cubit.close());

      test('holds for an edit that keeps the first frame', () {
        expect(cubit.startsLike(clip().copyWith(volume: 0.5)), isTrue);
      });

      test('ends when the start is trimmed', () {
        expect(
          cubit.startsLike(
            clip().copyWith(trimStart: const Duration(seconds: 1)),
          ),
          isFalse,
        );
      });

      test('ends when another file takes the place', () {
        expect(cubit.startsLike(clip(path: '/path/to/other.mp4')), isFalse);
      });
    });
  });
}
