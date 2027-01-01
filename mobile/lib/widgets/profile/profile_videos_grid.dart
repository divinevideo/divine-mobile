// ABOUTME: Grid widget displaying user's videos on profile page
// ABOUTME: Shows 3-column grid with thumbnails, handles empty state and navigation

import 'dart:io';
import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/owner_video_actions/owner_video_actions_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_videos_grid_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/grid_prefetch_mixin.dart';
import 'package:openvine/mixins/scroll_pagination_mixin.dart';
import 'package:openvine/models/permalink_playback.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/creator_delete_enforcement_providers.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/video_identity.dart';
import 'package:openvine/widgets/filtered_feed_notice.dart';
import 'package:openvine/widgets/owner_video_actions_sheet.dart';
import 'package:openvine/widgets/owner_video_actions_tile.dart';
import 'package:openvine/widgets/profile/pending_collaborator_invite_banner_cubit.dart';
import 'package:openvine/widgets/profile/profile_masonry_grid.dart';
import 'package:openvine/widgets/profile/profile_private_video_tile.dart';
import 'package:openvine/widgets/profile/profile_series_shelf.dart';
import 'package:openvine/widgets/profile/profile_tab_empty_state.dart';
import 'package:openvine/widgets/profile/profile_tab_loading_more_sliver.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail_placeholder.dart';
import 'package:openvine/widgets/profile/profile_tile_badges.dart';
import 'package:openvine/widgets/profile/profile_videos_grid_skeleton.dart';
import 'package:openvine/widgets/profile/profile_videos_load_failed.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';

/// Debug-only counter incremented at the top of every
/// [_ProfileVideosGridState.build] call. Used by tests to pin the
/// rebuild count to 1 across progress-only `BackgroundPublishBloc`
/// emissions — a regression to identity-based list equality on the
/// selector would tick this counter higher. The increment is wrapped
/// in an `assert` so it is tree-shaken out of release builds.
@visibleForTesting
int debugProfileVideosGridBuildCount = 0;

/// Equatable wrapper over the list of active uploads consumed by
/// [ProfileVideosGrid.build]. Exists because `context.select`
/// compares its selected value with `==`, and a raw list of records falls
/// through to identity equality even when the records themselves compare
/// equal structurally. Equatable's deep `iterableEquals` gives the selector
/// the progress-insensitive comparison the optimization needs.
@visibleForTesting
class ActiveUploadsView extends Equatable {
  @visibleForTesting
  const ActiveUploadsView(this.uploads);

  // Public field uses the record type inline so the private [_ActiveUpload]
  // typedef alias doesn't leak through the public API surface
  // (avoids `library_private_types_in_public_api`).
  final List<
    ({
      String draftId,
      String? title,
      String? thumbnailPath,
      double? aspectRatio,
    })
  >
  uploads;

  /// Projects the bloc's [BackgroundPublishState] into the shape the grid
  /// renders. Used as the selector callback in [ProfileVideosGrid.build].
  factory ActiveUploadsView.fromState(BackgroundPublishState state) {
    return ActiveUploadsView([
      for (final upload in state.uploads)
        if (upload.result == null)
          (
            draftId: upload.draft.id,
            title: upload.draft.title,
            thumbnailPath: upload.draft.coverThumbnailPath,
            // The render is cropped to the editor canvas, so the canvas
            // shape is the shape the published video will have.
            aspectRatio:
                (upload.draft.finalRenderedClip ??
                        upload.draft.clips.firstOrNull)
                    ?.targetAspectRatio
                    .value,
          ),
    ]);
  }

  @override
  List<Object?> get props => [uploads];
}

/// Grid widget displaying user's videos on their profile
class ProfileVideosGrid extends ConsumerWidget {
  const ProfileVideosGrid({
    required this.videos,
    required this.userIdHex,
    this.hiddenVideos = const [],
    this.isLoading = false,
    super.key,
  });

  final List<VideoEvent> videos;
  final String userIdHex;

  /// The videos only their owner sees, shown among [videos] with a lock.
  final List<PrivateVideo> hiddenVideos;

  /// Whether videos are currently being loaded.
  final bool isLoading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewer = ref.read(authServiceProvider).currentPublicKeyHex;
    // Progress belongs to the individual tile. Only changes to the list of
    // drafts or their display metadata should update the grid.
    final uploads = viewer == userIdHex
        ? context.select<BackgroundPublishBloc, ActiveUploadsView>(
            (bloc) => ActiveUploadsView.fromState(bloc.state),
          )
        : const ActiveUploadsView([]);
    final (pinnedCoordinates, hasMoreVideos) = context
        .select<ProfileFeedCubit, (List<String>, bool)>(
          (cubit) => (
            cubit.state.pinnedCoordinates,
            cubit.state.hasMoreContent,
          ),
        );
    return BlocProvider(
      create: (_) => ProfileVideosGridCubit(),
      child: _ProfileVideosGridView(
        videos: videos,
        hiddenVideos: hiddenVideos,
        pinnedCoordinates: pinnedCoordinates,
        hasMoreVideos: hasMoreVideos,
        userIdHex: userIdHex,
        isLoading: isLoading,
        viewer: viewer,
        activeUploads: uploads,
      ),
    );
  }
}

class _ProfileVideosGridView extends ConsumerStatefulWidget {
  const _ProfileVideosGridView({
    required this.videos,
    required this.hiddenVideos,
    required this.pinnedCoordinates,
    required this.hasMoreVideos,
    required this.userIdHex,
    required this.isLoading,
    required this.viewer,
    required this.activeUploads,
  });

  final List<VideoEvent> videos;
  final List<PrivateVideo> hiddenVideos;
  final List<String> pinnedCoordinates;
  final bool hasMoreVideos;
  final String userIdHex;
  final bool isLoading;
  final String? viewer;
  final ActiveUploadsView activeUploads;

  @override
  ConsumerState<_ProfileVideosGridView> createState() =>
      _ProfileVideosGridState();
}

class _ProfileVideosGridState extends ConsumerState<_ProfileVideosGridView>
    with GridPrefetchMixin, ScrollPaginationMixin {
  List<VideoEvent>? _lastPrefetchedVideos;

  late final OwnerVideoActionsCubit _ownerVideoActionsCubit;

  /// Resolved from [PrimaryScrollController] provided by [NestedScrollView].
  ScrollController? _primaryScrollController;

  /// Shared by every state this tab shows; see
  /// [ProfileVideosGridSkeleton.scrollViewKey].
  final GlobalKey _scrollViewKey = GlobalKey();

  @override
  ScrollController get paginationScrollController => _primaryScrollController!;

  @override
  bool canLoadMore() {
    final state = context.read<ProfileFeedCubit>().state;
    return state.hasMoreContent && !state.isLoadingMore;
  }

  @override
  void onLoadMore() => _triggerLoadMore();

  /// Whether the feed has settled on what it shows and can be asked for more.
  static bool _isSettled(ProfileFeedState state) =>
      !state.isLoadingMore &&
      !state.isRefreshing &&
      !state.isFetchingTotalCount;

  @override
  void initState() {
    super.initState();
    _updateShownVideos();
    _ownerVideoActionsCubit = OwnerVideoActionsCubit(
      contentDeletionService: () =>
          ref.read(contentDeletionServiceProvider.future),
      videoEventService: () => ref.read(videoEventServiceProvider),
      enforcementRepository: () =>
          ref.read(creatorDeleteEnforcementRepositoryProvider),
    );
    // Prefetch visible grid videos after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _prefetchIfNeeded();
      }
    });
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
      // another tab was open. One still loading is picked up when it settles.
      if (_isSettled(context.read<ProfileFeedCubit>().state)) {
        continuePagination();
      }
    }
  }

  @override
  void dispose() {
    runDetached(
      _ownerVideoActionsCubit.close(),
      'close owner video actions cubit',
      logName: 'ProfileVideosGrid',
      category: LogCategory.ui,
    );
    disposePagination();
    super.dispose();
  }

  @override
  void didUpdateWidget(_ProfileVideosGridView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videos != widget.videos ||
        oldWidget.activeUploads != widget.activeUploads ||
        oldWidget.hiddenVideos != widget.hiddenVideos ||
        (widget.hiddenVideos.isNotEmpty &&
            (oldWidget.pinnedCoordinates != widget.pinnedCoordinates ||
                oldWidget.hasMoreVideos != widget.hasMoreVideos))) {
      _updateShownVideos();
    }
    // Prefetch when video list changes
    if (oldWidget.videos != widget.videos) {
      _prefetchIfNeeded();
    }
  }

  void _updateShownVideos() {
    context.read<ProfileVideosGridCubit>().update(
      widget.videos,
      widget.activeUploads.uploads.map((upload) => upload.title),
      hidden: [for (final entry in widget.hiddenVideos) entry.video],
      pinnedCoordinates: widget.pinnedCoordinates,
      hasMoreVideos: widget.hasMoreVideos,
    );
  }

  void _prefetchIfNeeded() {
    final videos = widget.videos;
    if (videos.isEmpty || videos == _lastPrefetchedVideos) return;
    _lastPrefetchedVideos = videos;
    prefetchGridVideos(videos);
  }

  void _triggerLoadMore() {
    context.read<ProfileFeedCubit>().add(const ProfileFeedLoadMoreRequested());
  }

  Future<void> _showOwnVideoActions(VideoEvent video) =>
      showOwnerVideoActionsSheet(
        context: context,
        video: video,
        cubit: _ownerVideoActionsCubit,
        onEditRequested: () => VideoMetadataEditRouteData(
          videoId: video.id,
          $extra: video,
        ).push<void>(context),
        onDeleted: () async {
          final feedCubit = context.read<ProfileFeedCubit>();
          // The service marks the video locally deleted; a refresh drops the
          // tile from the grid without waiting for relay propagation.
          feedCubit.add(const ProfileFeedRefreshRequested());
          // The deleted video's coordinate would otherwise keep one of the
          // pin slots with no tile left to free it from. Quiet: the delete
          // already reported, and a stale reference is not worth a second
          // snackbar either way — the next profile open releases it if this
          // does not land.
          if (feedCubit.state.isPinned(video)) {
            feedCubit.add(ProfileFeedUnpinRequested(video, quiet: true));
          }
        },
        pinAction: _pinActionFor(video),
      );

  /// The Pin/Unpin entry for [video], or null when it cannot be pinned: pins
  /// live on the owner's own profile and name a video by its addressable
  /// coordinate, so a legacy video without a `d` tag has nothing to pin by.
  OwnerVideoPinAction? _pinActionFor(VideoEvent video) {
    if (video.pubkey != widget.userIdHex || video.addressableId == null) {
      return null;
    }
    final feedCubit = context.read<ProfileFeedCubit>();
    final feedState = feedCubit.state;
    final isPinned = feedState.isPinned(video);
    return OwnerVideoPinAction(
      isPinned: isPinned,
      isBusy: feedState.isPinMutationInFlight,
      onTap: () => feedCubit.add(
        isPinned
            ? ProfileFeedUnpinRequested(video)
            : ProfileFeedPinRequested(video),
      ),
    );
  }

  void _onVideoTapped(
    VideoEvent tappedVideo, {
    required List<VideoEvent> displayedVideos,
    VideoTileOrigin? origin,
  }) {
    if (PermalinkPlayback.forVideo(tappedVideo) == PermalinkPlayback.divineHq) {
      runDetached(
        PooledFullscreenVideoFeedRouteData(
          video: tappedVideo.id,
          $extra: PooledFullscreenVideoFeedArgs(
            source: SingleVideoViewSource(tappedVideo),
            feedRepository: StaticFeedRepository(),
            initialIndex: 0,
            contextTitle:
                tappedVideo.displayAuthorName ?? context.l10n.profileTitle,
            trafficSource: ViewTrafficSource.profile,
            tileOrigin: origin,
          ),
        ).push<void>(context),
        'open full Divine HQ video',
        logName: 'ProfileVideosGrid',
        category: LogCategory.ui,
      );
      return;
    }

    final currentFeedVideos = context.read<ProfileFeedCubit>().state.videos;
    final videos = currentFeedVideos.isNotEmpty
        ? currentFeedVideos
        : displayedVideos;
    final index = indexOfMatchingVideo(videos, tappedVideo);
    final resolvedIndex = index >= 0
        ? index
        : math.max(0, displayedVideos.indexOf(tappedVideo));

    // Pre-warm adjacent videos before navigation
    prefetchAroundIndex(resolvedIndex, videos);

    runDetached(
      PooledFullscreenVideoFeedRouteData(
        video: tappedVideo.id,
        $extra: ProfilePooledFullscreenVideoFeedArgs(
          userIdHex: widget.userIdHex,
          initialIndex: resolvedIndex,
          seedVideos: videos,
          initialVideoId: tappedVideo.id,
          initialStableId: tappedVideo.stableId,
          tileOrigin: origin,
        ),
      ).push<void>(context),
      'open profile video',
      logName: 'ProfileVideosGrid',
      category: LogCategory.ui,
    );
  }

  @override
  Widget build(BuildContext context) {
    assert(() {
      debugProfileVideosGridBuildCount++;
      return true;
    }(), 'debug build counter must not throw');
    final currentUserPubkey = widget.viewer;
    final isOwnProfile = currentUserPubkey == widget.userIdHex;
    final activeUploads = widget.activeUploads.uploads;
    final shownVideos = context.watch<ProfileVideosGridCubit>().state;
    final hiddenById = {
      for (final entry in widget.hiddenVideos) entry.video.id: entry,
    };
    final uploadingCount = activeUploads.length;
    final tileCount = uploadingCount + shownVideos.length;
    final feedState = context.watch<ProfileFeedCubit>().state;
    final hiddenCoordinates = {
      for (final entry in widget.hiddenVideos) entry.video.divineAddress,
    };
    // A pin of a hidden video is not lost: its tile is right here.
    final hasUnavailablePins = feedState.unavailablePinnedCoordinates.any(
      (coordinate) => !hiddenCoordinates.contains(coordinate),
    );

    final Widget? placeholder;
    if (uploadingCount > 0 ||
        shownVideos.any((video) => !hiddenById.containsKey(video.id))) {
      placeholder = null;
    } else if (widget.isLoading) {
      placeholder = ProfileVideosGridSkeleton(scrollViewKey: _scrollViewKey);
    } else if (feedState.status == ProfileFeedStatus.failure) {
      placeholder = ProfileVideosLoadFailed(
        isOwnProfile: isOwnProfile,
        scrollViewKey: _scrollViewKey,
        header: ProfileSeriesShelf(creatorPubkey: widget.userIdHex),
      );
    } else if (tileCount == 0 &&
        feedState.hiddenReasons.isNotEmpty &&
        !_isSettled(feedState)) {
      placeholder = ProfileVideosGridSkeleton(scrollViewKey: _scrollViewKey);
    } else if (tileCount == 0 &&
        feedState.hiddenReasons.isNotEmpty &&
        feedState.hasLoadMoreError) {
      // The page that failed may hold videos the filters keep.
      placeholder = ProfileVideosLoadFailed(
        isOwnProfile: isOwnProfile,
        scrollViewKey: _scrollViewKey,
        header: ProfileSeriesShelf(creatorPubkey: widget.userIdHex),
        onRetry: _triggerLoadMore,
      );
    } else if (tileCount == 0 && feedState.hiddenReasons.isNotEmpty) {
      // Keep the series shelf and the owner's pin recovery controls.
      placeholder = null;
    } else if (tileCount == 0 && (!isOwnProfile || !hasUnavailablePins)) {
      placeholder = ProfileTabEmptyState(
        scrollViewKey: _scrollViewKey,
        header: ProfileSeriesShelf(creatorPubkey: widget.userIdHex),
        title: context.l10n.profileNoVideosTitle,
        subtitle: isOwnProfile
            ? context.l10n.profileNoVideosOwnSubtitle
            : context.l10n.profileNoVideosOtherSubtitle,
      );
    } else {
      placeholder = null;
    }

    final isLoadingMore = feedState.isLoadingMore;
    final pendingInviteGroups = isOwnProfile && placeholder == null
        ? ref
              .watch(pendingCollaboratorInviteGroupsProvider)
              .maybeWhen(
                data: (groups) => groups,
                orElse: () => const <PendingCollaboratorInviteGroup>[],
              )
        : const <PendingCollaboratorInviteGroup>[];

    return BlocListener<ProfileFeedCubit, ProfileFeedState>(
      listenWhen: (_, current) =>
          _isSettled(current) && !current.hasLoadMoreError,
      listener: (_, _) => continuePagination(),
      child:
          placeholder ??
          CustomScrollView(
            key: _scrollViewKey,
            physics: const ClampingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: ProfileSeriesShelf(creatorPubkey: widget.userIdHex),
              ),
              if (pendingInviteGroups.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      children: [
                        for (final group in pendingInviteGroups)
                          Padding(
                            // Each banner owns a retry cubit; keep it with
                            // its group when another group clears or a newer
                            // one is inserted.
                            key: ValueKey(group.videoAddress),
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _PendingCollaboratorInviteBanner(
                              group: group,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (isOwnProfile && hasUnavailablePins)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: DivineButton(
                      label: context.l10n.profilePinReviewUnavailable,
                      type: DivineButtonType.secondary,
                      expanded: true,
                      leadingIcon: DivineIconName.warningCircle,
                      onPressed: () async {
                        final feedCubit = context.read<ProfileFeedCubit>();
                        await context.push(
                          RoutePaths.profileUnavailablePinsForNpub(
                            widget.userIdHex,
                          ),
                        );
                        // The recovery page runs its own cubit over the shared
                        // repository; pick up whatever it removed.
                        feedCubit.addIfOpen(
                          const ProfileFeedPinsReloadRequested(),
                        );
                      },
                    ),
                  ),
                ),
              SliverPadding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewPaddingOf(context).bottom,
                ),
                sliver: ProfileMasonryGrid(
                  childCount: tileCount,
                  aspectRatioOf: (index) => index < uploadingCount
                      ? profileTileAspectRatioForRatio(
                          activeUploads[index].aspectRatio,
                        )
                      : profileTileAspectRatioForVideo(
                          shownVideos[index - uploadingCount],
                        ),
                  itemBuilder: (context, index) {
                    if (index < uploadingCount) {
                      final upload = activeUploads[index];
                      return _VideoGridUploadingTile(
                        draftId: upload.draftId,
                        thumbnailPath: upload.thumbnailPath,
                      );
                    }
                    final video = shownVideos[index - uploadingCount];
                    final hidden = hiddenById[video.id];
                    if (hidden != null) {
                      return ProfilePrivateVideoTile(
                        entry: hidden,
                        index: index,
                        isPinned: feedState.isPinned(video),
                      );
                    }
                    return _VideoGridTile(
                      videoEvent: video,
                      userIdHex: widget.userIdHex,
                      index: index,
                      isPinned: feedState.isPinned(video),
                      viewerPubkey: currentUserPubkey,
                      onOwnerLongPress: () => _showOwnVideoActions(video),
                      onTap: (origin) => _onVideoTapped(
                        video,
                        displayedVideos: [
                          for (final shown in shownVideos)
                            if (!hiddenById.containsKey(shown.id)) shown,
                        ],
                        origin: origin,
                      ),
                    );
                  },
                ),
              ),
              if (isLoadingMore) const ProfileTabLoadingMoreSliver(),
              if (tileCount == 0 && feedState.hiddenReasons.isNotEmpty)
                SliverToBoxAdapter(
                  child: FilteredFeedNotice(
                    reasons: feedState.hiddenReasons,
                    compact: true,
                    onRetry: () => context.read<ProfileFeedCubit>().add(
                      const ProfileFeedRefreshRequested(),
                    ),
                  ),
                ),
            ],
          ),
    );
  }
}

class _VideoGridUploadingTile extends StatelessWidget {
  const _VideoGridUploadingTile({
    required this.draftId,
    required this.thumbnailPath,
  });

  final String draftId;
  final String? thumbnailPath;

  @override
  Widget build(BuildContext context) {
    // Subscribe to this specific upload's progress so the tile rebuilds on
    // every progress tick without the surrounding grid having to.
    //
    // Fallback returns 1.0 (not 0): this branch is reached only after the
    // bloc removes the upload from state on [PublishSuccess]. If the tile
    // renders one frame before the parent grid prunes it, animating the
    // spinner forward to full is correct; animating backward to empty
    // would briefly snap the spinner across a 200ms animation.
    final progress = context.select<BackgroundPublishBloc, double>((bloc) {
      for (final upload in bloc.state.uploads) {
        if (upload.draft.id == draftId) return upload.progress;
      }
      return 1.0;
    });
    final path = thumbnailPath;

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (path != null)
            Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ProfileTabThumbnailPlaceholder(),
            )
          else
            const ProfileTabThumbnailPlaceholder(),
          const ColoredBox(color: Color(0x66000000)),
          Center(child: PartialCircleSpinner(progress: progress)),
        ],
      ),
    );
  }
}

/// Individual video tile in the grid
class _VideoGridTile extends StatelessWidget {
  const _VideoGridTile({
    required this.videoEvent,
    required this.userIdHex,
    required this.index,
    required this.isPinned,
    required this.onTap,
    required this.viewerPubkey,
    required this.onOwnerLongPress,
  });

  final VideoEvent videoEvent;
  final String userIdHex;
  final int index;

  /// The creator pinned this video to the top of their profile.
  final bool isPinned;

  /// Opens the video, growing the player out of this tile.
  final ValueChanged<VideoTileOrigin?> onTap;

  /// The signed-in viewer, or `null` when no one is signed in.
  final String? viewerPubkey;

  /// Opens the own-video actions sheet; the tile wires it only for the owner.
  final VoidCallback onOwnerLongPress;

  @override
  Widget build(BuildContext context) => OwnerVideoActionsTile(
    video: videoEvent,
    viewerPubkey: viewerPubkey,
    index: index,
    onTap: () => onTap(VideoTileOrigin.captureVideo(context, videoEvent)),
    onOwnerLongPress: onOwnerLongPress,
    // Read after the label ("Video thumbnail 2, Pinned"): the badge itself
    // is decorative, so this is the only way a screen reader learns of the
    // pin.
    value: isPinned ? context.l10n.profileVideoPinnedValue : null,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: DecoratedBox(
        decoration: BoxDecoration(color: context.vineColors.card),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ProfileVideoThumbnail(
              video: videoEvent,
              fadeInDuration: const Duration(milliseconds: 120),
            ),
            if (isPinned)
              const ProfileTileBadges(icons: [DivineIconName.pushPin]),
          ],
        ),
      ),
    ),
  );
}

class _PendingCollaboratorInviteBanner extends ConsumerWidget {
  const _PendingCollaboratorInviteBanner({required this.group});

  final PendingCollaboratorInviteGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = this.group;
    final title = group.title?.trim();
    return BlocProvider(
      key: ValueKey(ref.watch(collaboratorInviteRecoveryRepositoryProvider)),
      create: (_) => PendingCollaboratorInviteBannerCubit(
        ref.read(collaboratorInviteRecoveryRepositoryProvider),
      ),
      child:
          BlocListener<
            PendingCollaboratorInviteBannerCubit,
            PendingCollaboratorInviteBannerState
          >(
            listenWhen: (previous, current) =>
                previous.feedback != current.feedback &&
                current.feedback !=
                    PendingCollaboratorInviteBannerFeedback.none,
            listener: (context, state) {
              final messenger = ScaffoldMessenger.maybeOf(context);
              if (messenger == null) return;
              final l10n = context.l10n;
              final message = switch (state.feedback) {
                PendingCollaboratorInviteBannerFeedback.retryUnavailable =>
                  l10n.profileCollaboratorInviteRetryUnavailable,
                PendingCollaboratorInviteBannerFeedback.retryCompleted =>
                  state.remainingInviteCount == 0 &&
                          state.blockedInviteCount > 0
                      ? l10n.profileCollaboratorInviteBlockedResult(
                          state.blockedInviteCount,
                        )
                      : l10n.profileCollaboratorInviteRetryResult(
                          state.remainingInviteCount,
                        ),
                PendingCollaboratorInviteBannerFeedback.none => null,
              };
              if (message == null) return;
              messenger.showSnackBar(
                SnackBar(
                  content: Text(message),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child:
                BlocBuilder<
                  PendingCollaboratorInviteBannerCubit,
                  PendingCollaboratorInviteBannerState
                >(
                  builder: (context, state) {
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.vineColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(
                          _PendingInviteBannerTokens.borderRadius,
                        ),
                        border: Border.all(
                          color: context.vineColors.outlineMuted,
                          width: _PendingInviteBannerTokens.borderWidth,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(
                          _PendingInviteBannerTokens.padding,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                top: _PendingInviteBannerTokens.iconTopPadding,
                              ),
                              child: ExcludeSemantics(
                                child: DivineIcon(
                                  icon: DivineIconName.envelopeSimple,
                                  color: context.vineColors.accentPositive,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(
                              width: _PendingInviteBannerTokens.contentSpacing,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n
                                        .profileCollaboratorInvitePendingHeadline(
                                          group.inviteCount,
                                        ),
                                    style: VineTheme.titleMediumFont(
                                      color: context.vineColors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(
                                    height:
                                        _PendingInviteBannerTokens.textSpacing,
                                  ),
                                  Text(
                                    title == null || title.isEmpty
                                        ? context
                                              .l10n
                                              .profileCollaboratorInvitePendingDetail
                                        : context.l10n
                                              .profileCollaboratorInvitePendingDetailWithTitle(
                                                title,
                                              ),
                                    style: VineTheme.bodySmallFont(
                                      color:
                                          context.vineColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(
                              width: _PendingInviteBannerTokens.contentSpacing,
                            ),
                            DivineButton(
                              label: state.isRetrying
                                  ? context
                                        .l10n
                                        .profileCollaboratorInviteRetryingAction
                                  : context
                                        .l10n
                                        .profileCollaboratorInviteRetryAction,
                              size: DivineButtonSize.small,
                              onPressed: state.isRetrying
                                  ? null
                                  : () {
                                      runDetached(
                                        context
                                            .read<
                                              PendingCollaboratorInviteBannerCubit
                                            >()
                                            .retry(group),
                                        'retry collaborator invite',
                                        logName: 'ProfileVideosGrid',
                                        category: LogCategory.ui,
                                      );
                                    },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          ),
    );
  }
}

abstract final class _PendingInviteBannerTokens {
  static const double borderRadius = 18;
  static const double borderWidth = 1.5;
  static const double padding = 14;
  static const double iconTopPadding = 2;
  static const double contentSpacing = 12;
  static const double textSpacing = 4;
}
