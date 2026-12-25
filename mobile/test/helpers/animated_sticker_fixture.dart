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
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../mocks/mock_path_provider_platform.dart';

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

Directory? _documents;
PathProviderPlatform? _pathProviderBefore;

/// Makes this build know where the animated stickers are, loading them from
/// [cache] and keeping them in a documents directory of its own.
///
/// Undo it with [stopServingAnimatedStickers] in `tearDown`.
Directory keepAnimatedStickersFrom(MediaCacheManager cache) {
  stopServingAnimatedStickers();
  final documents = Directory.systemTemp.createTempSync('kept_stickers');
  _documents = documents;
  _pathProviderBefore = PathProviderPlatform.instance;
  PathProviderPlatform.instance = MockPathProviderPlatform()
    ..setApplicationDocumentsPath(documents.path);
  debugAnimatedStickersUrl = 'https://stickers.example';
  debugAnimatedStickerCache = cache;
  return documents;
}

/// [keepAnimatedStickersFrom] a cache that downloads the file of the
/// [animatedTestSticker] into [directory], or fails to without one.
Directory serveAnimatedStickers({Directory? directory}) {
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
  return keepAnimatedStickersFrom(cache);
}

void stopServingAnimatedStickers() {
  debugAnimatedStickersUrl = null;
  debugAnimatedStickerCache = null;
  if (_pathProviderBefore case final before?) {
    PathProviderPlatform.instance = before;
    _pathProviderBefore = null;
  }
  _documents?.deleteSync(recursive: true);
  _documents = null;
}
