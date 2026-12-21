// ABOUTME: Provides the FlashCheckService that measures final renders and
// ABOUTME: published videos for flashing beyond WCAG 2.3.1.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:openvine/services/video_publish/flash_check_service.dart';
import 'package:path/path.dart' as p;

const _decodableVideoExtensions = <String>{
  '.mp4',
  '.mov',
  '.webm',
  '.mkv',
  '.m4v',
  '.ts',
};

/// The app's [FlashCheckService], reading frames through the platform's
/// color frame stream and reusing cached published videos when available.
final flashCheckServiceProvider = Provider<FlashCheckService>((ref) {
  final mediaCache = ref.watch(mediaCacheProvider);
  return FlashCheckService(
    resolveVideoUrl: VideoEventAppExtensions.resolvePlayableUrl,
    downloadVideo: ({required String url, required String cacheKey}) async {
      final cached = mediaCache.getCachedFileSync(cacheKey);
      if (cached != null && cached.existsSync()) {
        if (_decodableVideoExtensions.contains(
          p.extension(cached.path).toLowerCase(),
        )) {
          return cached;
        }
        await mediaCache.removeCachedFile(cacheKey);
      }
      return mediaCache.cacheFile(url, key: cacheKey);
    },
  );
});
