import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_feed_item/baked_poster_image.dart';
import 'package:openvine/widgets/video_feed_item/blurred_video_backdrop.dart';
import 'package:openvine/widgets/video_metadata/metadata_hero_corners.dart';
import 'package:unified_logger/unified_logger.dart';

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
        final source = _FailsOnce(await _stripedPoster());
        final poster = BakedPosterImage(source, const Size(360, 100), 96, 96);

        await expectLater(
          _read(poster.resolve(ImageConfiguration.empty)),
          throwsStateError,
        );
        await pumpEventQueue();
        final retried = await _read(poster.resolve(ImageConfiguration.empty));
        addTearDown(retried.dispose);

        expect(source.loads, 2);
      },
    );
    test('logs a bake that fails and still fails the stream', () async {
      final logs = LogCaptureService();
      await logs.clearAllLogs();
      addTearDown(logs.clearAllLogs);
      final source = MemoryImage(await _stripedPoster());

      // A zero-size bitmap makes Picture.toImage reject inside the bake.
      final stream = BakedPosterImage(
        source,
        const Size(360, 100),
        0,
        0,
      ).resolve(ImageConfiguration.empty);
      await expectLater(_read(stream), throwsA(anything));

      final entries = logs.getRecentLogs().where(
        (entry) => entry.name == 'BakedPosterImage',
      );
      expect(entries, hasLength(1));
      expect(entries.single.level, LogLevel.warning);
      expect(entries.single.error, isNotNull);
    });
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
        late Future<ImageInfo> oldResult;
        final loaded = (await tester.runAsync(() {
          oldResult = _read(old.resolve(ImageConfiguration.empty));
          return _read(current.resolve(ImageConfiguration.empty));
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
    testWidgets(
      'a loaded metadata Hero stretches its current poster throughout its flight',
      (tester) async {
        final data = (await tester.runAsync(_stripedPoster))!;
        final dir = Directory.systemTemp.createTempSync('metadata-poster-');
        addTearDown(() => dir.deleteSync(recursive: true));
        final path = File('${dir.path}/poster.png')..writeAsBytesSync(data);
        BakedPosterImage at(Size band) => BakedPosterImage(
          ResizeImage(
            FileImage(path),
            width: 96,
            height: 96,
            policy: ResizeImagePolicy.fit,
          ),
          band,
          96,
          96,
        );
        final initial = at(const Size(360, 140));
        final destination = at(const Size(480, 115));
        final finalFrame = (await tester.runAsync(
          () => _read(destination.resolve(ImageConfiguration.empty)),
        ))!;
        addTearDown(finalFrame.dispose);
        final source = ValueNotifier(path.path);
        addTearDown(source.dispose);
        final loaded = (await tester.runAsync(
          () => _read(initial.resolve(ImageConfiguration.empty)),
        ))!;
        addTearDown(loaded.dispose);
        final nav = GlobalKey<NavigatorState>();
        Widget hero(Size size) => Center(
          child: SizedBox.fromSize(
            size: size,
            child: Hero(
              tag: 'metadata-preview',
              flightShuttleBuilder: (_, animation, _, _, to) =>
                  MetadataHeroCorners(
                    animation: animation,
                    destinationBorderRadius: BorderRadius.zero,
                    child: (to.widget as Hero).child,
                  ),
              child: ValueListenableBuilder<String>(
                valueListenable: source,
                builder: (_, file, _) => BlurredVideoBackdrop(
                  filePath: file,
                  videoAspectRatio: 4 / 3,
                ),
              ),
            ),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            navigatorKey: nav,
            home: hero(const Size(360, 550)),
          ),
        );
        await tester.pumpAndSettle();
        nav.currentState!.push<void>(
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => hero(const Size(480, 590)),
          ),
        );
        await tester.pump();
        await tester.pump();
        final shuttle = find.byType(MetadataHeroCorners);
        final bar = find
            .descendant(of: shuttle, matching: find.byType(Image))
            .first;
        final bitmap = find
            .descendant(of: shuttle, matching: find.byType(RawImage))
            .first;
        BakedPosterImage provider() =>
            tester.widget<Image>(bar).image as BakedPosterImage;
        final flightStart = provider();
        expect(flightStart.layout, initial.layout);
        await tester.pump();
        expect(
          tester.widget<RawImage>(bitmap).image!.isCloneOf(loaded.image),
          isTrue,
        );
        final widths = <double>{};
        final bakes = <Size>{};
        for (var frame = 0; frame < 10; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          widths.add(tester.getSize(shuttle).width);
          bakes.add(provider().layout);
          expect(
            tester.widget<RawImage>(bitmap).image?.isCloneOf(loaded.image),
            isTrue,
          );
        }
        expect(widths, hasLength(10));
        expect(bakes, {flightStart.layout});
        await tester.pumpAndSettle();
        final target =
            tester.widget<Image>(find.byType(Image).first).image
                as BakedPosterImage;
        expect(target.layout, destination.layout);
        ui.Image? visible() =>
            tester.widget<RawImage>(find.byType(RawImage).first).image;
        expect(visible()!.isCloneOf(finalFrame.image), isTrue);
        source.value = '${dir.path}/replacement.png';
        await tester.pump();
        expect(visible(), isNull);
      },
    );
  });
}
