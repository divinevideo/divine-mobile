// ABOUTME: Tests flashCheckServiceProvider cache handling for published videos.
// ABOUTME: Verifies non-decodable cached entries are evicted before re-caching.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/providers/flash_check_provider.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:path/path.dart' as p;

class _MockMediaCacheManager extends Mock implements MediaCacheManager {}

void main() {
  group('flashCheckServiceProvider', () {
    late Directory tempDir;
    late _MockMediaCacheManager mediaCache;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('flash_check_provider_');
      mediaCache = _MockMediaCacheManager();
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      'evicts a non-decodable cached file before calling mediaCache.cacheFile',
      () async {
        final undecodable = File(p.join(tempDir.path, 'video.bin'))
          ..writeAsBytesSync(const [1, 2, 3]);
        final freshMp4 = File(p.join(tempDir.path, 'video.mp4'))
          ..writeAsBytesSync(const [4, 5, 6]);
        final events = <String>[];

        var downloadFinished = false;
        when(
          () => mediaCache.getCachedFileSync('vid-1'),
        ).thenReturn(undecodable);
        when(() => mediaCache.removeCachedFile('vid-1')).thenAnswer((_) async {
          events.add('remove');
        });
        when(
          () => mediaCache.cacheFile(
            'https://cdn.example.com/video.mp4',
            key: 'vid-1',
          ),
        ).thenAnswer((_) async {
          events.add('cache');
          downloadFinished = true;
          return freshMp4;
        });

        final container = ProviderContainer(
          overrides: [mediaCacheProvider.overrideWithValue(mediaCache)],
        );
        addTearDown(container.dispose);

        final service = container.read(flashCheckServiceProvider);
        // Cancel immediately after downloadVideo returns so native decoding is
        // not invoked while still verifying cache eviction + download order.
        final result = await service.checkPublishedVideo(
          videoUrl: 'https://cdn.example.com/video.mp4',
          cacheKey: 'vid-1',
          isCancelled: () => downloadFinished,
        );

        expect(result, isNull);
        expect(downloadFinished, isTrue);
        expect(events, ['remove', 'cache']);
      },
    );

    test(
      'reuses a decodable cached mp4 without evicting or re-downloading',
      () async {
        final cachedMp4 = File(p.join(tempDir.path, 'video.mp4'))
          ..writeAsBytesSync(const [4, 5, 6]);
        var cacheHit = false;
        when(() => mediaCache.getCachedFileSync('vid-2')).thenAnswer((_) {
          cacheHit = true;
          return cachedMp4;
        });

        final container = ProviderContainer(
          overrides: [mediaCacheProvider.overrideWithValue(mediaCache)],
        );
        addTearDown(container.dispose);

        final service = container.read(flashCheckServiceProvider);
        final result = await service.checkPublishedVideo(
          videoUrl: 'https://cdn.example.com/video.mp4',
          cacheKey: 'vid-2',
          isCancelled: () => cacheHit,
        );

        expect(result, isNull);
        expect(cacheHit, isTrue);
        verifyNever(() => mediaCache.removeCachedFile(any()));
        verifyNever(
          () => mediaCache.cacheFile(any(), key: any(named: 'key')),
        );
      },
    );
  });
}
