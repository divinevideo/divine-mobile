// ABOUTME: Explore Latest and New feeds, both ordered by original publication
// ABOUTME: time; New keeps only videos from creators who debuted recently.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/feed_refresh_helpers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/state/video_feed_state.dart';
import 'package:openvine/utils/video_nostr_enrichment.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'new_videos_feed_provider.g.dart';

/// The two Explore feeds ordered by original publication time.
enum PublicationFeed {
  /// Every public video, newest first. The Explore Latest tab and the home
  /// feed's latest mode.
  latest,

  /// Only videos from creators whose first video on Divine is at most 30
  /// days old, three per creator. The Explore New tab. API only.
  newCreators,
}

/// New Diviners suspends both grid and playback while a different API loads.
final Provider<AsyncValue<VideoFeedState>> newCreatorsVisibleFeedProvider =
    Provider.autoDispose<AsyncValue<VideoFeedState>>((ref) {
      final state = ref.watch(
        newVideosFeedProvider(PublicationFeed.newCreators),
      );
      final apiBaseUrl = ref.watch(
        currentEnvironmentProvider.select((config) => config.apiBaseUrl),
      );
      final source = state.value?.sourceApiBaseUrl;
      return source != null && source != apiBaseUrl
          ? const AsyncLoading()
          : state;
    });

/// Publication-ordered feed provider - shows newest videos first.
///
/// [PublicationFeed.latest] delegates to [VideosRepository.getNewVideos], so
/// the Explore Latest tab does not share the popular/trending source.
/// [PublicationFeed.newCreators] delegates to
/// [VideosRepository.getNewCreatorVideos], which has no relay fallback.
@Riverpod(keepAlive: true)
class NewVideosFeed extends _$NewVideosFeed {
  int? _nextCursor;
  String? _paginationCursor;
  int _paginationGeneration = 0;
  VideosRepository? _feedRepository;
  String? _sourceApiBaseUrl;
  final _enrichmentAttemptTracker = NostrTagEnrichmentAttemptTracker();

  VideosRepository get _videosRepository =>
      _feedRepository ?? ref.read(videosRepositoryProvider);

  @override
  Future<VideoFeedState> build(PublicationFeed feed) async {
    _nextCursor = null;
    _paginationCursor = null;
    _feedRepository = null;
    _sourceApiBaseUrl = feed == PublicationFeed.newCreators
        ? ref.watch(
            currentEnvironmentProvider.select((config) => config.apiBaseUrl),
          )
        : null;
    ref.onDispose(() => _paginationGeneration++);

    ref.watch(contentFilterVersionProvider);
    ref.watch(divineHostFilterVersionProvider);
    ref.watch(blocklistVersionProvider);

    final isAppReady = ref.watch(appReadyProvider);

    Log.info(
      'NewVideosFeed(${feed.name}): Building (appReady: $isAppReady)',
      name: 'NewVideosFeedProvider',
      category: LogCategory.video,
    );

    if (!isAppReady) {
      if (feed == PublicationFeed.latest &&
          state.hasValue &&
          state.value != null) {
        final existing = state.value!;
        if (existing.videos.isNotEmpty) {
          final window = filterFeedWindow(_videosRepository, existing.videos);
          return existing.copyWith(
            videos: window.videos,
            hiddenReasons: window.reasons,
          );
        }
      }
      return VideoFeedState(
        videos: const [],
        hasMoreContent: true,
        sourceApiBaseUrl: _sourceApiBaseUrl,
      );
    }

    // Pagination cursors belong to the repository that issued them (including
    // relay fallback window tokens). Replacing the repository starts a fresh
    // window for both Latest and New Diviners.
    _feedRepository = ref.watch(videosRepositoryProvider);
    return _loadFirstPage();
  }

  Future<VideoFeedState> _loadFirstPage({bool isRefresh = false}) async {
    final generation = _paginationGeneration;
    final sourceApiBaseUrl = _sourceApiBaseUrl;
    try {
      final videosRepository = _videosRepository;
      final page = switch (feed) {
        PublicationFeed.latest => await videosRepository.getNewVideos(
          limit: AppConstants.paginationBatchSize,
          skipCache: isRefresh,
        ),
        PublicationFeed.newCreators =>
          await videosRepository.getNewCreatorVideos(
            limit: AppConstants.paginationBatchSize,
          ),
      };
      final videos = page.videos;

      if (!ref.mounted || generation != _paginationGeneration) {
        return const VideoFeedState(videos: [], hasMoreContent: true);
      }

      _nextCursor = getOldestTimestamp(videos);
      _paginationCursor = page.paginationCursor;

      if (videos.isEmpty) {
        Log.warning(
          'NewVideosFeed: No videos returned',
          name: 'NewVideosFeedProvider',
          category: LogCategory.video,
        );
        return VideoFeedState(
          videos: const [],
          hiddenReasons: page.hiddenReasons,
          hasMoreContent: page.hasMore ?? false,
          sourceApiBaseUrl: sourceApiBaseUrl,
        );
      }

      final window = filterFeedWindow(_videosRepository, videos);
      final filteredVideos = _limitPerCreator(window.videos);
      _scheduleEnrichment(filteredVideos);

      Log.info(
        'NewVideosFeed: Got ${filteredVideos.length} newest videos',
        name: 'NewVideosFeedProvider',
        category: LogCategory.video,
      );

      return VideoFeedState(
        videos: filteredVideos,
        hiddenReasons: window.reasons,
        // The repository reports this: the cached first page can be shorter
        // than this feed's page size when the home feed warmed it with a
        // smaller one, and it still has more behind it.
        hasMoreContent: page.hasMore ?? false,
        lastUpdated: DateTime.now(),
        sourceApiBaseUrl: sourceApiBaseUrl,
      );
    } catch (e) {
      Log.error(
        'NewVideosFeed: Error loading videos: $e',
        name: 'NewVideosFeedProvider',
        category: LogCategory.video,
      );
      if (isRefresh) rethrow;
      return VideoFeedState(
        videos: const [],
        hasMoreContent: false,
        error: e.toString(),
        sourceApiBaseUrl: sourceApiBaseUrl,
      );
    }
  }

  /// Load more videos for pagination.
  Future<void> loadMore() async {
    final paginationGeneration = _paginationGeneration;
    await future;

    if (!ref.mounted || paginationGeneration != _paginationGeneration) return;
    final currentState = state.value;
    if (currentState == null ||
        currentState.isLoadingMore ||
        currentState.isRefreshing) {
      return;
    }
    if (!currentState.hasMoreContent) return;

    // New pages only by the server's cursor. Without one, asking again would
    // return the first page.
    final paginationCursor = _paginationCursor;
    if (feed == PublicationFeed.newCreators && paginationCursor == null) {
      state = AsyncData(currentState.copyWith(hasMoreContent: false));
      return;
    }

    state = AsyncData(currentState.copyWith(isLoadingMore: true));
    Log.info(
      'NewVideosFeed: Loading more',
      name: 'NewVideosFeedProvider',
      category: LogCategory.video,
    );

    final reasons = {...currentState.hiddenReasons};
    var activeVideos = currentState.videos;
    var pagesWithNothingNew = 0;
    // A cursor cycle can span several duplicate-only pages.
    final requestedCursors = {paginationCursor};
    try {
      final videosRepository = _videosRepository;
      while (true) {
        final requestedUntil = _nextCursor;
        final requestedCursor = _paginationCursor;
        final page = switch (feed) {
          PublicationFeed.latest => await videosRepository.getNewVideos(
            limit: AppConstants.paginationBatchSize,
            until: requestedCursor == null ? requestedUntil : null,
            cursor: requestedCursor,
          ),
          PublicationFeed.newCreators =>
            await videosRepository.getNewCreatorVideos(
              limit: AppConstants.paginationBatchSize,
              cursor: requestedCursor,
            ),
        };

        if (!ref.mounted) return;
        // Background enrichment may have updated the rows during the request.
        // The read also starts a pending reload, which the next check then sees.
        activeVideos = state.value?.videos ?? activeVideos;
        // Refresh owns the new window and its cursors once it commits.
        if (paginationGeneration != _paginationGeneration) return;
        _nextCursor = getOldestTimestamp(page.videos);
        _paginationCursor = page.paginationCursor;
        // New Diviners pages only by the server's cursor: without one, the
        // next request would return its first page again.
        final progressed = _paginationCursor != null
            ? requestedCursors.add(_paginationCursor)
            : feed == PublicationFeed.latest &&
                  _nextCursor != null &&
                  (requestedUntil == null || _nextCursor! < requestedUntil);
        final hasMore = page.hasMore ?? false;
        final window = filterFeedWindow(
          _videosRepository,
          page.videos,
          previous: page.hiddenReasons,
        );
        final filteredPage = window.videos;
        reasons.addAll(window.reasons);
        final incomingById = {
          for (final video in filteredPage) video.id.toLowerCase(): video,
        };
        final rejectedIncomingIds = {
          for (final video in page.videos)
            if (!incomingById.containsKey(video.id.toLowerCase()))
              video.id.toLowerCase(),
        };
        final updatedExisting = <VideoEvent>[
          for (final video in activeVideos)
            if (!page.removedKeys.contains(video.id.toLowerCase()) &&
                !page.removedKeys.contains(video.feedDedupKey) &&
                !rejectedIncomingIds.contains(video.id.toLowerCase()))
              incomingById[video.id.toLowerCase()] ?? video,
        ];
        final dedupedNew = dedupeByFeedKey(
          filteredPage,
          alreadySeen: updatedExisting.map((v) => v.feedDedupKey),
        );
        final allVideos = _limitPerCreator([
          ...updatedExisting,
          ...dedupedNew,
        ]);
        final filteredNew = allVideos.skip(updatedExisting.length).toList();
        activeVideos = allVideos;

        // A page with nothing new to show (capped, filtered or already
        // shown) must not strand the viewer at the end of the window. Commit
        // any removals or metadata updates before fetching the next page so
        // a competing failed refresh cannot restore a refused row. A run of
        // such pages ends the feed, as the repository's own walk does.
        if (filteredNew.isEmpty && hasMore && progressed) {
          if (++pagesWithNothingNew < maxSeenOnlyFeedPages) {
            state = AsyncData(
              currentState.copyWith(
                videos: allVideos,
                hiddenReasons: allVideos.isEmpty
                    ? Set.unmodifiable(reasons)
                    : const {},
                isLoadingMore: true,
              ),
            );
            continue;
          }
          Log.info(
            'NewVideosFeed: stopped after $maxSeenOnlyFeedPages pages with '
            'nothing new to show',
            name: 'NewVideosFeedProvider',
            category: LogCategory.video,
          );
        }

        state = AsyncData(
          currentState.copyWith(
            videos: allVideos,
            hiddenReasons: allVideos.isEmpty
                ? Set.unmodifiable(reasons)
                : const {},
            hasMoreContent: hasMore && filteredNew.isNotEmpty,
            isLoadingMore: false,
            error: null,
            lastUpdated: DateTime.now(),
          ),
        );
        _scheduleEnrichment(filteredNew);
        return;
      }
    } catch (e) {
      Log.error(
        'NewVideosFeed: Error loading more: $e',
        name: 'NewVideosFeedProvider',
        category: LogCategory.video,
      );

      if (!ref.mounted) return;
      activeVideos = state.value?.videos ?? activeVideos;
      if (paginationGeneration != _paginationGeneration) return;
      if (e is RelayPaginationStalledException && e.removedKeys.isNotEmpty) {
        activeVideos = [
          for (final video in activeVideos)
            if (!e.removedKeys.contains(video.id.toLowerCase()) &&
                !e.removedKeys.contains(video.feedDedupKey))
              video,
        ];
      }
      state = AsyncData(
        currentState.copyWith(
          videos: activeVideos,
          isLoadingMore: false,
          error: e.toString(),
        ),
      );
    }
  }

  /// Rebuild the feed and replace its pagination window on success.
  Future<void> refresh() async {
    if (state.isLoading) return;

    Log.info(
      'NewVideosFeed: Refreshing',
      name: 'NewVideosFeedProvider',
      category: LogCategory.video,
    );

    // Supersede pending pages, preserving the last good cursor on failure.
    final generation = ++_paginationGeneration;

    await staleWhileRevalidate(
      getCurrentState: () =>
          state.whenData((feed) => feed.copyWith(isLoadingMore: false)),
      isMounted: () => ref.mounted && generation == _paginationGeneration,
      setState: (s) => state = s,
      fetchFresh: () => _loadFirstPage(isRefresh: true),
    );
  }

  /// Latest keeps [newFeedVideosPerCreator] videos per creator. The server
  /// already caps New Diviners at three per creator.
  List<VideoEvent> _limitPerCreator(List<VideoEvent> videos) => switch (feed) {
    PublicationFeed.latest => filterNewFeedVideos(videos),
    PublicationFeed.newCreators => videos,
  };

  void _scheduleEnrichment(List<VideoEvent> videos) {
    if (videos.isEmpty) return;

    final generation = _paginationGeneration;
    final baselineById = {
      for (final video in videos) video.id.toLowerCase(): video,
    };
    enrichVideosInBackground(
      videos,
      nostrService: ref.read(nostrServiceProvider),
      callerName: 'NewVideosFeedProvider',
      attemptTracker: _enrichmentAttemptTracker,
      onEnriched: (enrichedVideos) {
        if (!ref.mounted ||
            generation != _paginationGeneration ||
            !state.hasValue) {
          return;
        }

        final currentState = state.value;
        if (currentState == null || currentState.videos.isEmpty) return;

        final currentById = {
          for (final video in currentState.videos)
            video.id.toLowerCase(): video,
        };
        final safeEnriched = [
          for (final enriched in enrichedVideos)
            if (currentById[enriched.id.toLowerCase()] case final current?
                when identical(
                  current,
                  baselineById[enriched.id.toLowerCase()],
                ))
              enriched,
        ];
        final mergedVideos = mergeEnrichedVideos(
          existing: currentState.videos,
          enriched: safeEnriched,
        );

        if (videoListsEqual(currentState.videos, mergedVideos)) {
          return;
        }

        state = AsyncData(
          currentState.copyWith(
            videos: mergedVideos,
            lastUpdated: DateTime.now(),
          ),
        );

        Log.info(
          'NewVideosFeed: Applied background Nostr enrichment to ${enrichedVideos.length} videos',
          name: 'NewVideosFeedProvider',
          category: LogCategory.video,
        );
      },
    );
  }
}
