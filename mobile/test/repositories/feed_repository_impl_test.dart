// ABOUTME: Tests for RiverpodFeedRepository source resolution and replay.

import 'dart:async';

import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/providers/feed_repository_provider.dart';
import 'package:openvine/providers/new_videos_feed_provider.dart';
import 'package:openvine/state/video_feed_state.dart';

VideoEvent _video(String id, {String pubkey = 'author'}) => VideoEvent(
  id: id,
  pubkey: pubkey,
  createdAt: 1000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1000 * 1000),
  videoUrl: 'https://media.divine.video/$id.mp4',
);

/// Stands in for the version providers the real feed watches
/// (`contentFilterVersionProvider`, `divineHostFilterVersionProvider`,
/// `blocklistVersionProvider`, `appReadyProvider`). Bumping it puts the feed
/// through a genuine dependency-driven reload rather than a hand-built
/// `AsyncValue`.
final _reloadTrigger = StateProvider<int>((ref) => 0);

/// Set to block the next `build()`, so the provider stays in the loading
/// phase of a reload while the test subscribes.
Completer<VideoFeedState>? _pendingBuild;

class _TestNewVideosFeed extends NewVideosFeed {
  @override
  Future<VideoFeedState> build(PublicationFeed feed) async {
    ref.watch(_reloadTrigger);
    final pending = _pendingBuild;
    if (pending != null) return pending.future;
    return const VideoFeedState(videos: [], hasMoreContent: true);
  }

  void emit(List<VideoEvent> videos, {required bool hasMore}) {
    state = AsyncValue.data(
      VideoFeedState(videos: videos, hasMoreContent: hasMore),
    );
  }
}

void main() {
  group('RiverpodFeedRepository', () {
    late ProviderContainer container;
    late FeedRepository repository;

    setUp(() {
      container = ProviderContainer(
        overrides: [
          newVideosFeedProvider.overrideWith2((_) => _TestNewVideosFeed()),
        ],
      );
      repository = container.read(feedRepositoryProvider);
    });

    tearDown(() => container.dispose());

    test('resolves SingleVideoViewSource to the single video', () {
      final source = SingleVideoViewSource(_video('1'));

      expect(
        repository.watchView(source),
        emits(isA<List<VideoEvent>>().having((l) => l.single.id, 'id', '1')),
      );
    });

    test('resolves VideoListViewSource to the provided list', () {
      final source = VideoListViewSource([_video('1'), _video('2')]);

      expect(
        repository.watchView(source),
        emits(isA<List<VideoEvent>>().having((l) => l.length, 'length', 2)),
      );
    });

    test('static sources never paginate', () async {
      final source = VideoListViewSource([_video('1')]);

      expect(repository.watchHasMore(source), emits(false));
      await expectLater(repository.loadMore(source), completes);
    });

    test(
      'global feed stream replays latest state and re-emits updates',
      () async {
        final feed = container.read(
          newVideosFeedProvider(PublicationFeed.latest).notifier,
        ) as _TestNewVideosFeed;
        await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );
        feed.emit([_video('1')], hasMore: true);

        final videosExpectation = expectLater(
          repository.watchView(const NewVideosViewSource()),
          emitsInOrder([
            isA<List<VideoEvent>>().having((l) => l.single.id, 'id', '1'),
            isA<List<VideoEvent>>().having((l) => l.last.id, 'last id', '2'),
          ]),
        );
        await expectLater(
          repository.watchHasMore(const NewVideosViewSource()),
          emits(true),
        );

        feed.emit([_video('1'), _video('2')], hasMore: false);
        await videosExpectation;
      },
    );

    test('global feed stream closes its streams when disposed', () async {
      var videosDone = false;
      var hasMoreDone = false;
      repository
          .watchView(const NewVideosViewSource())
          .listen(null, onDone: () => videosDone = true);
      repository
          .watchHasMore(const NewVideosViewSource())
          .listen(null, onDone: () => hasMoreDone = true);

      container.dispose();
      await pumpEventQueue();

      expect(videosDone, isTrue);
      expect(hasMoreDone, isTrue);
    });

    test(
      'global feed stream closes streams that already replayed a value',
      () async {
        final feed = container.read(
          newVideosFeedProvider(PublicationFeed.latest).notifier,
        ) as _TestNewVideosFeed;
        await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );
        feed.emit([_video('1')], hasMore: true);

        final videos = <List<VideoEvent>>[];
        final hasMoreValues = <bool>[];
        var videosDone = false;
        var hasMoreDone = false;
        repository
            .watchView(const NewVideosViewSource())
            .listen(videos.add, onDone: () => videosDone = true);
        repository
            .watchHasMore(const NewVideosViewSource())
            .listen(hasMoreValues.add, onDone: () => hasMoreDone = true);
        await pumpEventQueue();
        expect(videos.single.single.id, equals('1'));
        expect(hasMoreValues, equals([true]));

        container.dispose();
        await pumpEventQueue();

        expect(videosDone, isTrue);
        expect(hasMoreDone, isTrue);
      },
    );

    // #6949. Opening playback during a dependency reload must receive the
    // previous list the grid still renders through `value`, even though
    // `asData` is null. Otherwise fullscreen stays on its loading placeholder.
    test(
      'global feed stream replays the previous list when the feed is '
      'reloading at subscribe time',
      () async {
        final feed = container.read(
          newVideosFeedProvider(PublicationFeed.latest).notifier,
        ) as _TestNewVideosFeed;
        await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );
        feed.emit([_video('1')], hasMore: true);

        // Block the rebuild, then bump a watched dependency. Riverpod does
        // `onLoading(AsyncLoading(), seamless: !ref.isReload)`
        // (riverpod/src/core/element.dart:51) and `isReload` is true exactly
        // when a watched dependency changed, so this lands on the
        // non-seamless form: an AsyncLoading that still carries the value.
        _pendingBuild = Completer<VideoFeedState>();
        addTearDown(() => _pendingBuild = null);
        container.read(_reloadTrigger.notifier).state++;

        // Sanity: this is a reload that
        // still carries the value the grid is rendering.
        final reloading = container.read(
          newVideosFeedProvider(PublicationFeed.latest),
        );
        expect(reloading.isLoading, isTrue);
        expect(reloading.asData, isNull);
        expect(reloading.value?.videos.single.id, '1');

        await expectLater(
          repository.watchView(const NewVideosViewSource()),
          emits(isA<List<VideoEvent>>().having((l) => l.single.id, 'id', '1')),
        );
      },
    );

    for (final publicationFeed in PublicationFeed.values) {
      test('playback keeps receiving ${publicationFeed.name} pages after '
          'the launching route pauses', () async {
        final source = publicationFeed == PublicationFeed.newCreators
            ? const NewCreatorsViewSource()
            : const NewVideosViewSource();
        final owner = container.listen(feedRepositoryProvider, (_, _) {});
        final feed = container.read(
          newVideosFeedProvider(publicationFeed).notifier,
        ) as _TestNewVideosFeed;
        await container.read(newVideosFeedProvider(publicationFeed).future);
        feed.emit([_video('1')], hasMore: true);

        final videos = <List<VideoEvent>>[];
        final hasMore = <bool>[];
        final videoSubscription = repository
            .watchView(source)
            .listen(videos.add);
        final moreSubscription = repository
            .watchHasMore(source)
            .listen(hasMore.add);
        addTearDown(videoSubscription.cancel);
        addTearDown(moreSubscription.cancel);
        await pumpEventQueue();
        expect(videos.last.map((v) => v.id), ['1']);

        owner.pause();
        feed.emit([_video('1'), _video('2')], hasMore: false);
        await pumpEventQueue();

        expect(videos.last.map((v) => v.id), ['1', '2']);
        expect(hasMore.last, isFalse);
      });
    }

    test('keeps the feed active until both playback streams detach', () async {
      var feedActive = false;
      container.dispose();
      container = ProviderContainer(
        overrides: [
          newCreatorsVisibleFeedProvider.overrideWith((ref) {
            feedActive = true;
            ref.onCancel(() => feedActive = false);
            ref.onResume(() => feedActive = true);
            return const AsyncData(
              VideoFeedState(videos: [], hasMoreContent: true),
            );
          }),
        ],
      );
      repository = container.read(feedRepositoryProvider);
      const source = NewCreatorsViewSource();
      final videos = repository.watchView(source).listen((_) {});
      final hasMore = repository.watchHasMore(source).listen((_) {});
      await pumpEventQueue();
      expect(feedActive, isTrue);

      await videos.cancel();
      expect(feedActive, isTrue);
      await hasMore.cancel();
      await pumpEventQueue();
      expect(feedActive, isFalse);
    });

    test('reopening playback starts with the current page', () async {
      const source = NewVideosViewSource();
      final feed = container.read(
        newVideosFeedProvider(PublicationFeed.latest).notifier,
      ) as _TestNewVideosFeed;
      await container.read(
        newVideosFeedProvider(PublicationFeed.latest).future,
      );
      feed.emit([_video('1')], hasMore: true);
      final first = await repository.watchView(source).first;
      expect(first.map((v) => v.id), ['1']);
      await pumpEventQueue();
      feed.emit([_video('1'), _video('2')], hasMore: false);

      final reopened = await repository.watchView(source).first;
      expect(reopened.map((v) => v.id), ['1', '2']);
    });

    test('throws for scoped sources that are not globally resolvable', () {
      expect(
        () => repository.watchView(const ProfileViewSource('x')),
        throwsUnsupportedError,
      );
      expect(
        () => repository.watchView(const SearchViewSource('cats')),
        throwsUnsupportedError,
      );
      expect(
        () => repository.watchView(const CategoryViewSource('animals')),
        throwsUnsupportedError,
      );
    });
  });
}
