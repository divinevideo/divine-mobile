// ABOUTME: Widget tests for VideoEditorSticker: bundled raster stickers, the
// ABOUTME: legacy SVGs older drafts still name, and network stickers.

import 'dart:io';

import 'package:divine_ui/divine_ui.dart' show DivineIcon;
import 'package:flutter/rendering.dart' show RenderImage;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_cache/media_cache.dart';
import 'package:models/models.dart'
    show LocalizedText, StickerData, StickerPackData;
import 'package:openvine/blocs/video_editor/animated_stickers/animated_stickers_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/animated_sticker.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker.dart';

import '../../../helpers/animated_sticker_fixture.dart';

void main() {
  group(VideoEditorSticker, () {
    const assetSticker = StickerData.asset(
      'assets/divine_stickers/heart.webp',
      description: LocalizedText({'en': 'Heart'}),
      tags: ['heart'],
      packData: StickerPackData.fallback,
    );

    const legacySvgSticker = StickerData.asset(
      'assets/stickers/heart.svg',
      description: LocalizedText({'en': 'Heart'}),
      tags: ['heart'],
      packData: StickerPackData.fallback,
    );

    const networkSticker = StickerData.network(
      'https://example.com/sticker.png',
      description: LocalizedText({'en': 'Network sticker'}),
      tags: ['network'],
      packData: StickerPackData.fallback,
    );

    Widget buildTestWidget({
      StickerData sticker = assetSticker,
      bool? enableLimitCacheSize,
      double size = 100,
    }) {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: size,
            height: size,
            child: VideoEditorSticker(
              sticker: sticker,
              enableLimitCacheSize: enableLimitCacheSize ?? true,
            ),
          ),
        ),
      );
    }

    group('asset stickers', () {
      testWidgets('draws a raster sticker as an image', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(find.byType(Image), findsOneWidget);
        expect(find.byType(SvgPicture), findsNothing);
      });

      testWidgets('draws a legacy SVG sticker a draft still names', (
        tester,
      ) async {
        await tester.pumpWidget(buildTestWidget(sticker: legacySvgSticker));

        expect(find.byType(SvgPicture), findsOneWidget);
        expect(find.byType(Image), findsNothing);
      });

      testWidgets('decodes a raster sticker at the picker cell size', (
        tester,
      ) async {
        // A smaller box still decodes at stickerPickerCellExtent, so a
        // precache made before layout shares the entry.
        await tester.pumpWidget(buildTestWidget(size: 80));

        final image = tester.widget<Image>(find.byType(Image)).image;
        final pixels = (stickerPickerCellExtent * tester.view.devicePixelRatio)
            .ceil();
        expect(
          image,
          isA<ResizeImage>()
              .having((resize) => resize.width, 'width', pixels)
              .having((resize) => resize.height, 'height', pixels)
              .having(
                (resize) => resize.policy,
                'policy',
                ResizeImagePolicy.fit,
              )
              .having(
                (resize) => resize.imageProvider,
                'imageProvider',
                const AssetImage('assets/divine_stickers/heart.webp'),
              ),
        );
      });

      testWidgets('draws no warning icon for a sticker it cannot load', (
        tester,
      ) async {
        // A draft shared by DM can name a sticker only a newer build bundles.
        // An icon in its place would be captured into the published video;
        // drawing nothing makes the draft render drop the layer and stop.
        const missingSticker = StickerData.asset(
          'assets/divine_stickers/not_bundled.webp',
          description: LocalizedText({'en': 'Missing'}),
          tags: [],
          packData: StickerPackData.fallback,
        );
        await tester.pumpWidget(
          buildTestWidget(sticker: missingSticker, enableLimitCacheSize: false),
        );
        await tester.runAsync(
          () => precacheImage(
            const AssetImage('assets/divine_stickers/not_bundled.webp'),
            tester.element(find.byType(Image)),
            onError: (_, _) {},
          ),
        );
        await tester.pump();

        expect(find.byType(DivineIcon), findsNothing);
        expect(tester.takeException(), isNotNull);
      });

      testWidgets('draws a precached raster sticker in its first frame', (
        tester,
      ) async {
        // Decodes started by earlier tests finish in real time between tests
        // and would otherwise already be cached here.
        final imageCache = PaintingBinding.instance.imageCache
          ..clear()
          ..clearLiveImages();
        addTearDown(imageCache.clear);
        late BuildContext context;
        await tester.pumpWidget(
          Builder(
            builder: (builderContext) {
              context = builderContext;
              return const SizedBox();
            },
          ),
        );
        await tester.runAsync(
          () => precacheStickerPickerImage(context, assetSticker.assetPath!),
        );

        await tester.pumpWidget(buildTestWidget());

        // Without the precache the decode is still running here, and the
        // picker shows an empty cell that fills in later.
        expect(
          tester.renderObject<RenderImage>(find.byType(RawImage)).image,
          isNotNull,
        );
      });

      testWidgets(
        'decodes a raster sticker at full size without cache sizing',
        (tester) async {
          await tester.pumpWidget(buildTestWidget(enableLimitCacheSize: false));

          expect(
            tester.widget<Image>(find.byType(Image)).image,
            equals(const AssetImage('assets/divine_stickers/heart.webp')),
          );
        },
      );
    });

    testWidgets('uses LayoutBuilder for network stickers with cache sizing', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(sticker: networkSticker, enableLimitCacheSize: true),
      );

      expect(find.byType(LayoutBuilder), findsOneWidget);
    });

    testWidgets(
      'does not use LayoutBuilder for network stickers without cache sizing',
      (tester) async {
        await tester.pumpWidget(
          buildTestWidget(sticker: networkSticker, enableLimitCacheSize: false),
        );

        expect(find.byType(LayoutBuilder), findsNothing);
      },
    );

    group('animated stickers', () {
      tearDown(stopServingAnimatedStickers);

      Matcher animationAt(String url) => isA<MediaCacheImageProvider>().having(
        (image) => image.url,
        'url',
        url,
      );

      Iterable<ImageProvider> shownImages(WidgetTester tester) => tester
          .widgetList<Image>(find.byType(Image))
          .map((image) => image.image);

      testWidgets('keeps the full-size one once it is on the canvas, and '
          'shows the light one until then', (tester) async {
        final directory = Directory.systemTemp.createTempSync('sticker');
        addTearDown(() => directory.deleteSync(recursive: true));
        final documents = serveAnimatedStickers(directory: directory);
        final stickers = AnimatedStickersCubit();
        addTearDown(stickers.close);

        await tester.pumpWidget(
          BlocProvider.value(
            value: stickers,
            child: buildTestWidget(
              sticker: animatedTestSticker,
              enableLimitCacheSize: false,
            ),
          ),
        );
        expect(shownImages(tester), [
          animationAt(animatedTestStickerPreviewUrl),
          const AssetImage('assets/divine_stickers/heart.webp'),
        ]);

        // The file is real, so it arrives outside the test's own clock.
        for (var i = 0; i < 100 && stickers.state.keptPaths.isEmpty; i++) {
          await tester.runAsync(pumpEventQueue);
          await tester.pump();
        }
        await tester.pump();
        expect(
          shownImages(tester).first,
          FileImage(File('${documents.path}/animated_sticker_heart.webp')),
        );
      });

      testWidgets('downloads no full-size one outside the editor', (
        tester,
      ) async {
        serveAnimatedStickers();
        await tester.pumpWidget(
          buildTestWidget(
            sticker: animatedTestSticker,
            enableLimitCacheSize: false,
          ),
        );

        expect(shownImages(tester), [
          animationAt(animatedTestStickerPreviewUrl),
          const AssetImage('assets/divine_stickers/heart.webp'),
        ]);
      });

      testWidgets('never downloads the full-size one for the picker', (
        tester,
      ) async {
        serveAnimatedStickers();
        await tester.pumpWidget(buildTestWidget(sticker: animatedTestSticker));

        expect(shownImages(tester), [
          animationAt(animatedTestStickerPreviewUrl),
          isA<ResizeImage>(),
        ]);
      });

      testWidgets("keeps the animation's proportions while it loads", (
        tester,
      ) async {
        serveAnimatedStickers();
        await tester.pumpWidget(
          Center(
            child: FittedBox(
              child: Localizations(
                locale: const Locale('en'),
                delegates: const [DefaultWidgetsLocalizations.delegate],
                child: const VideoEditorSticker(
                  sticker: animatedTestSticker,
                  enableLimitCacheSize: false,
                ),
              ),
            ),
          ),
        );

        // Otherwise a layer on the canvas would change size once it loads.
        expect(
          tester.getSize(find.byType(VideoEditorSticker)),
          const Size(512, 256),
        );
      });

      testWidgets('shows only the still image in a build that does not know '
          'where to download the moving one', (tester) async {
        debugAnimatedStickersUrl = '';

        await tester.pumpWidget(
          buildTestWidget(
            sticker: animatedTestSticker,
            enableLimitCacheSize: false,
          ),
        );

        expect(
          tester.widget<Image>(find.byType(Image)).image,
          const AssetImage('assets/divine_stickers/heart.webp'),
        );
      });
    });
  });
}
