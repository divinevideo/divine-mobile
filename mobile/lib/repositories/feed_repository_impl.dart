// ABOUTME: Riverpod-backed FeedRepository delegating to existing feed providers.
// ABOUTME: Resolves global feeds (For You/Popular/Classics/New) + static sources.

import 'dart:async';

import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/providers/classic_vines_provider.dart';
import 'package:openvine/providers/for_you_provider.dart';
import 'package:openvine/providers/new_videos_feed_provider.dart';
import 'package:openvine/providers/popular_videos_feed_provider.dart';
import 'package:openvine/providers/route_feed_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/state/video_feed_state.dart';

/// Identifies one of the global, keepAlive Riverpod feed providers that
/// [RiverpodFeedRepository] can resolve directly.
enum _GlobalFeed { forYou, popular, classicVines, newVideos, newCreators }

/// A [FeedRepository] that delegates to the app's existing feed providers and
/// blocs instead of re-implementing pagination.
///
/// It owns the variants that are globally resolvable from a keepAlive [Ref]:
///
/// * the global feeds ([ForYouViewSource], [PopularViewSource],
///   [ClassicVinesViewSource], [NewVideosViewSource],
///   [NewCreatorsViewSource]) — delegated to their
///   keepAlive feed providers, which already apply the block / platform
///   boundary filter in `build()`;
/// * the aggregated Explore feed ([ExploreViewSource]) — backed reactively by
///   `exploreTabVideosProvider`;
/// * static sources ([SingleVideoViewSource], [VideoListViewSource]) —
///   delegated to a [StaticFeedRepository].
///
/// Scoped, per-widget sources (hashtag, profile, and liked / reposts / saved /
/// collabs sub-feeds, search, category, ...) are owned by their existing blocs.
/// Those surfaces wrap their bloc's stream in a [StreamFeedRepository] at the
/// call site rather than routing through this global repository, because the
/// underlying blocs are constructed per-widget with per-call dependencies and
/// are not reachable from a global [Ref]. Calling [watchView] with one of
/// those sources throws [UnsupportedError]. See issue #3383.
class RiverpodFeedRepository implements FeedRepository {
  RiverpodFeedRepository(this._ref);

  final Ref _ref;

  late final StaticFeedRepository _static = StaticFeedRepository(
    // Static snapshots bypass each feed provider's `build()` filter, so apply
    // the platform boundary here. Block / mute is enforced downstream by the
    // FullscreenFeedBloc's VideoHideFilter + the removedVideoIds bus.
    filter: (videos) =>
        videos.where((v) => v.isSupportedOnCurrentPlatform).toList(),
  );

  _GlobalFeed? _globalFeedFor(ViewSource source) => switch (source) {
    ForYouViewSource() => _GlobalFeed.forYou,
    PopularViewSource() => _GlobalFeed.popular,
    ClassicVinesViewSource() => _GlobalFeed.classicVines,
    NewVideosViewSource() => _GlobalFeed.newVideos,
    NewCreatorsViewSource() => _GlobalFeed.newCreators,
    _ => null,
  };

  bool _isStatic(ViewSource source) =>
      source is SingleVideoViewSource || source is VideoListViewSource;

  /// Applies the standard feed boundary filter (platform support + shared
  /// VideoEventService policy)
  /// used by every feed surface.
  List<VideoEvent> _applyBoundaryFilter(List<VideoEvent> videos) {
    final videoEventService = _ref.read(videoEventServiceProvider);
    return videoEventService.filterVideoList(
      videos.where((v) => v.isSupportedOnCurrentPlatform).toList(),
    );
  }

  /// Live stream of the aggregated Explore tab feed.
  ///
  /// Backed by [exploreTabVideosProvider] (a `StateProvider`) so the open
  /// fullscreen route reflects later Explore updates without a widget-owned
  /// `StreamController`.
  Stream<List<VideoEvent>> _watchExplore() {
    final controller = StreamController<List<VideoEvent>>();
    final subscription = _ref.listen<List<VideoEvent>?>(
      exploreTabVideosProvider,
      (_, next) {
        if (controller.isClosed) return;
        controller.add(_applyBoundaryFilter(next ?? const []));
      },
      fireImmediately: true,
    );
    controller.onCancel = () {
      subscription.close();
      return controller.close();
    };
    return controller.stream;
  }

  /// Dart stream consumers are invisible to Riverpod's listener graph. Use a
  /// container subscription for each playback listener so derived feeds keep
  /// publishing pages while the launching route (and this provider) is paused.
  /// Every subscription starts with the current provider state and releases
  /// its provider listener on cancellation.
  Stream<VideoFeedState> _watchGlobalFeed(_GlobalFeed feed) => Stream.multi((
    controller,
  ) {
    void onState(AsyncValue<VideoFeedState> next) {
      // A dependency reload may carry the previous value, which is still what
      // the grid renders. Preserve it while the replacement page loads.
      final feedState = next.value;
      if (feedState != null) {
        controller.add(feedState);
      } else if (feed == _GlobalFeed.newCreators && next.isLoading) {
        controller.add(const VideoFeedState(videos: [], hasMoreContent: false));
      }
    }

    final subscription = switch (feed) {
      _GlobalFeed.forYou => _ref.container.listen(
        forYouFeedProvider,
        (_, next) => onState(next),
        fireImmediately: true,
      ),
      _GlobalFeed.popular => _ref.container.listen(
        popularVideosFeedProvider,
        (_, next) => onState(next),
        fireImmediately: true,
      ),
      _GlobalFeed.classicVines => _ref.container.listen(
        visibleClassicVinesFeedProvider,
        (_, next) => onState(next),
        fireImmediately: true,
      ),
      _GlobalFeed.newVideos => _ref.container.listen(
        newVideosFeedProvider(PublicationFeed.latest),
        (_, next) => onState(next),
        fireImmediately: true,
      ),
      _GlobalFeed.newCreators => _ref.container.listen(
        newCreatorsVisibleFeedProvider,
        (_, next) => onState(next),
        fireImmediately: true,
      ),
    };
    final removeDisposeListener = _ref.onDispose(controller.close);
    controller.onCancel = () {
      subscription.close();
      removeDisposeListener();
    };
  });

  Future<void> _loadMoreFor(_GlobalFeed feed) => switch (feed) {
    _GlobalFeed.forYou => _ref.read(forYouFeedProvider.notifier).loadMore(),
    _GlobalFeed.popular =>
      _ref.read(popularVideosFeedProvider.notifier).loadMore(),
    _GlobalFeed.classicVines =>
      _ref.read(classicVinesFeedProvider.notifier).loadMore(),
    _GlobalFeed.newVideos =>
      _ref
          .read(newVideosFeedProvider(PublicationFeed.latest).notifier)
          .loadMore(),
    _GlobalFeed.newCreators =>
      _ref
          .read(newVideosFeedProvider(PublicationFeed.newCreators).notifier)
          .loadMore(),
  };

  @override
  Stream<List<VideoEvent>> watchView(ViewSource source) {
    if (_isStatic(source)) return _static.watchView(source);
    if (source is ExploreViewSource) return _watchExplore();
    final feed = _globalFeedFor(source);
    if (feed != null) {
      return _watchGlobalFeed(feed).map(
        (state) => List<VideoEvent>.unmodifiable(state.videos),
      );
    }
    throw UnsupportedError(
      'RiverpodFeedRepository cannot resolve $source globally; scoped sources '
      'must be wrapped in a StreamFeedRepository at the call site.',
    );
  }

  @override
  Future<void> loadMore(ViewSource source) {
    if (_isStatic(source)) return _static.loadMore(source);
    if (source is ExploreViewSource) {
      return Future<void>.value();
    }
    final feed = _globalFeedFor(source);
    if (feed != null) return _loadMoreFor(feed);
    throw UnsupportedError(
      'RiverpodFeedRepository cannot resolve $source globally; scoped sources '
      'must be wrapped in a StreamFeedRepository at the call site.',
    );
  }

  @override
  Stream<bool> watchHasMore(ViewSource source) {
    if (_isStatic(source)) return _static.watchHasMore(source);
    if (source is ExploreViewSource) {
      return Stream<bool>.value(false);
    }
    final feed = _globalFeedFor(source);
    if (feed != null) {
      return _watchGlobalFeed(feed).map((state) => state.hasMoreContent);
    }
    throw UnsupportedError(
      'RiverpodFeedRepository cannot resolve $source globally; scoped sources '
      'must be wrapped in a StreamFeedRepository at the call site.',
    );
  }
}
