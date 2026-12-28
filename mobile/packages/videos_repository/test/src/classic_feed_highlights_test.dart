import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:videos_repository/videos_repository.dart';

String _id(int n) => n.toRadixString(16).padLeft(64, '0');

VideoEvent _video(int n, {bool classic = false}) => VideoEvent(
  id: _id(n),
  pubkey: _id(1000 + n),
  createdAt: 1790000000,
  timestamp: DateTime.utc(2026),
  content: '',
  videoUrl: 'https://example.com/$n.mp4',
  isVerifiedArchive: classic,
);

void main() {
  group('Home Classics editorial originals', () {
    final classics = List.generate(36, (i) => _video(i + 1, classic: true));
    final originals = List.generate(6, (i) => _video(101 + i));
    late List<String>? watched;
    late bool allowed;
    late Set<String> blocked;
    late int reads;
    late ClassicFeedSession session;

    setUp(() {
      watched = [];
      allowed = true;
      blocked = {};
      reads = 0;
    });

    Future<void> open({
      Future<List<VideoEvent>> Function()? load,
      List<VideoEvent>? queue,
      bool fallback = false,
      bool protectStarters = true,
    }) async {
      final videos = queue ?? classics;
      session = ClassicFeedSession(
        loadPage: (_) async => HomeFeedResult(
          videos: videos,
          paginationCursor: 'next',
          recommendationPageCount: fallback ? 0 : 1,
        ),
        canPersonalize: () => allowed,
        filter: (items) => items.where((v) => !blocked.contains(v.id)).toList(),
        isProtectedPrefix: (v) => protectStarters && v.isVerifiedArchive,
        highlights: ClassicFeedHighlights(
          warmupViews: () => watched,
          load: () async {
            reads++;
            return load == null ? originals : await load();
          },
        ),
      );
      addTearDown(session.dispose);
      await session.loadInitial();
    }

    Future<void> advance(int through) async {
      for (var i = session.state.currentIndex + 1; i <= through; i++) {
        session.activate(i);
        await session.settled;
      }
      await pumpEventQueue();
    }

    List<VideoEvent> picks() =>
        session.state.videos.where((v) => !v.isVerifiedArchive).toList();

    test(
      'keeps twelve Classics first and preserves order and cursor',
      () async {
        await open();
        expect(reads, 0);
        await advance(9);
        expect(picks(), isEmpty);
        await advance(10);
        expect(session.state.videos.take(12), classics.take(12));
        expect(session.state.videos[12], originals.first);
        session.activate(9);
        await advance(31);
        expect(picks(), originals.take(3));
        expect(
          [for (final v in picks()) session.state.videos.indexOf(v)],
          [12, 19, 26],
        );
        expect(
          session.state.videos.where((v) => v.isVerifiedArchive),
          classics,
        );
        expect(session.state.cursor, 'next');
        expect(reads, 1);
      },
    );

    test(
      'uses likes and skips to choose only among approved originals',
      () async {
        final queue = [...classics];
        queue[0] = queue[0].copyWith(hashtags: ['Art']);
        queue[1] = queue[1].copyWith(hashtags: ['news']);
        final match = originals[2].copyWith(hashtags: ['art']);
        await open(
          queue: queue,
          load: () async => [
            originals[0].copyWith(hashtags: ['news']),
            originals[1],
            match,
          ],
        );
        session
          ..recordInteraction(
            ClassicFeedInteraction(
              videoId: queue[0].id,
              signal: ClassicFeedSignal.positive,
            ),
          )
          ..recordInteraction(
            ClassicFeedInteraction(
              videoId: queue[1].id,
              signal: ClassicFeedSignal.skip,
            ),
          );
        await advance(18);
        expect(picks(), [match, originals[1]]);
      },
    );

    test(
      'respects current filters, prior views, distinct authors and provenance',
      () async {
        final permitted = originals[2];
        watched = [originals[0].feedDedupKey];
        await open(
          load: () async => [
            originals[0],
            originals[1],
            _video(501, classic: true),
            _video(502).copyWith(isArchiveVerificationUnknown: true),
            _video(503).copyWith(isRepost: true),
            _video(504).copyWith(isFlaggedContent: true),
            permitted,
            originals[3].copyWith(pubkey: permitted.pubkey),
            originals[4],
            originals[5],
          ],
        );
        await advance(9);
        blocked.add(originals[1].id);
        await advance(28);
        expect(picks(), [permitted, originals[4]]);
      },
    );

    for (final mode in ['not enrolled', 'no consent', 'archive fallback']) {
      test('does not load or mix for $mode', () async {
        if (mode == 'not enrolled') watched = null;
        if (mode == 'no consent') allowed = false;
        await open(fallback: mode == 'archive fallback');
        await advance(26);
        expect(reads, 0);
        expect(picks(), isEmpty);
      });
    }

    test(
      'does not stall or backfill a missed slot when the list is slow',
      () async {
        final pending = Completer<List<VideoEvent>>();
        await open(load: () => pending.future);
        await advance(12);
        expect(session.state.videos, classics);
        pending.complete(originals);
        await pumpEventQueue();
        expect(session.state.videos, classics);
        await advance(17);
        expect(session.state.videos[19], originals.first);
      },
    );

    test('keeps Classics when the list fails', () async {
      await open(load: () async => throw Exception('unavailable'));
      await advance(26);
      expect(session.state.videos, classics);
      expect(reads, 1);
    });

    test('drops the unreached pick when permission changes', () async {
      await open();
      await advance(10);
      expect(picks(), hasLength(1));
      allowed = false;
      session.resetContext();
      await session.settled;
      await advance(27);
      expect(picks(), isEmpty);
    });

    test(
      'a removal cannot advance the first pick into the opening dozen',
      () async {
        await open();
        await advance(10);
        expect(picks(), hasLength(1));
        session.reapplyFilters(keep: (v) => v.id != classics[11].id);
        expect(picks(), isEmpty);
        expect(session.state.currentIndex, 10);
        expect(session.state.videos[10], classics[10]);
      },
    );

    test('a queued original drops out when enrollment ends', () async {
      await open();
      await advance(10);
      expect(picks(), hasLength(1));
      watched = null;
      session.reapplyFilters();
      expect(picks(), isEmpty);
    });

    test('keeps a reached original when consent changes', () async {
      await open();
      await advance(12);
      allowed = false;
      session.resetContext();
      await session.settled;
      expect(session.state.videos[session.state.currentIndex], originals.first);
    });

    test(
      'retains the pick when adaptation replaces the general tail',
      () async {
        await open(protectStarters: false);
        await advance(10);
        expect(session.state.videos[12], originals.first);
        session.recordInteraction(
          ClassicFeedInteraction(
            videoId: classics[10].id,
            signal: ClassicFeedSignal.positive,
          ),
        );
        await session.settled;
        expect(session.state.videos.take(12), classics.take(12));
        expect(session.state.videos[12], originals.first);
        expect(picks(), hasLength(1));
      },
    );

    test(
      'replays favor a shared sound and less excludes the last pick',
      () async {
        final queue = [...classics];
        queue[0] = queue[0].copyWith(audioEventId: _id(700));
        queue[1] = queue[1].copyWith(hashtags: ['music']);
        queue[2] = queue[2].copyWith(hashtags: ['art']);
        final shared = originals[2].copyWith(audioEventId: _id(700));
        final completed = originals[1].copyWith(hashtags: ['music']);
        await open(
          queue: queue,
          load: () async => [
            originals.first.copyWith(hashtags: ['art']),
            completed,
            shared,
          ],
        );
        await advance(3);
        for (final (i, signal) in [
          ClassicFeedSignal.replay,
          ClassicFeedSignal.completed,
          ClassicFeedSignal.less,
        ].indexed) {
          session.recordInteraction(
            ClassicFeedInteraction(videoId: queue[i].id, signal: signal),
          );
        }
        await advance(28);
        expect(picks(), [shared, completed]);
      },
    );
  });
}
