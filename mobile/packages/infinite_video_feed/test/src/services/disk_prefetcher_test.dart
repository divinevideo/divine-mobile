import 'dart:async';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/src/services/disk_prefetcher.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';

class _MockMediaCacheManager extends Mock implements MediaCacheManager {}

class _MockFile extends Mock implements File {}

VideoEvent _makeVideo(String id, {String? url}) => VideoEvent(
  id: id,
  pubkey: 'pk',
  createdAt: 0,
  content: '',
  timestamp: DateTime(2024),
  videoUrl: url,
);

void main() {
  late _MockMediaCacheManager cache;
  late List<String> logs;
  late DiskPrefetcher prefetcher;

  setUp(() {
    cache = _MockMediaCacheManager();
    logs = [];
    prefetcher = DiskPrefetcher(cache: cache, log: logs.add);
  });

  tearDown(() => prefetcher.dispose());

  group(DiskPrefetcher, () {
    group('run', () {
      test(
        'counts partial bytes once and distinguishes skipped from unreached',
        () async {
          final operations = [
            _ProgressOperation(),
            _ProgressOperation(),
            _ProgressOperation(),
          ];
          final videos = [
            for (final id in ['a', 'b', 'c'])
              _makeVideo(id, url: 'https://example.com/$id.mp4'),
          ];
          when(() => cache.getCachedFileSync(any())).thenReturn(null);
          for (var i = 0; i < videos.length; i++) {
            final op = operations[i];
            when(
              () => cache.cacheFileCancellable(any(), key: videos[i].id),
            ).thenReturn(op);
            final run = prefetcher.run(
              startIndex: i,
              endIndex: i,
              videos: videos,
              resolveUrls: (video) => [video.videoUrl!],
            );
            op
              ..reportProgress(100)
              ..reportProgress((i + 1) * 200);
            prefetcher.cancelCycle();
            await run;
          }
          prefetcher
            ..recordActivation('a', skipped: true)
            ..recordActivation('a', skipped: true)
            ..recordActivation('b', skipped: false);
          expect(prefetcher.takeSummary(), (
            totalBytes: 1200,
            skippedBytes: 200,
            unclaimedBytes: 600,
          ));
          expect(prefetcher.takeSummary().totalBytes, 0);
        },
      );

      test(
        'samples completed transfers once, excluding joined operations',
        () async {
          final sizes = <int>[];
          prefetcher = DiskPrefetcher(
            cache: cache,
            log: logs.add,
            onDownload: (bytes, elapsed) => sizes.add(bytes),
          );
          when(() => cache.getCachedFileSync(any())).thenReturn(null);
          for (final joined in [true, false]) {
            final op = _ProgressOperation()..isJoined = joined;
            when(
              () => cache.cacheFileCancellable(any(), key: 'a'),
            ).thenReturn(op);
            final run = prefetcher.run(
              startIndex: 0,
              endIndex: 0,
              videos: [_makeVideo('a', url: 'https://example.com/a.mp4')],
              resolveUrls: (video) => [video.videoUrl!],
            );
            op
              ..reportProgress(200)
              ..reportProgress(80000)
              ..complete(_MockFile());
            await run;
          }
          expect(sizes, [80000]);
          expect(prefetcher.takeSummary().totalBytes, 80000);
        },
      );

      test('a cancelled final download cannot clear its replacement', () async {
        final first = _ProgressOperation();
        final replacement = _ProgressOperation();
        final videos = [
          _makeVideo('a', url: 'https://example.com/a.mp4'),
          _makeVideo('b', url: 'https://example.com/b.mp4'),
        ];
        when(() => cache.getCachedFileSync(any())).thenReturn(null);
        when(
          () => cache.cacheFileCancellable(any(), key: 'a'),
        ).thenReturn(first);
        when(
          () => cache.cacheFileCancellable(any(), key: 'b'),
        ).thenReturn(replacement);

        Future<void> download(int index) => prefetcher.run(
          startIndex: index,
          endIndex: index,
          videos: videos,
          resolveUrls: (video) => [video.videoUrl!],
        );

        final oldCycle = download(1);
        prefetcher.cancelCycle();
        final newCycle = download(0);
        await oldCycle;
        first.reportProgress(400000);
        expect(prefetcher.activeOperationFor('a'), same(first));
        expect(prefetcher.activeDownloadedBytes, 400000);
        prefetcher.cancelCycle();
        expect(first.isCancelled, isTrue);
        await newCycle;
      });

      test('skips already-cached entries', () async {
        final mockFile = _MockFile();
        when(() => cache.getCachedFileSync('id1')).thenReturn(mockFile);

        final videos = [_makeVideo('id1', url: 'http://example.com/1.m3u8')];

        await prefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
        );

        verifyNever(
          () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
        );
        expect(logs.any((l) => l.contains('already cached')), isTrue);
      });

      test('skips entries with empty URL list from resolver', () async {
        when(() => cache.getCachedFileSync(any())).thenReturn(null);

        final videos = [_makeVideo('id2')];

        await prefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (_) => [],
        );

        verifyNever(
          () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
        );
        expect(logs.any((l) => l.contains('no URLs')), isTrue);
      });

      test('downloads uncached entries', () async {
        final mockFile = _MockFile();
        const url = 'http://example.com/video.m3u8';

        when(() => cache.getCachedFileSync('id3')).thenReturn(null);
        when(
          () => cache.cacheFileCancellable(url, key: 'id3'),
        ).thenReturn(CancellableCacheOperation.completed(mockFile));

        final videos = [_makeVideo('id3', url: url)];

        await prefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
        );

        verify(() => cache.cacheFileCancellable(url, key: 'id3')).called(1);
        expect(logs.any((l) => l.contains('completed')), isTrue);
      });

      test('ignores indices outside videos list bounds', () async {
        final videos = [_makeVideo('id4', url: 'http://example.com/4.m3u8')];

        // endIndex 5 is out of bounds; should not throw.
        when(() => cache.getCachedFileSync(any())).thenReturn(null);
        when(
          () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
        ).thenReturn(CancellableCacheOperation.completed(_MockFile()));

        await prefetcher.run(
          startIndex: 0,
          endIndex: 5,
          videos: videos,
          resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
        );

        // Only id4 at index 0 is valid; no exception thrown.
        verify(
          () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
        ).called(1);
      });

      test(
        'new run cancels in-flight previous cycle (stale generation)',
        () async {
          when(() => cache.getCachedFileSync(any())).thenReturn(null);

          var secondRunStarted = false;
          late final DiskPrefetcher slowPrefetcher;

          final slowCache = _MockMediaCacheManager();
          final logs2 = <String>[];
          slowPrefetcher = DiskPrefetcher(cache: slowCache, log: logs2.add);

          // Slow download that completes after a future.
          final downloadCompleter = _ManualCompleter<File?>();
          when(() => slowCache.getCachedFileSync(any())).thenReturn(null);
          when(
            () => slowCache.cacheFileCancellable(any(), key: any(named: 'key')),
          ).thenAnswer((_) {
            secondRunStarted = true;
            return _PendingOperation(downloadCompleter.future);
          });

          final videos = List.generate(
            5,
            (i) => _makeVideo('v$i', url: 'http://example.com/$i.m3u8'),
          );

          // Start first run (will stall on the slow operation at index 0).
          final firstRun = slowPrefetcher.run(
            startIndex: 0,
            endIndex: 0,
            videos: videos,
            resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
          );

          // Allow first run to start.
          await Future<void>.delayed(Duration.zero);
          expect(secondRunStarted, isTrue);

          // Second run with a range far from index 0 — should cancel.
          unawaited(
            slowPrefetcher.run(
              startIndex: 3,
              endIndex: 4,
              videos: videos,
              resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
            ),
          );

          // Unblock the slow download — but the first run is stale, should
          // detect cancellation and exit early.
          downloadCompleter.complete(null);
          await firstRun;

          expect(
            logs2.any((l) => l.contains('aborted') || l.contains('cancelled')),
            isTrue,
          );
          slowPrefetcher.dispose();
        },
      );

      test(
        'skips restart when active download index is within new range',
        () async {
          final slowCache = _MockMediaCacheManager();
          final logs2 = <String>[];
          final slowPrefetcher = DiskPrefetcher(
            cache: slowCache,
            log: logs2.add,
          );

          final downloadCompleter = _ManualCompleter<File?>();
          when(() => slowCache.getCachedFileSync(any())).thenReturn(null);
          when(
            () => slowCache.cacheFileCancellable(any(), key: any(named: 'key')),
          ).thenAnswer((_) => _PendingOperation(downloadCompleter.future));

          final videos = List.generate(
            10,
            (i) => _makeVideo('v$i', url: 'http://example.com/$i.m3u8'),
          );

          // Start cycle downloading index 3..8.
          unawaited(
            slowPrefetcher.run(
              startIndex: 3,
              endIndex: 8,
              videos: videos,
              resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
            ),
          );

          // Let the first download start (index 3).
          await Future<void>.delayed(Duration.zero);

          // Second run with overlapping range — active index 3 is within
          // [2..7], so the cycle should NOT restart.
          unawaited(
            slowPrefetcher.run(
              startIndex: 2,
              endIndex: 7,
              videos: videos,
              resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
            ),
          );

          expect(logs2.any((l) => l.contains('still active')), isTrue);

          // Only one cacheFileCancellable call — the second run skipped.
          verify(
            () => slowCache.cacheFileCancellable(any(), key: any(named: 'key')),
          ).called(1);

          downloadCompleter.complete(null);
          slowPrefetcher.dispose();
        },
      );

      test('logs failure when download returns null', () async {
        const url = 'http://example.com/video.m3u8';
        final failCompleter = _ManualCompleter<File?>();

        when(() => cache.getCachedFileSync('id_fail')).thenReturn(null);
        when(
          () => cache.cacheFileCancellable(url, key: 'id_fail'),
        ).thenAnswer((_) => _PendingOperation(failCompleter.future));

        final videos = [_makeVideo('id_fail', url: url)];

        final runFuture = prefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
        );

        failCompleter.complete(null);
        await runFuture;

        expect(logs.any((l) => l.contains('failed')), isTrue);
      });

      test('defers HTTP 202 prefetch without trying fallback URL', () async {
        var now = DateTime.utc(2026, 6, 25);
        final processingPrefetcher = DiskPrefetcher(
          cache: cache,
          log: logs.add,
          now: () => now,
        );
        addTearDown(processingPrefetcher.dispose);

        when(() => cache.getCachedFileSync('id_processing')).thenReturn(null);
        when(
          () => cache.cacheFileCancellable(
            'http://example.com/processing.mp4',
            key: 'id_processing',
          ),
        ).thenReturn(
          _PendingResultOperation.completed(
            const CancellableDownloadResult(
              file: null,
              statusCode: 202,
              headers: {'retry-after': '20'},
            ),
          ),
        );

        final videos = [_makeVideo('id_processing')];

        await processingPrefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (_) => const [
            'http://example.com/processing.mp4',
            'http://example.com/fallback.mp4',
          ],
        );

        verifyNever(
          () => cache.cacheFileCancellable(
            'http://example.com/fallback.mp4',
            key: any(named: 'key'),
            aliasKey: any(named: 'aliasKey'),
          ),
        );
        expect(logs.any((l) => l.contains('media processing')), isTrue);

        logs.clear();
        await processingPrefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (_) => const [
            'http://example.com/processing.mp4',
            'http://example.com/fallback.mp4',
          ],
        );

        expect(logs.any((l) => l.contains('Prefetch skip')), isTrue);

        now = now.add(const Duration(seconds: 21));
        logs.clear();
        await processingPrefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (_) => const [
            'http://example.com/processing.mp4',
            'http://example.com/fallback.mp4',
          ],
        );

        verify(
          () => cache.cacheFileCancellable(
            'http://example.com/processing.mp4',
            key: 'id_processing',
          ),
        ).called(2);
      });

      test('defers HTTP 202 prefetch until Retry-After HTTP date', () async {
        var now = DateTime.utc(2026, 6, 25, 12);
        final processingPrefetcher = DiskPrefetcher(
          cache: cache,
          log: logs.add,
          now: () => now,
        );
        addTearDown(processingPrefetcher.dispose);

        when(
          () => cache.getCachedFileSync('id_processing_date'),
        ).thenReturn(null);
        when(
          () => cache.cacheFileCancellable(
            'http://example.com/processing.mp4',
            key: 'id_processing_date',
          ),
        ).thenReturn(
          _PendingResultOperation.completed(
            CancellableDownloadResult(
              file: null,
              statusCode: 202,
              headers: {
                'retry-after': HttpDate.format(
                  now.add(const Duration(seconds: 30)),
                ),
              },
            ),
          ),
        );

        final videos = [_makeVideo('id_processing_date')];

        await processingPrefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (_) => const ['http://example.com/processing.mp4'],
        );

        logs.clear();
        now = now.add(const Duration(seconds: 29));
        await processingPrefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (_) => const ['http://example.com/processing.mp4'],
        );

        expect(logs.any((l) => l.contains('Prefetch skip')), isTrue);

        logs.clear();
        now = now.add(const Duration(seconds: 1));
        await processingPrefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (_) => const ['http://example.com/processing.mp4'],
        );

        expect(logs.any((l) => l.contains('media processing')), isTrue);
        verify(
          () => cache.cacheFileCancellable(
            'http://example.com/processing.mp4',
            key: 'id_processing_date',
          ),
        ).called(2);
      });

      test('uses default retry delay for invalid Retry-After header', () async {
        var now = DateTime.utc(2026, 6, 25, 12);
        final processingPrefetcher = DiskPrefetcher(
          cache: cache,
          log: logs.add,
          now: () => now,
        );
        addTearDown(processingPrefetcher.dispose);

        when(
          () => cache.getCachedFileSync('id_processing_invalid'),
        ).thenReturn(null);
        when(
          () => cache.cacheFileCancellable(
            'http://example.com/processing.mp4',
            key: 'id_processing_invalid',
          ),
        ).thenReturn(
          _PendingResultOperation.completed(
            const CancellableDownloadResult(
              file: null,
              statusCode: 202,
              headers: {'retry-after': 'not a date'},
            ),
          ),
        );

        final videos = [_makeVideo('id_processing_invalid')];

        await processingPrefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (_) => const ['http://example.com/processing.mp4'],
        );

        logs.clear();
        now = now.add(const Duration(seconds: 14));
        await processingPrefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (_) => const ['http://example.com/processing.mp4'],
        );

        expect(logs.any((l) => l.contains('Prefetch skip')), isTrue);

        logs.clear();
        now = now.add(const Duration(seconds: 1));
        await processingPrefetcher.run(
          startIndex: 0,
          endIndex: 0,
          videos: videos,
          resolveUrls: (_) => const ['http://example.com/processing.mp4'],
        );

        expect(logs.any((l) => l.contains('media processing')), isTrue);
        verify(
          () => cache.cacheFileCancellable(
            'http://example.com/processing.mp4',
            key: 'id_processing_invalid',
          ),
        ).called(2);
      });

      test(
        'cancels stalled download after stallTimeout and tries next URL',
        () async {
          final stallCache = _MockMediaCacheManager();
          final logs2 = <String>[];
          final stallPrefetcher = DiskPrefetcher(
            cache: stallCache,
            log: logs2.add,
            stallTimeout: const Duration(milliseconds: 50),
          );

          // First URL: never completes (simulates a silently-stalled
          // HTTP stream — no FileInfo, no error event).
          final stalledOp = _PendingOperation(Completer<File?>().future);
          // Second URL: completes successfully.
          final mockFile = _MockFile();
          final completedOp = CancellableCacheOperation.completed(mockFile);

          when(() => stallCache.getCachedFileSync(any())).thenReturn(null);
          when(
            () => stallCache.cacheFileCancellable(
              'http://example.com/dead',
              key: any(named: 'key'),
              aliasKey: any(named: 'aliasKey'),
            ),
          ).thenReturn(stalledOp);
          when(
            () => stallCache.cacheFileCancellable(
              'http://example.com/ok',
              key: any(named: 'key'),
              aliasKey: any(named: 'aliasKey'),
            ),
          ).thenReturn(completedOp);

          final videos = [_makeVideo('id_stall')];

          await stallPrefetcher.run(
            startIndex: 0,
            endIndex: 0,
            videos: videos,
            resolveUrls: (_) => const [
              'http://example.com/dead',
              'http://example.com/ok',
            ],
          );

          expect(stalledOp.isCancelled, isTrue);
          expect(logs2.any((l) => l.contains('idle timeout')), isTrue);
          expect(logs2.any((l) => l.contains('completed')), isTrue);
          stallPrefetcher.dispose();
        },
      );

      test('allows total download time beyond timeout while bytes arrive', () {
        fakeAsync((async) {
          final progressCache = _MockMediaCacheManager();
          final progressLogs = <String>[];
          final progressPrefetcher = DiskPrefetcher(
            cache: progressCache,
            log: progressLogs.add,
          );
          final operation = _ProgressOperation();
          when(() => progressCache.getCachedFileSync(any())).thenReturn(null);
          when(
            () => progressCache.cacheFileCancellable(
              any(),
              key: any(named: 'key'),
            ),
          ).thenReturn(operation);

          var completed = false;
          unawaited(
            progressPrefetcher
                .run(
                  startIndex: 0,
                  endIndex: 0,
                  videos: [_makeVideo('progressing')],
                  resolveUrls: (_) => const ['https://example.com/video.mp4'],
                )
                .then((_) => completed = true),
          );
          async.flushMicrotasks();

          for (var i = 1; i <= 3; i++) {
            async.elapse(const Duration(seconds: 7));
            operation.reportProgress(i * 100);
            async.flushMicrotasks();
            expect(operation.isCancelled, isFalse);
          }

          operation.complete(_MockFile());
          async.flushMicrotasks();

          expect(completed, isTrue);
          expect(operation.isCancelled, isFalse);
          expect(progressLogs.any((log) => log.contains('completed')), isTrue);
          progressPrefetcher.dispose();
        });
      });
    });

    group('cancelActive', () {
      test('can be called when no operation is active', () {
        expect(() => prefetcher.cancelActive(), returnsNormally);
      });
    });

    group('cancelCycle', () {
      test('can be called when no operation is active', () {
        expect(() => prefetcher.cancelCycle(), returnsNormally);
      });

      test(
        'halts the running cycle so it does not advance to the next index',
        () async {
          final slowCache = _MockMediaCacheManager();
          final logs2 = <String>[];
          final slowPrefetcher = DiskPrefetcher(
            cache: slowCache,
            log: logs2.add,
          );

          final downloadCompleter = _ManualCompleter<File?>();
          var downloadCalls = 0;
          when(() => slowCache.getCachedFileSync(any())).thenReturn(null);
          when(
            () => slowCache.cacheFileCancellable(any(), key: any(named: 'key')),
          ).thenAnswer((_) {
            downloadCalls++;
            return _PendingOperation(downloadCompleter.future);
          });

          final videos = List.generate(
            5,
            (i) => _makeVideo('v$i', url: 'http://example.com/$i.m3u8'),
          );

          final run = slowPrefetcher.run(
            startIndex: 0,
            endIndex: 4,
            videos: videos,
            resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
          );

          // Let the cycle start the first download and park on it.
          await Future<void>.delayed(Duration.zero);
          expect(downloadCalls, equals(1));

          // Pause the whole cycle, then release the in-flight download.
          slowPrefetcher.cancelCycle();
          downloadCompleter.complete(null);
          await run;

          // The loop exited instead of advancing to index 1+.
          expect(downloadCalls, equals(1));
          slowPrefetcher.dispose();
        },
      );
    });

    group('active downloads', () {
      test(
        'exposes activeIndex, activeVideoId, and activeOperationFor while '
        'downloading',
        () async {
          final dlCompleter = _ManualCompleter<File?>();
          when(() => cache.getCachedFileSync(any())).thenReturn(null);
          when(
            () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
          ).thenAnswer((_) => _PendingOperation(dlCompleter.future));

          final videos = [
            _makeVideo('v0', url: 'https://example.com/0.mp4'),
            _makeVideo('v1', url: 'https://example.com/1.mp4'),
          ];

          final runFuture = prefetcher.run(
            startIndex: 1,
            endIndex: 1,
            videos: videos,
            resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
          );
          expect(prefetcher.activeIndex, equals(1));
          expect(prefetcher.activeVideoId, equals('v1'));
          expect(prefetcher.activeDownloadedBytes, equals(0));
          expect(prefetcher.activeOperationFor('v1'), isNotNull);
          expect(prefetcher.activeOperationFor('v0'), isNull);

          dlCompleter.complete(_MockFile());
          await runFuture;

          expect(prefetcher.activeIndex, isNull);
          expect(prefetcher.activeVideoId, isNull);
          expect(prefetcher.activeDownloadedBytes, equals(0));
          expect(prefetcher.activeOperationFor('v1'), isNull);
        },
      );

      test(
        'tracks activeDownloadedBytes from progress stream and resets on '
        'cancel',
        () async {
          final operation = _ProgressOperation();
          when(() => cache.getCachedFileSync(any())).thenReturn(null);
          when(
            () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
          ).thenReturn(operation);

          final runFuture = prefetcher.run(
            startIndex: 0,
            endIndex: 0,
            videos: [_makeVideo('v0', url: 'https://example.com/0.mp4')],
            resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
          );
          expect(prefetcher.activeDownloadedBytes, equals(0));
          operation.reportProgress(512 * 1024);
          expect(prefetcher.activeDownloadedBytes, equals(512 * 1024));

          prefetcher.cancelActive();
          expect(prefetcher.activeDownloadedBytes, equals(0));
          await runFuture;
        },
      );

      test(
        'excludeIndices cancels an overlapping active download already '
        'streaming in a player and skips excluded indices',
        () async {
          final dlCompleter = _ManualCompleter<File?>();
          final pendingOp = _PendingOperation(dlCompleter.future);
          when(() => cache.getCachedFileSync(any())).thenReturn(null);
          when(
            () => cache.cacheFileCancellable(
              'https://example.com/2.mp4',
              key: 'v2',
            ),
          ).thenReturn(pendingOp);
          when(
            () => cache.cacheFileCancellable(
              'https://example.com/4.mp4',
              key: 'v4',
            ),
          ).thenReturn(CancellableCacheOperation.completed(_MockFile()));

          final videos = List.generate(
            5,
            (i) => _makeVideo('v$i', url: 'https://example.com/$i.mp4'),
          );

          final firstRun = prefetcher.run(
            startIndex: 2,
            endIndex: 4,
            videos: videos,
            resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
          );
          expect(prefetcher.activeIndex, equals(2));

          // Viewer moved forward: index 2 is now streaming directly in a live
          // player and index 3 is also excluded; prefetcher must cancel index
          // 2 instead of double-downloading it and proceed directly to index 4.
          final secondRun = prefetcher.run(
            startIndex: 3,
            endIndex: 4,
            videos: videos,
            excludeIndices: const {2, 3},
            resolveUrls: (v) => [if (v.videoUrl != null) v.videoUrl!],
          );

          expect(pendingOp.isCancelled, isTrue);
          dlCompleter.complete(null);
          await Future.wait([firstRun, secondRun]);

          verifyNever(
            () => cache.cacheFileCancellable(
              'https://example.com/3.mp4',
              key: 'v3',
            ),
          );
          verify(
            () => cache.cacheFileCancellable(
              'https://example.com/4.mp4',
              key: 'v4',
            ),
          ).called(1);
        },
      );
    });

    group('dispose', () {
      test('cancels active operation without throwing', () {
        expect(() => prefetcher.dispose(), returnsNormally);
      });
    });
  });
}

/// Simple completer wrapper to satisfy the [Future] in our fake operation.
class _ManualCompleter<T> {
  final _completer = Completer<T>();
  Future<T> get future => _completer.future;
  void complete(T value) => _completer.complete(value);
}

/// A [CancellableCacheOperation] whose [file] future is controlled manually.
class _PendingOperation implements CancellableCacheOperation {
  _PendingOperation(this._fileFuture);

  final Future<File?> _fileFuture;

  @override
  bool get isJoined => false;

  @override
  Stream<int> get progressBytes => const Stream.empty();

  @override
  Future<File?> get file => _fileFuture;

  @override
  Future<CancellableDownloadResult> get result async =>
      CancellableDownloadResult(file: await _fileFuture);

  @override
  bool get isCancelled => _cancelled;
  bool _cancelled = false;

  @override
  void cancel() => _cancelled = true;
}

class _PendingResultOperation implements CancellableCacheOperation {
  _PendingResultOperation.completed(CancellableDownloadResult result)
    : _resultFuture = Future<CancellableDownloadResult>.value(result);

  final Future<CancellableDownloadResult> _resultFuture;

  @override
  bool get isJoined => false;

  @override
  Stream<int> get progressBytes => const Stream.empty();

  @override
  Future<File?> get file async => (await _resultFuture).file;

  @override
  Future<CancellableDownloadResult> get result => _resultFuture;

  @override
  bool get isCancelled => _cancelled;
  bool _cancelled = false;

  @override
  void cancel() => _cancelled = true;
}

class _ProgressOperation implements CancellableCacheOperation {
  @override
  bool isJoined = false;

  final _resultCompleter = Completer<CancellableDownloadResult>();
  final _progressController = StreamController<int>.broadcast(sync: true);

  @override
  Future<File?> get file async => (await result).file;

  @override
  Stream<int> get progressBytes => _progressController.stream;

  @override
  Future<CancellableDownloadResult> get result => _resultCompleter.future;

  @override
  bool get isCancelled => _cancelled;
  bool _cancelled = false;

  void reportProgress(int bytes) => _progressController.add(bytes);

  void complete(File file) {
    _resultCompleter.complete(CancellableDownloadResult(file: file));
    unawaited(_progressController.close());
  }

  @override
  void cancel() {
    _cancelled = true;
    if (!_resultCompleter.isCompleted) {
      _resultCompleter.complete(const CancellableDownloadResult(file: null));
    }
    unawaited(_progressController.close());
  }
}
