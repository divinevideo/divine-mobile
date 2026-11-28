import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/video_feed_item/baked_poster_image.dart';

class _GatedSource extends MemoryImage {
  const _GatedSource(super.bytes, this.ready);
  final Future<void> ready;

  @override
  ImageStreamCompleter loadImage(
    MemoryImage key,
    ImageDecoderCallback decode,
  ) => super.loadImage(key, (buffer, {getTargetSize}) async {
    await ready;
    return decode(buffer, getTargetSize: getTargetSize);
  });
}

Future<Uint8List> _stripedPoster() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  // A wide band crops away the green caps and preserves the red/blue boundary.
  canvas
    ..drawColor(const Color(0xff00ff00), BlendMode.src)
    ..drawRect(
      const Rect.fromLTWH(0, 32, 48, 32),
      Paint()..color = const Color(0xffff0000),
    )
    ..drawRect(
      const Rect.fromLTWH(48, 32, 48, 32),
      Paint()..color = const Color(0xff0000ff),
    );
  final picture = recorder.endRecording();
  final image = picture.toImageSync(96, 96);
  picture.dispose();
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

Future<ImageInfo> _read(ImageStream stream) async {
  final ready = Completer<ImageInfo>();
  final listener = ImageStreamListener(
    (image, _) => ready.complete(image),
    onError: ready.completeError,
  );
  stream.addListener(listener);
  try {
    return await ready.future;
  } finally {
    stream.removeListener(listener);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group(BakedPosterImage, () {
    test('equal bands share the cropped half-alpha image, resizing changes the crop', () async {
      final source = MemoryImage(await _stripedPoster());
      ImageStream band(Size size) => BakedPosterImage(
        source,
        size,
        96,
        96,
      ).resolve(ImageConfiguration.empty);
      final upper = await _read(band(const Size(360, 100)));
      addTearDown(upper.dispose);
      final lower = await _read(band(const Size(360, 100)));
      addTearDown(lower.dispose);
      expect(upper.image.isCloneOf(lower.image), isTrue);
      final tall = await _read(band(const Size(100, 360)));
      addTearDown(tall.dispose);
      expect(upper.image.isCloneOf(tall.image), isFalse);

      final bytes = (await upper.image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      ))!;
      int channel(int x, int y, int offset) =>
          bytes.getUint8((y * 96 + x) * 4 + offset);
      // The 30 logical-pixel kernel spans about eight baked pixels on X. The
      // band centre stays near half-alpha, the outer edge fades into the base.
      expect(channel(30, 48, 0), greaterThan(230));
      expect(channel(30, 48, 1), lessThan(5));
      expect(channel(48, 48, 2), inInclusiveRange(110, 155));
      expect(channel(66, 48, 2), greaterThan(230));
      expect(channel(48, 48, 3), inInclusiveRange(106, 128));
      expect(channel(48, 0, 3), inInclusiveRange(49, 80));
      final tallBytes = (await tall.image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      ))!;
      expect(tallBytes.getUint8((16 * 96 + 48) * 4 + 1), greaterThan(225));
    });
    testWidgets(
      'a late bake from the previous source cannot replace the current image',
      (tester) async {
        final gate = Completer<void>();
        final bytes = (await tester.runAsync(_stripedPoster))!;
        const size = Size(360, 100);
        final old = BakedPosterImage(
          _GatedSource(bytes, gate.future),
          size,
          96,
          96,
        );
        final current = BakedPosterImage(
          MemoryImage(Uint8List.fromList(bytes)),
          size,
          96,
          96,
        );
        Widget poster(BakedPosterImage provider) =>
            Image(image: provider, excludeFromSemantics: true);
        await tester.pumpWidget(poster(old));
        expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNull);
        await tester.pumpWidget(poster(current));
        final loaded = (await tester.runAsync(
          () => _read(current.resolve(ImageConfiguration.empty)),
        ))!;
        addTearDown(loaded.dispose);
        await tester.pump();
        final late = (await tester.runAsync(() {
          gate.complete();
          return _read(old.resolve(ImageConfiguration.empty));
        }))!;
        addTearDown(late.dispose);
        await tester.pump();
        expect(late.image.isCloneOf(loaded.image), isFalse);
        expect(
          tester
              .widget<RawImage>(find.byType(RawImage))
              .image!
              .isCloneOf(loaded.image),
          isTrue,
        );
      },
    );
  });
}
