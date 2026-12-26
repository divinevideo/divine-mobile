// ABOUTME: Pins the shape of the address the animated stickers come from
// ABOUTME: A wrong one would fail every download without failing the build

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/config/app_config.dart';
import 'package:openvine/utils/animated_sticker.dart';

void main() {
  group('AppConfig.animatedStickersUrl', () {
    test('is an https folder on a Divine host, without a slash at the end', () {
      final folder = Uri.parse(AppConfig.animatedStickersUrl);

      expect(folder.scheme, equals('https'));
      expect(folder.host, endsWith('.divine.video'));
      expect(folder.path, isNot(endsWith('/')));
      expect(folder.hasQuery || folder.hasFragment, isFalse);
    });

    test('leads to the file of a sticker', () {
      const sticker = StickerData(
        assetPath: 'assets/divine_stickers/alert.webp',
        animation: StickerAnimation(width: 512, height: 512),
        description: LocalizedText({'en': 'Alert'}),
        tags: [],
        packData: StickerPackData.fallback,
      );

      expect(
        animatedStickerUrl(sticker),
        equals('https://static.divine.video/stickers/v1/alert.webp'),
      );
    });
  });
}
