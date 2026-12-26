// ABOUTME: Grid widget displaying user's reposted videos on profile page
// ABOUTME: Shows 3-column grid with thumbnails and repost badge indicator

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/profile_reposted_videos/profile_reposted_videos_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/scroll_pagination_mixin.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/profile/profile_masonry_grid.dart';
import 'package:openvine/widgets/profile/profile_tab_bottom_inset_sliver.dart';
import 'package:openvine/widgets/profile/profile_tab_empty_state.dart';
import 'package:openvine/widgets/profile/profile_tab_error_state.dart';
import 'package:openvine/widgets/profile/profile_tab_loading_more_sliver.dart';
import 'package:openvine/widgets/profile/profile_tab_loading_state.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

/// Grid widget displaying user's reposted videos
///
/// Requires [ProfileRepostedVideosBloc] to be provided in the widget tree.
class ProfileRepostsGrid extends StatefulWidget {
  const ProfileRepostsGrid({
    required this.isOwnProfile,
    required this.userIdHex,
    this.acquireFeedLease,
    super.key,
  });

  /// Whether this is the current user's own profile.
  final bool isOwnProfile;

  /// The hex public key of the profile being viewed.
  final String userIdHex;

  /// Retains the tab bloc until the pushed fullscreen feed returns.
  final VoidCallback? Function()? acquireFeedLease;

  @override
  State<ProfileRepostsGrid> createState() => _ProfileRepostsGridState();
}

class _ProfileRepostsGridState extends State<ProfileRepostsGrid>
    with ScrollPaginationMixin {
  /// Resolved from [PrimaryScrollController] provided by [NestedScrollView].
  ScrollController? _primaryScrollController;

  /// Shared by every state this tab shows; see
  /// [ProfileTabLoadingState.scrollViewKey].
  final GlobalKey _scrollViewKey = GlobalKey();

  @override
  ScrollController get paginationScrollController => _primaryScrollController!;

  @override
  bool canLoadMore() {
    final bloc = context.read<ProfileRepostedVideosBloc>();
    return bloc.state.hasMoreContent && !bloc.state.isLoadingMore;
  }

  @override
  FutureOr<void> onLoadMore() {
    context.read<ProfileRepostedVideosBloc>().add(
      const ProfileRepostedVideosLoadMoreRequested(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final primary = PrimaryScrollController.of(context);
    if (_primaryScrollController != primary) {
      if (_primaryScrollController != null) disposePagination();
      _primaryScrollController = primary;
      initPagination();
      // The page that left this list at its end may have arrived while
      // another tab was open. Without a video there is no list to continue.
      if (context.read<ProfileRepostedVideosBloc>().state.videos.isNotEmpty) {
        continuePagination();
      }
    }
  }

  @override
  void dispose() {
    disposePagination();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
      // Only after a page that added videos: one that could not look its
      // videos up moves on all the same, and offline that would run through
      // the whole list.
      listenWhen: (previous, current) =>
          !current.isLoadingMore &&
          current.videos.length > previous.videos.length,
      listener: (_, _) => continuePagination(),
      builder: (context, state) {
        if (state.status == ProfileRepostedVideosStatus.initial ||
            state.status == ProfileRepostedVideosStatus.syncing ||
            state.status == ProfileRepostedVideosStatus.loading) {
          return ProfileTabLoadingState(scrollViewKey: _scrollViewKey);
        }

        // Reposts that failed to resolve land here too: a settled-empty tab
        // that still holds reposted coordinates is a load failure, not an
        // empty list, and the empty copy would claim nothing was reposted.
        if (state.status == ProfileRepostedVideosStatus.failure ||
            state.hasUnresolvedReposts) {
          return ProfileTabErrorState(
            scrollViewKey: _scrollViewKey,
            message: context.l10n.profileErrorLoadingReposts,
          );
        }

        final repostedVideos = state.videos;

        if (repostedVideos.isEmpty) {
          return ProfileTabEmptyState(
            scrollViewKey: _scrollViewKey,
            title: context.l10n.profileNoRepostsTitle,
            subtitle: widget.isOwnProfile
                ? context.l10n.profileRepostsOwnEmpty
                : context.l10n.profileRepostsOtherEmpty,
          );
        }

        return CustomScrollView(
          key: _scrollViewKey,
          physics: const ClampingScrollPhysics(),
          slivers: [
            ProfileMasonryGrid(
              childCount: repostedVideos.length,
              aspectRatioOf: (index) =>
                  profileTileAspectRatioForVideo(repostedVideos[index]),
              itemBuilder: (context, index) => _RepostGridTile(
                videoEvent: repostedVideos[index],
                index: index,
                allVideos: repostedVideos,
                userIdHex: widget.userIdHex,
                acquireFeedLease: widget.acquireFeedLease,
              ),
            ),
            if (state.isLoadingMore)
              const ProfileTabLoadingMoreSliver()
            else
              const ProfileTabBottomInsetSliver(),
          ],
        );
      },
    );
  }
}

/// Individual repost tile in the grid with repost badge
class _RepostGridTile extends ConsumerWidget {
  const _RepostGridTile({
    required this.videoEvent,
    required this.index,
    required this.allVideos,
    required this.userIdHex,
    required this.acquireFeedLease,
  });

  final VideoEvent videoEvent;
  final int index;
  final List<VideoEvent> allVideos;
  final String userIdHex;
  final VoidCallback? Function()? acquireFeedLease;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
    // The tile renders only a thumbnail, so without this it is a focusable,
    // tappable node with an empty accessible name (#6951).
    label: context.l10n.profileVideoThumbnailLabel(index + 1),
    button: true,
    child: GestureDetector(
      onTap: () {
        Log.info(
          '🎯 ProfileRepostsGrid TAP: gridIndex=$index, '
          'videoId=${videoEvent.id}',
          category: LogCategory.video,
        );

        final bloc = context.read<ProfileRepostedVideosBloc>();
        final releaseFeedLease = acquireFeedLease?.call();
        runDetached(
          PooledFullscreenVideoFeedRouteData(
            video: videoEvent.id,
            $extra: PooledFullscreenVideoFeedArgs(
              source: RepostsViewSource(userIdHex),
              feedRepository: StreamFeedRepository(
                videos: bloc.stream
                    .map((state) => state.videos)
                    .startWith(allVideos)
                    // go() can drop the route without completing push.
                    .doOnCancel(() => releaseFeedLease?.call()),
                hasMore: bloc.stream
                    .map((state) => state.hasMoreContent)
                    .startWith(bloc.state.hasMoreContent),
                onLoadMore: () async => bloc.addIfOpen(
                  const ProfileRepostedVideosLoadMoreRequested(),
                ),
              ),
              initialIndex: index,
              initialVideoId: videoEvent.id,
              tileOrigin: VideoTileOrigin.captureVideo(context, videoEvent),
              trafficSource: ViewTrafficSource.profile,
            ),
          ).push<void>(context).whenComplete(() => releaseFeedLease?.call()),
          'open reposted video',
          logName: 'ProfileRepostsGrid',
          category: LogCategory.ui,
        );

        Log.info(
          '✅ ProfileRepostsGrid: Pushed the fullscreen feed with '
          'RepostsViewSource at index $index',
          category: LogCategory.video,
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: DecoratedBox(
          decoration: BoxDecoration(color: context.vineColors.card),
          child: VideoTileThumbnailBoundary(
            key: ValueKey(videoEvent.id),
            child: ProfileTabThumbnail(
              thumbnailUrl: videoEvent.thumbnailUrl,
              blurhash: videoEvent.blurhash,
            ),
          ),
        ),
      ),
    ),
  );
}
