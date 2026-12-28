import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/services/community_content_label_service.dart';
import 'package:openvine/services/community_content_warning_constants.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockRepository extends Mock implements CommunityContentLabelRepository {}

class _MockContentFilterService extends Mock implements ContentFilterService {}

class _MockVideoEvent extends Mock implements VideoEvent {}

void main() {
  group(CommunityContentLabelService, () {
    late _MockRepository repository;
    late _MockContentFilterService contentFilter;
    late CommunityContentLabelService service;
    late _MockVideoEvent video;
    late DateTime now;

    const videoId =
        'f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2';

    setUpAll(() {
      registerFallbackValue(_MockVideoEvent());
      registerFallbackValue(ContentLabel.gambling);
    });

    setUp(() {
      repository = _MockRepository();
      contentFilter = _MockContentFilterService();
      now = DateTime.utc(2026);
      service = CommunityContentLabelService(
        repository: repository,
        contentFilterService: contentFilter,
        now: () => now,
      );
      video = _MockVideoEvent();
      when(() => video.id).thenReturn(videoId);
      // By default no explicit preference (defaults to warn).
      when(
        () => contentFilter.getPreference(any()),
      ).thenReturn(ContentFilterPreference.warn);
    });

    test('warnLabelsFor is empty before prefetch', () {
      expect(service.warnLabelsFor(video), isEmpty);
    });

    test(
      'warnLabelsFor returns crossed-threshold labels after prefetch',
      () async {
        when(
          () => repository.communityLabelsForVideo(any()),
        ).thenAnswer((_) async => {'gambling'});

        await service.prefetch(video);

        expect(service.warnLabelsFor(video), equals({'gambling'}));
      },
    );

    test('warnLabelsFor excludes labels the viewer set to show', () async {
      when(
        () => repository.communityLabelsForVideo(any()),
      ).thenAnswer((_) async => {'gambling', 'violence'});
      when(
        () => contentFilter.getPreference(ContentLabel.gambling),
      ).thenReturn(ContentFilterPreference.show);

      await service.prefetch(video);

      expect(service.warnLabelsFor(video), equals({'violence'}));
    });

    test(
      'prefetch queries the repository once per video within the TTL',
      () async {
        when(
          () => repository.communityLabelsForVideo(any()),
        ).thenAnswer((_) async => {'gambling'});

        await service.prefetch(video);
        await service.prefetch(video);

        verify(() => repository.communityLabelsForVideo(any())).called(1);
      },
    );

    test(
      'coalesces same-frame preview prefetches into a single batched lookup',
      () async {
        final videos = List.generate(5, (index) {
          final event = _MockVideoEvent();
          when(() => event.id).thenReturn('$index' * 64);
          return event;
        });
        final batches = <List<VideoEvent>>[];
        when(() => repository.communityLabelsForVideos(any())).thenAnswer((
          call,
        ) async {
          final batch = call.positionalArguments.single as List<VideoEvent>;
          batches.add(batch);
          return {
            for (final item in batch)
              item.id: item == videos.last
                  ? const CommunityLabelLookupOutcome.complete({'gambling'})
                  : const CommunityLabelLookupOutcome.complete({}),
          };
        });

        await Future.wait(
          videos.map(
            (video) => service.prefetchPreview(video, isMounted: () => true),
          ),
        );

        expect(batches, hasLength(1));
        expect(batches.single, equals(videos));
        expect(
          videos.every(service.hasCompleteResultFor),
          isTrue,
        );
        expect(service.warnLabelsFor(videos.last), equals({'gambling'}));
        verifyNever(() => repository.communityLabelsForVideo(any()));
      },
    );

    test(
      'chunks large preview bursts and gives queued chunks a turn after '
      'earlier batches finish',
      () async {
        const chunkSize = CommunityContentWarningConstants.batchLookupMaxVideos;
        const total = chunkSize * 2 + 3;
        final videos = List.generate(total, (index) {
          final event = _MockVideoEvent();
          when(() => event.id)
              .thenReturn(index.toRadixString(16).padLeft(64, '0'));
          return event;
        });
        final firstReads = Completer<void>();
        final startedChunks = <List<VideoEvent>>[];
        when(() => repository.communityLabelsForVideos(any())).thenAnswer((
          call,
        ) async {
          final batch = call.positionalArguments.single as List<VideoEvent>;
          startedChunks.add(batch);
          if (startedChunks.length <= 2) {
            await firstReads.future;
          }
          return {
            for (final item in batch)
              item.id: const CommunityLabelLookupOutcome.complete({}),
          };
        });

        final pending = Future.wait(
          videos.map(
            (video) => service.prefetchPreview(video, isMounted: () => true),
          ),
        );
        await pumpEventQueue();
        expect(startedChunks, hasLength(2));
        expect(startedChunks[0], hasLength(chunkSize));
        expect(startedChunks[1], hasLength(chunkSize));

        firstReads.complete();
        await pending;

        expect(startedChunks, hasLength(3));
        expect(startedChunks[2], hasLength(3));
        expect(service.hasCompleteResultFor(videos.last), isTrue);
      },
    );

    test(
      'a playback lookup can start ahead of pending list thumbnail batches',
      () async {
        const chunkSize = CommunityContentWarningConstants.batchLookupMaxVideos;
        final holdingReads = Completer<void>();
        final background = List.generate(chunkSize * 2 + 1, (index) {
          final event = _MockVideoEvent();
          when(() => event.id)
              .thenReturn(index.toRadixString(16).padLeft(64, '0'));
          return event;
        });
        final playing = background.last;
        when(() => repository.communityLabelsForVideos(any())).thenAnswer((
          call,
        ) async {
          final batch = call.positionalArguments.single as List<VideoEvent>;
          await holdingReads.future;
          return {
            for (final item in batch)
              item.id: const CommunityLabelLookupOutcome.complete({}),
          };
        });
        when(() => repository.communityLabelsForVideo(playing))
            .thenAnswer((_) async => <String>{});
        final galleryReads = Future.wait(
          background.map(service.prefetchListThumbnail),
        );
        await pumpEventQueue();

        final playbackRead = service.prefetch(playing);
        await pumpEventQueue();
        final completedBeforeGallery = service.hasCompleteResultFor(playing);
        holdingReads.complete();
        await Future.wait([playbackRead, galleryReads]);

        expect(completedBeforeGallery, isTrue);
        verify(() => repository.communityLabelsForVideo(playing)).called(1);
      },
    );

    test('a queued preview that unmounts uses no lookup slot', () async {
      const chunkSize = CommunityContentWarningConstants.batchLookupMaxVideos;
      final occupied = Completer<void>();
      final firstChunk = List.generate(chunkSize * 2, (index) {
        final event = _MockVideoEvent();
        when(() => event.id)
            .thenReturn('a${index.toRadixString(16).padLeft(63, '0')}');
        return event;
      });
      final abandoned = _MockVideoEvent();
      when(() => abandoned.id).thenReturn('b' * 64);
      final current = _MockVideoEvent();
      when(() => current.id).thenReturn('c' * 64);

      final startedSingle = <VideoEvent>[];
      final startedBatch = <List<VideoEvent>>[];
      when(() => repository.communityLabelsForVideos(any())).thenAnswer((
        call,
      ) async {
        final batch = call.positionalArguments.single as List<VideoEvent>;
        startedBatch.add(batch);
        await occupied.future;
        return {
          for (final item in batch)
            item.id: const CommunityLabelLookupOutcome.complete({}),
        };
      });
      when(() => repository.communityLabelsForVideo(any())).thenAnswer((
        call,
      ) async {
        final video = call.positionalArguments.single as VideoEvent;
        startedSingle.add(video);
        return <String>{};
      });

      var previousViewMounted = true;
      bool previousViewIsMounted() => previousViewMounted;
      final reads = [
        for (final item in firstChunk)
          service.prefetchPreview(item, isMounted: () => true),
        service.prefetchPreview(abandoned, isMounted: previousViewIsMounted),
        service.prefetchPreview(current, isMounted: previousViewIsMounted),
        service.prefetchPreview(current, isMounted: () => true),
      ];
      await pumpEventQueue();
      expect(startedBatch, hasLength(2));
      previousViewMounted = false;
      occupied.complete();
      await Future.wait(reads);

      expect(startedSingle, [current]);
      expect(service.hasCompleteResultFor(current), isTrue);
      expect(service.hasCompleteResultFor(abandoned), isFalse);
    });

    test('a second prefetch waits for the in-flight lookup', () async {
      final result = Completer<Set<String>>();
      when(
        () => repository.communityLabelsForVideo(video),
      ).thenAnswer((_) => result.future);
      final first = service.prefetch(video);
      var finished = false;
      final second = service.prefetch(video).then((_) => finished = true);

      await pumpEventQueue();
      expect(finished, isFalse);
      expect(service.remainingValidity(video), isNull);
      result.complete({});
      await first;
      await second;

      expect(finished, isTrue);
      expect(service.remainingValidity(video), const Duration(minutes: 5));
      verify(() => repository.communityLabelsForVideo(video)).called(1);
    });

    test(
      'a late warning after disposal does not notify a retired service',
      () async {
        final result = Completer<Set<String>>();
        when(
          () => repository.communityLabelsForVideo(video),
        ).thenAnswer((_) => result.future);
        final read = service.prefetch(video);
        service.dispose();

        result.complete({'gambling'});

        await expectLater(read, completes);
      },
    );

    test('prefetch notifies listeners when results arrive', () async {
      when(
        () => repository.communityLabelsForVideo(any()),
      ).thenAnswer((_) async => {'gambling'});
      var notified = 0;
      service.addListener(() => notified++);

      await service.prefetch(video);

      expect(notified, greaterThan(0));
    });

    test(
      'prefetch does not notify when no labels crossed the threshold',
      () async {
        when(
          () => repository.communityLabelsForVideo(any()),
        ).thenAnswer((_) async => <String>{});
        var notified = 0;
        service.addListener(() => notified++);

        await service.prefetch(video);

        // The common case while scrolling: nothing visible changes, so a
        // notify would only trigger feed-wide rebuilds for nothing.
        expect(notified, isZero);
      },
    );

    test('prefetch is a no-op when the repository is not ready', () async {
      final gatedService = CommunityContentLabelService(
        repository: null,
        contentFilterService: contentFilter,
      );

      await gatedService.prefetch(video);

      expect(gatedService.warnLabelsFor(video), isEmpty);
      expect(gatedService.remainingValidity(video), isNull);
    });

    test(
      'keeps a partial warning until a complete lookup replaces it',
      () async {
        when(() => repository.communityLabelsForVideo(video)).thenThrow(
          const CommunityLabelUnavailableException('identity lookup failed', {
            'gambling',
          }),
        );

        await service.prefetch(video);
        expect(service.warnLabelsFor(video), {'gambling'});
        expect(service.hasCompleteResultFor(video), isFalse);
        expect(service.remainingValidity(video), const Duration(minutes: 5));

        when(
          () => contentFilter.getPreference(ContentLabel.gambling),
        ).thenReturn(ContentFilterPreference.show);
        expect(service.warnLabelsFor(video), isEmpty);
        expect(service.hasCompleteResultFor(video), isFalse);

        when(
          () => repository.communityLabelsForVideo(video),
        ).thenAnswer((_) async => {'gambling'});
        now = now.add(const Duration(minutes: 5));
        await service.prefetch(video);
        expect(service.hasCompleteResultFor(video), isTrue);
        expect(service.warnLabelsFor(video), isEmpty);
      },
    );

    test('prefetch caches empty results until the TTL expires', () async {
      when(
        () => repository.communityLabelsForVideo(any()),
      ).thenAnswer((_) async => <String>{});

      await service.prefetch(video);
      await service.prefetch(video);

      expect(service.warnLabelsFor(video), isEmpty);
      verify(() => repository.communityLabelsForVideo(any())).called(1);
    });

    test('prefetch refreshes empty results after the TTL expires', () async {
      var calls = 0;
      when(() => repository.communityLabelsForVideo(any())).thenAnswer((
        _,
      ) async {
        calls++;
        return calls == 1 ? <String>{} : {'gambling'};
      });

      await service.prefetch(video);
      now = now.add(const Duration(minutes: 4));
      expect(service.remainingValidity(video), const Duration(minutes: 1));
      now = now.add(const Duration(minutes: 1));
      expect(service.remainingValidity(video), isNull);
      await service.prefetch(video);

      expect(service.warnLabelsFor(video), equals({'gambling'}));
      verify(() => repository.communityLabelsForVideo(any())).called(2);
    });

    test('warnLabelsFor hides expired cached labels until refreshed', () async {
      when(
        () => repository.communityLabelsForVideo(any()),
      ).thenAnswer((_) async => {'gambling'});

      await service.prefetch(video);
      now = now.add(const Duration(minutes: 5));

      expect(service.warnLabelsFor(video), isEmpty);
    });

    test(
      'prefetch does not cache a degraded result, so the next call retries',
      () async {
        // Transient failure first, then recovery. A cached empty here would
        // suppress a real warning for the whole session.
        var calls = 0;
        when(() => repository.communityLabelsForVideo(any())).thenAnswer((
          _,
        ) async {
          calls++;
          if (calls == 1) {
            throw const CommunityLabelUnavailableException('relay down');
          }
          return {'gambling'};
        });

        await service.prefetch(video);
        expect(service.warnLabelsFor(video), isEmpty);
        expect(service.remainingValidity(video), isNull);

        await service.prefetch(video);

        expect(service.warnLabelsFor(video), equals({'gambling'}));
        verify(() => repository.communityLabelsForVideo(any())).called(2);
      },
    );

    group('dispose', () {
      test('skips list lookups still waiting for a slot', () async {
        const chunkSize = CommunityContentWarningConstants.batchLookupMaxVideos;
        final occupied = Completer<void>();
        final videos = List.generate(chunkSize * 2 + 1, (index) {
          final event = _MockVideoEvent();
          when(() => event.id)
              .thenReturn(index.toRadixString(16).padLeft(64, '0'));
          return event;
        });
        when(() => repository.communityLabelsForVideos(any())).thenAnswer((
          call,
        ) async {
          final batch = call.positionalArguments.single as List<VideoEvent>;
          await occupied.future;
          return {
            for (final item in batch)
              item.id: const CommunityLabelLookupOutcome.complete({'gambling'}),
          };
        });
        final reads = Future.wait(videos.map(service.prefetchListThumbnail));
        await pumpEventQueue();
        verify(() => repository.communityLabelsForVideos(any())).called(2);

        service.dispose();
        occupied.complete();
        await reads;

        verifyNever(() => repository.communityLabelsForVideo(videos.last));
      });

      test('starts no lookup afterwards', () async {
        service.dispose();

        await service.prefetch(video);
        await service.prefetchPreview(video, isMounted: () => true);
        await service.prefetchListThumbnail(video);

        verifyNever(() => repository.communityLabelsForVideo(any()));
      });
    });

    group('a lookup that ends without an answer', () {
      late LogCaptureService logCapture;

      setUp(() async {
        logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
      });

      tearDown(() async {
        await logCapture.clearAllLogs();
      });

      test('is logged with the full video id', () async {
        when(() => repository.communityLabelsForVideo(any())).thenAnswer(
          (_) async =>
              throw const CommunityLabelUnavailableException('relay down'),
        );

        await service.prefetch(video);

        final warnings = logCapture.getRecentLogs().where(
          (entry) =>
              entry.name == 'CommunityContentLabelService' &&
              entry.level == LogLevel.warning,
        );
        expect(warnings, hasLength(1));
        expect(warnings.single.message, contains(videoId));
        expect(warnings.single.message, contains('relay down'));
      });
    });
  });
}
