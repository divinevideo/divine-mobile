import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:videos_repository/videos_repository.dart';

String _id(int value) => value.toRadixString(16).padLeft(64, '0');

VideoEvent _video(int value, {int author = 1000, int? originalLoops}) =>
    VideoEvent(
      id: _id(value),
      pubkey: _id(author),
      createdAt: 1,
      content: '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
      videoUrl: 'https://example.com/$value.mp4',
      originalLoops: originalLoops,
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
      'falls back to rawTags loops when originalLoops is absent or a sentinel, '
      'and rejects malformed separators and sentinels',
      () async {
        final rawTagFormatted = _video(521).copyWith(
          rawTags: const {'loops': '123,000,000'},
        );
        // Would outrank 123M if commas were stripped without grouping checks.
        final rawTagMalformed = _video(522).copyWith(
          rawTags: const {'loops': '999,,000,000'},
        );
        // Max-uint32 sentinel (including leading zero) and int64 overflow must
        // not outrank real counts.
        final rawTagSentinel = _video(523).copyWith(
          rawTags: const {'loops': '04,294,967,295'},
        );
        final rawTagOverflow = _video(527).copyWith(
          rawTags: const {'loops': '9,223,372,036,854,775,808'},
        );
        // Sentinel originalLoops falls back to the valid rawTags count.
        final sentinelOriginalWithValidTag = _video(
          524,
          originalLoops: 4294967295,
        ).copyWith(rawTags: const {'loops': '90,000,000'});
        final withOriginalLoops = _video(525, originalLoops: 80_000_000);
        final zeroCount = _video(526, originalLoops: 0);

        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async => [
            zeroCount,
            rawTagMalformed,
            rawTagSentinel,
            rawTagOverflow,
            withOriginalLoops,
            sentinelOriginalWithValidTag,
            rawTagFormatted,
          ],
          isWatched: (_) => false,
        );

        final page = await mixer.decorate(_page([1]));
        expect(
          page.videos.map((v) => v.id),
          orderedEquals([
            _id(521), // 123M (rawTags)
            _id(524), // 90M (fallback after sentinel originalLoops)
            _id(525), // 80M (originalLoops)
            _id(
              526,
            ), // 0 (preserves curated tie order ahead of rejected values)
            _id(522), // 0 (rejected malformed 999,,000,000)
            _id(523), // 0 (rejected leading-zero sentinel 04,294,967,295)
            _id(527), // 0 (rejected int64 overflow 9,223,372,036,854,775,808)
            _id(1),
          ]),
        );
      },
    );

    test(
      'ranks by originalLoops over a differing rawTags loops value',
      () async {
        final staleTag = _video(
          531,
          originalLoops: 50_000_000,
        ).copyWith(rawTags: const {'loops': '200,000,000'});
        final higher = _video(532, originalLoops: 100_000_000);

        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async => [staleTag, higher],
          isWatched: (_) => false,
        );

        final page = await mixer.decorate(_page([1]));
        expect(
          page.videos.map((v) => v.id),
          orderedEquals([_id(532), _id(531), _id(1)]),
        );
      },
    );

    test(
      'ranks hydrated curated list items with comma-formatted archival loops '
      'consistently with web',
      () async {
        VideoEvent hydratedItem(int value, List<List<String>> tags) =>
            VideoStats.fromJson({
              'id': _id(value),
              'pubkey': _id(1000),
              'created_at': 1457922740,
              'kind': 34236,
              'd_tag': 'vine-$value',
              'video_url': 'https://example.com/$value.mp4',
              'tags': tags,
              'reactions': 0,
              'comments': 0,
              'reposts': 0,
              'engagement_score': 0,
            }).toVideoEvent();

        final malformed = hydratedItem(511, [
          ['d', 'vine-511'],
          ['loops', '1,,0,000'],
        ]);
        final unformatted = hydratedItem(512, [
          ['d', 'vine-512'],
          ['loops', '80000000'],
        ]);
        final formatted = hydratedItem(513, [
          ['d', 'vine-513'],
          ['loops', '123,000,000'],
        ]);
        expect(formatted.originalLoops, equals(123000000));
        expect(unformatted.originalLoops, equals(80000000));
        expect(malformed.originalLoops, isNull);

        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async => [malformed, unformatted, formatted],
          isWatched: (_) => false,
        );

        final page = await mixer.decorate(_page([1]));
        expect(
          page.videos.map((v) => v.id),
          orderedEquals([_id(513), _id(512), _id(511), _id(1)]),
        );
      },
    );

    test(
      'shares a pending starter read and loop-descending order across '
      'concurrent preparations',
      () async {
        final low = _video(501, originalLoops: 30_000_000);
        final highest = _video(502, originalLoops: 123_000_000);
        final middle = _video(503, originalLoops: 80_000_000);
        final response = Completer<List<VideoEvent>>();
        var reads = 0;
        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () {
            reads++;
            return response.future;
          },
          isWatched: (_) => false,
        );

        final first = mixer.decorate(_page([1]));
        final second = mixer.decorate(_page([2]));
        response.complete([low, highest, middle]);
        final [firstPage, secondPage] = await Future.wait([first, second]);

        expect(
          firstPage.videos,
          orderedEquals([highest, middle, low, _video(1)]),
        );
        expect(
          secondPage.videos,
          orderedEquals([highest, middle, low, _video(2)]),
        );
        expect(reads, 1);
      },
    );

    test(
      'reuses cached starter list in stable loop-descending order across '
      'fresh Classics openings',
      () async {
        final low = _video(501, originalLoops: 30_000_000);
        final tiedFirst = _video(502, originalLoops: 80_000_000);
        final highest = _video(503, originalLoops: 123_000_000);
        final tiedSecond = _video(504, originalLoops: 80_000_000);
        final missingLoops = _video(505);
        final negativeLoops = _video(506, originalLoops: -5);
        // Include >32 tied entries so Dart's dual-pivot quicksort threshold
        // would break stability if ties were not broken by original index.
        final extraTied = [
          for (var index = 0; index < 35; index++)
            _video(600 + index, originalLoops: 50_000_000),
        ];
        final starters = [
          low,
          tiedFirst,
          highest,
          tiedSecond,
          ...extraTied,
          missingLoops,
          negativeLoops,
        ];
        final expectedOrder = [
          highest,
          tiedFirst,
          tiedSecond,
          ...extraTied,
          low,
          missingLoops,
          negativeLoops,
        ];
        var reads = 0;
        final mixer = StarterClassicsFeedMixer(
          isEnabled: () => true,
          loadStarterClassics: () async {
            reads++;
            return starters;
          },
          isWatched: (_) => false,
        );

        final initial = await mixer.decorate(_page([1]));
        final refreshed = await mixer.decorate(_page([2]));

        expect(
          initial.videos.take(starters.length),
          orderedEquals(expectedOrder),
        );
        expect(
          refreshed.videos.take(starters.length),
          orderedEquals(expectedOrder),
        );
        expect(refreshed.videos.last, _video(2));
        expect(reads, 1);
      },
    );

    test(
      'orders starter classics by archived loops descending and mixes '
      'tutorials only after them',
      () async {
        final starters = [
          _video(501, originalLoops: 30_000_000),
          _video(502, originalLoops: 120_000_000),
          _video(503, originalLoops: 45_000_000),
          _video(504, originalLoops: 90_000_000),
          _video(505, originalLoops: 10_000_000),
          _video(506, originalLoops: 123_000_000),
        ];
        final expectedOrdered = [
          _id(506),
          _id(502),
          _id(504),
          _id(503),
          _id(501),
          _id(505),
        ];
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
        );

        final page = await mixer.decorate(
          _page([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]),
        );

        expect(
          page.videos.map((v) => v.id),
          [
            ...expectedOrdered,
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
