// ABOUTME: Tests ranking within the source that opened fullscreen playback.
// ABOUTME: Covers source membership, playback stability, and privacy changes.

import 'dart:async';

import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/fullscreen_feed/fullscreen_feed_bloc.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/repositories/ranked_playback_feed_repository.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:rxdart/rxdart.dart';
import 'package:videos_repository/videos_repository.dart' show FeedHiddenReason;

import '../helpers/test_pubkeys.dart';

final String _creator = testPubkeyFromSeed(1);

VideoEvent _video(String id, {String? stableId}) => VideoEvent(
  id: id,
  pubkey: _creator,
  createdAt: 1000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1000000),
  videoUrl: 'https://media.divine.video/$id.mp4',
  vineId: stableId,
);

class _RecordingCrashReporter implements CrashReporter {
  final errors = <Object>[];

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  void log(String message) {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async => errors.add(error);
}

void main() {
  group(RankedPlaybackFeedRepository, () {
    const source = PopularViewSource();
    final anchor = _video('anchor');
    final prepared = _video('prepared');
    final first = _video('first');
    final second = _video('second');
    final last = _video('last');
    final original = [anchor, prepared, first, second, last];

    StreamFeedRepository originalFeed({Future<void> Function()? loadMore}) {
      final videos = BehaviorSubject<List<VideoEvent>>.seeded(original);
      addTearDown(videos.close);
      return StreamFeedRepository(videos: videos.stream, onLoadMore: loadMore);
    }

    group('watchView', () {
      test(
        'ranks only source videos and preserves the prepared clip',
        () async {
          final page = Completer<List<VideoEvent>>();
          final seeds = <String?>[];
          final repository = RankedPlaybackFeedRepository(
            source: source,
            sourceRepository: originalFeed(),
            initialVideoId: anchor.id,
            loadRanking: (seed) {
              seeds.add(seed);
              return page.future;
            },
          );
          addTearDown(repository.dispose);
          final lists = StreamIterator(
            repository.watchView(source).where((videos) => videos.isNotEmpty),
          );
          addTearDown(lists.cancel);
          expect(await lists.moveNext(), isTrue);
          expect(lists.current, original);
          page.complete([_video('unrelated'), last, second]);
          expect(await lists.moveNext(), isTrue);
          expect(lists.current, [anchor, prepared, last, second, first]);
          expect(seeds, [anchor.id]);
        },
      );

      test(
        'merges a new source page around the reached and prepared clips',
        () async {
          final fresh = _video('fresh');
          final extra = _video('extra');
          final videos = BehaviorSubject<List<VideoEvent>>.seeded(original);
          addTearDown(videos.close);
          final repository = RankedPlaybackFeedRepository(
            source: source,
            sourceRepository: StreamFeedRepository(videos: videos.stream),
            initialVideoId: anchor.id,
            loadRanking: (seed) async => [last, extra, fresh, second],
          );
          addTearDown(repository.dispose);
          await repository
              .watchView(source)
              .firstWhere((list) => list.length == 5 && list[2] == last);
          repository.activateVideo(last);

          // The next page drops an unseen video and adds two new ones, in the
          // opposite order to their ranking.
          videos.add([anchor, prepared, second, last, fresh, extra]);

          expect(
            await repository
                .watchView(source)
                .firstWhere((list) => list.length == 6),
            [anchor, prepared, last, second, extra, fresh],
          );
        },
      );

      test(
        'ranks from the replacement event for a selected stable id',
        () async {
          final replacement = _video('a' * 64, stableId: 'stable');
          final calls = <String?>[];
          final repository = RankedPlaybackFeedRepository(
            source: source,
            sourceRepository: StreamFeedRepository(
              videos: Stream.value([replacement, prepared, first, last]),
            ),
            initialVideoId: 'b' * 64,
            initialStableId: replacement.stableId,
            loadRanking: (seed) async {
              calls.add(seed);
              return [last];
            },
          );
          addTearDown(repository.dispose);
          await repository
              .watchView(source)
              .firstWhere((list) => list.isNotEmpty);
          await pumpEventQueue();
          expect(calls, [replacement.id]);
          expect(
            await repository.watchView(source).first,
            [replacement, prepared, last, first],
          );
        },
      );

      test('uses existing order if ranking fails', () async {
        final repository = RankedPlaybackFeedRepository(
          source: source,
          sourceRepository: originalFeed(),
          initialVideoId: anchor.id,
          loadRanking: (seed) async => throw TimeoutException('offline'),
        );
        addTearDown(repository.dispose);
        expect(
          await repository
              .watchView(source)
              .firstWhere((list) => list.isNotEmpty),
          original,
        );
        await pumpEventQueue();
        expect(await repository.watchView(source).first, original);
      });

      test('reports a programming error from the ranking loader', () async {
        final originalReporter = detachedFailureReporter;
        addTearDown(() => detachedFailureReporter = originalReporter);
        final reporter = _RecordingCrashReporter();
        detachedFailureReporter = reporter;
        final repository = RankedPlaybackFeedRepository(
          source: source,
          sourceRepository: originalFeed(),
          initialVideoId: anchor.id,
          loadRanking: (seed) async => throw StateError('ranking bug'),
        );
        addTearDown(repository.dispose);
        await repository
            .watchView(source)
            .firstWhere((list) => list.isNotEmpty);
        await pumpEventQueue();

        expect(
          reporter.errors.single,
          isA<Reportable<Object>>().having(
            (error) => error.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        );
        expect(await repository.watchView(source).first, original);
      });
    });

    group('watchHasMore', () {
      test('ends pagination when the source video stream closes', () async {
        final hasMore = StreamController<bool>();
        addTearDown(hasMore.close);
        final repository = RankedPlaybackFeedRepository(
          source: source,
          sourceRepository: StreamFeedRepository(
            videos: Stream.value(original),
            hasMore: hasMore.stream,
          ),
          initialVideoId: anchor.id,
          loadRanking: (_) async => [last],
        );
        addTearDown(repository.dispose);
        final finished = Completer<void>();
        final subscription = repository
            .watchHasMore(source)
            .listen(
              (_) {},
              onDone: finished.complete,
            );
        addTearDown(subscription.cancel);
        hasMore.add(true);

        await repository
            .watchView(source)
            .firstWhere((list) => list.isNotEmpty);
        await pumpEventQueue();
        expect(finished.isCompleted, isTrue);
      });
    });

    group('loadMore', () {
      test('requests no page or ranking once the source closes', () async {
        final seeds = <String?>[];
        var sourceLoads = 0;
        final repository = RankedPlaybackFeedRepository(
          source: source,
          sourceRepository: StreamFeedRepository(
            videos: Stream.value(original),
            hasMore: Stream.value(true),
            onLoadMore: () async => sourceLoads++,
          ),
          initialVideoId: anchor.id,
          loadRanking: (seed) async {
            seeds.add(seed);
            return [last];
          },
        );
        addTearDown(repository.dispose);
        await repository
            .watchView(source)
            .firstWhere((list) => list.isNotEmpty);
        await pumpEventQueue();
        expect(seeds, [anchor.id]);

        await repository.loadMore(source);
        expect(sourceLoads, 0);
        expect(seeds, [anchor.id]);
      });

      test('requests no page or ranking after dispose', () async {
        final seeds = <String?>[];
        var sourceLoads = 0;
        final repository = RankedPlaybackFeedRepository(
          source: source,
          sourceRepository: originalFeed(loadMore: () async => sourceLoads++),
          initialVideoId: anchor.id,
          loadRanking: (seed) async {
            seeds.add(seed);
            return [last];
          },
        );
        await repository
            .watchView(source)
            .firstWhere((list) => list.isNotEmpty);
        await pumpEventQueue();
        expect(seeds, [anchor.id]);
        await repository.dispose();

        await repository.loadMore(source);
        expect(sourceLoads, 0);
        expect(seeds, [anchor.id]);
      });

      test('re-emits the current list when the source page fails', () async {
        final repository = RankedPlaybackFeedRepository(
          source: source,
          sourceRepository: originalFeed(
            loadMore: () async => throw TimeoutException('offline'),
          ),
          initialVideoId: anchor.id,
          loadRanking: (seed) async => [last, second],
        );
        addTearDown(repository.dispose);
        final lists = <List<VideoEvent>>[];
        final subscription = repository.watchView(source).listen(lists.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();
        final ranked = [anchor, prepared, last, second, first];
        expect(lists.last, ranked);
        final emitted = lists.length;

        await repository.loadMore(source);
        await pumpEventQueue();

        // The bloc only clears its loading flag on a list emission.
        expect(lists, hasLength(emitted + 1));
        expect(lists.last, ranked);
      });

      test(
        'reports a ranking error raised while loading a page and completes',
        () async {
          final originalReporter = detachedFailureReporter;
          addTearDown(() => detachedFailureReporter = originalReporter);
          final reporter = _RecordingCrashReporter();
          detachedFailureReporter = reporter;
          var rankings = 0;
          final repository = RankedPlaybackFeedRepository(
            source: source,
            sourceRepository: originalFeed(loadMore: () async {}),
            initialVideoId: anchor.id,
            loadRanking: (seed) async {
              rankings++;
              if (rankings > 1) throw StateError('ranking bug');
              return [last];
            },
          );
          addTearDown(repository.dispose);
          await repository
              .watchView(source)
              .firstWhere((list) => list.length == 5 && list[2] == last);
          expect(reporter.errors, isEmpty);

          await repository.loadMore(source);
          await pumpEventQueue();

          expect(rankings, 2);
          expect(
            reporter.errors.single,
            isA<Reportable<Object>>().having(
              (error) => error.unwrap(),
              'unwrap',
              isA<StateError>(),
            ),
          );
        },
      );

      test('surfaces a programming error from a source page', () async {
        final repository = RankedPlaybackFeedRepository(
          source: source,
          sourceRepository: originalFeed(
            loadMore: () async => throw StateError('source bug'),
          ),
          initialVideoId: anchor.id,
          loadRanking: (seed) async => [last],
        );
        addTearDown(repository.dispose);
        await repository
            .watchView(source)
            .firstWhere((list) => list.isNotEmpty);

        await expectLater(repository.loadMore(source), throwsStateError);
      });
    });

    group('recordFilterResult', () {
      test(
        'shows the empty state when the closed source is fully filtered',
        () async {
          final repository = RankedPlaybackFeedRepository(
            source: source,
            sourceRepository: StreamFeedRepository(
              videos: Stream.value([anchor]),
            ),
            initialVideoId: anchor.id,
            loadRanking: (_) async => [],
          );
          addTearDown(repository.dispose);
          final bloc = FullscreenFeedBloc(
            videosStream: repository.watchView(source),
            hasMoreStream: repository.watchHasMore(source),
            initialIndex: 0,
            hideFilter: (_) => FeedHiddenReason.camera,
            onVideosFiltered: repository.recordFilterResult,
          );
          addTearDown(bloc.close);
          bloc.add(const FullscreenFeedStarted());
          await pumpEventQueue();
          expect(bloc.state.status, FullscreenFeedStatus.empty);
        },
      );
    });

    group('sourceIndexOf', () {
      test('resolves a player index to its source index', () async {
        final repository = RankedPlaybackFeedRepository(
          source: source,
          sourceRepository: originalFeed(),
          initialVideoId: anchor.id,
          loadRanking: (seed) async => [last, second],
        );
        addTearDown(repository.dispose);
        await repository
            .watchView(source)
            .firstWhere((list) => list.length == 5 && list[2] == last);

        expect(repository.sourceIndexOf(2), original.indexOf(last));
      });

      test(
        'resolves a player index past a filtered clip to its source index',
        () async {
          final repository = RankedPlaybackFeedRepository(
            source: source,
            sourceRepository: originalFeed(),
            initialVideoId: anchor.id,
            loadRanking: (seed) async => [last, second],
          );
          addTearDown(repository.dispose);
          await repository
              .watchView(source)
              .firstWhere((list) => list.length == 5 && list[2] == last);
          repository.updatePlayableVideos(
            [anchor, last, second, first],
            anchor,
          );

          expect(repository.sourceIndexOf(1), original.indexOf(last));
          expect(repository.sourceIndexOf(3), original.indexOf(first));
        },
      );
    });

    group('feedback', () {
      test(
        'uses a reached replay when ranking the next source page',
        () async {
          final feedback = StreamController<ClassicFeedFeedback>.broadcast(
            sync: true,
          );
          addTearDown(feedback.close);
          final calls = <String?>[];
          var sourceLoads = 0;
          final repository = RankedPlaybackFeedRepository(
            source: source,
            sourceRepository: originalFeed(
              loadMore: () async => sourceLoads++,
            ),
            initialVideoId: anchor.id,
            feedback: feedback.stream,
            loadRanking: (seed) async {
              calls.add(seed);
              return [last];
            },
          );
          addTearDown(repository.dispose);
          await repository
              .watchView(source)
              .firstWhere((list) => list.length == 5 && list[2] == last);
          repository.activateVideo(last);
          feedback.add(
            ClassicFeedInteraction(
              videoId: last.id,
              signal: ClassicFeedSignal.replay,
            ),
          );
          feedback.add(
            ClassicFeedInteraction(
              videoId: first.id,
              signal: ClassicFeedSignal.positive,
            ),
          );
          await repository.loadMore(source);
          expect(sourceLoads, 1);
          expect(calls, [anchor.id, last.id]);
        },
      );

      test(
        'refreshes ranking for explicit feedback received in flight',
        () async {
          final feedback = StreamController<ClassicFeedFeedback>.broadcast();
          addTearDown(feedback.close);
          final initialRanking = Completer<List<VideoEvent>>();
          final refreshedRanking = Completer<List<VideoEvent>>();
          final seeds = <String?>[];
          final repository = RankedPlaybackFeedRepository(
            source: source,
            sourceRepository: originalFeed(),
            initialVideoId: anchor.id,
            feedback: feedback.stream,
            loadRanking: (seed) {
              seeds.add(seed);
              return seeds.length == 1
                  ? initialRanking.future
                  : refreshedRanking.future;
            },
          );
          addTearDown(repository.dispose);
          await repository
              .watchView(source)
              .firstWhere((list) => list.isNotEmpty);
          repository.activateVideo(prepared);
          feedback.add(
            ClassicFeedInteraction(
              videoId: prepared.id,
              signal: ClassicFeedSignal.positive,
            ),
          );
          await pumpEventQueue();
          expect(seeds, [anchor.id]);

          // Superseded by the feedback, so it must not be applied.
          initialRanking.complete([last]);
          await pumpEventQueue();
          expect(seeds, [anchor.id, prepared.id]);
          expect(await repository.watchView(source).first, original);

          refreshedRanking.complete([last, second]);
          await pumpEventQueue();
          expect(
            await repository.watchView(source).first,
            [anchor, prepared, first, last, second],
          );
        },
      );
    });

    group('revokeRanking', () {
      test(
        'revocation restores original ordering beyond the prepared clip',
        () async {
          final privacy = StreamController<void>.broadcast(sync: true);
          addTearDown(privacy.close);
          final repository = RankedPlaybackFeedRepository(
            source: source,
            sourceRepository: originalFeed(),
            initialVideoId: anchor.id,
            privacyChanges: privacy.stream,
            loadRanking: (seed) async => [last, second],
          );
          addTearDown(repository.dispose);
          await repository
              .watchView(source)
              .firstWhere((list) => list.length == 5 && list[2] == last);
          repository.activateVideo(prepared);

          privacy.add(null);

          // `last` was prepared behind the reached clip, so it stays put.
          expect(
            await repository.watchView(source).first,
            [anchor, prepared, last, first, second],
          );
        },
      );

      test(
        'discards a recommendation that arrives after revocation',
        () async {
          final page = Completer<List<VideoEvent>>();
          final repository = RankedPlaybackFeedRepository(
            source: source,
            sourceRepository: originalFeed(),
            initialVideoId: anchor.id,
            loadRanking: (seed) => page.future,
          );
          addTearDown(repository.dispose);
          await repository
              .watchView(source)
              .firstWhere((list) => list.isNotEmpty);
          repository.revokeRanking();
          page.complete([last]);
          await pumpEventQueue();
          expect(await repository.watchView(source).first, original);
        },
      );
    });
  });
}
