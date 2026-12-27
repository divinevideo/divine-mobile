// ABOUTME: Tests for VideoFileFetcher: when it reads a video from the cache,
// ABOUTME: and when it downloads it instead.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/services/video_file_fetcher.dart';

import '../helpers/test_pubkeys.dart';

class _MockMediaCacheManager extends Mock implements MediaCacheManager {}

void main() {
  group(VideoFileFetcher, () {
    late _MockMediaCacheManager mediaCache;
    late VideoFileFetcher fetcher;
    late Directory tempDir;

    final video = VideoEvent(
      id: 'a' * 64,
      pubkey: syntheticTestPubkey,
      createdAt: 1767225600,
      content: '',
      timestamp: DateTime(2026),
      videoUrl: 'https://example.com/video.mp4',
    );

    setUp(() {
      mediaCache = _MockMediaCacheManager();
      fetcher = VideoFileFetcher(mediaCache: mediaCache);
      tempDir = Directory.systemTemp.createTempSync('video_file_fetcher_test_');
      when(() => mediaCache.removeCachedFile(any())).thenAnswer((_) async {});
    });

    tearDown(() => tempDir.deleteSync(recursive: true));

    File file(String name) =>
        File('${tempDir.path}/$name')..writeAsBytesSync(const [1, 2, 3, 4]);

    void stubCached(File? cached) =>
        when(() => mediaCache.getCachedFileSync(video.id)).thenReturn(cached);

    void stubDownload(File? downloaded) => when(
      () => mediaCache.cacheFile(any(), key: any(named: 'key')),
    ).thenAnswer((_) async => downloaded);

    group('fetch', () {
      for (final name in ['video.mp4', 'video.mov']) {
        test('returns the cached $name', () async {
          final cached = file(name);
          stubCached(cached);

          expect((await fetcher.fetch(video))?.path, cached.path);

          verifyNever(() => mediaCache.removeCachedFile(any()));
          verifyNever(
            () => mediaCache.cacheFile(any(), key: any(named: 'key')),
          );
        });
      }

      test('downloads a video that is not cached', () async {
        final downloaded = file('fresh.mp4');
        stubCached(null);
        stubDownload(downloaded);

        expect((await fetcher.fetch(video))?.path, downloaded.path);

        verify(
          () => mediaCache.cacheFile(any(), key: video.id),
        ).called(1);
      });

      // Left behind when a download was interrupted before its type was known.
      for (final name in ['video.bin', 'video']) {
        test('replaces a cached $name, which the editor cannot read', () async {
          final downloaded = file('fresh.mp4');
          stubCached(file(name));
          stubDownload(downloaded);

          expect((await fetcher.fetch(video))?.path, downloaded.path);

          verify(() => mediaCache.removeCachedFile(video.id)).called(1);
        });
      }

      test('downloads under another key when the unreadable file cannot be '
          'removed', () async {
        final downloaded = file('fresh.mp4');
        stubCached(file('video.bin'));
        when(
          () => mediaCache.removeCachedFile(any()),
        ).thenThrow(Exception('eviction failed'));
        stubDownload(downloaded);

        expect((await fetcher.fetch(video))?.path, downloaded.path);

        final key = verify(
          () => mediaCache.cacheFile(any(), key: captureAny(named: 'key')),
        ).captured.single;
        expect(key, startsWith('${video.id}-redownload-'));
      });

      test('returns null when the download fails', () async {
        stubCached(null);
        stubDownload(null);

        expect(await fetcher.fetch(video), isNull);
      });

      test('returns null for a video without a URL', () async {
        stubCached(null);
        final withoutUrl = VideoEvent(
          id: video.id,
          pubkey: video.pubkey,
          createdAt: video.createdAt,
          content: '',
          timestamp: video.timestamp,
        );

        expect(await fetcher.fetch(withoutUrl), isNull);

        verifyNever(
          () => mediaCache.cacheFile(any(), key: any(named: 'key')),
        );
      });
    });
  });
}
