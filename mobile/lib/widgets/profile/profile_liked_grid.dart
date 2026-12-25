// ABOUTME: Grid widget displaying user's liked videos on profile page
// ABOUTME: Shows 3-column grid with thumbnails and heart badge indicator

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/profile_liked_videos/profile_liked_videos_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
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

/// Grid widget displaying user's liked videos
///
/// Requires [ProfileLikedVideosBloc] to be provided in the widget tree.
class ProfileLikedGrid extends StatefulWidget {
  const ProfileLikedGrid({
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
  State<ProfileLikedGrid> createState() => _ProfileLikedGridState();
}

class _ProfileLikedGridState extends State<ProfileLikedGrid>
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
    final bloc = context.read<ProfileLikedVideosBloc>();
    return bloc.state.hasMoreContent && !bloc.state.isLoadingMore;
  }

  @override
  FutureOr<void> onLoadMore() {
    context.read<ProfileLikedVideosBloc>().add(
      const ProfileLikedVideosLoadMoreRequested(),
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
      if (context.read<ProfileLikedVideosBloc>().state.videos.isNotEmpty) {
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
    return BlocConsumer<ProfileLikedVideosBloc, ProfileLikedVideosState>(
      // Only after a page that added videos: one that could not look its
      // videos up moves on all the same, and offline that would run through
      // the whole list.
      listenWhen: (previous, current) =>
          !current.isLoadingMore &&
          current.videos.length > previous.videos.length,
      listener: (_, _) => continuePagination(),
      builder: (context, state) {
        final likedVideos = state.videos;

        // Cold open with no cached content yet (initial / syncing / loading):
        // full-screen spinner. `success` (→ empty state) and `failure`
        // (→ error screen) are the only settled empty states.
        if (likedVideos.isEmpty &&
            state.status != ProfileLikedVideosStatus.success &&
            state.status != ProfileLikedVideosStatus.failure) {
          return ProfileTabLoadingState(scrollViewKey: _scrollViewKey);
        }

        // Only surface the failure screen when there is nothing cached to
        // show; a failed background refresh keeps the cached grid on screen.
        //
        // Unlike Saved and Reposts, this tab deliberately does NOT treat
        // "liked IDs but no videos" as a failure. `_onBlocklistChanged` emits
        // videos without touching `likedEventIds`, so blocking the author of
        // every liked video reaches that shape with nothing having failed —
        // see #7627.
        if (state.status == ProfileLikedVideosStatus.failure &&
            likedVideos.isEmpty) {
          return ProfileTabErrorState(
            scrollViewKey: _scrollViewKey,
            message: context.l10n.profileErrorLoadingLiked,
          );
        }

        if (likedVideos.isEmpty) {
          return ProfileTabEmptyState(
            scrollViewKey: _scrollViewKey,
            title: context.l10n.profileNoLikedVideosTitle,
            subtitle: widget.isOwnProfile
                ? context.l10n.profileLikedOwnEmpty
                : context.l10n.profileLikedOtherEmpty,
          );
        }

        // The revalidation bar lives in the pinned tab bar header (see
        // _SliverAppBarDelegate in profile_grid.dart) so it stays sticky
        // directly under the tabs while scrolling — a body overlay would be
        // painted behind the pinned header.
        return CustomScrollView(
          key: _scrollViewKey,
          physics: const ClampingScrollPhysics(),
          slivers: [
            ProfileMasonryGrid(
              childCount: likedVideos.length,
              aspectRatioOf: (index) =>
                  profileTileAspectRatioForVideo(likedVideos[index]),
              itemBuilder: (context, index) => _LikedGridTile(
                videoEvent: likedVideos[index],
                index: index,
                allVideos: likedVideos,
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

/// Individual liked video tile in the grid with heart badge
class _LikedGridTile extends ConsumerWidget {
  const _LikedGridTile({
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
    identifier: SemanticIds.likedVideoThumbnail(index),
    label: context.l10n.profileVideoThumbnailLabel(index + 1),
    button: true,
    child: GestureDetector(
      onTap: () {
        Log.info(
          '🎯 ProfileLikedGrid TAP: gridIndex=$index, '
          'videoId=${videoEvent.id}',
          category: LogCategory.video,
        );
        final bloc = context.read<ProfileLikedVideosBloc>();
        final releaseFeedLease = acquireFeedLease?.call();
        runDetached(
          PooledFullscreenVideoFeedRouteData(
            video: videoEvent.id,
            $extra: PooledFullscreenVideoFeedArgs(
              source: LikedViewSource(userIdHex),
              feedRepository: StreamFeedRepository(
                videos: bloc.stream
                    .map((state) => state.videos)
                    .startWith(allVideos)
                    // go() can drop the route without completing push.
                    .doOnCancel(() => releaseFeedLease?.call()),
                hasMore: bloc.stream
                    .map((state) => state.hasMoreContent)
                    .startWith(bloc.state.hasMoreContent),
                onLoadMore: () async =>
                    bloc.addIfOpen(const ProfileLikedVideosLoadMoreRequested()),
              ),
              initialIndex: index,
              initialVideoId: videoEvent.id,
              tileOrigin: VideoTileOrigin.captureVideo(context, videoEvent),
              trafficSource: ViewTrafficSource.profile,
            ),
          ).push<void>(context).whenComplete(() => releaseFeedLease?.call()),
          'open liked video',
          logName: 'ProfileLikedGrid',
          category: LogCategory.ui,
        );
        Log.info(
          '✅ ProfileLikedGrid: Pushed the fullscreen feed with '
          'LikedViewSource at index $index',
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
