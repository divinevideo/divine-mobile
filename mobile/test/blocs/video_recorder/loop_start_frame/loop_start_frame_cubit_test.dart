import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_recorder/loop_start_frame/loop_start_frame_cubit.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  DivineVideoClip clip() => DivineVideoClip(
    id: 'first',
    video: EditorVideo.file('/path/to/first.mp4'),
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

      expect(cubit.state, isNull);
    });

    blocTest<LoopStartFrameCubit, Uint8List?>(
      'extracts the frame of the clip it was made for',
      build: () => LoopStartFrameCubit(
        clip: clip(),
        frameExtractor: (clip) async =>
            clip.id == 'first' && clip.trimStart.inMilliseconds == 400
            ? frame
            : null,
      ),
      expect: () => [frame],
    );

    blocTest<LoopStartFrameCubit, Uint8List?>(
      'stays empty when there is no frame',
      build: () => LoopStartFrameCubit(
        clip: clip(),
        frameExtractor: (_) async => null,
      ),
      expect: () => const <Uint8List?>[],
    );

    blocTest<LoopStartFrameCubit, Uint8List?>(
      'stays empty when the frame has no bytes',
      build: () => LoopStartFrameCubit(
        clip: clip(),
        frameExtractor: (_) async => Uint8List(0),
      ),
      expect: () => const <Uint8List?>[],
    );

    blocTest<LoopStartFrameCubit, Uint8List?>(
      'reports a failed extraction and stays empty',
      build: () => LoopStartFrameCubit(
        clip: clip(),
        frameExtractor: (_) async =>
            throw const FileSystemException('video gone'),
      ),
      expect: () => const <Uint8List?>[],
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

      expect(cubit.state, isNull);
    });
  });
}
