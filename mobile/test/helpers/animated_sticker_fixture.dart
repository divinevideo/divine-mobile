// ABOUTME: An animated sticker for tests: a catalog entry, and a cache that
// ABOUTME: serves a two-frame image as its file.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show LocalizedText, StickerAnimation, StickerData, StickerPackData;
import 'package:openvine/utils/animated_sticker.dart';

/// A sticker whose animation is twice as wide as it is tall.
const animatedTestSticker = StickerData(
  assetPath: 'assets/divine_stickers/heart.webp',
  animation: StickerAnimation(width: 512, height: 256),
  description: LocalizedText({'en': 'Heart'}),
  tags: ['heart'],
  packData: StickerPackData.fallback,
);

/// Where [animatedTestSticker] is loaded from after [serveAnimatedStickers].
const animatedTestStickerUrl = 'https://stickers.example/heart.webp';

/// Where its light version for the picker is loaded from.
const animatedTestStickerPreviewUrl =
    'https://stickers.example/preview/heart.webp';

/// A 4 by 2 image of two frames: red for 100 ms, then blue for 300 ms.
final Uint8List animatedTestStickerBytes = base64Decode(
  'R0lGODlhBAACAIEAAP8AAAAAAAAAAAAAACH/C05FVFNDQVBFMi4wAwEAAAAh+QQACg'
  'AAACwAAAAABAACAAAIBwABCBwoMCAAIfkEAR4AAQAsAAAAAAQAAgCBAAD/AAAAAAAA'
  'AAAACAcAAQgcKDAgADs=',
);

/// A still image of one pixel.
final Uint8List stillTestStickerBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

class MockStickerCache extends Mock implements MediaCacheManager {}

/// Makes this build know where the animated stickers are. Their file downloads
/// into [directory], or fails to download without one.
///
/// Undo it with [stopServingAnimatedStickers] in `tearDown`.
void serveAnimatedStickers({Directory? directory}) {
  final file = directory == null
      ? null
      : (File('${directory.path}/heart.webp')
          ..writeAsBytesSync(animatedTestStickerBytes));
  final cache = MockStickerCache();
  when(() => cache.getFileFromCache(any())).thenAnswer((_) async => null);
  when(() => cache.removeCachedFile(any())).thenAnswer((_) async {});
  when(
    () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
  ).thenAnswer(
    (_) => file == null
        ? CancellableCacheOperation.fromStream(const Stream.empty())
        : CancellableCacheOperation.completed(file),
  );
  debugAnimatedStickersUrl = 'https://stickers.example';
  debugAnimatedStickerCache = cache;
}

void stopServingAnimatedStickers() {
  debugAnimatedStickersUrl = null;
  debugAnimatedStickerCache = null;
}
