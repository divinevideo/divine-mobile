// ABOUTME: Tests for DmStickerImage: a sticker in a direct message, still,
// ABOUTME: or moving once its published moving image loads.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_cache/media_cache.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_sticker_image.dart';
import 'package:openvine/utils/animated_sticker.dart';

import '../../../../helpers/animated_sticker_fixture.dart';

void main() {
  group(DmStickerImage, () {
    const heart = DivineStickerName.heart;
    const stillImage = AssetImage('assets/divine_stickers/heart.webp');

    tearDown(stopServingAnimatedStickers);

    Future<void> pump(
      WidgetTester tester, {
      required bool animated,
      bool reduceMotion = false,
    }) => tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Center(
          child: DmStickerImage(
            sticker: (name: heart, animated: animated),
            size: 140,
          ),
        ),
      ),
    );

    Iterable<ImageProvider> shownImages(WidgetTester tester) => tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => image.image);

    testWidgets('draws a still sticker from the bundled image', (
      tester,
    ) async {
      serveAnimatedStickers();
      await pump(tester, animated: false);

      expect(shownImages(tester), [stillImage]);
      expect(tester.getSize(find.byType(DmStickerImage)), const Size(140, 140));
    });

    testWidgets('loads a moving sticker from where it is published, showing '
        'the still image until it has a frame', (tester) async {
      serveAnimatedStickers();
      await pump(tester, animated: true);

      expect(shownImages(tester), [
        isA<MediaCacheImageProvider>().having(
          (image) => image.url,
          'url',
          '${DmSticker.animatedPublicUrlBase}heart.webp',
        ),
        stillImage,
      ]);
    });

    testWidgets('holds a moving sticker still under reduced motion', (
      tester,
    ) async {
      serveAnimatedStickers();
      await pump(tester, animated: true, reduceMotion: true);

      expect(shownImages(tester), [stillImage]);
    });

    testWidgets('shows a moving sticker still in a build that downloads no '
        'animated stickers', (tester) async {
      debugAnimatedStickersUrl = '';
      await pump(tester, animated: true);

      expect(shownImages(tester), [stillImage]);
    });
  });
}
