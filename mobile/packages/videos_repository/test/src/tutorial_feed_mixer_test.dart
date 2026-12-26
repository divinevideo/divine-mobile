import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:videos_repository/videos_repository.dart';

String _id(int value) => value.toRadixString(16).padLeft(64, '0');

VideoEvent _video(int value) => VideoEvent(
  id: _id(value),
  pubkey: _id(value >= 100 ? 2000 : 1000),
  createdAt: 1,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
  videoUrl: 'https://example.com/$value.mp4',
);

HomeFeedResult _page(int length) => HomeFeedResult(
  videos: List.generate(length, (index) => _video(index + 1)),
  paginationCursor: 'archive-next',
  hasMore: true,
  recommendationPageCount: 2,
);

void main() {
  group('TutorialFeedMixer', () {
    test('counts only classics that pass the current policy', () async {
      final mixer = TutorialFeedMixer(
        isEnabled: () => true,
        isTutorial: (video) => video.pubkey == _id(2000),
        loadTutorials: () async => [_video(101)],
        filterVideos: (videos) => videos.where((v) => v.id != _id(1)).toList(),
      );
      final result = await mixer.decorate(_page(5));
      expect(result.videos.map((v) => v.id), [2, 3, 4, 5].map(_id));
    });

    test(
      'inserts a tutorial after each five classics and keeps the cursor',
      () async {
        final mixer = TutorialFeedMixer(
          isTutorial: (video) => video.pubkey == _id(2000),
          isEnabled: () => true,
          loadTutorials: () async => [_video(101), _video(102), _video(103)],
        );
        final page = await mixer.decorate(_page(12));
        expect(
          page.videos.map((v) => v.id),
          [
            1,
            2,
            3,
            4,
            5,
            101,
            6,
            7,
            8,
            9,
            10,
            102,
            11,
            12,
          ].map(_id),
        );
        expect(page.paginationCursor, 'archive-next');
        expect(page.hasMore, isTrue);
        expect(page.recommendationPageCount, 2);
      },
    );

    test('leaves short pages intact without requesting tutorials', () async {
      var reads = 0;
      final mixer = TutorialFeedMixer(
        isTutorial: (video) => video.pubkey == _id(2000),
        isEnabled: () => true,
        loadTutorials: () async {
          reads++;
          return [_video(101)];
        },
      );
      final page = _page(4);
      expect(await mixer.decorate(page), same(page));
      final empty = _page(0);
      expect(await mixer.decorate(empty), same(empty));
      expect(reads, 0);
    });

    test(
      'never repeats a tutorial already present by logical identity',
      () async {
        final original = _video(1).copyWith(addressableDTag: 'tutorial');
        final revised = original.copyWith(id: _id(101));
        final mixer = TutorialFeedMixer(
          isTutorial: (video) => video.pubkey == _id(2000),
          isEnabled: () => true,
          loadTutorials: () async => [revised, _video(102), _video(102)],
        );
        final page = await mixer.decorate(
          HomeFeedResult(
            videos: [original, ..._page(14).videos.skip(1)],
          ),
        );
        expect(
          page.videos.map((v) => v.id),
          [
            1,
            2,
            3,
            4,
            5,
            102,
            6,
            7,
            8,
            9,
            10,
            11,
            12,
            13,
            14,
          ].map(_id),
        );
      },
    );

    test(
      'continues spacing across short pages and excludes queued tutorials',
      () async {
        final mixer = TutorialFeedMixer(
          isTutorial: (video) => video.pubkey == _id(2000),
          isEnabled: () => true,
          loadTutorials: () async => [_video(101), _video(102)],
        );
        final first = await mixer.decorate(_page(4));
        final second = await mixer.decorate(
          HomeFeedResult(videos: [_video(5), _video(6)]),
          first.videos,
        );
        expect(second.videos.map((v) => v.id), [5, 101, 6].map(_id));
        final third = await mixer.decorate(
          HomeFeedResult(videos: [_video(7), _video(8), _video(9), _video(10)]),
          [...first.videos, ...second.videos],
        );
        expect(third.videos.map((v) => v.id), [7, 8, 9, 10, 102].map(_id));
      },
    );

    test(
      'chooses an available tutorial when the first candidate is removed',
      () async {
        final mixer = TutorialFeedMixer(
          isTutorial: (video) => video.pubkey == _id(2000),
          isEnabled: () => true,
          loadTutorials: () async => [_video(101), _video(102)],
          filterVideos: (videos) =>
              videos.where((v) => v.id != _id(101)).toList(),
        );
        final result = await mixer.decorate(_page(5));
        expect(result.videos.map((v) => v.id), [1, 2, 3, 4, 5, 102].map(_id));
      },
    );

    test('returns the ready Classics page when a tutorial read stalls', () {
      fakeAsync((async) {
        final pending = Completer<List<VideoEvent>>();
        final mixer = TutorialFeedMixer(
          isTutorial: (video) => video.pubkey == _id(2000),
          isEnabled: () => true,
          loadTutorials: () => pending.future,
        );
        final page = _page(5);
        HomeFeedResult? result;
        unawaited(mixer.decorate(page).then((value) => result = value));
        async.elapse(const Duration(seconds: 3));
        expect(result, same(page));
        pending.complete([_video(101)]);
      });
    });

    test('returns classics when tutorial reads fail', () async {
      final mixer = TutorialFeedMixer(
        isTutorial: (video) => video.pubkey == _id(2000),
        isEnabled: () => true,
        loadTutorials: () async => throw StateError('offline'),
      );
      final page = _page(10);
      expect(await mixer.decorate(page), same(page));
    });

    test(
      'does not load tutorials for established or completed accounts',
      () async {
        var reads = 0;
        final mixer = TutorialFeedMixer(
          isTutorial: (video) => video.pubkey == _id(2000),
          isEnabled: () => false,
          loadTutorials: () async {
            reads++;
            return [_video(101)];
          },
        );
        final page = _page(10);
        expect(await mixer.decorate(page), same(page));
        expect(reads, 0);
      },
    );

    test('drops tutorials when enrollment ends during the read', () async {
      final tutorials = Completer<List<VideoEvent>>();
      var enabled = true;
      final mixer = TutorialFeedMixer(
        isTutorial: (video) => video.pubkey == _id(2000),
        isEnabled: () => enabled,
        loadTutorials: () => tutorials.future,
      );
      final page = _page(10);
      final result = mixer.decorate(page);
      enabled = false;
      tutorials.complete([_video(101)]);
      expect(await result, same(page));
    });

    test('rechecks filtered tutorials on later pages', () async {
      var watched = false;
      final mixer = TutorialFeedMixer(
        isTutorial: (video) => video.pubkey == _id(2000),
        isEnabled: () => true,
        loadTutorials: () async => [if (!watched) _video(101), _video(102)],
      );
      final first = await mixer.decorate(_page(5));
      expect(first.videos.last.id, _id(101));
      watched = true;
      final next = await mixer.decorate(_page(5));
      expect(next.videos.last.id, _id(102));
    });
  });
}
