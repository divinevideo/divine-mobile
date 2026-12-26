// ABOUTME: Where the moving version of a Divine sticker is loaded from: a
// ABOUTME: light preview for the picker, cached, and the full-size file of one
// ABOUTME: placed on a video, kept in the documents directory with its draft.

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:async/async.dart' show RestartableTimer;
import 'package:divine_ui/divine_ui.dart' show DivineStickerName;
import 'package:flutter/widgets.dart';
import 'package:media_cache/media_cache.dart';
import 'package:models/models.dart' show StickerAnimation, StickerData;
import 'package:openvine/config/app_config.dart';
import 'package:openvine/constants/storage_cache_constants.dart';
import 'package:openvine/utils/async_utils.dart';
import 'package:openvine/utils/json_tree_rewrite.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;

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
    // The light version of every sticker, with room for the full-size ones
    // shown in direct messages. A full-size file placed on a video only
    // passes through on its way to the documents directory.
    maxNrOfCacheObjects: 250,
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
  if (!offersAnimatedStickers) return null;
  final name = _animatedStickerName(sticker);
  return name == null ? null : '$_folder/$name';
}

/// The folder of the light versions, inside the one of the full-size files.
///
/// They are 320 px on their longer side, about a third of the weight: the
/// picker shows every sticker, and all 180 full-size files come to 83 MB.
const _previewFolder = 'preview';

/// The light version of the moving image [sticker] shows, for the picker and
/// for the canvas until the full-size one is kept, or `null` when it has none;
/// see [animatedStickerUrl].
MediaCacheImageProvider? animatedStickerPreviewImage(StickerData sticker) {
  final url = animatedStickerUrl(sticker);
  if (url == null) return null;
  final name = url.lastIndexOf('/');
  return MediaCacheImageProvider(
    '${url.substring(0, name)}/$_previewFolder${url.substring(name)}',
    cacheManager: _cache,
  );
}

/// The moving image published at [url], loaded through the sticker cache, or
/// `null` where this build downloads no animated stickers.
MediaCacheImageProvider? animatedStickerImageAt(String url) =>
    offersAnimatedStickers
    ? MediaCacheImageProvider(url, cacheManager: _cache)
    : null;

/// How long the download of a sticker may go without a byte before the
/// attempt counts as stalled. A slow one that keeps delivering is not.
const _stallTimeout = Duration(seconds: 20);

/// Further attempts after the first failed one.
const _maxRetries = 2;

/// The name [keepAnimatedSticker] keeps the full-size file of [sticker] under
/// in the documents directory, or `null` when it holds still.
///
/// One file per sticker rather than per draft: drafts that show the same one
/// share it, and it goes with the last of them.
String? keptAnimatedStickerName(StickerData sticker) {
  final name = _animatedStickerName(sticker);
  return name == null ? null : _keptName(name);
}

String? _animatedStickerName(StickerData sticker) =>
    sticker.animation == null || sticker.networkUrl != null
    ? null
    : _catalogStickerNames[sticker.assetPath];

// Draft histories, including imported ones, can only name files from the
// bundled sticker catalog.
final Map<String, String> _catalogStickerNames = {
  for (final sticker in DivineStickerName.values)
    sticker.assetPath: '${sticker.fileName}.webp',
};

String _keptName(String name) => 'animated_sticker_$name';

/// Where the files of the animated stickers anywhere in the serialized editor
/// [history] are kept, whether or not they have been downloaded yet.
///
/// Walks the whole history: an undone sticker is still durable draft state
/// that putting it back would show.
Set<String> keptAnimatedStickerPathsInHistory(
  Map<String, dynamic> history,
  String documentsPath,
) {
  final paths = <String>{};
  rewriteJsonMaps(history, (map) {
    if (_catalogStickerNames[map['assetPath']] case final name?
        when map['networkUrl'] == null &&
            StickerAnimation.tryFromJson(map['animation']) != null) {
      paths.add(p.join(documentsPath, _keptName(name)));
    }
    return null;
  });
  return paths;
}

/// The full-size moving file of [sticker], which has an [animatedStickerUrl],
/// downloaded into the documents directory unless it is already there.
///
/// Kept there rather than in the cache, which the system and Settings may
/// empty: a draft names the file among those it owns, so once a sticker is on
/// the canvas, exporting it does not need the network.
///
/// An attempt that stalls, fails or brings no animation drops what the cache
/// holds for it and starts over, so neither a stuck download nor a wrong file
/// stands in the way of the next one.
///
/// Throws what the last attempt failed with: a [MediaCacheImageLoadException]
/// when nothing could be downloaded, a [FormatException] for a still image, a
/// [FileSystemException] when the file could not be written.
Future<File> keepAnimatedSticker(StickerData sticker) async {
  final url = animatedStickerUrl(sticker)!;
  final kept = File(
    p.join(await getDocumentsPath(), keptAnimatedStickerName(sticker)),
  );
  final pending = _pendingKeeps[kept.path];
  if (pending != null) return pending.file;

  // The cache shares the HTTP request. The canvas and export must also share
  // the copy into documents before either removes the downloaded file.
  final operation = _keepAnimatedSticker(url, kept);
  _pendingKeeps[kept.path] = (file: operation);
  try {
    return await operation;
  } finally {
    _pendingKeeps.remove(kept.path);
  }
}

final _pendingKeeps = <String, ({Future<File> file})>{};

Future<File> _keepAnimatedSticker(String url, File kept) async {
  final scope = AsyncScope(debugName: 'AnimatedSticker');
  try {
    return await scope.retryWithBackoff(
      operation: () async {
        if (kept.existsSync() && await _isAnimation(kept)) return kept;
        try {
          final file = await _download(url);
          if (!await _isAnimation(file)) {
            // A still image in its place would ship the sticker frozen.
            throw FormatException('Not an animation', file.path);
          }
          return await _moveInto(file, kept);
        } finally {
          await _cache.removeCachedFile(url);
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

/// Puts a copy of [file] at [kept] in one step, so nothing ever reads a half
/// written one. A copy left behind by a crash is a `.webp` no draft names,
/// which the leftover sweep removes.
Future<File> _moveInto(File file, File kept) async {
  final copy = await file.copy(
    '${p.withoutExtension(kept.path)}'
    '.${DateTime.now().microsecondsSinceEpoch}${p.extension(kept.path)}',
  );
  return copy.rename(kept.path);
}

/// The frames of the moving version of [sticker], from the file
/// [keepAnimatedSticker] keeps. The caller disposes their images.
///
/// Throws as [keepAnimatedSticker] does.
Future<List<ui.FrameInfo>> loadAnimatedStickerFrames(
  StickerData sticker,
) async {
  final file = await keepAnimatedSticker(sticker);
  final codec = await ui.instantiateImageCodec(await file.readAsBytes());
  final frames = <ui.FrameInfo>[];
  try {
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

/// Whether [file] is an image of more than one frame.
Future<bool> _isAnimation(File file) async {
  try {
    final codec = await ui.instantiateImageCodec(await file.readAsBytes());
    final frameCount = codec.frameCount;
    codec.dispose();
    return frameCount > 1;
  } on Object {
    // Not an image at all, such as the page of a captive portal.
    return false;
  }
}

Future<File> _download(String url) async {
  final cached = await _cache.getFileFromCache(url);
  if (cached != null && cached.file.existsSync()) return cached.file;

  await _waitForAppResume();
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

/// Completes when the cache has been allowed to resume downloads.
///
/// The app leaves the cache suspended until it regains focus, including
/// while it is visible but inactive on the way back from the background.
Future<void> _waitForAppResume() async {
  switch (WidgetsBinding.instance.lifecycleState) {
    case null || AppLifecycleState.resumed:
      return;
    case AppLifecycleState.inactive ||
        AppLifecycleState.hidden ||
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
