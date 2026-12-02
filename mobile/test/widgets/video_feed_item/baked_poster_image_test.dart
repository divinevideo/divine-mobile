import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/video_feed_item/baked_poster_image.dart';
import 'package:unified_logger/unified_logger.dart';

import 'poster_fixtures.dart';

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

/// Fails its first load and decodes [bytes] on every later one.
class _FailsOnce extends ImageProvider<_FailsOnce> {
  _FailsOnce(this.bytes);

  final Uint8List bytes;
  int loads = 0;

  @override
  Future<_FailsOnce> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_FailsOnce key, ImageDecoderCallback decode) {
    loads++;
    if (loads == 1) {
      return OneFrameImageStreamCompleter(
        Future<ImageInfo>.error(StateError('offline')),
      );
    }
    final image = MemoryImage(bytes);
    return image.loadImage(image, decode);
  }
}

/// Records whether the bake disposes the codec and frame it was handed.
class _SpyCodec implements ui.Codec {
  _SpyCodec(this._inner);

  final ui.Codec _inner;
  ui.Image? decodedFrame;
  bool disposed = false;

  @override
  int get frameCount => _inner.frameCount;

  @override
  int get repetitionCount => _inner.repetitionCount;

  @override
  Future<ui.FrameInfo> getNextFrame() async {
    final frame = await _inner.getNextFrame();
    decodedFrame = frame.image;
    return frame;
  }

  @override
  void dispose() {
    disposed = true;
    _inner.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group(BakedPosterImage, () {
    test('compares equal by source, band and bitmap size', () {
      final source = MemoryImage(Uint8List(1));
      const band = Size(360, 100);
      final poster = BakedPosterImage(source, band, 96, 96);

      expect(poster, BakedPosterImage(source, band, 96, 96));
      expect(poster.hashCode, BakedPosterImage(source, band, 96, 96).hashCode);
      expect(
        poster,
        isNot(BakedPosterImage(source, const Size(100, 360), 96, 96)),
      );
      expect(poster, isNot(BakedPosterImage(source, band, 48, 96)));
      expect(poster, isNot(BakedPosterImage(source, band, 96, 48)));
      expect(
        poster,
        isNot(BakedPosterImage(MemoryImage(Uint8List(1)), band, 96, 96)),
      );
    });
    test(
      'evicts the baked band when its source fails, so a later resolve retries',
      () async {
        final source = _FailsOnce(await stripedPosterPng());
        final poster = BakedPosterImage(source, const Size(360, 100), 96, 96);

        await expectLater(
          readFirstFrame(poster.resolve(ImageConfiguration.empty)),
          throwsStateError,
        );
        await pumpEventQueue();
        final retried = await readFirstFrame(
          poster.resolve(ImageConfiguration.empty),
        );
        addTearDown(retried.dispose);

        expect(source.loads, 2);
      },
    );
    test('disposes the decoded source frame and codec once baked', () async {
      final bytes = await stripedPosterPng();
      _SpyCodec? spy;
      Future<ui.Codec> decode(
        ui.ImmutableBuffer buffer, {
        ui.TargetImageSizeCallback? getTargetSize,
      }) async => spy = _SpyCodec(
        await ui.instantiateImageCodecWithSize(
          buffer,
          getTargetSize: getTargetSize,
        ),
      );
      final poster = BakedPosterImage(
        MemoryImage(bytes),
        const Size(360, 100),
        96,
        96,
      );
      final key = await poster.obtainKey(ImageConfiguration.empty);

      final baked = await readFirstFrame(
        ImageStream()..setCompleter(poster.loadImage(key, decode)),
      );
      addTearDown(baked.dispose);
      await pumpEventQueue();

      expect(spy!.decodedFrame!.debugDisposed, isTrue);
      expect(spy!.disposed, isTrue);
    });
    test('logs a bake that fails and still fails the stream', () async {
      final logs = LogCaptureService();
      await logs.clearAllLogs();
      addTearDown(logs.clearAllLogs);
      final source = MemoryImage(await stripedPosterPng());

      // A zero-size bitmap makes Picture.toImage reject inside the bake.
      final stream = BakedPosterImage(
        source,
        const Size(360, 100),
        0,
        0,
      ).resolve(ImageConfiguration.empty);
      await expectLater(readFirstFrame(stream), throwsA(anything));

      final entries = logs.getRecentLogs().where(
        (entry) => entry.name == 'BakedPosterImage',
      );
      expect(entries, hasLength(1));
      expect(entries.single.level, LogLevel.warning);
      expect(entries.single.error, isNotNull);
    });
    test('equal bands share the cropped half-alpha image, resizing changes the crop', () async {
      final source = MemoryImage(await stripedPosterPng());
      ImageStream band(Size size) => BakedPosterImage(
        source,
        size,
        96,
        96,
      ).resolve(ImageConfiguration.empty);
      final upper = await readFirstFrame(band(const Size(360, 100)));
      addTearDown(upper.dispose);
      final lower = await readFirstFrame(band(const Size(360, 100)));
      addTearDown(lower.dispose);
      expect(upper.image.isCloneOf(lower.image), isTrue);
      final tall = await readFirstFrame(band(const Size(100, 360)));
      addTearDown(tall.dispose);
      expect(upper.image.isCloneOf(tall.image), isFalse);

      final bytes = (await upper.image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      ))!;
      int channel(int x, int y, int offset) =>
          bytes.getUint8((y * 96 + x) * 4 + offset);
      // The 30 logical-pixel sigma is eight baked pixels on X (30 × 96 / 360).
      // The band centre stays near half-alpha, the outer edge fades out.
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
        final bytes = (await tester.runAsync(stripedPosterPng))!;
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
        // Different sources must never share a cache entry.
        expect(
          await old.obtainKey(ImageConfiguration.empty),
          isNot(await current.obtainKey(ImageConfiguration.empty)),
        );
        Widget poster(BakedPosterImage provider) =>
            Image(image: provider, excludeFromSemantics: true);
        late Future<ImageInfo> oldResult;
        final loaded = (await tester.runAsync(() {
          oldResult = readFirstFrame(old.resolve(ImageConfiguration.empty));
          return readFirstFrame(current.resolve(ImageConfiguration.empty));
        }))!;
        addTearDown(loaded.dispose);
        await tester.pumpWidget(poster(old));
        expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNull);
        await tester.pumpWidget(poster(current));
        final late = (await tester.runAsync(() {
          gate.complete();
          return oldResult;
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
