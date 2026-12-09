import 'dart:async';
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:videos_repository/videos_repository.dart';

String _id(int value) => value.toRadixString(16).padLeft(64, '0');

VideoEvent _video(int value, {int author = 1000}) => VideoEvent(
  id: _id(value),
  pubkey: _id(author),
  createdAt: 1,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
  videoUrl: 'https://example.com/$value.mp4',
);

HomeFeedResult _page(
  List<int> ids, {
  String? cursor = 'next-page',
  bool hasMore = true,
  int recommendationPageCount = 2,
}) => HomeFeedResult(
  videos: [for (final id in ids) _video(id)],
  paginationCursor: cursor,
  hasMore: hasMore,
  recommendationPageCount: recommendationPageCount,
);

void main() {
  group('StarterClassicsFeedMixer', () {
    test(
      'shares a pending starter read and order across concurrent preparations',
      () async {
        final starters = [_video(501), _video(502), _video(503)];
        final response = Completer<List<VideoEvent>>();
        var reads = 0;
        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () {
            reads++;
            return response.future;
          },
          isWatched: (_) => false,
          random: Random(11),
        );

        final first = mixer.decorate(_page([1]));
        final second = mixer.decorate(_page([2]));
        response.complete(starters);
        final [firstPage, secondPage] = await Future.wait([first, second]);

        final shuffled = List<VideoEvent>.of(starters)..shuffle(Random(11));
        expect(firstPage.videos, [...shuffled, _video(1)]);
        expect(secondPage.videos, [...shuffled, _video(2)]);
        expect(reads, 1);
      },
    );

    test(
      'reshuffles the cached starter list for a fresh Classics opening',
      () async {
        final starters = [
          for (var index = 1; index <= 6; index++) _video(500 + index),
        ];
        var reads = 0;
        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async {
            reads++;
            return starters;
          },
          isWatched: (_) => false,
          random: Random(42),
        );

        final initial = await mixer.decorate(_page([1]));
        final refreshed = await mixer.decorate(_page([2]));

        expect(initial.videos.take(starters.length), unorderedEquals(starters));
        expect(
          refreshed.videos.take(starters.length),
          unorderedEquals(starters),
        );
        expect(
          refreshed.videos.take(starters.length),
          isNot(orderedEquals(initial.videos.take(starters.length))),
        );
        expect(refreshed.videos.last, _video(2));
        expect(reads, 1);
      },
    );

    test(
      'shuffles starter classics first and mixes tutorials only after them',
      () async {
        final starters = [for (var i = 1; i <= 6; i++) _video(500 + i)];
        final expectedShuffled = List<VideoEvent>.of(starters)
          ..shuffle(Random(42));
        final tutorials = [
          _video(901, author: 2000),
          _video(902, author: 2000),
        ];

        late final StarterClassicsFeedMixer mixer;
        final tutorialMixer = TutorialFeedMixer(
          isEnabled: () => true,
          isTutorial: (video) => video.pubkey == _id(2000),
          isStarterClassic: (video) => mixer.isStarterClassic(video),
          loadTutorials: () async => tutorials,
        );
        mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async => starters,
          isWatched: (_) => false,
          tutorialMixer: tutorialMixer,
          random: Random(42),
        );

        final page = await mixer.decorate(
          _page([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]),
        );

        expect(
          page.videos.map((v) => v.id),
          [
            ...expectedShuffled.map((v) => v.id),
            _id(1),
            _id(2),
            _id(3),
            _id(4),
            _id(5),
            _id(901),
            _id(6),
            _id(7),
            _id(8),
            _id(9),
            _id(10),
            _id(902),
            _id(11),
          ],
        );
        expect(page.paginationCursor, 'next-page');
        expect(page.hasMore, isTrue);
        expect(page.recommendationPageCount, 2);
        for (final starter in starters) {
          expect(mixer.isStarterClassic(starter), isTrue);
        }
        expect(mixer.isStarterClassic(_video(1)), isFalse);
      },
    );

    test(
      'continues tutorial spacing cleanly across pages after starter prefix',
      () async {
        final starters = [_video(501), _video(502), _video(503)];
        final tutorials = [_video(901, author: 2000)];
        var starterReads = 0;

        late final StarterClassicsFeedMixer mixer;
        final tutorialMixer = TutorialFeedMixer(
          isEnabled: () => true,
          isTutorial: (video) => video.pubkey == _id(2000),
          isStarterClassic: (video) => mixer.isStarterClassic(video),
          loadTutorials: () async => tutorials,
        );
        mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async {
            starterReads++;
            return starters;
          },
          isWatched: (_) => false,
          tutorialMixer: tutorialMixer,
          random: Random(7),
        );

        // First page has only 3 general classics (< 5), so no tutorial yet.
        final first = await mixer.decorate(_page([1, 2, 3]));
        expect(first.videos, hasLength(6));
        expect(first.videos.map((v) => v.id), isNot(contains(_id(901))));

        // Second page adds 3 more general classics; tutorial lands after #5.
        final second = await mixer.decorate(_page([4, 5, 6]), first.videos);
        expect(second.videos.map((v) => v.id), [
          _id(4),
          _id(5),
          _id(901),
          _id(6),
        ]);
        // Starter list was fetched only once and reused from cache.
        expect(starterReads, 1);
      },
    );

    test(
      'deduplicates starter classics that also appear in general classics',
      () async {
        final shared = _video(501).copyWith(addressableDTag: 'iconic');
        final sharedRevision = shared.copyWith(id: _id(502));
        final otherStarter = _video(503);

        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async => [shared, otherStarter],
          isWatched: (_) => false,
          random: Random(1),
        );

        final page = await mixer.decorate(
          HomeFeedResult(videos: [sharedRevision, _video(1), _video(2)]),
        );

        expect(
          page.videos.map((v) => v.feedDedupKey),
          containsAllInOrder([_video(1).feedDedupKey, _video(2).feedDedupKey]),
        );
        expect(
          page.videos.where((v) => v.feedDedupKey == shared.feedDedupKey),
          hasLength(1),
        );
        expect(page.videos, hasLength(4));
      },
    );

    test(
      'excludes watched starter revisions even when returned by the general '
      'Classics page',
      () async {
        final watched = _video(501).copyWith(addressableDTag: 'seen');
        final watchedRevision = watched.copyWith(id: _id(502));
        final blocked = _video(503);
        final noUrl = VideoEvent(
          id: _id(504),
          pubkey: _id(1000),
          createdAt: 1,
          content: '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
        );
        final kept = _video(505);

        final watchedKeys = {watched.feedDedupKey};
        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async => [
            watchedRevision,
            blocked,
            noUrl,
            kept,
          ],
          isWatched: (video) => watchedKeys.contains(video.feedDedupKey),
          filterVideos: (videos) =>
              videos.where((video) => video.id != blocked.id).toList(),
          random: Random(3),
        );

        final page = await mixer.decorate(
          HomeFeedResult(videos: [_video(1), watched, _video(2)]),
        );
        expect(page.videos.map((v) => v.id), [_id(505), _id(1), _id(2)]);
      },
    );

    test(
      'leaves the page untouched when disabled or when warmup finishes '
      'mid-load',
      () async {
        var enabled = false;
        var reads = 0;
        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => enabled,
          loadStarterClassics: () async {
            reads++;
            return [_video(501)];
          },
          isWatched: (_) => false,
        );
        final page = _page([1, 2, 3]);
        expect(await mixer.decorate(page), same(page));
        expect(reads, 0);

        enabled = true;
        final completer = Completer<List<VideoEvent>>();
        final lateMixer = StarterClassicsFeedMixer(
          isEnabled: () => enabled,
          loadStarterClassics: () => completer.future,
          isWatched: (_) => false,
        );
        final mixFuture = lateMixer.prepare(page, const []);
        enabled = false;
        completer.complete([_video(501)]);
        final mix = await mixFuture;
        expect(mix(const []), same(page));
      },
    );

    test(
      'falls back to general classics and tutorials when starter load fails '
      'or times out, and retries at the next opening',
      () async {
        var attempts = 0;
        final tutorials = [_video(901, author: 2000)];
        final tutorialMixer = TutorialFeedMixer(
          isEnabled: () => true,
          isTutorial: (video) => video.pubkey == _id(2000),
          loadTutorials: () async => tutorials,
        );
        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async {
            attempts++;
            if (attempts == 1) throw Exception('network down');
            return [_video(501)];
          },
          isWatched: (_) => false,
          tutorialMixer: tutorialMixer,
          random: Random(1),
        );

        final first = await mixer.decorate(_page([1, 2, 3, 4, 5]));
        expect(first.videos.map((v) => v.id), [
          _id(1),
          _id(2),
          _id(3),
          _id(4),
          _id(5),
          _id(901),
        ]);

        final continued = await mixer.decorate(_page([6, 7]), first.videos);
        expect(continued.videos, [_video(6), _video(7)]);
        expect(attempts, 1);

        // A fresh opening retries without interrupting the fallback run.
        final second = await mixer.decorate(_page([6, 7]));
        expect(second.videos.map((v) => v.id), [_id(501), _id(6), _id(7)]);
        expect(attempts, 2);

        // Timeout also falls back cleanly.
        fakeAsync((async) {
          final slowMixer = StarterClassicsFeedMixer(
            isEnabled: () => true,
            loadStarterClassics: () => Completer<List<VideoEvent>>().future,
            isWatched: (_) => false,
          );
          HomeFeedResult? result;
          unawaited(
            slowMixer.decorate(_page([1, 2])).then((value) => result = value),
          );
          async.elapse(const Duration(seconds: 4));
          expect(result?.videos.map((v) => v.id), [_id(1), _id(2)]);
        });
      },
    );

    test(
      'uses the latest playback prefix to finish only a leading starter run',
      () async {
        final starters = [_video(501), _video(502)];
        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async => starters,
          isWatched: (_) => false,
        );

        final compose = await mixer.prepare(_page([3, 4]), [starters.first]);
        expect(compose([starters.first]).videos, [
          starters.last,
          _video(3),
          _video(4),
        ]);
        expect(compose([starters.first, _video(1)]).videos, [
          _video(3),
          _video(4),
        ]);
      },
    );

    test(
      'populates starter keys before tutorial spacing on a resumed prefix',
      () async {
        final starters = [
          _video(501),
          _video(502),
          _video(503),
          _video(504),
        ];
        final tutorials = [_video(901, author: 2000)];

        late final StarterClassicsFeedMixer mixer;
        final tutorialMixer = TutorialFeedMixer(
          isEnabled: () => true,
          isTutorial: (video) => video.pubkey == _id(2000),
          isStarterClassic: (video) => mixer.isStarterClassic(video),
          loadTutorials: () async => tutorials,
        );
        mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async => starters,
          isWatched: (_) => false,
          tutorialMixer: tutorialMixer,
          random: Random(2),
        );

        // Resumed prefix has 4 starter classics + 3 general classics (7 total;
        // without starter keys populated first, 7 % 5 == 2 would skip a 2-item
        // page instead of placing the tutorial after classic #5).
        final resumedPrefix = [...starters, _video(1), _video(2), _video(3)];
        final next = await mixer.decorate(_page([4, 5]), resumedPrefix);
        expect(next.videos.map((v) => v.id), [_id(4), _id(5), _id(901)]);
      },
    );
  });
}
