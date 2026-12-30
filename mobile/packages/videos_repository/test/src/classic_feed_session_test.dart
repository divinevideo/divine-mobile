import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:videos_repository/videos_repository.dart';

String _id(int value) => value.toRadixString(16).padLeft(64, '0');

VideoEvent _video(int value) => VideoEvent(
  id: _id(value),
  pubkey: _id(1000 + value),
  createdAt: 1,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
  videoUrl: 'https://example.com/$value.mp4',
  rawTags: const {'platform': 'vine'},
);

HomeFeedResult _page(List<int> ids, {String? cursor = 'next'}) =>
    HomeFeedResult(
      videos: ids.map(_video).toList(),
      recommendationPageCount: 1,
      paginationCursor: cursor,
      hasMore: cursor != null,
    );

void main() {
  group('ClassicFeedSession', () {
    for (final change in ['navigation', 'removal', 'revision']) {
      test('preserves live $change during tutorial decoration', () async {
        final entered = Completer<void>();
        final pending = Completer<void>();
        var reads = 0;
        var decorations = 0;
        final original = _video(2).copyWith(addressableDTag: 'editable');
        final edited = original.copyWith(id: _id(102), eventCreatedAt: 2);
        final session = ClassicFeedSession(
          loadPage: (_) async => reads++ == 0
              ? HomeFeedResult(
                  videos: [
                    _video(1),
                    original,
                    _video(3),
                    _video(4),
                    _video(5),
                  ],
                  paginationCursor: 'next',
                  hasMore: true,
                  recommendationPageCount: 1,
                )
              : _page([6, 7, 8, 9, 10]),
          decoratePage: (page, preceding) async {
            if (++decorations == 2) {
              entered.complete();
              await pending.future;
            }
            return (_) => page;
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session.activate(1);
        await entered.future;
        switch (change) {
          case 'navigation':
            session.activate(3);
          case 'removal':
            session.reapplyFilters(keep: (v) => v.id != _id(1));
          case 'revision':
            session.replaceVideoRevision(edited);
        }
        pending.complete();
        await session.settled;
        expect(
          session.state.videos[session.state.currentIndex].id,
          _id(
            change == 'navigation'
                ? 4
                : change == 'revision'
                ? 102
                : 2,
          ),
        );
        if (change == 'removal') {
          expect(
            session.state.videos.map((v) => v.id),
            isNot(contains(_id(1))),
          );
        }
        if (change == 'revision') {
          expect(session.state.videos, contains(edited));
        }
      });
    }

    test('counts unique classics when tutorial pages overlap', () async {
      final mixer = TutorialFeedMixer(
        isEnabled: () => true,
        isTutorial: (v) => v.id == _id(101),
        loadTutorials: () async => [_video(101)],
      );
      final session = ClassicFeedSession(
        decoratePage: mixer.prepare,
        loadPage: (r) async => r.cursor == null
            ? _page([1, 2, 3, 4])
            : _page([4, 5], cursor: null),
      );
      addTearDown(session.dispose);
      await session.loadInitial();
      await session.loadMore();
      expect(
        session.state.videos.map((v) => v.id),
        [1, 2, 3, 4, 5, 101].map(_id),
      );
    });

    test(
      'mixes tutorials across archive pages using the retained queue',
      () async {
        final tutorial = _video(101);
        final mixer = TutorialFeedMixer(
          isEnabled: () => true,
          isTutorial: (video) => video.id == tutorial.id,
          loadTutorials: () async => [tutorial],
        );
        final session = ClassicFeedSession(
          decoratePage: mixer.prepare,
          loadPage: (request) async => request.cursor == null
              ? _page([1, 2, 3, 4])
              : _page([5, 6], cursor: null),
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        await session.loadMore();
        expect(
          session.state.videos.map((v) => v.id),
          [1, 2, 3, 4, 5, 101, 6].map(_id),
        );
        expect(session.state.hasMore, isFalse);
      },
    );

    test(
      'discards decorated pages when disposed during tutorial reads',
      () async {
        final decorating = Completer<ClassicFeedPageMix>();
        final entered = Completer<void>();
        final session = ClassicFeedSession(
          loadPage: (_) async => _page([1, 2, 3, 4, 5]),
          decoratePage: (page, preceding) {
            entered.complete();
            return decorating.future;
          },
        );
        final loading = session.loadInitial();
        await entered.future;
        await session.dispose();
        decorating.complete((_) => _page([1, 2, 3, 4, 5, 101]));
        await loading;
        expect(session.state.videos, isEmpty);
      },
    );

    test('keeps the active slot and filters a republished Classic', () async {
      final original = _video(1).copyWith(addressableDTag: 'classic');
      final next = _video(2);
      final edited = original.copyWith(id: _id(3), eventCreatedAt: 2);
      final hidden = edited.copyWith(id: _id(4), eventCreatedAt: 3);
      final session = ClassicFeedSession(
        initialVideos: [original, next],
        filter: (videos) =>
            videos.where((video) => video.id != hidden.id).toList(),
        loadPage: (_) async => _page([]),
      );
      addTearDown(session.dispose);

      session
        ..activate(1)
        ..replaceVideoRevision(edited)
        ..replaceVideoRevision(original)
        ..replaceVideoRevision(edited.copyWith(id: _id(5)));
      expect(session.state.videos, [edited, next]);
      expect(session.state.currentIndex, 1);

      session.replaceVideoRevision(hidden);
      expect(session.state.videos, [next]);
      expect(session.state.currentIndex, 0);
    });

    test(
      'one-shot sweep filters preserve identity and allow later recovery',
      () async {
        final session = ClassicFeedSession(
          loadPage: (_) async => _page([1, 2, 3, 4]),
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session.activate(2);
        await session.settled;
        session.reapplyFilters(keep: (video) => video.id != _id(1));
        expect(
          session.state.videos.map((video) => video.id),
          [2, 3, 4].map(_id),
        );
        expect(session.state.currentIndex, 1);
        await session.loadInitial(refresh: true);
        expect(
          session.state.videos.map((video) => video.id),
          [1, 2, 3, 4].map(_id),
        );
      },
    );

    test(
      'resuming a retained queue reapplies the current live filter',
      () async {
        var hidden = false;
        var reads = 0;
        final session = ClassicFeedSession(
          filter: (items) =>
              items.where((v) => !hidden || v.id != _id(1)).toList(),
          loadPage: (_) async {
            reads++;
            return _page([1, 2, 3]);
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session.setActive(active: false);
        hidden = true;
        final resumed = await session.loadInitial();
        expect(resumed.videos.map((video) => video.id), [2, 3].map(_id));
        expect(session.state.videos, resumed.videos);
        expect(reads, 1);
      },
    );

    test(
      'filters unavailable incoming videos while keeping the playing prefix',
      () async {
        final unavailable = <String>{};
        final session = ClassicFeedSession(
          isUnavailable: unavailable.contains,
          loadPage: (request) async => request.cursor == null
              ? HomeFeedResult(
                  videos: [1, 2, 3, 4].map(_video).toList(),
                  paginationCursor: 'next',
                  hasMore: true,
                )
              : _page([5, 6], cursor: null),
        );
        addTearDown(session.dispose);

        await session.loadInitial();
        session.activate(1);
        unavailable.addAll([1, 2, 4, 6].map(_id));
        await session.loadMore();

        expect(session.state.videos.map((v) => v.id), [1, 2, 3, 5].map(_id));
        expect(session.state.currentIndex, 1);

        await session.loadInitial(refresh: true);

        expect(session.state.videos.map((v) => v.id), [_id(3)]);
        expect(session.state.currentIndex, 0);
      },
    );

    test('a republished revision keeps unavailable videos through the playing '
        'slot', () {
      final unavailable = <String>{};
      final republishable = _video(3).copyWith(addressableDTag: 'classic');
      final edited = republishable.copyWith(id: _id(7), eventCreatedAt: 2);
      final session = ClassicFeedSession(
        initialVideos: [_video(1), _video(2), republishable],
        isUnavailable: unavailable.contains,
        loadPage: (_) async => _page([]),
      );
      addTearDown(session.dispose);

      session.activate(1);
      unavailable.add(_id(1));
      session.replaceVideoRevision(edited);

      expect(session.state.videos, [_video(1), _video(2), edited]);
      expect(session.state.currentIndex, 1);
    });

    test(
      'pagination appends and publishes loading without replacing the queue',
      () async {
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          loadPage: (request) async {
            requests.add(request);
            return requests.length == 1
                ? _page([1, 2])
                : _page([3], cursor: null);
          },
        );
        addTearDown(session.dispose);
        final states = <ClassicFeedSessionState>[];
        final subscription = session.stream.distinct().listen(states.add);
        addTearDown(subscription.cancel);
        await session.loadMore();
        await pumpEventQueue();
        await session.loadMore();
        await pumpEventQueue();
        expect(session.state.videos.map((v) => v.id), [1, 2, 3].map(_id));
        expect(states.any((s) => s.isLoading && s.videos.length == 2), isTrue);
        expect(states.last.isLoading, isFalse);
        expect(states.last.hasMore, isFalse);
        expect(requests.last.cursor, 'next');
        expect(requests.last.seed, requests.first.seed);
        expect((await session.loadMore()).videos, isEmpty);
        expect(requests, hasLength(2));
      },
    );

    test(
      'manual refresh supersedes pending adaptation and resets reached history',
      () async {
        final pending = Completer<HomeFeedResult>();
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          loadPage: (request) async {
            requests.add(request);
            return switch (requests.length) {
              1 => _page([1, 2, 3, 4, 5]),
              2 => pending.future,
              3 => _page([8, 9, 10, 11]),
              _ => _page([12]),
            };
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session
          ..recordInteraction(
            ClassicFeedInteraction(
              videoId: _id(1),
              signal: ClassicFeedSignal.positive,
            ),
          )
          ..activate(3);
        final refresh = session.loadInitial(refresh: true);
        pending.complete(_page([6, 7]));
        await refresh;
        expect(requests, hasLength(3));
        expect(requests.last.seed, isNot(requests.first.seed));
        expect(requests.last.cursor, isNull);
        expect(requests.last.recentInteractions, isEmpty);
        expect(requests.last.recentVideoIds, isEmpty);
        expect(session.state.videos.map((v) => v.id), [8, 9, 10, 11].map(_id));
        expect(session.state.currentIndex, 0);
        session.activate(1);
        await session.settled;
        expect(session.state.videos.map((v) => v.id), [8, 9, 10, 12].map(_id));
      },
    );

    test('confirmed feedback and undo flow through the local stream', () async {
      final feedback = StreamController<ClassicFeedFeedback>.broadcast(
        sync: true,
      );
      addTearDown(feedback.close);
      final requests = <ClassicRecommendationsRequest>[];
      final session = ClassicFeedSession(
        feedback: feedback.stream,
        loadPage: (request) async {
          requests.add(request);
          return _page([1, 2, 3]);
        },
      );
      addTearDown(session.dispose);
      await session.loadInitial();
      feedback.add(
        ClassicFeedInteraction(
          videoId: _id(1),
          signal: ClassicFeedSignal.positive,
        ),
      );
      await session.settled;
      expect(
        requests.last.recentInteractions.single.signal,
        ClassicFeedSignal.positive,
      );
      feedback.add(ClassicFeedInteractionRetracted(videoId: _id(1)));
      await session.settled;
      expect(requests, hasLength(3));
      expect(requests.last.recentInteractions, isEmpty);
    });

    test(
      'partial playback cannot erase a replay or deliberate action',
      () async {
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          loadPage: (request) async {
            requests.add(request);
            return _page([1, 2, 3]);
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        for (final signal in [
          ClassicFeedSignal.completed,
          ClassicFeedSignal.skip,
          ClassicFeedSignal.replay,
          ClassicFeedSignal.completed,
          ClassicFeedSignal.positive,
          ClassicFeedSignal.replay,
          ClassicFeedSignal.less,
          ClassicFeedSignal.completed,
        ]) {
          session.recordInteraction(
            ClassicFeedInteraction(videoId: _id(1), signal: signal),
          );
          await session.settled;
        }
        expect(
          requests.skip(1).map((r) => r.recentInteractions.single.signal),
          [
            ClassicFeedSignal.completed,
            ClassicFeedSignal.replay,
            ClassicFeedSignal.positive,
            ClassicFeedSignal.less,
          ],
        );
      },
    );

    test(
      'removing the active video clamps identity and permits an empty queue',
      () async {
        final removed = StreamController<String>.broadcast(sync: true);
        addTearDown(removed.close);
        final session = ClassicFeedSession(
          removedVideoIds: removed.stream,
          loadPage: (_) async => _page([1, 2, 3]),
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session.activate(2);
        await session.settled;
        removed.add(_id(3));
        expect(session.state.videos.map((v) => v.id), [1, 2].map(_id));
        expect(session.state.videos[session.state.currentIndex].id, _id(2));
        removed
          ..add(_id(1))
          ..add(_id(2));
        expect(session.state.videos, isEmpty);
        expect(session.state.currentIndex, 0);
      },
    );

    test(
      'adapts the tail without moving history, current or prepared next',
      () async {
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          loadPage: (request) async {
            requests.add(request);
            return requests.length == 1
                ? _page([1, 2, 3, 4, 5])
                : _page([6, 7]);
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session.activate(1);
        await session.settled;

        expect(session.state.videos.map((v) => v.id), [1, 2, 3, 6, 7].map(_id));
        expect(session.state.currentIndex, 1);
        expect(requests.last.cursor, 'next');
        expect(requests.last.recentVideoIds, [_id(1), _id(2)]);
      },
    );

    test(
      'a backwards swipe cannot replace previously reached videos',
      () async {
        final pending = Completer<HomeFeedResult>();
        var calls = 0;
        final session = ClassicFeedSession(
          loadPage: (_) async =>
              ++calls == 1 ? _page([1, 2, 3, 4, 5, 6]) : pending.future,
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session
          ..activate(3)
          ..activate(1);
        pending.complete(_page([7, 8]));
        await session.settled;

        expect(
          session.state.videos.take(5).map((v) => v.id),
          [1, 2, 3, 4, 5].map(_id),
        );
        expect(session.state.currentIndex, 1);
      },
    );

    test('coalesces feedback while one request is in flight', () async {
      final pending = Completer<HomeFeedResult>();
      final requests = <ClassicRecommendationsRequest>[];
      final session = ClassicFeedSession(
        loadPage: (request) async {
          requests.add(request);
          return switch (requests.length) {
            1 => _page([1, 2, 3, 4]),
            2 => pending.future,
            _ => _page([7, 8]),
          };
        },
      );
      addTearDown(session.dispose);
      await session.loadInitial();
      session
        ..recordInteraction(
          ClassicFeedInteraction(
            videoId: _id(1),
            signal: ClassicFeedSignal.completed,
          ),
        )
        ..recordInteraction(
          ClassicFeedInteraction(
            videoId: _id(1),
            signal: ClassicFeedSignal.positive,
          ),
        )
        ..recordInteraction(
          ClassicFeedInteraction(
            videoId: _id(2),
            signal: ClassicFeedSignal.skip,
          ),
        );
      expect(requests, hasLength(2));
      pending.complete(_page([5, 6]));
      await session.settled;

      expect(requests, hasLength(3));
      expect(requests.last.recentInteractions.map((v) => v.signal), [
        ClassicFeedSignal.positive,
        ClassicFeedSignal.skip,
      ]);
    });

    test(
      'failed or empty adaptation preserves the playable tail and retries',
      () async {
        var calls = 0;
        final session = ClassicFeedSession(
          loadPage: (_) async {
            calls++;
            if (calls == 1) return _page([1, 2, 3, 4]);
            if (calls == 2) throw StateError('offline');
            return _page([]);
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session.activate(1);
        await session.settled;
        expect(session.state.videos, hasLength(4));
        session.recordInteraction(
          ClassicFeedInteraction(
            videoId: _id(2),
            signal: ClassicFeedSignal.positive,
          ),
        );
        await session.settled;
        expect(calls, 3);
        expect(session.state.videos, hasLength(4));
      },
    );

    test(
      'privacy boundary clears context and discards an old response',
      () async {
        final privacy = StreamController<void>.broadcast(sync: true);
        addTearDown(privacy.close);
        var allowed = true;
        final pending = Completer<HomeFeedResult>();
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          canPersonalize: () => allowed,
          privacyChanges: privacy.stream,
          loadPage: (request) async {
            requests.add(request);
            return switch (requests.length) {
              1 => _page([1, 2, 3, 4]),
              2 => pending.future,
              _ => _page([7, 8]),
            };
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        final oldSeed = requests.single.seed;
        session.recordInteraction(
          ClassicFeedInteraction(
            videoId: _id(1),
            signal: ClassicFeedSignal.positive,
          ),
        );
        allowed = false;
        privacy.add(null);
        pending.complete(_page([5, 6]));
        await session.settled;

        expect(session.state.videos.map((v) => v.id), isNot(contains(_id(5))));
        expect(requests.last.seed, isNot(oldSeed));
        expect(requests.last.recentInteractions, isEmpty);
        expect(requests.last.recentVideoIds, isEmpty);
        expect(requests.last.anchorVideoId, isNull);
      },
    );

    test(
      'feedback from before a withdrawal is not sent after consent returns',
      () async {
        final privacy = StreamController<void>.broadcast(sync: true);
        addTearDown(privacy.close);
        var allowed = true;
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          canPersonalize: () => allowed,
          privacyChanges: privacy.stream,
          loadPage: (request) async {
            requests.add(request);
            return _page([requests.length * 10, requests.length * 10 + 1]);
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session.recordInteraction(
          ClassicFeedInteraction(
            videoId: _id(10),
            signal: ClassicFeedSignal.positive,
          ),
        );
        await session.settled;
        expect(requests.last.recentInteractions, isNotEmpty);

        // Withdraw, then grant consent again: each boundary resets context.
        allowed = false;
        privacy.add(null);
        await session.settled;
        allowed = true;
        final beforeRegrant = requests.length;
        privacy.add(null);
        await session.settled;

        final afterRegrant = requests.sublist(beforeRegrant);
        expect(afterRegrant, isNotEmpty);
        expect(afterRegrant.first.recentInteractions, isEmpty);
        expect(afterRegrant.first.recentVideoIds, isEmpty);
      },
    );

    test(
      'separate sessions do not share queues, cursors or selected anchors',
      () async {
        final first = ClassicFeedSession(
          initialVideos: [_video(1)],
          loadPage: (_) async => _page([3, 4]),
        );
        final second = ClassicFeedSession(
          initialVideos: [_video(2)],
          loadPage: (request) async {
            expect(request.anchorVideoId, _id(2));
            expect(request.cursor, isNull);
            return _page([5, 6]);
          },
        );
        addTearDown(first.dispose);
        addTearDown(second.dispose);
        await first.loadInitial();
        await second.loadInitial();
        expect(first.state.videos.map((v) => v.id), [1, 3, 4].map(_id));
        expect(second.state.videos.map((v) => v.id), [2, 5, 6].map(_id));
      },
    );

    test('disposal suppresses late results and further feedback', () async {
      final pending = Completer<HomeFeedResult>();
      final session = ClassicFeedSession(loadPage: (_) => pending.future);
      final initial = session.loadInitial();
      await session.dispose();
      pending.complete(_page([1, 2]));
      await initial;
      expect(session.state.videos, isEmpty);
    });
    test(
      'a hidden initial request is retried when the session becomes visible',
      () async {
        final pending = Completer<HomeFeedResult>();
        var calls = 0;
        final session = ClassicFeedSession(
          loadPage: (_) async => ++calls == 1 ? pending.future : _page([3, 4]),
        );
        addTearDown(session.dispose);
        final initial = session.loadInitial();
        session.setActive(active: false);
        pending.complete(_page([1, 2]));
        await initial;
        expect(session.state.videos, isEmpty);
        session.setActive(active: true);
        await session.settled;
        expect(calls, 2);
        expect(session.state.videos.map((v) => v.id), [3, 4].map(_id));
      },
    );

    test('player-side removal preserves actual active '
        'and prepared next identities', () async {
      final removed = StreamController<String>.broadcast(sync: true);
      addTearDown(removed.close);
      final pending = Completer<HomeFeedResult>();
      var calls = 0;
      final requests = <ClassicRecommendationsRequest>[];
      final session = ClassicFeedSession(
        removedVideoIds: removed.stream,
        loadPage: (request) async {
          requests.add(request);
          return ++calls == 1 ? _page([1, 2, 3, 4, 5]) : pending.future;
        },
      );
      addTearDown(session.dispose);
      await session.loadInitial();
      removed.add(_id(2));
      session.activateVideo(_video(3));
      expect(requests.last.anchorVideoId, _id(3));
      pending.complete(_page([6, 7]));
      await session.settled;
      expect(session.state.videos.map((v) => v.id), [1, 3, 4, 6, 7].map(_id));
      expect(session.state.currentIndex, 1);
    });

    test(
      'legacy archive fallback does not trigger network reads on each swipe',
      () async {
        var calls = 0;
        final session = ClassicFeedSession(
          loadPage: (_) async {
            calls++;
            return HomeFeedResult(
              videos: [1, 2, 3, 4].map(_video).toList(),
              paginationCursor: 'classic-offset:50',
              hasMore: true,
            );
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session
          ..activate(1)
          ..recordInteraction(
            ClassicFeedInteraction(
              videoId: _id(2),
              signal: ClassicFeedSignal.positive,
            ),
          );
        await session.settled;
        expect(calls, 1);
        expect(session.state.videos, hasLength(4));
      },
    );

    test(
      'bounds request context while coalescing rapid navigation and feedback',
      () async {
        final pending = Completer<HomeFeedResult>();
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          loadPage: (request) async {
            requests.add(request);
            return requests.length == 1
                ? _page(List.generate(30, (i) => i + 1))
                : pending.future;
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        for (var i = 0; i < 25; i++) {
          session
            ..activate(i)
            ..recordInteraction(
              ClassicFeedInteraction(
                videoId: _id(i + 1),
                signal: ClassicFeedSignal.completed,
              ),
            );
        }
        pending.complete(_page([100, 101]));
        await session.settled;
        expect(
          requests.last.recentInteractions.map((v) => v.videoId),
          List.generate(20, (i) => _id(i + 6)),
        );
        expect(
          requests.last.recentVideoIds,
          List.generate(10, (i) => _id(i + 16)),
        );
      },
    );

    test('batches swipes but keeps explicit feedback immediate', () async {
      final requests = <ClassicRecommendationsRequest>[];
      final session = ClassicFeedSession(
        loadPage: (request) async {
          requests.add(request);
          return _page(List.generate(12, (i) => i + 1));
        },
      );
      addTearDown(session.dispose);
      await session.loadInitial();
      for (var i = 1; i <= 5; i++) {
        session.activate(i);
        await session.settled;
        session.recordInteraction(
          ClassicFeedInteraction(
            videoId: _id(i),
            signal: switch (i % 3) {
              0 => ClassicFeedSignal.completed,
              1 => ClassicFeedSignal.replay,
              _ => ClassicFeedSignal.skip,
            },
          ),
        );
        await session.settled;
      }

      expect(session.state.currentIndex, 5);
      expect(requests.skip(1).map((r) => r.anchorVideoId), [_id(2), _id(5)]);
      expect(requests.last.recentVideoIds, [1, 2, 3, 4, 5].map(_id));
      expect(requests.last.recentInteractions.map((i) => i.signal), [
        ClassicFeedSignal.replay,
        ClassicFeedSignal.skip,
        ClassicFeedSignal.completed,
      ]);
      session.recordInteraction(
        ClassicFeedInteraction(videoId: _id(6), signal: ClassicFeedSignal.less),
      );
      await session.settled;
      expect(
        requests.last.recentInteractions.map((i) => i.videoId),
        [1, 2, 3, 4, 5, 6].map(_id),
      );
      expect(
        requests.last.recentInteractions.last.signal,
        ClassicFeedSignal.less,
      );
    });

    for (final explicit in [false, true]) {
      final trigger = explicit ? 'explicit feedback' : 'swipes';
      test(
        'pagination behind an adaptive read respects queued $trigger',
        () async {
          final pending = Completer<HomeFeedResult>();
          final requests = <ClassicRecommendationsRequest>[];
          final session = ClassicFeedSession(
            loadPage: (request) async {
              requests.add(request);
              return switch (requests.length) {
                1 => _page([1, 2, 3, 4, 5, 6], cursor: 'first'),
                2 => pending.future,
                3 when explicit => _page([9, 10], cursor: 'tuned'),
                _ => _page([11, 12], cursor: 'last'),
              };
            },
          );
          addTearDown(session.dispose);
          await session.loadInitial();
          session.activate(1);
          final next = session.loadMore();
          if (explicit) {
            session.recordInteraction(
              ClassicFeedInteraction(
                videoId: _id(2),
                signal: ClassicFeedSignal.less,
              ),
            );
          }
          session
            ..activate(2)
            ..activate(3)
            ..activate(4);
          pending.complete(_page([7, 8], cursor: 'second'));
          final result = await next;
          await session.settled;

          expect(requests.map((r) => r.cursor), [
            null,
            'first',
            'second',
            if (explicit) 'tuned',
          ]);
          expect(requests[2].anchorVideoId, _id(5));
          if (explicit) {
            expect(
              requests[2].recentInteractions.single.signal,
              ClassicFeedSignal.less,
            );
          }
          expect(result.videos.map((v) => v.id), [11, 12].map(_id));
          expect(
            session.state.videos.map((v) => v.id),
            [
              1,
              2,
              3,
              4,
              5,
              6,
              if (explicit) ...[9, 10] else ...[7, 8],
              11,
              12,
            ].map(_id),
          );
        },
      );
    }

    group('loadMore', () {
      test('concurrent calls share one request for the next page', () async {
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          loadPage: (request) async {
            requests.add(request);
            final page = requests.length;
            return _page([page * 10 + 1, page * 10 + 2], cursor: 'page-$page');
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();

        await Future.wait([session.loadMore(), session.loadMore()]);

        expect(requests.map((request) => request.cursor), [null, 'page-1']);
        expect(session.state.isLoading, isFalse);
      });
    });

    group('resetContext', () {
      test('does not send the previous context continuation cursor', () async {
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          loadPage: (request) async {
            requests.add(request);
            return _page([1, 2, 3], cursor: 'old-context-next');
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        expect(session.state.cursor, 'old-context-next');

        session.resetContext();
        await session.settled;

        expect(requests, hasLength(2));
        expect(requests.last.cursor, isNull);
      });
    });

    group('revokePersonalization', () {
      HomeFeedResult archivePage(List<int> ids, {String? cursor = 'offset'}) =>
          HomeFeedResult(
            videos: ids.map(_video).toList(),
            paginationCursor: cursor,
            hasMore: cursor != null,
          );

      test('keeps reached videos, drops unplayed ones, and reads the next page '
          'without personal context', () async {
        final requests = <ClassicRecommendationsRequest>[];
        late final ClassicFeedSession session;
        session = ClassicFeedSession(
          initialVideos: [_video(1)],
          loadPage: (request) async {
            requests.add(request);
            return session.personalizationRevoked
                ? archivePage([7, 8])
                : _page([2, 3, 4], cursor: 'adaptive');
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session.activate(1);
        await session.settled;
        final adaptiveRequests = requests.length;
        expect(session.state.videos.map((v) => v.id), [1, 2, 3, 4].map(_id));

        session.revokePersonalization();

        expect(session.personalizationRevoked, isTrue);
        expect(session.state.videos.map((v) => v.id), [1, 2].map(_id));
        expect(session.state.currentIndex, 1);
        expect(session.state.cursor, isNull);
        expect(session.state.hasMore, isTrue);

        await session.settled;
        expect(requests, hasLength(adaptiveRequests + 1));
        final archiveRequest = requests.last;
        expect(archiveRequest.cursor, isNull);
        expect(archiveRequest.recentInteractions, isEmpty);
        expect(archiveRequest.recentVideoIds, isEmpty);
        expect(archiveRequest.anchorVideoId, isNull);
        expect(session.state.videos.map((v) => v.id), [1, 2, 7, 8].map(_id));
        expect(session.state.currentIndex, 1);
        expect(session.state.cursor, 'offset');
      });

      test('removes the playing video when content rules reject it', () async {
        final hidden = <String>{};
        final session = ClassicFeedSession(
          initialVideos: [_video(1)],
          filter: (videos) =>
              videos.where((video) => !hidden.contains(video.id)).toList(),
          loadPage: (_) async => _page([2, 3], cursor: null),
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session.activate(1);
        await session.settled;

        hidden.add(_id(2));
        session.revokePersonalization();

        expect(session.state.videos.map((v) => v.id), [_id(1)]);
      });

      test('discards an adaptive page that was in flight', () async {
        final pending = Completer<HomeFeedResult>();
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          initialVideos: [_video(1)],
          loadPage: (request) {
            requests.add(request);
            return requests.length == 1
                ? pending.future
                : Future.value(archivePage([7], cursor: null));
          },
        );
        addTearDown(session.dispose);
        unawaited(session.loadInitial());

        session.revokePersonalization();
        pending.complete(_page([2, 3]));
        await session.settled;

        expect(session.state.videos.map((v) => v.id), [1, 7].map(_id));
        expect(requests.last.anchorVideoId, isNull);
      });

      test('keeps the archive cursor when privacy context changes', () async {
        final requests = <ClassicRecommendationsRequest>[];
        final session = ClassicFeedSession(
          initialVideos: [_video(1)],
          loadPage: (request) async {
            requests.add(request);
            return requests.length == 1
                ? _page([2, 3], cursor: 'adaptive')
                : archivePage([7, 8]);
          },
        );
        addTearDown(session.dispose);
        await session.loadInitial();
        session.revokePersonalization();
        await session.settled;
        final afterRevocation = requests.length;
        expect(session.state.cursor, 'offset');

        session
          ..recordInteraction(
            ClassicFeedInteraction(
              videoId: _id(7),
              signal: ClassicFeedSignal.positive,
            ),
          )
          ..activate(1)
          ..resetContext();
        await session.settled;

        expect(requests, hasLength(afterRevocation));
        expect(session.state.cursor, 'offset');
      });

      test(
        'a page reporting recommendations does not resume adaptation',
        () async {
          final requests = <ClassicRecommendationsRequest>[];
          final session = ClassicFeedSession(
            initialVideos: [_video(1)],
            loadPage: (request) async {
              requests.add(request);
              return _page([requests.length + 10]);
            },
          );
          addTearDown(session.dispose);
          await session.loadInitial();
          session.revokePersonalization();
          await session.settled;
          session.activate(1);
          await session.settled;

          expect(requests, hasLength(2));
          expect(requests.last.anchorVideoId, isNull);
        },
      );

      test('is a no-op when repeated, unstarted, or disposed', () async {
        final requests = <ClassicRecommendationsRequest>[];
        final unstarted = ClassicFeedSession(
          initialVideos: [_video(1)],
          loadPage: (request) async {
            requests.add(request);
            return archivePage([2]);
          },
        );
        addTearDown(unstarted.dispose);
        unstarted
          ..revokePersonalization()
          ..revokePersonalization();
        await unstarted.settled;
        expect(requests, isEmpty);
        expect(unstarted.state.videos.map((v) => v.id), [_id(1)]);

        final empty = ClassicFeedSession(
          loadPage: (request) async {
            requests.add(request);
            return archivePage([2]);
          },
        )..revokePersonalization();
        addTearDown(empty.dispose);
        expect(empty.state.videos, isEmpty);
        expect(empty.personalizationRevoked, isTrue);

        final disposed = ClassicFeedSession(
          loadPage: (request) async {
            requests.add(request);
            return archivePage([2]);
          },
        );
        await disposed.dispose();
        disposed.revokePersonalization();
        expect(disposed.personalizationRevoked, isFalse);
        expect(requests, isEmpty);
      });
    });

    group('recordInteraction', () {
      test(
        'ignores an interaction recorded without personalization consent',
        () async {
          var allowed = false;
          final requests = <ClassicRecommendationsRequest>[];
          final session = ClassicFeedSession(
            canPersonalize: () => allowed,
            loadPage: (request) async {
              requests.add(request);
              return _page([1, 2, 3]);
            },
          );
          addTearDown(session.dispose);
          await session.loadInitial();

          session.recordInteraction(
            ClassicFeedInteraction(
              videoId: _id(1),
              signal: ClassicFeedSignal.positive,
            ),
          );
          await session.settled;
          expect(requests, hasLength(1));

          allowed = true;
          session.recordInteraction(
            ClassicFeedInteraction(
              videoId: _id(2),
              signal: ClassicFeedSignal.completed,
            ),
          );
          await session.settled;
          expect(requests, hasLength(2));
          expect(requests.last.recentInteractions.map((i) => i.videoId), [
            _id(2),
          ]);
        },
      );

      test('preserves leading protected starter prefix during tail adaptation '
          'while sending starter feedback', () async {
        final starters = [_video(501), _video(502), _video(503), _video(504)];
        final starterIds = {for (final s in starters) s.id};
        final requests = <ClassicRecommendationsRequest>[];
        var callCount = 0;

        final session = ClassicFeedSession(
          isProtectedPrefix: (video) => starterIds.contains(video.id),
          decoratePage: (page, preceding) async =>
              (List<VideoEvent> latestPreceding) {
                if (latestPreceding.isNotEmpty) return page;
                return page.withVideos([...starters, ...page.videos]);
              },
          loadPage: (request) async {
            requests.add(request);
            callCount++;
            return callCount == 1 ? _page([1, 2, 3]) : _page([10, 11, 12]);
          },
        );
        addTearDown(session.dispose);

        await session.loadInitial();
        expect(session.state.videos.map((v) => v.id), [
          _id(501),
          _id(502),
          _id(503),
          _id(504),
          _id(1),
          _id(2),
          _id(3),
        ]);

        // Interacting with starter #1 adapts the general-classics tail behind
        // starter #4 without overwriting starters #2..#4.
        session.recordInteraction(
          ClassicFeedInteraction(
            videoId: _id(501),
            signal: ClassicFeedSignal.positive,
          ),
        );
        await session.settled;

        expect(requests, hasLength(2));
        expect(requests.last.recentInteractions.map((i) => i.videoId), [
          _id(501),
        ]);
        expect(session.state.videos.map((v) => v.id), [
          _id(501),
          _id(502),
          _id(503),
          _id(504),
          _id(10),
          _id(11),
          _id(12),
        ]);
      });

      test(
        'preserves hiddenReasons when empty and clears when videos appear',
        () async {
          var call = 0;
          final session = ClassicFeedSession(
            loadPage: (_) async {
              call++;
              if (call == 1) {
                return const HomeFeedResult(
                  videos: [],
                  hiddenReasons: {FeedHiddenReason.camera},
                  hasMore: false,
                );
              }
              return _page([1, 2]);
            },
          );
          addTearDown(session.dispose);

          final first = await session.loadInitial();
          expect(first.hiddenReasons, {FeedHiddenReason.camera});
          expect(session.state.hiddenReasons, {FeedHiddenReason.camera});

          final refreshed = await session.loadInitial(refresh: true);
          expect(refreshed.videos.map((v) => v.id), [_id(1), _id(2)]);
          expect(refreshed.hiddenReasons, isEmpty);
          expect(session.state.hiddenReasons, isEmpty);
        },
      );
    });
  });
}
