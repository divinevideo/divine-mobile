import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_search/video_search_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/search_results/widgets/search_section_empty_state.dart';
import 'package:openvine/screens/search_results/widgets/search_section_error_state.dart';
import 'package:openvine/screens/search_results/widgets/section_header.dart';
import 'package:openvine/ui/adaptive_grid.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/ui/safe_sliver_masonry_grid.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/user_name.dart';
import 'package:openvine/widgets/video_grid_preview.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:rxdart/rxdart.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Columns of the results grid on a phone; a tablet without the large-screen
/// layouts shows 3, and with them each breakpoint adds one.
const _compactColumns = 2;

/// Gap between the results' tiles, and around them.
const double _gridSpacing = 4;

/// Always-visible Videos section with a "Videos" header and optional
/// "See all" chevron.
///
/// Returns a [SliverMainAxisGroup] so the header and content participate
/// natively in the parent [CustomScrollView]'s sliver protocol.
class VideosSection extends StatelessWidget {
  const VideosSection({this.showAll = false, this.onSeeAll, super.key});

  /// When true, shows all results and hides the section header.
  final bool showAll;

  /// Called when the user taps the "Videos" header chevron.
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final status = context.select((VideoSearchBloc bloc) => bloc.state.status);
    final videos = context.select((VideoSearchBloc bloc) => bloc.state.videos);

    // In the All tab, hide entire section when results are empty and loaded.
    if (!showAll && status == VideoSearchStatus.success && videos.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverMainAxisGroup(
      slivers: [
        if (!showAll)
          SliverToBoxAdapter(
            child: SectionHeader(
              title: context.l10n.searchVideosSectionHeader,
              onTap: onSeeAll,
              semanticIdentifier: SemanticIds.searchSectionHeader('videos'),
            ),
          ),
        _VideosContent(showAll: showAll),
        if (showAll) const _VideosPaginationTrigger(),
      ],
    );
  }
}

class _VideosPaginationTrigger extends StatelessWidget {
  const _VideosPaginationTrigger();

  @override
  Widget build(BuildContext context) {
    final hasMore = context.select((VideoSearchBloc b) => b.state.hasMore);
    final isLoadingMore = context.select(
      (VideoSearchBloc b) => b.state.isLoadingMore,
    );
    return SliverPaginationTrigger(
      onLoadMore: () =>
          context.read<VideoSearchBloc>().add(const VideoSearchLoadMore()),
      hasMore: hasMore,
      isLoadingMore: isLoadingMore,
    );
  }
}

class _VideosContent extends ConsumerStatefulWidget {
  const _VideosContent({this.showAll = false});

  final bool showAll;

  @override
  ConsumerState<_VideosContent> createState() => _VideosContentState();
}

class _VideosContentState extends ConsumerState<_VideosContent> {
  void _onVideoTap(
    List<VideoEvent> videos,
    int index,
    ValueGetter<VideoTileOrigin?> captureOrigin,
  ) {
    final bloc = context.read<VideoSearchBloc>();
    runDetached(
      PooledFullscreenVideoFeedRouteData(
        video: videos[index].id,
        $extra: PooledFullscreenVideoFeedArgs(
          source: SearchViewSource(bloc.state.query),
          feedRepository: StreamFeedRepository(
            videos: bloc.stream.map((state) => state.videos).startWith(videos),
            hasMore: bloc.stream
                .map((state) => state.hasMore)
                .startWith(bloc.state.hasMore),
            // The search page replaces this bloc when a repository it
            // captured rebuilds, and this feed can outlive that.
            onLoadMore: () async => bloc.addIfOpen(const VideoSearchLoadMore()),
          ),
          initialIndex: index,
          initialVideoId: videos[index].id,
          tileOrigin: captureOrigin(),
          contextTitle: 'Search Results',
          trafficSource: ViewTrafficSource.search,
        ),
      ).push<void>(context),
      'open search video result',
      logName: 'VideosSection',
      category: LogCategory.ui,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _VideosGrid(showAll: widget.showAll, onVideoTap: _onVideoTap);
  }
}

class _VideosGrid extends StatelessWidget {
  const _VideosGrid({required this.showAll, required this.onVideoTap});

  final bool showAll;
  final VideoGridTapCallback onVideoTap;

  @override
  Widget build(BuildContext context) {
    // Select the list by identity so same-ID API replacements reach the tiles.
    final (status, videos, query) = context.select(
      (VideoSearchBloc bloc) =>
          (bloc.state.status, bloc.state.videos, bloc.state.query),
    );

    if ((status == VideoSearchStatus.initial ||
            status == VideoSearchStatus.searching) &&
        videos.isEmpty) {
      return const _VideosSkeletonLoader();
    }

    if (status == VideoSearchStatus.failure) {
      return SearchSectionErrorState(
        onRetry: () =>
            context.read<VideoSearchBloc>().add(VideoSearchQueryChanged(query)),
      );
    }

    if (videos.isEmpty) {
      if (showAll) return SearchSectionEmptyState(query: query);
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverPadding(
      padding: const EdgeInsets.all(_gridSpacing),
      sliver: SafeSliverMasonryGrid(
        gridDelegate: AdaptiveMasonryColumns(
          layout: context.adaptiveLayout,
          compactColumns: _compactColumns,
        ),
        mainAxisSpacing: _gridSpacing,
        crossAxisSpacing: _gridSpacing,
        delegate: SliverChildBuilderDelegate((context, index) {
          return SearchVideoTile(
            video: videos[index],
            index: index,
            onTap: (captureOrigin) => onVideoTap(videos, index, captureOrigin),
          );
        }, childCount: videos.length),
      ),
    );
  }
}

/// A video thumbnail tile for search results with author name overlay.
///
/// Used by [VideosSection] and the search of one profile's videos to render
/// each result.
class SearchVideoTile extends StatelessWidget {
  const SearchVideoTile({
    required this.video,
    required this.index,
    required this.onTap,
    this.caption,
    super.key,
  });

  final VideoEvent video;
  final int index;

  /// Called on tap with a reader for this tile's origin; see
  /// [VideoGridTapCallback] for when to call it.
  final ValueChanged<ValueGetter<VideoTileOrigin?>> onTap;

  /// Shown over the bottom of the thumbnail in place of the author's name,
  /// for results that are all by one author.
  final Widget? caption;

  /// Room the author's name or [caption] takes at the bottom.
  static const double _captionHeight = 24;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: SemanticIds.searchVideoTileAt(index),
      button: true,
      child: GestureDetector(
        onTap: () => onTap(() => VideoTileOrigin.captureVideo(context, video)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            children: [
              VideoGridPreview(
                video: video,
                bottomInset: _captionHeight,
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
                    child:
                        caption ??
                        UserName.fromPubKey(
                          video.pubkey,
                          embeddedName: video.authorName,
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

/// Rows of placeholder tiles the loading skeleton shows.
const _skeletonRows = 2;

class _VideosSkeletonLoader extends StatelessWidget {
  const _VideosSkeletonLoader();

  @override
  Widget build(BuildContext context) {
    final layout = context.adaptiveLayout;
    return SliverToBoxAdapter(
      child: Semantics(
        identifier: 'videos_loading_indicator',
        label: context.l10n.searchVideosLoadingLabel,
        child: Skeletonizer(
          effect: vineSkeletonEffectOf(context),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // As many columns as the results grid. Without the large-screen
              // layouts the skeleton keeps the phone's columns, as it did
              // before them.
              final columns = layout.gridColumns(
                compact: _compactColumns,
                width: constraints.maxWidth - _gridSpacing * 2,
              );
              return GridView.count(
                crossAxisCount: columns,
                mainAxisSpacing: _gridSpacing,
                crossAxisSpacing: _gridSpacing,
                padding: const EdgeInsets.all(_gridSpacing),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: List.generate(
                  columns * _skeletonRows,
                  (_) => Skeleton.leaf(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.vineColors.skeleton,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
