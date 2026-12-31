// ABOUTME: Classics tab widget showing pre-2017 Vine archive videos
// ABOUTME: Uses REST API when available, falls back to Nostr videos with embedded loop stats

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/scroll_pagination_mixin.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/classic_vines_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/feed_repository_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/state/video_feed_state.dart';
import 'package:openvine/ui/adaptive_grid.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/ui/safe_sliver_masonry_grid.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/classic_viners_slider.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/feed_refresh_control.dart';
import 'package:openvine/widgets/filtered_feed_notice.dart';
import 'package:openvine/widgets/user_name.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:unified_logger/unified_logger.dart';

/// Tab widget displaying Classics archive videos (pre-2017).
///
/// Handles its own:
/// - The visible Explore window from [visibleClassicVinesFeedProvider]
/// - Loading/error/data states
/// - Empty state when REST API unavailable
class ClassicVinesTab extends ConsumerStatefulWidget {
  const ClassicVinesTab({super.key, this.feedTracker});

  /// Optional analytics override; defaults to the app's shared tracker.
  final FeedPerformanceTracker? feedTracker;

  @override
  ConsumerState<ClassicVinesTab> createState() => _ClassicVinesTabState();
}

class _ClassicVinesTabState extends ConsumerState<ClassicVinesTab> {
  late final FeedPerformanceTracker _feedTracker;
  DateTime? _feedLoadStartTime;
  FeedLoadHandle? _feedLoad;

  @override
  void initState() {
    super.initState();
    _feedTracker =
        widget.feedTracker ?? ref.read(feedPerformanceTrackerProvider);
  }

  @override
  Widget build(BuildContext context) {
    final classicVinesAsync = ref.watch(visibleClassicVinesFeedProvider);
    final isAvailableAsync = ref.watch(classicVinesAvailableProvider);
    final isAvailable = isAvailableAsync.value;

    Log.debug(
      '🎬 ClassicVinesTab: AsyncValue state - isLoading: ${classicVinesAsync.isLoading}, '
      'hasValue: ${classicVinesAsync.hasValue}, isAvailable: $isAvailable',
      name: 'ClassicVinesTab',
      category: LogCategory.video,
    );

    if (isAvailableAsync.isLoading && isAvailable == null) {
      return const _ClassicVinesLoadingState();
    }

    // If REST API not available, show unavailable state
    if (isAvailable != true) {
      return RefreshableFeedStateView(
        autoRefresh: true,
        onRefresh: _refreshClassics,
        child: const _ClassicVinesUnavailableState(),
      );
    }

    // Track feed loading start
    final isReplacingWindow = classicVinesAsync.value?.isInitialLoad ?? false;
    if ((classicVinesAsync.isLoading || isReplacingWindow) &&
        _feedLoadStartTime == null) {
      _feedLoadStartTime = DateTime.now();
      // A reload behind videos already on screen keeps nobody waiting.
      final showsVideos = classicVinesAsync.value?.videos.isNotEmpty ?? false;
      if (!showsVideos) _feedLoad = _feedTracker.startFeedLoad('classics');
    }

    // Start the independent ranking request while the first video page loads.
    final loadingContent = _ClassicVinesContent(
      videos: const [],
      isInitialLoad: true,
      onRefresh: _refreshClassics,
    );
    if (isReplacingWindow) return loadingContent;

    // Check hasValue FIRST before isLoading
    if (classicVinesAsync.hasValue && classicVinesAsync.value != null) {
      return _buildDataState(
        classicVinesAsync.value!,
        isLoading: classicVinesAsync.isLoading,
      );
    }

    if (classicVinesAsync.hasError) {
      _trackLoadFailure(classicVinesAsync.error);
      return RefreshableFeedStateView(
        onRefresh: _refreshClassics,
        child: _ClassicVinesErrorState(
          error: classicVinesAsync.error.toString(),
        ),
      );
    }

    return loadingContent;
  }

  /// Reports a failed load. Only the app log gets the raw error, which can
  /// name the request URL.
  void _trackLoadFailure(Object? error) {
    Log.error(
      '❌ ClassicVinesTab: Load failed - $error',
      name: 'ClassicVinesTab',
      category: LogCategory.video,
    );
    _feedTracker.trackFeedError(
      'classics',
      errorType: 'load_failed',
      errorMessage: 'First page failed to load',
    );
    _abandonLoad();
  }

  void _abandonLoad() {
    final feedLoad = _feedLoad;
    if (feedLoad != null) _feedTracker.abandonFeedLoad(feedLoad);
    _feedLoad = null;
    _feedLoadStartTime = null;
  }

  Widget _buildDataState(
    VideoFeedState feedState, {
    required bool isLoading,
  }) {
    final videos = feedState.videos;

    Log.info(
      '✅ ClassicVinesTab: Data state - ${videos.length} videos',
      name: 'ClassicVinesTab',
      category: LogCategory.video,
    );

    // While loading, this is still the page from before.
    final loadEnded = _feedLoadStartTime != null && !isLoading;
    if (loadEnded && videos.isEmpty && feedState.error != null) {
      // A failed first page arrives as data carrying the error.
      _trackLoadFailure(feedState.error);
    } else if (loadEnded && videos.isEmpty && feedState.lastUpdated == null) {
      // A finished load has a time. This one was cut short: the app went
      // inactive, or a refresh replaced it.
      _abandonLoad();
    } else if (loadEnded) {
      // Track feed loaded with videos
      final feedLoad = _feedLoad;
      if (feedLoad != null) {
        _feedTracker.markFirstVideosReceived(feedLoad, videos.length);
        if (videos.isNotEmpty) {
          _feedTracker.markFirstVisibleContent(
            feedLoad,
            videos.length,
            servedFromCache: false,
          );
        }
        _feedTracker.markFeedDisplayed(feedLoad, videos.length);
      }
      if (videos.isEmpty) _feedTracker.trackEmptyFeed('classics');
      _feedLoad = null;
      _feedLoadStartTime = null;
    }

    if (videos.isEmpty) {
      if (feedState.hiddenReasons.isNotEmpty && feedState.error == null) {
        return RefreshableFeedStateView(
          onRefresh: _refreshClassics,
          child: FilteredFeedNotice(
            reasons: feedState.hiddenReasons,
            isLoading: feedState.isLoadingMore || feedState.isRefreshing,
            onRetry: _refreshClassics,
          ),
        );
      }
      return RefreshableFeedStateView(
        autoRefresh: true,
        onRefresh: _refreshClassics,
        child: const _ClassicVinesEmptyState(),
      );
    }

    return _ClassicVinesContent(
      videos: videos,
      isLoadingMore: feedState.isLoadingMore,
      hasMoreContent: feedState.hasMoreContent,
      onRefresh: _refreshClassics,
    );
  }

  Future<void> _refreshClassics() async {
    if (ref.read(classicVinesAvailableProvider).value != true) {
      ref.read(funnelcakeAvailableProvider.notifier).refresh();
      await ref.read(classicVinesAvailableProvider.future);
      // The user can leave the tab while the availability check is in flight.
      if (!mounted) return;
    }
    ref.invalidate(rankedClassicVinersProvider);
    await ref.read(classicVinesFeedProvider.notifier).refresh();
  }

  @override
  void dispose() {
    final feedLoad = _feedLoad;
    if (feedLoad != null) _feedTracker.abandonFeedLoad(feedLoad);
    super.dispose();
  }
}

/// Content widget displaying classic Viners slider and video grid.
///
/// Uses a simple vertical layout (no scroll-to-hide) to ensure pull-to-refresh
/// works reliably. The slider scrolls away naturally as user scrolls the grid.
/// Supports infinite scroll pagination via scroll detection.
class _ClassicVinesContent extends ConsumerStatefulWidget {
  const _ClassicVinesContent({
    required this.videos,
    required this.onRefresh,
    this.isInitialLoad = false,
    this.isLoadingMore = false,
    this.hasMoreContent = false,
  });

  final List<VideoEvent> videos;
  final RefreshCallback onRefresh;
  final bool isInitialLoad;
  final bool isLoadingMore;
  final bool hasMoreContent;

  @override
  ConsumerState<_ClassicVinesContent> createState() =>
      _ClassicVinesContentState();
}

class _ClassicVinesContentState extends ConsumerState<_ClassicVinesContent>
    with ScrollPaginationMixin {
  final ScrollController _scrollController = ScrollController();

  @override
  ScrollController get paginationScrollController => _scrollController;

  @override
  bool canLoadMore() => widget.hasMoreContent && !widget.isLoadingMore;

  @override
  Future<void> onLoadMore() async {
    Log.info(
      '📜 ClassicVinesTab: Loading more classics',
      name: 'ClassicVinesTab',
      category: LogCategory.video,
    );
    await ref.read(classicVinesFeedProvider.notifier).loadMore();
  }

  @override
  void initState() {
    super.initState();
    initPagination();
  }

  @override
  void dispose() {
    disposePagination();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FeedRefreshControl(
      scrollController: _scrollController,
      onRefresh: widget.onRefresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Viners slider at top
          const SliverToBoxAdapter(child: ClassicVinersSlider()),
          if (widget.isInitialLoad)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _ClassicVinesLoadingState(),
            )
          else
            _ClassicVideosSliverGrid(
              videos: widget.videos,
              onVideoTap: (videos, index, captureOrigin) {
                final selected = videos[index];
                final visible = ref.read(visibleClassicVinesFeedProvider).value;
                // A pointer can hit the previous grid before Flutter redraws it.
                if (visible == null) return;
                final selectedIndex = visible.videos.indexWhere(
                  (video) => video.id == selected.id,
                );
                if (selectedIndex < 0) return;
                Log.info(
                  '🎯 ClassicVinesTab TAP: gridIndex=$index, '
                  'videoId=${selected.id}',
                  category: LogCategory.video,
                );
                runDetached(
                  PooledFullscreenVideoFeedRouteData(
                    video: selected.id,
                    $extra: PooledFullscreenVideoFeedArgs(
                      source: ClassicVinesViewSource(
                        anchor: selected,
                        archiveSeed: visible.containsRecommendations
                            ? const []
                            : List.unmodifiable(
                                visible.videos.skip(selectedIndex + 1),
                              ),
                      ),
                      feedRepository: ref.read(feedRepositoryProvider),
                      initialIndex: 0,
                      initialVideoId: selected.id,
                      tileOrigin: captureOrigin(),
                      contextTitle: context.l10n.exploreTabClassics,
                      trafficSource: ViewTrafficSource.discoveryClassic,
                    ),
                  ).push<void>(context),
                  'open classic video',
                  logName: 'ClassicVinesTab',
                  category: LogCategory.video,
                );
              },
            ),
          // Loading indicator at bottom
          if (widget.isLoadingMore || widget.hasMoreContent)
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                alignment: Alignment.center,
                child: widget.isLoadingMore
                    ? SizedBox(
                        width: 24,
                        height: 24,
                        child: DivineCircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.vineColors.accentPositive,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sliver grid for classic videos using masonry layout
class _ClassicVideosSliverGrid extends ConsumerWidget {
  const _ClassicVideosSliverGrid({
    required this.videos,
    required this.onVideoTap,
  });

  final List<VideoEvent> videos;
  final VideoGridTapCallback onVideoTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch broken video tracker
    final brokenTrackerAsync = ref.watch(brokenVideoTrackerProvider);

    return brokenTrackerAsync.when(
      loading: () => const SliverToBoxAdapter(
        child: Center(child: DivineCircularProgressIndicator()),
      ),
      error: (_, _) => _buildGrid(context, ref, videos),
      data: (tracker) {
        final filteredVideos = videos
            .where((video) => !tracker.isVideoBroken(video.id))
            .toList();
        return _buildGrid(context, ref, filteredVideos);
      },
    );
  }

  Widget _buildGrid(
    BuildContext context,
    WidgetRef ref,
    List<VideoEvent> videosToShow,
  ) {
    if (videosToShow.isEmpty) {
      return const SliverToBoxAdapter(child: _ClassicVinesEmptyState());
    }

    return SliverPadding(
      // Explore grids are edge-to-edge; the 4px gap between columns comes
      // from `crossAxisSpacing` below, not from outer side padding.
      padding: const EdgeInsets.symmetric(vertical: 4),
      sliver: SafeSliverMasonryGrid(
        // 2 columns on a phone, and a column more at each breakpoint the grid
        // crosses.
        gridDelegate: AdaptiveMasonryColumns(
          layout: context.adaptiveLayout,
          compactColumns: 2,
        ),
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        delegate: SliverChildBuilderDelegate((context, index) {
          final video = videosToShow[index];
          return _ClassicVideoItem(
            video: video,
            index: index,
            videos: videosToShow,
            onVideoTap: onVideoTap,
          );
        }, childCount: videosToShow.length),
      ),
    );
  }
}

/// Individual video item for the classics grid
class _ClassicVideoItem extends StatelessWidget {
  const _ClassicVideoItem({
    required this.video,
    required this.index,
    required this.videos,
    required this.onVideoTap,
  });

  final VideoEvent video;
  final int index;
  final List<VideoEvent> videos;
  final VideoGridTapCallback onVideoTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: SemanticIds.classicVideoTile(index),
      button: true,
      label: video.displayTitle,
      child: GestureDetector(
        onTap: () => onVideoTap(
          videos,
          index,
          () => VideoTileOrigin.captureVideo(context, video),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            children: [
              VideoTileThumbnailBoundary(
                key: ValueKey(video.id),
                child: VideoThumbnailWidget(video: video),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: VideoTileScrimBoundary(
                  opacity: VineTheme.scrim80.a,
                  child: Container(
                    padding: const EdgeInsets.only(
                      left: 8,
                      right: 8,
                      bottom: 6,
                      top: 24,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [VineTheme.transparent, VineTheme.scrim80],
                      ),
                    ),
                    child: UserName.fromPubKey(
                      video.pubkey,
                      embeddedName: video.displayAuthorName,
                      maxLines: 1,
                      style: const TextStyle(
                        color: VineTheme.primaryText,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 3,
                            color: VineTheme.scrim50,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Unavailable state when REST API is not connected
class _ClassicVinesUnavailableState extends StatelessWidget {
  const _ClassicVinesUnavailableState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off,
              size: 64,
              color: context.vineColors.secondaryText,
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.classicsUnavailableTitle,
              style: TextStyle(
                color: context.vineColors.primaryText,
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n.classicsUnavailableDescription,
              style: TextStyle(
                color: context.vineColors.secondaryText,
                fontSize: 14,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            DivineInfoCard(
              compact: true,
              message: context.l10n.classicsUnavailableSettingsHint,
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty state widget for ClassicVinesTab
class _ClassicVinesEmptyState extends StatelessWidget {
  const _ClassicVinesEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 64,
            color: context.vineColors.secondaryText,
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.classicsEmptyTitle,
            style: TextStyle(
              color: context.vineColors.primaryText,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.classicsEmptyDescription,
            style: TextStyle(
              color: context.vineColors.secondaryText,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

/// Error state widget for ClassicVinesTab
class _ClassicVinesErrorState extends StatelessWidget {
  const _ClassicVinesErrorState({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const DivineIcon(
            icon: DivineIconName.warningCircle,
            size: 64,
            color: VineTheme.likeRed,
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.classicsErrorTitle,
            style: const TextStyle(color: VineTheme.likeRed, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: TextStyle(
              color: context.vineColors.secondaryText,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Loading state widget for ClassicVinesTab
class _ClassicVinesLoadingState extends StatelessWidget {
  const _ClassicVinesLoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(child: BrandedLoadingIndicator());
  }
}
