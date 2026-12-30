// ABOUTME: Popular Videos feed provider showing age-decayed popular videos.
// ABOUTME: Uses VideosRepository's v2 Popular path for Explore pagination.

import 'package:flutter_riverpod/legacy.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/providers/feed_refresh_helpers.dart';
import 'package:openvine/providers/feed_viewer_preference_hints.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/state/video_feed_state.dart';
import 'package:openvine/utils/video_nostr_enrichment.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'popular_videos_feed_provider.g.dart';

/// Selected source for the Popular tab's v2 feed.
final popularVideosVariantProvider = StateProvider<PopularVideosVariant>(
  (ref) => PopularVideosVariant.native,
);

/// The Popular variant represented by the currently rendered feed data.
///
/// Riverpod can retain the previous AsyncValue while a dependency-triggered
/// rebuild is loading. The Popular tab uses this marker to avoid presenting a
/// stale Native page as Classic (or vice versa) during variant switches.
final popularVideosLoadedVariantProvider = StateProvider<PopularVideosVariant?>(
  (ref) => null,
);

/// Popular Videos feed provider - shows trending videos by recent engagement.
///
/// Delegates video fetching to [VideosRepository.getPopularVideos] with the
/// selected native/classic variant.
///
/// Rebuilds when:
/// - Pull to refresh
/// - appReady gate becomes true
/// - Content filter preferences change
@Riverpod(keepAlive: true)
class PopularVideosFeed extends _$PopularVideosFeed {
  // Only requests from the current build or refresh may publish rows,
  // update pagination or mark a variant as loaded.
  int _generation = 0;
  String? _nextCursor;
  PopularVideosVariant? _pendingLoadedVariant;
  void Function()? _removeLoadedVariantListener;
  final _enrichmentAttemptTracker = NostrTagEnrichmentAttemptTracker();

  @override
  Future<VideoFeedState> build() async {
    _generation++;
    _pendingLoadedVariant = null;
    _listenForLoadedVariantState();
    ref.listen(popularVideosVariantProvider, (previous, next) {
      if (previous == next) return;
      _pendingLoadedVariant = null;
      ref.read(popularVideosLoadedVariantProvider.notifier).state = null;
    });

    // Watch content filter version — rebuilds when preferences change.
    ref.watch(contentFilterVersionProvider);
    ref.watch(divineHostFilterVersionProvider);
    ref.watch(videoProvenanceFilterVersionProvider);
    ref.watch(languagePreferenceVersionProvider);

    // Watch blocklist version — rebuilds when block/unblock actions occur.
    ref.watch(blocklistVersionProvider);

    // Watch the user-selected native/classic split.
    final variant = ref.watch(popularVideosVariantProvider);
    _nextCursor = null;

    // Watch appReady gate
    final isAppReady = ref.watch(appReadyProvider);

    Log.info(
      'PopularVideosFeed: Building (appReady: $isAppReady, variant: ${variant.name})',
      name: 'PopularVideosFeedProvider',
      category: LogCategory.video,
    );

    if (!isAppReady) {
      // Preserve existing data during background — don't wipe the feed
      if (state.hasValue && state.value != null) {
        final existing = state.value!;
        if (existing.videos.isNotEmpty) {
          final window = _filterVideos(existing.videos, variant);
          return existing.copyWith(
            videos: window.videos,
            hiddenReasons: window.reasons,
          );
        }
      }
      return const VideoFeedState(videos: [], hasMoreContent: true);
    }

    final generation = _generation;
    try {
      final page = await _fetchFirstPageForBuild(variant);

      if (!ref.mounted || generation != _generation) {
        return const VideoFeedState(videos: [], hasMoreContent: true);
      }

      return _firstPageState(variant, page);
    } catch (e) {
      Log.error(
        'PopularVideosFeed: Error loading videos: $e',
        name: 'PopularVideosFeedProvider',
        category: LogCategory.video,
      );
      if (!ref.mounted || generation != _generation) {
        return const VideoFeedState(videos: [], hasMoreContent: true);
      }
      _markLoadedWhenPublished(variant);
      return VideoFeedState(
        videos: const [],
        hasMoreContent: false,
        error: e.toString(),
      );
    }
  }

  VideoFeedState _firstPageState(
    PopularVideosVariant variant,
    PopularVideosPage page, {
    bool refresh = false,
  }) {
    final window = page.videos.isEmpty
        ? null
        : _filterVideos(page.videos, variant);
    // Only replacing the window invalidates a pending continuation. A failed
    // refresh still needs that page, whether it arrived before or after it.
    if (refresh) _generation++;
    _applyPage(page);
    _markLoadedWhenPublished(variant);
    if (window == null) {
      Log.warning(
        'PopularVideosFeed: No videos returned',
        name: 'PopularVideosFeedProvider',
        category: LogCategory.video,
      );
      return VideoFeedState(
        videos: const [],
        hiddenReasons: page.hiddenReasons,
        hasMoreContent: false,
      );
    }
    final visible = window.videos;
    Log.info(
      'PopularVideosFeed: Got ${visible.length} trending videos',
      name: 'PopularVideosFeedProvider',
      category: LogCategory.video,
    );
    _scheduleEnrichment(visible);
    return VideoFeedState(
      videos: visible,
      hiddenReasons: window.reasons,
      hasMoreContent: _pageHasMoreContent(page),
      lastUpdated: DateTime.now(),
    );
  }

  Future<PopularVideosPage> _fetchFirstPage(
    PopularVideosVariant variant, {
    required bool skipCache,
  }) async {
    final videosRepository = ref.read(videosRepositoryProvider);
    final hints = await readFeedViewerPreferenceHints(ref.read);
    return videosRepository.getPopularVideosPage(
      limit: AppConstants.paginationBatchSize,
      variant: variant,
      skipCache: skipCache,
      preferredLanguages: hints.preferredLanguages,
      viewerCountry: hints.viewerCountry,
    );
  }

  /// A rebuild discards the refresh it interrupts, so it asks the server
  /// itself, and falls back to the cached page if that fails.
  Future<PopularVideosPage> _fetchFirstPageForBuild(
    PopularVideosVariant variant,
  ) async {
    final interruptedRefresh =
        (state.value?.isRefreshing ?? false) &&
        ref.read(popularVideosLoadedVariantProvider) == variant;
    if (interruptedRefresh) {
      try {
        return await _fetchFirstPage(variant, skipCache: true);
      } on FunnelcakeException catch (e) {
        Log.warning(
          'PopularVideosFeed: Error refreshing during rebuild: $e',
          name: 'PopularVideosFeedProvider',
          category: LogCategory.video,
        );
      }
    }
    return _fetchFirstPage(variant, skipCache: false);
  }

  /// Warms the repository-backed first page for [variant] without changing the
  /// visible feed when another variant is selected.
  Future<void> preloadVariant(PopularVideosVariant variant) async {
    try {
      await _fetchFirstPage(variant, skipCache: false);
    } catch (e) {
      Log.warning(
        'PopularVideosFeed: Failed to preload ${variant.name} variant: $e',
        name: 'PopularVideosFeedProvider',
        category: LogCategory.video,
      );
    }
  }

  /// Load more videos for pagination.
  Future<void> loadMore() async {
    final generation = _generation;
    await future;
    if (!ref.mounted || generation != _generation) return;
    // Another caller that awaited the same future may have resumed first and
    // started loading.
    final currentState = state.value;
    if (currentState == null ||
        currentState.isLoadingMore ||
        currentState.isRefreshing ||
        !currentState.hasMoreContent) {
      return;
    }

    state = AsyncData(currentState.copyWith(isLoadingMore: true));

    try {
      final variant = ref.read(popularVideosVariantProvider);
      final hints = await readFeedViewerPreferenceHints(ref.read);
      if (!ref.mounted || generation != _generation) return;
      final newVideos = await ref
          .read(videosRepositoryProvider)
          .getPopularVideosPage(
            limit: AppConstants.paginationBatchSize,
            cursor: _nextCursor,
            variant: variant,
            preferredLanguages: hints.preferredLanguages,
            viewerCountry: hints.viewerCountry,
          );

      if (!ref.mounted || generation != _generation) return;

      final active = state.requireValue;
      if (newVideos.videos.isEmpty) {
        state = AsyncData(
          active.copyWith(hasMoreContent: false, isLoadingMore: false),
        );
        return;
      }

      _applyPage(newVideos);

      // Deduplicate against existing videos by addressable identity.
      final dedupedNew = dedupeByFeedKey(
        newVideos.videos,
        alreadySeen: active.videos.map((v) => v.feedDedupKey),
      );

      final filteredNew = _filterVideos(dedupedNew, variant).videos;

      if (filteredNew.isEmpty) {
        state = AsyncData(
          active.copyWith(
            hasMoreContent: _pageHasMoreContent(newVideos),
            isLoadingMore: false,
          ),
        );
        return;
      }
      final allVideos = [...active.videos, ...filteredNew];

      Log.info(
        'PopularVideosFeed: Loaded ${filteredNew.length} more videos '
        '(total: ${allVideos.length})',
        name: 'PopularVideosFeedProvider',
        category: LogCategory.video,
      );

      state = AsyncData(
        active.copyWith(
          videos: allVideos,
          isLoadingMore: false,
          error: null,
          hasMoreContent: _pageHasMoreContent(newVideos),
          lastUpdated: DateTime.now(),
        ),
      );

      _scheduleEnrichment(filteredNew);
    } catch (e) {
      Log.error(
        'PopularVideosFeed: Error loading more: $e',
        name: 'PopularVideosFeedProvider',
        category: LogCategory.video,
      );

      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(
        state.requireValue.copyWith(isLoadingMore: false, error: e.toString()),
      );
    }
  }

  /// Refresh the feed while preserving visible videos during revalidation.
  ///
  /// Does nothing while the feed is loading or already refreshing.
  Future<void> refresh() async {
    final current = state.asData?.value;
    if (current == null || state.isLoading || current.isRefreshing) return;
    final generation = _generation;
    final variant = ref.read(popularVideosVariantProvider);
    state = AsyncData(current.copyWith(isRefreshing: true, error: null));
    try {
      final page = await _fetchFirstPage(variant, skipCache: true);
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(_firstPageState(variant, page, refresh: true));
    } catch (error) {
      Log.error(
        'PopularVideosFeed: Error refreshing videos: $error',
        name: 'PopularVideosFeedProvider',
        category: LogCategory.video,
      );
      if (!ref.mounted || generation != _generation) return;
      // A continuation may already have added rows while refresh was pending.
      // Keep its latest state and cursor together.
      state = AsyncData(
        state.requireValue.copyWith(
          isRefreshing: false,
          error: error.toString(),
        ),
      );
    }
  }

  /// Keeps the videos this platform plays, this variant lists and the viewer
  /// may see.
  ({List<VideoEvent> videos, Set<FeedHiddenReason> reasons}) _filterVideos(
    List<VideoEvent> videos,
    PopularVideosVariant variant,
  ) => filterFeedWindow(
    ref.read(videosRepositoryProvider),
    variant == PopularVideosVariant.native
        ? videos.where((v) => !v.isOriginalVine).toList()
        : videos,
  );

  void _applyPage(PopularVideosPage page) {
    _nextCursor = page.nextCursor;
  }

  bool _pageHasMoreContent(PopularVideosPage page) {
    return page.hasMore;
  }

  void _listenForLoadedVariantState() {
    if (_removeLoadedVariantListener != null) return;
    _removeLoadedVariantListener = listenSelf((_, next) {
      if (!next.hasValue) return;
      final variant = _pendingLoadedVariant;
      if (variant == null) return;
      _pendingLoadedVariant = null;
      _markLoadedIfActive(variant);
    });
    ref.onDispose(() {
      _removeLoadedVariantListener?.call();
      _removeLoadedVariantListener = null;
    });
  }

  void _markLoadedWhenPublished(PopularVideosVariant variant) {
    _pendingLoadedVariant = variant;
  }

  void _markLoadedIfActive(PopularVideosVariant variant) {
    if (!ref.mounted) return;
    if (ref.read(popularVideosVariantProvider) != variant) return;
    ref.read(popularVideosLoadedVariantProvider.notifier).state = variant;
  }

  void _scheduleEnrichment(List<VideoEvent> videos) {
    if (videos.isEmpty) return;

    final generation = _generation;
    enrichVideosInBackground(
      videos,
      nostrService: ref.read(nostrServiceProvider),
      callerName: 'PopularVideosFeedProvider',
      attemptTracker: _enrichmentAttemptTracker,
      onEnriched: (enrichedVideos) {
        if (!ref.mounted || generation != _generation || !state.hasValue) {
          return;
        }

        final currentState = state.value;
        if (currentState == null || currentState.videos.isEmpty) return;

        final mergedVideos = mergeEnrichedVideos(
          existing: currentState.videos,
          enriched: enrichedVideos,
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
          'PopularVideosFeed: Applied background Nostr enrichment to ${enrichedVideos.length} videos',
          name: 'PopularVideosFeedProvider',
          category: LogCategory.video,
        );
      },
    );
  }
}
