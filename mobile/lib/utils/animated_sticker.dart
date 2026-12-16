// ABOUTME: Where the moving version of a Divine sticker is loaded from: the
// ABOUTME: file named like its still image, downloaded into a cache of its own,
// ABOUTME: and a light preview of it for the picker.

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:async/async.dart' show RestartableTimer;
import 'package:flutter/widgets.dart';
import 'package:media_cache/media_cache.dart';
import 'package:models/models.dart' show StickerData;
import 'package:openvine/config/app_config.dart';
import 'package:openvine/constants/storage_cache_constants.dart';
import 'package:openvine/utils/async_utils.dart';

/// Replaces [AppConfig.animatedStickersUrl] in tests; reset it to `null` in
/// `tearDown`.
@visibleForTesting
String? debugAnimatedStickersUrl;

String get _folder => debugAnimatedStickersUrl ?? AppConfig.animatedStickersUrl;

/// Whether this build knows where to download the animated stickers from.
///
/// Where it does not, nothing is ever put into [openVineStickerCache], and
/// app start leaves it unopened.
bool get offersAnimatedStickers => _folder.isNotEmpty;

/// Global cache of the animated stickers.
///
/// Its own rather than `openVineImageCache`, which holds 200 files: scrolling
/// through the 180 stickers once would push out the thumbnails of the feed.
/// Settings → Storage counts and clears it with the images.
final openVineStickerCache = MediaCacheManager(
  config: const MediaCacheConfig(
    cacheKey: kStickerCacheDirectoryName,
    stalePeriod: Duration(days: 30),
    // Every sticker, light and full-size, with room for more.
    maxNrOfCacheObjects: 500,
    maxCacheSizeBytes: kStickerCacheMaxSizeBytes,
    defaultExtension: '.webp',
  ),
);

/// Replaces [openVineStickerCache] in tests, which keep the real on-disk cache
/// out of the shared test isolate; reset it to `null` in `tearDown`.
@visibleForTesting
MediaCacheManager? debugAnimatedStickerCache;

MediaCacheManager get _cache =>
    debugAnimatedStickerCache ?? openVineStickerCache;

/// The address of the moving version [sticker] shows, or `null` when it
/// holds still or this build does not know where to download it from.
String? animatedStickerUrl(StickerData sticker) {
  final assetPath = sticker.assetPath;
  if (sticker.animation == null ||
      assetPath == null ||
      !offersAnimatedStickers) {
    return null;
  }
  return '$_folder/${assetPath.split('/').last}';
}

/// The folder of the light versions, inside the one of the full-size files.
///
/// They are 320 px on their longer side, about a third of the weight: the
/// picker shows every sticker, and all 180 full-size files come to 83 MB.
const _previewFolder = 'preview';

/// The full-size image of the moving version [sticker] shows, or `null` when
/// it has none; see [animatedStickerUrl].
MediaCacheImageProvider? animatedStickerImage(StickerData sticker) =>
    _imageAt(animatedStickerUrl(sticker));

/// The light version of [animatedStickerImage], for the picker and for the
/// canvas while the full-size one loads.
MediaCacheImageProvider? animatedStickerPreviewImage(StickerData sticker) {
  final url = animatedStickerUrl(sticker);
  if (url == null) return null;
  final name = url.lastIndexOf('/');
  return _imageAt(
    '${url.substring(0, name)}/$_previewFolder${url.substring(name)}',
  );
}

MediaCacheImageProvider? _imageAt(String? url) =>
    url == null ? null : MediaCacheImageProvider(url, cacheManager: _cache);

/// How long the download of a sticker may go without a byte before the
/// attempt counts as stalled. A slow one that keeps delivering is not.
const _stallTimeout = Duration(seconds: 20);

/// Further attempts after the first failed one.
const _maxRetries = 2;

/// The frames of the moving version at [url], an [animatedStickerUrl],
/// downloaded unless the canvas already did. The caller disposes their images.
///
/// An attempt that stalls, fails or brings no animation drops what the cache
/// holds for [url] and starts over, so neither a stuck download nor a wrong
/// file stands in the way of the next one.
///
/// Throws what the last attempt failed with: a [MediaCacheImageLoadException]
/// when nothing could be downloaded, a [FormatException] for a still image.
Future<List<ui.FrameInfo>> loadAnimatedStickerFrames(String url) async {
  final scope = AsyncScope(debugName: 'AnimatedSticker');
  try {
    return await scope.retryWithBackoff(
      operation: () async {
        try {
          return await _decode(await _download(url));
        } catch (_) {
          await _cache.removeCachedFile(url);
          rethrow;
        }
      },
      maxRetries: _maxRetries,
      baseDelay: const Duration(milliseconds: 500),
      debugName: 'animated sticker download',
    );
  } finally {
    scope.dispose();
  }
}

Future<File> _download(String url) async {
  final cached = await _cache.getFileFromCache(url);
  if (cached != null && cached.file.existsSync()) return cached.file;

  await _appInForeground();
  final operation = _cache.cacheFileCancellable(url, key: url);
  final stall = RestartableTimer(_stallTimeout, operation.cancel);
  final progress = operation.progressBytes.listen((_) => stall.reset());
  try {
    final file = await operation.file;
    if (file == null) throw MediaCacheImageLoadException(url);
    return file;
  } finally {
    stall.cancel();
    unawaited(progress.cancel());
  }
}

/// Completes once the app is in the foreground, right away when it is.
///
/// In the background the cache turns every download away at once, so an export
/// that carries on through a short app switch would use up its attempts.
Future<void> _appInForeground() async {
  switch (WidgetsBinding.instance.lifecycleState) {
    case null || AppLifecycleState.resumed || AppLifecycleState.inactive:
      return;
    case AppLifecycleState.hidden ||
        AppLifecycleState.paused ||
        AppLifecycleState.detached:
      final resumed = Completer<void>();
      final listener = AppLifecycleListener(onResume: resumed.complete);
      try {
        await resumed.future;
      } finally {
        listener.dispose();
      }
  }
}

Future<List<ui.FrameInfo>> _decode(File file) async {
  final codec = await ui.instantiateImageCodec(await file.readAsBytes());
  final frames = <ui.FrameInfo>[];
  try {
    // A still image in its place would ship the sticker frozen.
    if (codec.frameCount < 2) {
      throw FormatException('Not an animation', file.path);
    }
    for (var i = 0; i < codec.frameCount; i++) {
      frames.add(await codec.getNextFrame());
    }
    return frames;
  } catch (_) {
    for (final frame in frames) {
      frame.image.dispose();
    }
    rethrow;
  } finally {
    codec.dispose();
  }
}
