// ABOUTME: Keeps widget tests off the app's real image cache.
// ABOUTME: A lookup there can leave a 10-second timer pending and fail a test.

import 'dart:async';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_cache/media_cache.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

final MediaCacheManager _standIn = _StandInImageCache();

/// Makes every [VineCachedImage] look its image up in a stand-in that never
/// answers, so the image keeps loading for as long as the test runs.
///
/// A lookup in the real [openVineImageCache] schedules a 10-second cleanup
/// timer once it finishes. It can only finish in a test that lets real time
/// pass, for example through `tester.runAsync`, and the cache keeps a single
/// timer, so which test failed on the pending timer depended on the order. The
/// root `flutter_test_config.dart` calls this before every test. A test that
/// needs an image to load or fail sets its own [debugImageCacheOverride].
void installStandInImageCache() => debugImageCacheOverride = _standIn;

class _StandInImageCache extends Fake implements MediaCacheManager {
  @override
  Future<FileInfo?> getFileFromCache(
    String key, {
    bool ignoreMemCache = false,
  }) => Completer<FileInfo?>().future;
}
