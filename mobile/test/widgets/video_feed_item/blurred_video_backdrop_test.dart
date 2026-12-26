import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show SynchronousFuture, ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/blurhash_display.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_feed_item/baked_poster_image.dart';
import 'package:openvine/widgets/video_feed_item/blurred_video_backdrop.dart';
import 'package:openvine/widgets/video_metadata/metadata_hero_corners.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

import 'poster_fixtures.dart';

class _MockMediaCacheManager extends Mock implements MediaCacheManager {}

/// A centred box whose size follows [size], so a test can resize a backdrop
/// that is already on screen.
Widget _resizable(ValueListenable<Size> size, Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: ValueListenableBuilder<Size>(
      valueListenable: size,
      builder: (_, value, _) => SizedBox.fromSize(size: value, child: child),
    ),
  ),
);

/// Images drawn through the decode-time bake; web never takes that path.
Finder _bakedPosters() => find.byWidgetPredicate(
  (widget) => widget is Image && widget.image is BakedPosterImage,
);

void main() {
  group(BlurredVideoBackdrop, () {
    const testUrl = 'https://example.com/poster.jpg';
    const testBlurhash = 'L6Pj0^jE.AyE_3t7t7R**0o#DgR4';

    Widget buildWidget({
      String url = testUrl,
      String? blurhash,
      double? videoAspectRatio,
      Alignment videoAlignment = Alignment.center,
      bool useRuntimeBlur = true,
    }) {
      return WidgetsApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        color: const Color(0xFF000000),
        builder: (_, _) => SizedBox(
          width: 400,
          height: 800,
          child: BlurredVideoBackdrop(
            url: url,
            blurhash: blurhash,
            videoAspectRatio: videoAspectRatio,
            videoAlignment: videoAlignment,
            useRuntimeBlur: useRuntimeBlur,
          ),
        ),
      );
    }

    testWidgets('renders the baked network poster without live filter layers', (
      tester,
    ) async {
      await tester.pumpWidget(buildWidget());

      expect(
        tester.widget<Image>(find.byType(Image)).image,
        isA<BakedPosterImage>(),
      );
      expect(find.byType(ImageFiltered), findsNothing);
    });

    testWidgets(
      'dims the network poster without baking it when useRuntimeBlur is '
      'false',
      (tester) async {
        await tester.pumpWidget(
          WidgetsApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            color: const Color(0xFF000000),
            builder: (_, _) => const SizedBox(
              width: 400,
              height: 800,
              child: BlurredVideoBackdrop(
                url: testUrl,
                useRuntimeBlur: false,
              ),
            ),
          ),
        );

        final poster = tester.widget<VineCachedImage>(
          find.byType(VineCachedImage),
        );
        expect(poster.imageProviderBuilder, isNull);
        expect(poster.fit, BoxFit.cover);
        expect(_bakedPosters(), findsNothing);
        expect(find.byType(ClipRect), findsOneWidget);
        final opacity = tester.widget<Opacity>(find.byType(Opacity));
        expect(opacity.opacity, equals(0.25));
      },
    );

    testWidgets(
      'dims the local poster file without baking it when useRuntimeBlur is '
      'false',
      (tester) async {
        await tester.pumpWidget(
          WidgetsApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            color: const Color(0xFF000000),
            builder: (_, _) => const SizedBox(
              width: 400,
              height: 800,
              child: BlurredVideoBackdrop(
                filePath: '/tmp/poster.jpg',
                useRuntimeBlur: false,
              ),
            ),
          ),
        );

        final poster = tester.widget<ClipThumbnailImage>(
          find.byType(ClipThumbnailImage),
        );
        expect(poster.path, '/tmp/poster.jpg');
        expect(poster.fit, BoxFit.cover);
        expect(_bakedPosters(), findsNothing);
        expect(
          tester
              .widget<Opacity>(
                find.ancestor(
                  of: find.byType(ClipThumbnailImage),
                  matching: find.byType(Opacity),
                ),
              )
              .opacity,
          equals(0.25),
        );
      },
    );

    testWidgets(
      'dims the poster in each letterbox bar when useRuntimeBlur is false',
      (tester) async {
        await tester.pumpWidget(
          buildWidget(videoAspectRatio: 1, useRuntimeBlur: false),
        );

        expect(_bakedPosters(), findsNothing);
        final opacities = tester.widgetList<Opacity>(find.byType(Opacity));
        expect(opacities.map((o) => o.opacity), equals([0.25, 0.25]));
      },
    );

    testWidgets(
      'renders $BlurhashDisplay without any blur pass when a blurhash '
      'is available',
      (tester) async {
        await tester.pumpWidget(buildWidget(blurhash: testBlurhash));

        final display = tester.widget<BlurhashDisplay>(
          find.byType(BlurhashDisplay),
        );
        expect(display.blurhash, equals(testBlurhash));
        expect(display.opacity, equals(0.5));
        // The poster fallback must not mount.
        expect(find.byType(ImageFiltered), findsNothing);
        expect(find.byType(Opacity), findsNothing);
        expect(find.byType(VineCachedImage), findsNothing);
      },
    );

    testWidgets(
      'falls back to the baked poster when blurhash is empty',
      (tester) async {
        await tester.pumpWidget(buildWidget(blurhash: ''));

        expect(find.byType(BlurhashDisplay), findsNothing);
        expect(
          tester.widget<Image>(find.byType(Image)).image,
          isA<BakedPosterImage>(),
        );
      },
    );

    testWidgets(
      'renders the blurhash path without any poster url',
      (tester) async {
        await tester.pumpWidget(
          WidgetsApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            color: const Color(0xFF000000),
            builder: (_, _) => const SizedBox(
              width: 400,
              height: 800,
              child: BlurredVideoBackdrop(blurhash: testBlurhash),
            ),
          ),
        );

        expect(find.byType(BlurhashDisplay), findsOneWidget);
        expect(find.byType(VineCachedImage), findsNothing);
      },
    );

    testWidgets(
      'renders empty when neither blurhash nor url is available',
      (tester) async {
        await tester.pumpWidget(
          WidgetsApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            color: const Color(0xFF000000),
            builder: (_, _) => const SizedBox(
              width: 400,
              height: 800,
              child: BlurredVideoBackdrop(url: ''),
            ),
          ),
        );

        expect(find.byType(BlurhashDisplay), findsNothing);
        expect(find.byType(ImageFiltered), findsNothing);
        expect(find.byType(VineCachedImage), findsNothing);
      },
    );

    testWidgets(
      'blurs the local poster file when no url is available',
      (tester) async {
        // The pre-publish preview has a local thumbnail, never a poster URL.
        await tester.pumpWidget(
          WidgetsApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            color: const Color(0xFF000000),
            builder: (_, _) => const SizedBox(
              width: 400,
              height: 800,
              child: BlurredVideoBackdrop(filePath: '/tmp/poster.jpg'),
            ),
          ),
        );

        final image = tester.widget<Image>(find.byType(Image));
        final poster = image.image as BakedPosterImage;
        final sized = poster.source as ResizeImage;
        expect((sized.imageProvider as FileImage).file.path, '/tmp/poster.jpg');
        expect(sized.policy, ResizeImagePolicy.fit);
        expect(image.excludeFromSemantics, isTrue);
        expect(
          image.errorBuilder!(
            tester.element(find.byType(Image)),
            Exception(),
            null,
          ),
          isA<SizedBox>(),
        );
        expect(find.byType(ImageFiltered), findsNothing);
        expect(find.byType(VineCachedImage), findsNothing);
      },
    );

    testWidgets(
      'caps the blurred network poster decode size and isolates paint',
      (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(800, 1600)
          ..devicePixelRatio = 2;
        addTearDown(() {
          tester.view
            ..resetPhysicalSize()
            ..resetDevicePixelRatio();
        });
        await tester.pumpWidget(buildWidget());

        final image = tester.widget<VineCachedImage>(
          find.byType(VineCachedImage),
        );
        expect(image.imageUrl, equals(testUrl));
        expect(
          image.memCacheWidth,
          equals(BlurredVideoBackdrop.maxBlurredPosterDecodePx),
        );
        expect(
          image.memCacheHeight,
          equals(BlurredVideoBackdrop.maxBlurredPosterDecodePx),
        );
        expect(image.resizePolicy, ResizeImagePolicy.fit);
        expect(
          find.descendant(
            of: find.byType(BlurredVideoBackdrop),
            matching: find.ancestor(
              of: find.byType(VineCachedImage),
              matching: find.byType(RepaintBoundary),
            ),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'decodes a layout smaller than the cap at its own physical size',
      (tester) async {
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          WidgetsApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            color: const Color(0xFF000000),
            builder: (_, _) => const Center(
              child: SizedBox(
                width: 20,
                height: 40,
                child: BlurredVideoBackdrop(url: testUrl),
              ),
            ),
          ),
        );

        final image = tester.widget<VineCachedImage>(
          find.byType(VineCachedImage),
        );
        expect(image.memCacheWidth, equals(40));
        expect(image.memCacheHeight, equals(80));
      },
    );

    testWidgets('fills the band with the baked crop without a live opacity', (
      tester,
    ) async {
      await tester.pumpWidget(buildWidget());
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, isA<BakedPosterImage>());
      expect(image.fit, BoxFit.fill);
      expect(find.byType(Opacity), findsNothing);
    });

    testWidgets('errorWidget renders $SizedBox shrink when image fails', (
      tester,
    ) async {
      await tester.pumpWidget(buildWidget());

      final image = tester.widget<VineCachedImage>(
        find.byType(VineCachedImage),
      );
      final fallback = image.errorWidget!(
        tester.element(find.byType(VineCachedImage)),
        'https://example.com/fallback.jpg',
        Exception('load error'),
      );

      expect(fallback, isA<SizedBox>());
      final box = fallback as SizedBox;
      expect(box.width, equals(0));
      expect(box.height, equals(0));
    });

    group('settled poster size', () {
      const first = Size(360, 550);
      const second = Size(480, 590);

      BakedPosterImage provider(WidgetTester tester) =>
          tester.widget<Image>(find.byType(Image)).image as BakedPosterImage;

      ui.Image? visible(WidgetTester tester) =>
          tester.widget<RawImage>(find.byType(RawImage)).image;

      testWidgets(
        'keeps the file bitmap through a resize, then bakes the held size',
        (tester) async {
          final data = (await tester.runAsync(stripedPosterPng))!;
          final dir = Directory.systemTemp.createTempSync('settle-poster-');
          addTearDown(() => dir.deleteSync(recursive: true));
          final file = File('${dir.path}/poster.png')..writeAsBytesSync(data);
          final loaded = (await tester.runAsync(
            () => readFirstFrame(
              BakedPosterImage(
                ResizeImage(
                  FileImage(file),
                  width: 96,
                  height: 96,
                  policy: ResizeImagePolicy.fit,
                ),
                first,
                96,
                96,
              ).resolve(ImageConfiguration.empty),
            ),
          ))!;
          addTearDown(loaded.dispose);
          final box = ValueNotifier(first);
          addTearDown(box.dispose);

          await tester.pumpWidget(
            _resizable(box, BlurredVideoBackdrop(filePath: file.path)),
          );
          await tester.pump();
          expect(provider(tester).layout, first);
          expect(visible(tester)!.isCloneOf(loaded.image), isTrue);

          box.value = second;
          await tester.pump();
          expect(provider(tester).layout, first);

          await tester.pump();
          await tester.pump();
          expect(provider(tester).layout, second);
          // The new bake is still decoding: the old pixels stay up meanwhile.
          expect(visible(tester)!.isCloneOf(loaded.image), isTrue);
        },
      );

      testWidgets(
        'keeps the network bitmap through a resize, then bakes the held size',
        (tester) async {
          const url = 'https://example.com/settle-poster.jpg';
          final cache = _MockMediaCacheManager();
          // The resized bake never finishes loading in this test.
          when(
            () => cache.getFileFromCache(any()),
          ).thenAnswer((_) => Completer<Never>().future);
          debugImageCacheOverride = cache;
          addTearDown(() => debugImageCacheOverride = null);

          final recorder = ui.PictureRecorder();
          ui.Canvas(recorder).drawColor(
            const Color(0xff336699),
            ui.BlendMode.src,
          );
          final picture = recorder.endRecording();
          final baked = picture.toImageSync(8, 8);
          picture.dispose();
          final firstKey = await BakedPosterImage(
            ResizeImage(
              MediaCacheImageProvider(url, cacheManager: cache),
              width: 96,
              height: 96,
              policy: ResizeImagePolicy.fit,
            ),
            first,
            96,
            96,
          ).obtainKey(ImageConfiguration.empty);
          PaintingBinding.instance.imageCache.putIfAbsent(
            firstKey,
            () => OneFrameImageStreamCompleter(
              SynchronousFuture<ImageInfo>(ImageInfo(image: baked.clone())),
            ),
          );
          addTearDown(() {
            PaintingBinding.instance.imageCache.evict(firstKey);
            baked.dispose();
          });
          final box = ValueNotifier(first);
          addTearDown(box.dispose);

          await tester.pumpWidget(
            _resizable(box, const BlurredVideoBackdrop(url: url)),
          );
          expect(provider(tester).layout, first);
          expect(visible(tester)!.isCloneOf(baked), isTrue);

          box.value = second;
          await tester.pump();
          expect(provider(tester).layout, first);

          await tester.pump();
          await tester.pump();
          expect(provider(tester).layout, second);
          expect(visible(tester)!.isCloneOf(baked), isTrue);
        },
      );

      testWidgets(
        'new letterbox bars gain opacity during the metadata Hero flight',
        (tester) async {
          final bytes = (await tester.runAsync(stripedPosterPng))!;
          final dir = Directory.systemTemp.createTempSync('emerging-bars-');
          addTearDown(() => dir.deleteSync(recursive: true));
          final file = File('${dir.path}/poster.png')..writeAsBytesSync(bytes);
          final bakes = [<BakedPosterImage>{}, <BakedPosterImage>{}];

          Widget hero(Size size) => Center(
            child: SizedBox.fromSize(
              size: size,
              child: Hero(
                tag: 'metadata-preview',
                createRectTween: (begin, end) =>
                    RectTween(begin: begin, end: end),
                flightShuttleBuilder: (_, animation, _, _, to) =>
                    MetadataHeroCorners(
                      animation: animation,
                      destinationBorderRadius: BorderRadius.zero,
                      child: (to.widget as Hero).child,
                    ),
                child: BlurredVideoBackdrop(
                  filePath: file.path,
                  videoAspectRatio: 4 / 3,
                ),
              ),
            ),
          );
          Future<void> fly(
            Future<void> Function(Finder bars, double height) sample,
          ) async {
            final nav = GlobalKey<NavigatorState>();
            await tester.pumpWidget(
              MaterialApp(
                navigatorKey: nav,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: hero(const Size(300, 225)),
              ),
            );
            await tester.pumpAndSettle();
            expect(_bakedPosters(), findsNothing);
            nav.currentState!.push<void>(
              PageRouteBuilder<void>(
                pageBuilder: (_, _, _) => hero(const Size(480, 590)),
              ),
            );
            await tester.pump();
            await tester.pump();
            final shuttle = find.byType(MetadataHeroCorners);
            final bars = find.descendant(
              of: shuttle,
              matching: _bakedPosters(),
            );
            for (var frame = 0; frame < 18; frame++) {
              await tester.pump(const Duration(milliseconds: 16));
              expect(bars, findsNWidgets(2));
              await sample(bars, tester.getSize(bars.first).height);
            }
            await tester.pumpAndSettle();
            await tester.pumpWidget(const SizedBox.shrink());
          }

          // Discover the requested crops, then warm those exact keys for replay.
          // Disk/decoder scheduling cannot move a pixel observation to a later frame.
          await fly((bars, _) async {
            for (final (index, image)
                in tester.widgetList<Image>(bars).indexed) {
              bakes[index].add(image.image as BakedPosterImage);
            }
          });
          await tester.runAsync(() async {
            for (final bake in {...bakes.first, ...bakes.last}) {
              await bake.evict();
              (await readFirstFrame(bake.resolve(ImageConfiguration.empty)))
                  .dispose();
            }
          });
          final samples = <({double height, int alpha})>[];
          await fly((bars, height) async {
            final rasters = find.descendant(
              of: bars,
              matching: find.byType(RawImage),
            );
            for (final raw in tester.widgetList<RawImage>(rasters)) {
              final bitmap = raw.image!;
              final rgba = (await tester.runAsync(bitmap.toByteData))!;
              final centre =
                  (bitmap.height ~/ 2 * bitmap.width + bitmap.width ~/ 2) * 4;
              samples.add((height: height, alpha: rgba.getUint8(centre + 3)));
            }
          });
          expect(samples, hasLength(36));
          expect(samples.first.height, inExclusiveRange(0, 1));
          expect(samples.last.height, greaterThan(110));
          for (final (:height, :alpha) in samples) {
            if (height < 1) expect(alpha, lessThan(8));
            if (height >= 60) expect(alpha, greaterThan(80));
            if (height >= 110) expect(alpha, greaterThan(110));
          }
          for (final barBakes in bakes) {
            // Initial bitmap plus at most six growing-band replacements.
            expect(barBakes.length, lessThanOrEqualTo(7));
          }
        },
      );

      testWidgets(
        'a loaded metadata Hero stretches its current poster throughout its flight',
        (tester) async {
          final data = (await tester.runAsync(stripedPosterPng))!;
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
            () => readFirstFrame(destination.resolve(ImageConfiguration.empty)),
          ))!;
          addTearDown(finalFrame.dispose);
          final source = ValueNotifier(path.path);
          addTearDown(source.dispose);
          final loaded = (await tester.runAsync(
            () => readFirstFrame(initial.resolve(ImageConfiguration.empty)),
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

    group('letterbox bands', () {
      testWidgets('leaves its gap where an aligned video sits', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(400, 800)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          buildWidget(
            videoAspectRatio: 1,
            videoAlignment: feedLetterboxAlignment,
          ),
        );

        final bands = find
            .byType(VineCachedImage)
            .evaluate()
            .map(
              (element) => tester.getRect(find.byWidget(element.widget)),
            );
        final video = letterboxVideoRect(
          1,
          const Size(400, 800),
          alignment: feedLetterboxAlignment,
        );
        expect(video.center.dy, lessThan(400));
        expect(
          bands,
          unorderedEquals([
            Rect.fromLTRB(0, 0, 400, video.top),
            Rect.fromLTRB(0, video.bottom, 400, 800),
          ]),
        );
      });

      testWidgets('uses one paint boundary per blurred poster band', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(videoAspectRatio: 1));

        expect(find.byType(ImageFiltered), findsNothing);
        expect(find.byType(Opacity), findsNothing);
        final posters = find.byType(VineCachedImage);
        expect(posters, findsNWidgets(2));
        for (final blur in posters.evaluate()) {
          var boundaries = 0;
          blur.visitAncestorElements((element) {
            if (element.widget is RepaintBoundary) boundaries++;
            return element.widget is! BlurredVideoBackdrop;
          });
          expect(boundaries, 1);
        }
      });

      testWidgets(
        'renders a RepaintBoundary-isolated blur fill in each letterbox bar '
        'when the aspect ratio is known',
        (tester) async {
          // 1:1 video in the 400×800 box → top and bottom bars → two fills.
          await tester.pumpWidget(
            buildWidget(blurhash: testBlurhash, videoAspectRatio: 1),
          );

          expect(find.byType(BlurhashDisplay), findsNWidgets(2));
          // Each bar wraps its fill in its own RepaintBoundary. Assert that
          // structure directly instead of counting RepaintBoundary widgets:
          // BlurhashDisplay adds its own internal RepaintBoundary once its
          // async image decode resolves, so a global count would be
          // timing-dependent.
          final bars = tester.widgetList<Positioned>(
            find.descendant(
              of: find.byType(BlurredVideoBackdrop),
              matching: find.byType(Positioned),
            ),
          );
          expect(bars, hasLength(2));
          for (final bar in bars) {
            expect(bar.child, isA<RepaintBoundary>());
          }
        },
      );

      testWidgets(
        'paints a single fullscreen fill when the aspect ratio is unknown',
        (tester) async {
          await tester.pumpWidget(buildWidget(blurhash: testBlurhash));

          expect(find.byType(BlurhashDisplay), findsOneWidget);
          // No letterbox bars: the fullscreen fill has no Positioned wrapper.
          expect(
            find.descendant(
              of: find.byType(BlurredVideoBackdrop),
              matching: find.byType(Positioned),
            ),
            findsNothing,
          );
        },
      );
    });

    group('letterboxVideoRect', () {
      test('centers a 1:1 video with symmetric top/bottom bars', () {
        // 1:1 into 400×800 → 400×400 centered → 200 px bars top and bottom.
        expect(
          letterboxVideoRect(1, const Size(400, 800)),
          equals(const Rect.fromLTWH(0, 200, 400, 400)),
        );
      });

      test('pillarboxes a video wider than a landscape box', () {
        // 1:1 into 800×400 → 400×400 centered → 200 px bars left and right.
        expect(
          letterboxVideoRect(1, const Size(800, 400)),
          equals(const Rect.fromLTWH(200, 0, 400, 400)),
        );
      });

      test('places the video at the given alignment', () {
        // 1:1 into 400×800 at the feed's alignment → 400 px of slack, 150 px
        // of it above the video and 250 px below.
        expect(
          letterboxVideoRect(
            1,
            const Size(400, 800),
            alignment: feedLetterboxAlignment,
          ),
          equals(const Rect.fromLTWH(0, 150, 400, 400)),
        );
      });

      test('letterboxes a 16:9 video in a portrait box', () {
        // 16:9 (≈1.778) into 400×800 → full width, height 225, centered.
        final rect = letterboxVideoRect(16 / 9, const Size(400, 800));
        expect(rect.width, equals(400));
        expect(rect.height, closeTo(225, 0.001));
        expect(rect.top, closeTo((800 - 225) / 2, 0.001));
      });
    });

    group('letterboxBands', () {
      // Assert the exact band rects (not just the count): a regression that
      // keeps two bands but shifts or shrinks one — a 1px seam — must fail.
      test(
        'tiles full-width top and bottom bars around a letterboxed video',
        () {
          const box = Size(400, 800);
          // 1:1 in a portrait box → 400×400 video centered → 200px top/bottom.
          final bands = letterboxBands(letterboxVideoRect(1, box), box);
          expect(bands, hasLength(2));
          expect(bands, contains(const Rect.fromLTWH(0, 0, 400, 200)));
          expect(bands, contains(const Rect.fromLTWH(0, 600, 400, 200)));
        },
      );

      test('tiles left and right bars around a pillarboxed video', () {
        const box = Size(800, 400);
        // 1:1 in a landscape box → 400×400 video centered → 200px left/right.
        final bands = letterboxBands(letterboxVideoRect(1, box), box);
        expect(bands, hasLength(2));
        expect(bands, contains(const Rect.fromLTWH(0, 0, 200, 400)));
        expect(bands, contains(const Rect.fromLTWH(600, 0, 200, 400)));
      });
    });

    group('backdropAspectRatio', () {
      test('returns width / height when both dimensions are known', () {
        expect(backdropAspectRatio(1920, 1080), closeTo(16 / 9, 0.0001));
      });

      test('returns null when either dimension is missing', () {
        expect(backdropAspectRatio(null, 1080), isNull);
        expect(backdropAspectRatio(1920, null), isNull);
      });

      test('returns null when height is zero (avoids divide-by-zero)', () {
        expect(backdropAspectRatio(1920, 0), isNull);
      });
    });

    group('videoCoversFeedViewport', () {
      // Mirrors the cover branch of VideoItemWidget._resolveBoxFit: the video
      // is cover-fit (and so occludes the backdrop) only when portrait-expand
      // is on and it is not square. These pin the local mirror; the real
      // _resolveBoxFit is private and driven by the decoded ratio, so nothing
      // binds the two — keep them in sync by hand.
      test('landscape with portrait-expand covers the viewport', () {
        expect(
          videoCoversFeedViewport(
            aspectRatio: 16 / 9,
            shouldPortraitExpand: true,
          ),
          isTrue,
        );
      });

      test('square stays contain-fit even with portrait-expand', () {
        expect(
          videoCoversFeedViewport(aspectRatio: 1, shouldPortraitExpand: true),
          isFalse,
        );
      });

      test('portrait-expand off never covers the viewport', () {
        expect(
          videoCoversFeedViewport(
            aspectRatio: 16 / 9,
            shouldPortraitExpand: false,
          ),
          isFalse,
        );
      });

      test(
        'unknown aspect ratio never covers (backdrop paints fullscreen)',
        () {
          expect(
            videoCoversFeedViewport(
              aspectRatio: null,
              shouldPortraitExpand: true,
            ),
            isFalse,
          );
        },
      );
    });

    group('fullscreenFeedLetterboxAspectRatio', () {
      test('letterboxes a square video', () {
        expect(fullscreenFeedLetterboxAspectRatio(1080, 1080), equals(1));
      });

      test('fills the screen with a portrait video', () {
        expect(fullscreenFeedLetterboxAspectRatio(1080, 1920), isNull);
      });

      test('fills the screen with a landscape video', () {
        expect(fullscreenFeedLetterboxAspectRatio(1920, 1080), isNull);
      });

      test('fills the screen when the dimensions are unknown', () {
        expect(fullscreenFeedLetterboxAspectRatio(null, null), isNull);
      });
    });
  });

  group(FeedLetterboxAlignment, () {
    Future<Alignment> alignmentUnder(
      WidgetTester tester,
      Widget Function(Widget child) wrap,
    ) async {
      late Alignment alignment;
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) {
              alignment = FeedLetterboxAlignment.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      return alignment;
    }

    testWidgets('is the feed alignment where no feed says otherwise', (
      tester,
    ) async {
      expect(
        await alignmentUnder(tester, (child) => child),
        equals(feedLetterboxAlignment),
      );
    });

    testWidgets('is the alignment of the feed above', (tester) async {
      expect(
        await alignmentUnder(
          tester,
          (child) => FeedLetterboxAlignment(
            alignment: Alignment.center,
            child: child,
          ),
        ),
        equals(Alignment.center),
      );
    });
  });
}
