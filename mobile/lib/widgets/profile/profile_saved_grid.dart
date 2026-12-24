// ABOUTME: Grid widget displaying user's saved (bookmarked) videos on profile page
// ABOUTME: Shows 3-column grid with thumbnails. Own profile only — this is the viewer's list.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/profile_saved_videos/profile_saved_videos_bloc.dart';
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

/// Grid widget displaying the current user's saved (bookmarked) videos.
///
/// Requires [ProfileSavedVideosBloc] to be provided in the widget tree.
/// Only ever shows the viewer's own bookmarks, so there is no "other user's
/// saved" variant. Hosted by the own profile's Bookmarks
/// tab and by `SavedVideosScreen`, the deep-link target for the same list.
class ProfileSavedGrid extends StatefulWidget {
  const ProfileSavedGrid({
    required this.userIdHex,
    this.acquireFeedLease,
    this.physics = const ClampingScrollPhysics(),
    super.key,
  });

  /// The hex public key of the profile being viewed (always the viewer's own).
  final String userIdHex;

  /// Retains the tab bloc until the pushed fullscreen feed returns.
  final VoidCallback? Function()? acquireFeedLease;

  /// Scroll physics for every state the grid renders.
  ///
  /// Clamping suits the profile tab: the enclosing `NestedScrollView` owns the
  /// overscroll there, and its `RefreshIndicator` listens at any depth. A host
  /// whose pull-to-refresh sits directly on this grid needs
  /// [AlwaysScrollableScrollPhysics] instead, or a short or empty list cannot
  /// be pulled at all.
  final ScrollPhysics physics;

  @override
  State<ProfileSavedGrid> createState() => _ProfileSavedGridState();
}

class _ProfileSavedGridState extends State<ProfileSavedGrid>
    with ScrollPaginationMixin {
  /// Resolved from the enclosing [PrimaryScrollController], which the host
  /// screen supplies.
  ScrollController? _primaryScrollController;

  /// Shared by every state this tab shows; see
  /// [ProfileTabLoadingState.scrollViewKey].
  final GlobalKey _scrollViewKey = GlobalKey();

  @override
  ScrollController get paginationScrollController => _primaryScrollController!;

  @override
  bool canLoadMore() {
    final bloc = context.read<ProfileSavedVideosBloc>();
    return bloc.state.hasMoreContent && !bloc.state.isLoadingMore;
  }

  @override
  FutureOr<void> onLoadMore() {
    context.read<ProfileSavedVideosBloc>().add(
      const ProfileSavedVideosLoadMoreRequested(),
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
      if (context.read<ProfileSavedVideosBloc>().state.videos.isNotEmpty) {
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
    return BlocConsumer<ProfileSavedVideosBloc, ProfileSavedVideosState>(
      // Only after a page that added videos: one that could not look its
      // videos up moves on all the same, and offline that would run through
      // the whole list.
      listenWhen: (previous, current) =>
          !current.isLoadingMore &&
          current.videos.length > previous.videos.length,
      listener: (_, _) => continuePagination(),
      builder: (context, state) {
        if (state.status == ProfileSavedVideosStatus.initial ||
            state.status == ProfileSavedVideosStatus.syncing ||
            state.status == ProfileSavedVideosStatus.loading) {
          return ProfileTabLoadingState(scrollViewKey: _scrollViewKey);
        }

        // A settled-empty tab is two different outcomes, and the state carries
        // both. Bookmarks that failed to resolve are a load failure, not an
        // empty list: telling that viewer to go bookmark something is telling
        // them to do what they already did.
        if (state.status == ProfileSavedVideosStatus.failure ||
            state.hasUnresolvedSaves) {
          return ProfileTabErrorState(
            scrollViewKey: _scrollViewKey,
            message: context.l10n.profileErrorLoadingSaved,
            physics: widget.physics,
          );
        }

        final savedVideos = state.videos;

        if (savedVideos.isEmpty) {
          // Nothing readable is not nothing saved: the locked part may hold
          // every bookmark the viewer has.
          if (state.privateBookmarksLocked) {
            return ProfileTabErrorState(
              scrollViewKey: _scrollViewKey,
              message: context.l10n.profileSavedPrivateItemsLocked,
              physics: widget.physics,
            );
          }
          return ProfileTabEmptyState(
            scrollViewKey: _scrollViewKey,
            title: context.l10n.profileNoSavedVideosTitle,
            subtitle: context.l10n.profileSavedOwnEmpty,
            physics: widget.physics,
          );
        }

        return CustomScrollView(
          key: _scrollViewKey,
          physics: widget.physics,
          slivers: [
            if (state.privateBookmarksLocked)
              const SliverToBoxAdapter(child: _PrivateBookmarksLockedNotice()),
            ProfileMasonryGrid(
              childCount: savedVideos.length,
              aspectRatioOf: (index) =>
                  profileTileAspectRatioForVideo(savedVideos[index]),
              itemBuilder: (context, index) => _SavedGridTile(
                videoEvent: savedVideos[index],
                index: index,
                allVideos: savedVideos,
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

/// Says the grid may be missing saves while the private section is locked.
class _PrivateBookmarksLockedNotice extends StatelessWidget {
  const _PrivateBookmarksLockedNotice();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
    child: DivineInfoCard(
      message: context.l10n.profileSavedPrivateItemsLocked,
      icon: DivineIconName.warningCircle,
      tone: DivineInfoCardTone.warning,
      compact: true,
    ),
  );
}

/// Individual saved video tile in the grid.
class _SavedGridTile extends ConsumerWidget {
  const _SavedGridTile({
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
    identifier: SemanticIds.savedVideoThumbnail(index),
    label: context.l10n.profileVideoThumbnailLabel(index + 1),
    button: true,
    child: GestureDetector(
      onTap: () {
        Log.info(
          '🎯 ProfileSavedGrid TAP: gridIndex=$index, '
          'videoId=${videoEvent.id}',
          category: LogCategory.video,
        );
        final bloc = context.read<ProfileSavedVideosBloc>();
        final releaseFeedLease = acquireFeedLease?.call();
        runDetached(
          PooledFullscreenVideoFeedRouteData(
            video: videoEvent.id,
            $extra: PooledFullscreenVideoFeedArgs(
              source: SavedViewSource(userIdHex),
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
                    bloc.addIfOpen(const ProfileSavedVideosLoadMoreRequested()),
              ),
              initialIndex: index,
              initialVideoId: videoEvent.id,
              tileOrigin: VideoTileOrigin.captureVideo(context, videoEvent),
              trafficSource: ViewTrafficSource.profile,
            ),
          ).push<void>(context).whenComplete(() => releaseFeedLease?.call()),
          'open saved video',
          logName: 'ProfileSavedGrid',
          category: LogCategory.ui,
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
