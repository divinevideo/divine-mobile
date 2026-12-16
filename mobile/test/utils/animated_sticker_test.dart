// ABOUTME: Tests for loading the moving version of a sticker for the export:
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

  group('loadAnimatedStickerFrames', () {
    late Directory directory;
    late MockStickerCache cache;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('animated_sticker');
      cache = MockStickerCache();
      debugAnimatedStickerCache = cache;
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
          loadAnimatedStickerFrames(
            animatedTestStickerUrl,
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
        serve([operation]);
        loadAnimatedStickerFrames(animatedTestStickerUrl).ignore();

        for (var i = 0; i < 6; i++) {
          async.elapse(const Duration(seconds: 15));
          progress.add(i);
        }

        expect(operation.isCancelled, isFalse);
        unawaited(progress.close());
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
        if (binding.lifecycleState == AppLifecycleState.paused) enter(back);
      });

      fakeAsync((async) {
        final operation = stalled();
        serve([operation]);
        loadAnimatedStickerFrames(animatedTestStickerUrl).ignore();

        async.elapse(const Duration(minutes: 1));
        verifyNever(
          () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
        );

        enter(back);
        async.flushMicrotasks();
        verify(
          () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
        ).called(1);
        expect(operation.isCancelled, isFalse);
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

      final frames = await loadAnimatedStickerFrames(animatedTestStickerUrl);

      addTearDown(() {
        for (final frame in frames) {
          frame.image.dispose();
        }
      });
      expect(frames, hasLength(2));
      verify(() => cache.removeCachedFile(animatedTestStickerUrl)).called(1);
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

      final frames = await loadAnimatedStickerFrames(animatedTestStickerUrl);

      addTearDown(() {
        for (final frame in frames) {
          frame.image.dispose();
        }
      });
      expect(frames, hasLength(2));
      verify(() => cache.removeCachedFile(animatedTestStickerUrl)).called(1);
    });

    test('fails when it only ever gets a still image', () async {
      final still = file('still.webp', stillTestStickerBytes);
      serve([
        for (var i = 0; i < 3; i++) CancellableCacheOperation.completed(still),
      ]);

      await expectLater(
        loadAnimatedStickerFrames(animatedTestStickerUrl),
        throwsFormatException,
      );
      verify(() => cache.removeCachedFile(animatedTestStickerUrl)).called(3);
    });
  });
}
