// ABOUTME: Tests the picture in blocks on the draw editor's pixelate card:
// ABOUTME: how large the blocks are and that they follow a new size.

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_pixelated_picture.dart';

/// Hands out one picture and counts how often it is loaded.
class _Picture extends ImageProvider<_Picture> {
  _Picture(this.picture);

  final ui.Image picture;
  int loads = 0;

  @override
  Future<_Picture> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_Picture key, ImageDecoderCallback decode) {
    loads++;
    return OneFrameImageStreamCompleter(
      SynchronousFuture(ImageInfo(image: picture.clone())),
    );
  }
}

void main() {
  group(VideoEditorPixelatedPicture, () {
    const side = 60;

    /// A picture that gets lighter from left to right, one step per pixel.
    Future<ui.Image> gradient() async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (var x = 0; x < side; x++) {
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), 0, 1, side.toDouble()),
          Paint()..color = Color.fromARGB(255, x * 4, x * 4, x * 4),
        );
      }
      return recorder.endRecording().toImage(side, side);
    }

    /// Shows [picture] at [blockSize] and returns the columns at which the
    /// color changes in its middle row.
    Future<List<int>> edgesAt(
      WidgetTester tester,
      _Picture picture,
      double blockSize,
    ) async {
      await tester.pumpWidget(
        Center(
          child: RepaintBoundary(
            child: SizedBox.square(
              dimension: side.toDouble(),
              child: VideoEditorPixelatedPicture(
                image: picture,
                blockSize: blockSize,
              ),
            ),
          ),
        ),
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary),
      );
      final pixels = await tester.runAsync<ByteData?>(() async {
        final image = await boundary.toImage();
        try {
          return await image.toByteData();
        } finally {
          image.dispose();
        }
      });
      int valueAt(int x) => pixels!.getUint8((side ~/ 2 * side + x) * 4);
      return [
        for (var x = 1; x < side; x++)
          if (valueAt(x) != valueAt(x - 1)) x,
      ];
    }

    testWidgets('shows blocks of the given size from its left edge on', (
      tester,
    ) async {
      final picture = _Picture((await tester.runAsync(gradient))!);

      expect(await edgesAt(tester, picture, 20), [20, 40]);
    });

    testWidgets('follows a new block size without loading the picture again', (
      tester,
    ) async {
      final picture = _Picture((await tester.runAsync(gradient))!);

      expect(await edgesAt(tester, picture, 20), [20, 40]);
      expect(await edgesAt(tester, picture, 15), [15, 30, 45]);
      // Between two whole numbers of blocks: the last one is cut off.
      expect(await edgesAt(tester, picture, 25), [25, 50]);
      expect(picture.loads, 1);
    });
  });
}
