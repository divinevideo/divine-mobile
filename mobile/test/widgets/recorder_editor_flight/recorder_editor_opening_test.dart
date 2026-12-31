import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/recorder_start_frame_provider.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group(RecorderEditorOpening, () {
    final frame = Uint8List.fromList([1, 2, 3]);

    DivineVideoClip clip({String? thumbnailPath = '/take.jpg'}) =>
        DivineVideoClip(
          id: 'clip',
          video: EditorVideo.file('/take.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: thumbnailPath,
        );

    RecorderEditorOpening openingWith(
      Future<Uint8List?> extraction, {
      String? thumbnailPath = '/take.jpg',
    }) => RecorderEditorOpening(
      firstClip: clip(thumbnailPath: thumbnailPath),
      startFrame: RecorderStartFrame(extract: (_) => extraction),
    );

    group('picture', () {
      test('is the frame the video starts on', () async {
        final opening = openingWith(Future.value(frame));
        await pumpEventQueue();

        expect(
          opening.picture,
          isA<MemoryImage>().having((image) => image.bytes, 'bytes', frame),
        );
      });

      test('is the thumbnail while that frame is not there', () {
        final opening = openingWith(Completer<Uint8List?>().future);

        expect(
          opening.picture,
          isA<FileImage>().having(
            (image) => image.file.path,
            'path',
            '/take.jpg',
          ),
        );
      });

      test('is null with neither', () {
        final opening = openingWith(
          Completer<Uint8List?>().future,
          thumbnailPath: null,
        );

        expect(opening.picture, isNull);
      });
    });

    group('loadStartFrame', () {
      test('completes without a frame when the extraction fails', () async {
        final opening = openingWith(Future.error(StateError('no frame')));

        expect(await opening.loadStartFrame(), isNull);
      });
    });

    group('startFrameOf', () {
      test("gives the editor's loading picture the same bytes, which finds "
          'them decoded', () async {
        final opening = openingWith(Future.value(frame));

        expect(await opening.startFrameOf(clip()), same(frame));
      });
    });
  });
}
