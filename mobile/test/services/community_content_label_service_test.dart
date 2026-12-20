import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/services/community_content_label_service.dart';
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
      'gives queued prefetches a turn after earlier checks finish',
      () async {
        final firstReads = Completer<Set<String>>();
        final videos = List.generate(5, (index) {
          final event = _MockVideoEvent();
          when(() => event.id).thenReturn('$index' * 64);
          return event;
        });
        final started = <VideoEvent>[];
        when(() => repository.communityLabelsForVideo(any())).thenAnswer((
          call,
        ) {
          final target = call.positionalArguments.single as VideoEvent;
          started.add(target);
          return target == videos.last ? Future.value({}) : firstReads.future;
        });

        final pending = Future.wait(
          videos.map(
            (video) => service.prefetchPreview(video, isMounted: () => true),
          ),
        );
        await pumpEventQueue();
        expect(started, videos.take(2).toList());
        firstReads.complete({});
        await pending;

        expect(started, videos);
        expect(service.hasCompleteResultFor(videos.last), isTrue);
      },
    );

    test(
      'a playback lookup can start ahead of pending list thumbnails',
      () async {
        final holdingReads = Completer<Set<String>>();
        final background = List.generate(5, (index) {
          final event = _MockVideoEvent();
          when(() => event.id).thenReturn('$index' * 64);
          return event;
        });
        final playing = background.last;
        when(() => repository.communityLabelsForVideo(any()))
            .thenAnswer((_) => holdingReads.future);
        when(() => repository.communityLabelsForVideo(playing))
            .thenAnswer((_) async => <String>{});
        final galleryReads = Future.wait(
          background.map(service.prefetchListThumbnail),
        );
        await pumpEventQueue();

        final playbackRead = service.prefetch(playing);
        await pumpEventQueue();
        final completedBeforeGallery = service.hasCompleteResultFor(playing);
        holdingReads.complete({});
        await Future.wait([playbackRead, galleryReads]);

        expect(completedBeforeGallery, isTrue);
        verify(() => repository.communityLabelsForVideo(playing)).called(1);
      },
    );

    test('a queued preview that unmounts uses no lookup slot', () async {
      final occupied = Completer<Set<String>>();
      final videos = List.generate(4, (index) {
        final event = _MockVideoEvent();
        when(() => event.id).thenReturn('$index' * 64);
        return event;
      });
      final [first, second, abandoned, current] = videos;
      final started = <VideoEvent>[];
      when(() => repository.communityLabelsForVideo(any())).thenAnswer((call) {
        final video = call.positionalArguments.single as VideoEvent;
        started.add(video);
        return video == first || video == second
            ? occupied.future
            : Future.value(<String>{});
      });

      var previousViewMounted = true;
      bool previousViewIsMounted() => previousViewMounted;
      final reads = [
        service.prefetchPreview(first, isMounted: () => true),
        service.prefetchPreview(second, isMounted: () => true),
        service.prefetchPreview(abandoned, isMounted: previousViewIsMounted),
        service.prefetchPreview(current, isMounted: previousViewIsMounted),
        service.prefetchPreview(current, isMounted: () => true),
      ];
      await pumpEventQueue();
      expect(started, [first, second]);
      previousViewMounted = false;
      occupied.complete({});
      await Future.wait(reads);

      expect(started, [first, second, current]);
      expect(service.hasCompleteResultFor(current), isTrue);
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
        final occupied = Completer<Set<String>>();
        final videos = List.generate(3, (index) {
          final event = _MockVideoEvent();
          when(() => event.id).thenReturn('$index' * 64);
          return event;
        });
        when(
          () => repository.communityLabelsForVideo(any()),
        ).thenAnswer((_) => occupied.future);
        final reads = Future.wait(videos.map(service.prefetchListThumbnail));
        await pumpEventQueue();
        verify(() => repository.communityLabelsForVideo(any())).called(2);

        service.dispose();
        occupied.complete({'gambling'});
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
