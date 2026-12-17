// ABOUTME: Tests for keeping the moving version of a sticker with its draft:
// ABOUTME: stalled downloads, broken files and what is retried.

import 'dart:async';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/utils/animated_sticker.dart';

import '../helpers/animated_sticker_fixture.dart';

class _MockDownload extends Mock implements CancellableDownload {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('keepAnimatedSticker', () {
    late Directory directory;
    late Directory documents;
    late MockStickerCache cache;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('animated_sticker');
      cache = MockStickerCache();
      documents = keepAnimatedStickersFrom(cache);
      when(() => cache.getFileFromCache(any())).thenAnswer((_) async => null);
      when(() => cache.removeCachedFile(any())).thenAnswer((_) async {});
    });

    tearDown(() {
      stopServingAnimatedStickers();
      directory.deleteSync(recursive: true);
    });

    /// Answers each download with the next of [operations].
    void serve(List<CancellableCacheOperation> operations) {
      final next = operations.iterator;
      when(
        () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
      ).thenAnswer((_) => (next..moveNext()).current);
    }

    File file(String name, List<int> bytes) =>
        File('${directory.path}/$name')..writeAsBytesSync(bytes);

    /// A download that never ends, and reports [progress].
    CancellableCacheOperation stalled({
      Stream<int> progress = const Stream.empty(),
    }) {
      final download = _MockDownload();
      when(
        () => download.result,
      ).thenAnswer((_) => Completer<CancellableDownloadResult>().future);
      when(() => download.progressBytes).thenAnswer((_) => progress);
      return CancellableCacheOperation.fromDownload(download);
    }

    test('gives up on a download that stays stuck', () {
      fakeAsync((async) {
        final operations = [stalled(), stalled(), stalled()];
        serve(operations);
        Object? error;
        unawaited(
          keepAnimatedSticker(
            animatedTestSticker,
          ).then<void>((_) {}, onError: (Object e) => error = e),
        );

        async.elapse(const Duration(seconds: 19));
        expect(operations.first.isCancelled, isFalse);

        async.elapse(const Duration(seconds: 60));
        expect(error, isA<MediaCacheImageLoadException>());
        expect(operations.every((operation) => operation.isCancelled), isTrue);
        // Dropped each time: the next attempt would join the stuck one.
        verify(() => cache.removeCachedFile(animatedTestStickerUrl)).called(3);
      });
    });

    test('waits for a slow download that keeps delivering', () {
      fakeAsync((async) {
        final progress = StreamController<int>.broadcast();
        final operation = stalled(progress: progress.stream);
        serve([operation, stalled(), stalled()]);
        keepAnimatedSticker(animatedTestSticker).ignore();

        for (var i = 0; i < 6; i++) {
          async.elapse(const Duration(seconds: 15));
          progress.add(i);
        }

        expect(operation.isCancelled, isFalse);
        unawaited(progress.close());
        async.elapse(const Duration(minutes: 2));
      });
    });

    test('waits for the app to come back before it downloads', () {
      final binding = TestWidgetsFlutterBinding.instance;
      void enter(List<AppLifecycleState> states) =>
          states.forEach(binding.handleAppLifecycleStateChanged);
      const back = [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ];
      enter(const [
        AppLifecycleState.resumed,
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      addTearDown(() {
        if (binding.lifecycleState == AppLifecycleState.paused) {
          enter(back);
        } else if (binding.lifecycleState == AppLifecycleState.inactive) {
          enter([AppLifecycleState.resumed]);
        }
      });

      fakeAsync((async) {
        final operation = stalled();
        serve([operation, for (var i = 0; i < 5; i++) stalled()]);
        keepAnimatedSticker(animatedTestSticker).ignore();

        async.elapse(const Duration(minutes: 1));
        verifyNever(
          () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
        );

        enter(back.take(2).toList());
        async.elapse(const Duration(seconds: 5));
        verifyNever(
          () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
        );

        // A new attempt while the app is visible but still unfocused must
        // wait too. The app keeps the cache suspended until resumed.
        keepAnimatedSticker(
          animatedTestSticker.copyWith(
            assetPath: 'assets/divine_stickers/alert.webp',
          ),
        ).ignore();
        async.flushMicrotasks();
        verifyNever(
          () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
        );

        enter([AppLifecycleState.resumed]);
        async.flushMicrotasks();
        verify(
          () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
        ).called(2);
        expect(operation.isCancelled, isFalse);
        async.elapse(const Duration(minutes: 2));
      });
    });

    test('replaces a file that is not an image', () async {
      serve([
        CancellableCacheOperation.completed(
          file('page.webp', '<html></html>'.codeUnits),
        ),
        CancellableCacheOperation.completed(
          file('heart.webp', animatedTestStickerBytes),
        ),
      ]);

      final kept = await keepAnimatedSticker(animatedTestSticker);

      expect(kept.readAsBytesSync(), animatedTestStickerBytes);
    });

    test('replaces a still image with the animation', () async {
      serve([
        CancellableCacheOperation.completed(
          file('still.webp', stillTestStickerBytes),
        ),
        CancellableCacheOperation.completed(
          file('heart.webp', animatedTestStickerBytes),
        ),
      ]);

      final kept = await keepAnimatedSticker(animatedTestSticker);

      expect(kept.readAsBytesSync(), animatedTestStickerBytes);
    });

    test('fails when it only ever gets a still image', () async {
      final still = file('still.webp', stillTestStickerBytes);
      serve([
        for (var i = 0; i < 3; i++) CancellableCacheOperation.completed(still),
      ]);

      await expectLater(
        keepAnimatedSticker(animatedTestSticker),
        throwsFormatException,
      );
      verify(() => cache.removeCachedFile(animatedTestStickerUrl)).called(3);
      expect(documents.listSync(), isEmpty);
    });

    test('keeps the file where the draft owns it, out of the cache', () async {
      serve([
        CancellableCacheOperation.completed(
          file('heart.webp', animatedTestStickerBytes),
        ),
      ]);

      final kept = await keepAnimatedSticker(animatedTestSticker);

      expect(documents.listSync().map((entry) => entry.path), [
        '${documents.path}/animated_sticker_heart.webp',
      ]);
      expect(kept.path, '${documents.path}/animated_sticker_heart.webp');
      verify(() => cache.removeCachedFile(animatedTestStickerUrl)).called(1);
    });

    test('shares a pending download between the canvas and export', () async {
      final download = _MockDownload();
      final started = Completer<void>();
      final result = Completer<CancellableDownloadResult>();
      when(() => download.result).thenAnswer((_) => result.future);
      when(() => download.progressBytes)
          .thenAnswer((_) => const Stream.empty());
      when(
        () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
      ).thenAnswer((_) {
        if (!started.isCompleted) started.complete();
        return CancellableCacheOperation.fromDownload(download);
      });
      final downloaded = file('heart.webp', animatedTestStickerBytes);
      when(() => cache.removeCachedFile(any())).thenAnswer((_) async {
        if (downloaded.existsSync()) downloaded.deleteSync();
      });

      final canvas = keepAnimatedSticker(animatedTestSticker);
      await started.future;
      final export = keepAnimatedSticker(animatedTestSticker);
      final keptFiles = Future.wait([canvas, export]);
      await pumpEventQueue();
      result.complete(CancellableDownloadResult(file: downloaded));

      final [canvasFile, exportFile] = await keptFiles;
      expect(canvasFile.path, exportFile.path);
      expect(exportFile.readAsBytesSync(), animatedTestStickerBytes);
      verify(
        () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
      ).called(1);
      verify(() => cache.removeCachedFile(animatedTestStickerUrl)).called(1);
    });

    test('needs no network for a sticker it already kept', () async {
      File(
        '${documents.path}/animated_sticker_heart.webp',
      ).writeAsBytesSync(animatedTestStickerBytes);

      final kept = await keepAnimatedSticker(animatedTestSticker);

      expect(kept.readAsBytesSync(), animatedTestStickerBytes);
      verifyNever(
        () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
      );
    });

    test('downloads again in place of a kept file that is broken', () async {
      File(
        '${documents.path}/animated_sticker_heart.webp',
      ).writeAsBytesSync(const [1, 2, 3]);
      serve([
        CancellableCacheOperation.completed(
          file('heart.webp', animatedTestStickerBytes),
        ),
      ]);

      final kept = await keepAnimatedSticker(animatedTestSticker);

      expect(kept.readAsBytesSync(), animatedTestStickerBytes);
    });
  });

  group('keptAnimatedStickerPathsInHistory', () {
    test('only assigns animation ownership to bundled catalog stickers', () {
      final unsupported = animatedTestSticker.copyWith(
        assetPath: 'assets/stickers/custom.webp',
      );
      final invalidDimensions = {
        ...animatedTestSticker.toJson(),
        'animation': {'width': 0, 'height': 512},
      };

      expect(
        keptAnimatedStickerPathsInHistory({
          'layers': [unsupported.toJson(), invalidDimensions],
        }, '/docs'),
        isEmpty,
      );
      expect(animatedStickerUrl(unsupported), isNull);
    });

    test('names every animated sticker of the history once, undone and '
        'grouped ones too, and no still one', () {
      final sticker = animatedTestSticker.toJson();
      final alert = {
        ...sticker,
        'assetPath': 'assets/divine_stickers/alert.webp',
      };
      final history = <String, dynamic>{
        'history': [
          {
            'layers': [
              {'meta': sticker},
              {'meta': animatedTestSticker.still.toJson()},
            ],
          },
          {
            'layers': [
              {'meta': sticker},
              {
                'meta': {
                  'stickerGroup': {
                    'children': [
                      {'sticker': alert},
                    ],
                  },
                },
              },
            ],
          },
        ],
      };

      expect(keptAnimatedStickerPathsInHistory(history, '/docs'), {
        '/docs/animated_sticker_heart.webp',
        '/docs/animated_sticker_alert.webp',
      });
    });
  });
}
