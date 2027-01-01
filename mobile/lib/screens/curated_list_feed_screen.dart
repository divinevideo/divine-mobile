// ABOUTME: Screen for displaying videos from a curated NIP-51 kind 30005 list
// ABOUTME: Hero header + masonry grid, owner actions sheet, manage-posts mode

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart'
    show
        TargetPlatform,
        ValueListenable,
        defaultTargetPlatform,
        kIsWeb,
        listEquals;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/curated_list_manage_posts/curated_list_manage_posts_cubit.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/series_start_nudge_provider.dart';
import 'package:openvine/providers/video_address_lookup.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/utils/curated_list_revision.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/list_video_order.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/platform_support.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/utils/share_list_link.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/follow_list_button.dart';
import 'package:openvine/widgets/icon_button_spinner.dart';
import 'package:openvine/widgets/list_action_buttons.dart';
import 'package:openvine/widgets/list_author_byline.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_sheet.dart';
import 'package:openvine/widgets/list_owner_action_tile.dart';
import 'package:openvine/widgets/list_playback_layers.dart';
import 'package:openvine/widgets/list_video_player_mode.dart';
import 'package:openvine/widgets/relay_gap_message.dart';
import 'package:openvine/widgets/report_content_dialog.dart';
import 'package:openvine/widgets/rounded_grid_viewport.dart';
import 'package:openvine/widgets/series/series_episode_strip.dart';
import 'package:openvine/widgets/series/series_notify_bell_scope.dart';
import 'package:openvine/widgets/series/series_video_save_sheet.dart';
import 'package:openvine/widgets/share_list_button.dart';
import 'package:openvine/widgets/video_feed_item/series_chip.dart';
import 'package:unified_logger/unified_logger.dart';

/// Owner actions offered by the `...` bottom sheet.
enum _CuratedListAction { editInfo, saveVideo, delete, report }

class CuratedListFeedScreen extends ConsumerStatefulWidget {
  /// Route name for this screen.
  static const routeName = 'list';

  /// Base path for list routes.
  static const String basePath = RoutePaths.curatedListFeedBase;

  /// Path for this route.
  static const path = '/list/:listId';

  /// Build path for a specific list.
  static String pathForId(String listId) =>
      RoutePaths.curatedListFeedForId(listId);

  const CuratedListFeedScreen({
    required this.listId,
    required this.listName,
    this.videoIds,
    this.authorPubkey,
    this.discoveredList,
    this.initialListIndex,
    super.key,
  });

  final String listId;
  final String listName;

  /// Optional video IDs to display directly (for discovered lists not in local storage)
  final List<String>? videoIds;

  /// Optional author pubkey to display who created the list
  final String? authorPubkey;

  /// The relay-resolved list for a deep link the local store doesn't hold.
  ///
  /// Share and the hero's description/visibility read the list record, and
  /// without this they would stay hidden until a Follow caches it — which
  /// breaks re-sharing the share URL itself. Local storage wins when the
  /// list is there, except while a newer opened revision plays.
  final CuratedList? discoveredList;

  /// The position in the list to start playback at, as a link's `play`
  /// parameter asks; null opens the grid.
  ///
  /// It is a position in the list as stored, not in the order shown or in the
  /// videos that resolved, so it waits for that video. The screen stays on the
  /// grid rather than playing another one when that video, or that position,
  /// does not exist, or when the list is a series and that video is not one of
  /// its episodes.
  final int? initialListIndex;

  @override
  ConsumerState<CuratedListFeedScreen> createState() =>
      _CuratedListFeedScreenState();
}

class _CuratedListFeedScreenState extends ConsumerState<CuratedListFeedScreen> {
  String? _activeVideoId;

  /// [CuratedListFeedScreen.initialListIndex] until playback opens there or
  /// the viewer moves on: backing out, tapping a video, managing the posts or
  /// refreshing.
  late int? _pendingListIndex = widget.initialListIndex;

  bool _isTogglingSubscription = false;

  /// Deleting asks every relay first, which takes up to 20 seconds when one of
  /// them stays silent.
  bool _isDeletingList = false;

  /// The videos the open player plays. While the next source loads they stay
  /// up, so switching sources neither restarts the episode nor, once the
  /// player closes, empties the grid it returns to.
  List<VideoEvent>? _playingVideos;

  /// Keeps a discovered list on its navigation-time ids while fullscreen
  /// playback stays open so following from the player never swaps in a partial
  /// or differently-ordered stored stream mid-episode. Once playback closes,
  /// the grid shows the stored list if there is one.
  bool _pinFrozenSourceWhilePlaying = false;

  /// The video the player moved on to, for the grid behind it to follow.
  final _revealedVideo = ValueNotifier<VideoEvent?>(null);

  /// Live while manage-posts mode is active; each entry into the mode gets a
  /// fresh cubit so the captured service never outlives its auth session.
  CuratedListManagePostsCubit? _manageCubit;

  bool get _managing => _manageCubit != null;

  /// The navigation-time ids to read, in the order and with the episode filter
  /// that [curatedListVideoEventsProvider] applies to a stored list. Kept per
  /// widget, because [videoEventsByIdsProvider] is keyed by the list instance.
  late List<String>? _frozenIdsToLoad = _idsToLoad(widget);

  static List<String>? _idsToLoad(CuratedListFeedScreen widget) {
    final ids = widget.videoIds;
    final list = widget.discoveredList;
    if (ids == null || list == null) return ids;
    if (list.isSeries) return ListVideoOrder.episodeReferencesOf(list, ids);
    return list.inPlayOrder(ids);
  }

  @override
  void didUpdateWidget(CuratedListFeedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoIds != oldWidget.videoIds ||
        widget.discoveredList != oldWidget.discoveredList) {
      _frozenIdsToLoad = _idsToLoad(widget);
    }
  }

  @override
  void dispose() {
    if (_manageCubit case final cubit?) {
      _closeManageCubit(cubit);
    }
    _revealedVideo.dispose();
    super.dispose();
  }

  void _closeManageCubit(CuratedListManagePostsCubit cubit) {
    runDetached(
      cubit.close(),
      'close list management',
      logName: 'CuratedListFeedScreen',
      category: LogCategory.ui,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Frozen navigation-time ids serve lists the local store cannot resolve,
    // an open player, and a newer opened revision that holds the requested
    // video. Otherwise the store is the source of truth: removal and refresh
    // invalidate providers this screen never watches, and tiles stick (#8453
    // review).
    final localList = _localList();
    final frozenIds = _frozenIdsToLoad;
    // Only an open player keeps the source it started from.
    if (_activeVideoId == null) _pinFrozenSourceWhilePlaying = false;
    final openedNewerRevision =
        frozenIds != null &&
        _activeVideoId == null &&
        _openedNewerRevisionThan(localList);
    final requested = _requestedReference(
      canUseStoredPosition: !openedNewerRevision,
    );
    var playsNewerRevision = false;
    var awaitsNewerRevision = false;
    if (openedNewerRevision && requested != null) {
      final opened = ref.watch(videoEventsByIdsProvider(frozenIds));
      final videos = opened.isLoading || opened.hasError ? null : opened.value;
      playsNewerRevision =
          videos != null && _indexOfRequested(requested, videos) != null;
      awaitsNewerRevision =
          !playsNewerRevision &&
          !opened.hasError &&
          !ref.watch(videoEventsByIdsSettledProvider(frozenIds));
    }
    final useFrozenIds =
        frozenIds != null &&
        (localList == null ||
            _pinFrozenSourceWhilePlaying ||
            playsNewerRevision);
    final videosAsync = useFrozenIds
        ? ref.watch(videoEventsByIdsProvider(frozenIds))
        : ref.watch(curatedListVideoEventsProvider(_cacheListId));
    final list = useFrozenIds
        ? widget.discoveredList ?? localList
        : localList ?? widget.discoveredList;
    final activeVideoId = _activeVideoId;
    final playingVideos = _playingVideos;
    final keepsPlayingVideos =
        playingVideos != null && !videosAsync.hasValue && !videosAsync.hasError;
    final videos = keepsPlayingVideos
        ? playingVideos
        : videosAsync.hasError
        ? null
        : videosAsync.value;
    final pendingIndex =
        requested != null &&
            !awaitsNewerRevision &&
            videos != null &&
            !videosAsync.isLoading
        ? _indexOfRequested(requested, videos)
        : null;
    if (useFrozenIds && (activeVideoId != null || pendingIndex != null)) {
      _pinFrozenSourceWhilePlaying = true;
    }
    if (pendingIndex != null) _keepPendingPlayback(videos![pendingIndex].id);
    final activeVideoIndex = activeVideoId == null
        ? pendingIndex
        : videos?.indexWhere((video) => video.id == activeVideoId);
    _playingVideos = activeVideoIndex != null || keepsPlayingVideos
        ? videos
        : null;

    final serviceAsync = ref.watch(curatedListsStateProvider);
    final service = ref.read(curatedListsStateProvider.notifier).service;
    final isOwned =
        serviceAsync.whenOrNull(
          data: (_) => service?.isOwnedList(_cacheListId),
        ) ??
        false;
    final isSubscribed =
        serviceAsync.whenOrNull(
          data: (_) => service?.isSubscribedToList(_cacheListId),
        ) ??
        false;
    final series = list != null && list.isSeries ? list : null;
    // A private series seals its episodes, so none can be added to it.
    final canAddEpisodes =
        isOwned &&
        (series?.isPublic ?? false) &&
        ref.watch(canPostIntoSeriesProvider);
    // The editor can remove unavailable episodes by their stored references.
    // Only the grid requires successfully loaded video tiles.
    final useEpisodeEditor =
        isOwned &&
        series != null &&
        ref.watch(isFeatureEnabledProvider(FeatureFlag.manageSeriesEpisodes));
    final canManagePosts = useEpisodeEditor
        ? canAddEpisodes || series.seriesEpisodes.isNotEmpty
        : !videosAsync.hasError &&
              videosAsync.hasValue &&
              (canAddEpisodes || videosAsync.requireValue.isNotEmpty);
    final isShareable = (list?.isPublic ?? false) && list?.pubkey != null;
    final reportTarget = _reportTarget(
      list: list,
      // Until the store loads, a list cannot be known not to be your own.
      isOwnedKnown: serviceAsync.hasValue && !isOwned,
    );

    final PreferredSizeWidget appBar;
    if (_managing) {
      appBar = DiVineAppBar(
        titleWidget: Text(
          list?.name ?? widget.listName,
          style: VineTheme.titleLargeFont(color: context.vineColors.onNav),
        ),
        showBackButton: true,
        onBackPressed: _exitManageMode,
      );
    } else {
      appBar = DiVineAppBar(
        // The list title lives in the hero header below, so this bar is
        // intentionally title-less; the empty widget satisfies the app bar's
        // title-or-titleWidget contract without rendering anything.
        titleWidget: const SizedBox.shrink(),
        showBackButton: true,
        // safePop: on a cold-start deep link this screen can be the only
        // route, and a raw pop would throw GoError.
        onBackPressed: context.safePop,
        customActions: [if (_isDeletingList) const IconButtonSpinner()],
        actions: [
          if (isOwned && !_isDeletingList)
            DiVineAppBarAction(
              icon: SvgIconSource(DivineIconName.dotsThree.assetPath),
              onPressed: _showOwnerActions,
              tooltip: context.l10n.curatedListActionsTooltip,
            )
          else if (reportTarget != null && !_isDeletingList)
            DiVineAppBarAction(
              icon: SvgIconSource(DivineIconName.dotsThree.assetPath),
              onPressed: () => _showViewerActions(
                target: reportTarget,
                title: list?.name ?? widget.listName,
              ),
              tooltip: context.l10n.curatedListActionsTooltip,
            ),
        ],
      );
    }

    // Someone else's private list opens only from a raw address and its
    // videos are sealed to its author, so there is nothing to follow or share.
    final isOthersPrivateList = !isOwned && list != null && !list.isPublic;
    // Not owned in the store does not mean someone else's: a link can
    // run ahead of sync, and Search opens an unclaimed draft under the
    // viewer's own pubkey. A list followed before its author made it
    // private keeps Following, so the follower can still unfollow it.
    final isViewersOwn =
        isOwned || _isViewer(list?.pubkey ?? widget.authorPubkey);
    final canFollow =
        !isOwned &&
        !_isViewer(widget.authorPubkey) &&
        (!isOthersPrivateList || isSubscribed);
    final headerButtons = <Widget>[
      if (isOwned)
        DivineButton(
          label: context.l10n.listManageButton,
          semanticLabel: context.l10n.listManageVideosAction,
          type: DivineButtonType.secondary,
          leadingIcon: DivineIconName.listChecks,
          expanded: true,
          onPressed: canManagePosts && !_isDeletingList
              ? (useEpisodeEditor ? _openEpisodeEditor : _enterManageMode)
              : null,
        ),
      if (canFollow)
        FollowListButton(
          isFollowing: isSubscribed,
          isBusy: _isTogglingSubscription,
          onPressed: _toggleSubscription,
        ),
      if (isShareable) ShareListButton(onPressed: _shareList),
    ];

    // A series' own episodes play here without a chip opening it again.
    final page = PlayingListScope(
      authorPubkey: list?.pubkey ?? widget.authorPubkey,
      listId: widget.listId,
      child: SeriesNotifyBellScope(
        series: series,
        builder: (seriesFollow) => ListPlaybackLayers(
          list: Scaffold(
            // One surface for app bar, hero, and grid — the design renders the
            // whole list page on bg/surface (the nav token), not the black
            // screen background.
            backgroundColor: context.vineColors.nav,
            appBar: appBar,
            body: _ListBody(
              videosAsync: keepsPlayingVideos
                  ? AsyncData(playingVideos)
                  : videosAsync,
              manageCubit: _manageCubit,
              series: series,
              header: _ListHeroHeader(
                name: list?.name ?? widget.listName,
                videoCount:
                    series?.seriesEpisodes.length ??
                    list?.videoEventIds.length ??
                    widget.videoIds?.length ??
                    0,
                description: list?.description,
                authorPubkey: isOwned
                    ? null
                    : widget.authorPubkey ?? list?.pubkey,
                isPublic: list?.isPublic,
                onAuthorTap: _openAuthorProfile,
                actions: headerButtons,
              ),
              revealedVideo: _revealedVideo,
              onVideoTap: (videoList, index) {
                final selected = videoList[index];
                Log.info(
                  'Tapped video in curated list: ${selected.id}',
                  category: LogCategory.ui,
                );
                setState(() {
                  // A relay can insert a video before the next frame opens playback.
                  _activeVideoId = selected.id;
                  _pendingListIndex = null;
                });
              },
              onRefresh: _refreshListVideos,
            ),
            bottomNavigationBar: _manageCubit == null
                ? null
                : _ManageBar(
                    cubit: _manageCubit!,
                    onAddEpisodes: canAddEpisodes ? _addEpisodes : null,
                  ),
          ),
          player: activeVideoIndex == null || videos == null
              ? null
              : Scaffold(
                  backgroundColor: context.vineColors.nav,
                  body: _ListPlayback(
                    videos: videos,
                    activeVideoIndex: activeVideoIndex,
                    listName: widget.listName,
                    series: series,
                    offersSeriesStart: !isViewersOwn,
                    seriesFollow: seriesFollow,
                    onExit: _exitVideoMode,
                    onVideoShown: (video) => _revealedVideo.value = video,
                  ),
                ),
        ),
      ),
    );

    final cubit = _manageCubit;
    if (cubit == null) {
      return page;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _exitManageMode();
      },
      child:
          BlocListener<
            CuratedListManagePostsCubit,
            CuratedListManagePostsState
          >(
            bloc: cubit,
            listenWhen: (previous, current) =>
                previous.status != current.status &&
                (current.status == CuratedListManagePostsStatus.success ||
                    current.status == CuratedListManagePostsStatus.failure),
            listener: _onRemovalFinished,
            child: page,
          ),
    );
  }

  /// The video waiting to open, or null when none is or the list has no such
  /// position.
  ///
  /// The position counts in the order the list is stored in, not the one it
  /// shows, and in the list that was opened, whatever the stored one has. The
  /// stored list decides only when it may know better: nothing was opened, or
  /// that list is older and too short.
  String? _requestedReference({required bool canUseStoredPosition}) {
    final position = _pendingListIndex;
    if (_activeVideoId != null || position == null || position < 0) return null;
    final opened = widget.videoIds?.elementAtOrNull(position);
    if (opened != null || !canUseStoredPosition) return opened;
    return _localList()?.videoEventIds.elementAtOrNull(position);
  }

  bool _openedNewerRevisionThan(CuratedList? localList) {
    final opened = widget.discoveredList;
    return opened != null &&
        localList != null &&
        isNewerListRevision(
          relayRevisionOf(opened),
          relayRevisionOf(localList),
        );
  }

  void _exitVideoMode() {
    _revealedVideo.value = null;
    setState(() {
      _activeVideoId = null;
      _pendingListIndex = null;
    });
  }

  /// Where the video [reference] names sits in [videos], or null while it has
  /// not resolved, or when it never will.
  int? _indexOfRequested(String reference, List<VideoEvent> videos) {
    final index = ListVideoOrder.indexOfReference(
      reference,
      videos,
      isEligible: ref.watch(curatedListPlaybackEligibilityProvider),
    );
    return index < 0 ? null : index;
  }

  /// Holds playback once the pending position has opened, so that a later
  /// emission of the list, such as a reload after a block, does not drop the
  /// viewer back to the grid.
  void _keepPendingPlayback(String id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pendingListIndex == null || _activeVideoId != null) {
        return;
      }
      setState(() {
        _activeVideoId = id;
        _pendingListIndex = null;
      });
    });
  }

  void _openAuthorProfile(String authorPubkey) {
    final npub = NostrKeyUtils.encodePubKey(authorPubkey);
    runDetached(
      OtherProfileRouteData(npub: npub).push<void>(context),
      'open list author profile',
      logName: 'CuratedListFeedScreen',
      category: LogCategory.ui,
    );
  }

  void _openEpisodeEditor() {
    runDetached(
      _manageEpisodes(),
      'manage the episodes of a series',
      logName: 'CuratedListFeedScreen',
      category: LogCategory.ui,
    );
  }

  Future<void> _manageEpisodes() async {
    final list = _localList();
    final author = list?.pubkey;
    if (list == null || author == null) return;
    final saved = await ManageSeriesEpisodesRouteData(
      pubkey: author,
      listId: list.id,
    ).push<bool>(context);
    if (!mounted) return;
    if (!listEquals(list.videoEventIds, _localList()?.videoEventIds)) {
      _refreshListVideos();
    }
    if (saved != true) return;
    final message = context.l10n.seriesManageEpisodesSuccess;
    announceDetached(
      context,
      message,
      description: 'announce arranged episodes',
      logName: 'CuratedListFeedScreen',
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(DivineSnackbarContainer.snackBar(message));
  }

  void _enterManageMode() {
    final service = ref.read(curatedListsStateProvider.notifier).service;
    if (service == null || _managing) {
      return;
    }
    setState(() {
      _pendingListIndex = null;
      _manageCubit = CuratedListManagePostsCubit(
        service: service,
        listId: widget.listId,
        resolveVideoAddresses: (eventIds) => lookUpVideoAddresses(
          ref.read(videosRepositoryProvider),
          eventIds,
        ),
      );
    });
    announceDetached(
      context,
      context.l10n.listManageVideosAction,
      description: 'announce list management',
      logName: 'CuratedListFeedScreen',
    );
  }

  void _exitManageMode() {
    final cubit = _manageCubit;
    if (cubit == null) {
      return;
    }
    // Closing mid-removal drops the terminal emit while the publishes keep
    // going: no refresh, no snackbar, stale grid. Hold the mode until the
    // batch settles — the remove bar is already showing its progress.
    if (cubit.state.status == CuratedListManagePostsStatus.removing) {
      return;
    }
    setState(() {
      _manageCubit = null;
    });
    _closeManageCubit(cubit);
  }

  /// Opens the picker that adds published videos to this series, and shows
  /// the ones it added.
  Future<void> _addEpisodes() async {
    final list = _localList();
    final author = list?.pubkey;
    if (list == null || author == null) return;
    final added = await AddSeriesEpisodesRouteData(
      pubkey: author,
      listId: list.id,
    ).push<int>(context);
    if (!mounted) return;
    if (added != null ||
        !listEquals(list.videoEventIds, _localList()?.videoEventIds)) {
      _refreshListVideos();
    }
    if (added == null) return;
    _exitManageMode();
    final message = context.l10n.seriesAddEpisodesSuccess(added);
    announceDetached(
      context,
      message,
      description: 'announce added episodes',
      logName: 'CuratedListFeedScreen',
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(DivineSnackbarContainer.snackBar(message));
  }

  /// Drop both cached layers: the id-list provider and the video stream
  /// that watches it. Invalidating only the stream re-runs it against the
  /// id provider's cached value, which is how a removed post kept its
  /// tile on screen.
  void _refreshListVideos() {
    _pendingListIndex = null;
    ref
      ..invalidate(curatedListVideosProvider(_cacheListId))
      ..invalidate(curatedListVideoEventsProvider(_cacheListId));
    // The discovered-list path watches the frozen-ids provider instead, and
    // Retry after a fetch error has to re-run that one.
    if (_frozenIdsToLoad case final ids?) {
      ref.invalidate(videoEventsByIdsProvider(ids));
    }
  }

  void _onRemovalFinished(
    BuildContext context,
    CuratedListManagePostsState state,
  ) {
    final failed = state.status == CuratedListManagePostsStatus.failure;
    // On failure some removals may still have landed, so refresh either way.
    _refreshListVideos();
    final message = failed
        ? context.l10n.listRemoveVideosFailure(state.failedCount)
        : context.l10n.listRemoveVideosSuccess(state.removedCount);
    announceDetached(
      context,
      message,
      description: 'announce list removal',
      logName: 'CuratedListFeedScreen',
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(DivineSnackbarContainer.snackBar(message, error: failed));
    _exitManageMode();
  }

  /// Whether [pubkey] is the signed-in viewer's.
  bool _isViewer(String? pubkey) {
    if (pubkey == null) return false;
    final viewer = ref.watch(authServiceProvider).currentPublicKeyHex;
    return viewer != null && viewer.toLowerCase() == pubkey.toLowerCase();
  }

  /// What a report on someone else's list names, or null when it cannot be
  /// reported yet: the viewer's own list (reporting it stays disabled, as it
  /// is for videos), or a list with no known author.
  ///
  /// A list opened from search carries no record, so its current event is
  /// looked up by author and d tag, the same lookup a shared link uses.
  ({String eventId, String author})? _reportTarget({
    required CuratedList? list,
    required bool isOwnedKnown,
  }) {
    final author = list?.pubkey ?? widget.authorPubkey;
    if (!isOwnedKnown || author == null) return null;
    // Deep links can resolve an owned list before background sync adds it
    // to the local store; an absent entry does not mean someone else owns it.
    if (_isViewer(author)) return null;
    final eventId =
        list?.nostrEventId ??
        ref
            .watch(
              publicCuratedListProvider(
                authorPubkey: author,
                listId: widget.listId,
              ),
            )
            .value
            ?.nostrEventId;
    return eventId == null ? null : (eventId: eventId, author: author);
  }

  Future<void> _showViewerActions({
    required ({String eventId, String author}) target,
    required String title,
  }) async {
    final action = await VineBottomSheet.show<_CuratedListAction>(
      context: context,
      expanded: false,
      scrollable: false,
      children: [
        ListOwnerActionTile(
          identifier: 'list_report_option',
          label: context.l10n.listReportAction,
          icon: DivineIconName.flag,
          action: _CuratedListAction.report,
        ),
      ],
    );
    if (!mounted || action != _CuratedListAction.report) return;
    await ReportContentDialog.showForList(
      context,
      kind: ReportedListKind.videos,
      eventId: target.eventId,
      authorPubkey: target.author,
      dTag: widget.listId,
      title: title,
    );
  }

  /// Keep existing local IDs usable, but never let another author's same
  /// d-tag satisfy an author-scoped route. New discovered records are cached
  /// under their coordinate so following them cannot select a colliding list.
  String get _cacheListId {
    final author = widget.authorPubkey;
    if (author == null) return widget.listId;
    final local = ref
        .read(curatedListsStateProvider.notifier)
        .service
        ?.getListById(widget.listId);
    if (local?.pubkey == author) return widget.listId;
    return '$author:${widget.listId}';
  }

  CuratedList? _localList() => ref
      .read(curatedListsStateProvider.notifier)
      .service
      ?.getListById(_cacheListId);

  Future<void> _showOwnerActions() async {
    final list = _localList();
    final isSeries = list?.isSeries ?? false;
    // One episode is a single video, which its own share menu saves. The web
    // has neither the renderer nor a gallery.
    final canSaveVideo = isSeries && !kIsWeb && list!.seriesEpisodes.length > 1;
    final action = await VineBottomSheet.show<_CuratedListAction>(
      context: context,
      expanded: false,
      scrollable: false,
      children: [
        ListOwnerActionTile(
          identifier: 'list_edit_info_option',
          label: isSeries
              ? context.l10n.seriesEditInfoAction
              : context.l10n.listEditInfoAction,
          icon: DivineIconName.info,
          action: _CuratedListAction.editInfo,
        ),
        if (canSaveVideo)
          ListOwnerActionTile(
            identifier: 'series_save_as_one_video_option',
            label: context.l10n.seriesSaveVideoAction,
            icon: DivineIconName.downloadSimple,
            action: _CuratedListAction.saveVideo,
          ),
        ListOwnerActionTile(
          identifier: 'list_delete_option',
          label: isSeries
              ? context.l10n.seriesDeleteAction
              : context.l10n.listDeleteAction,
          icon: DivineIconName.trash,
          action: _CuratedListAction.delete,
          isDestructive: true,
        ),
      ],
    );

    if (!mounted || action == null) {
      return;
    }
    switch (action) {
      case _CuratedListAction.editInfo:
        await _editList();
      case _CuratedListAction.saveVideo:
        await showSeriesVideoSaveSheet(
          context,
          ref,
          series: list!,
          listId: _cacheListId,
        );
      case _CuratedListAction.delete:
        await _confirmDeleteList();
      case _CuratedListAction.report:
        // Not offered on the owner's sheet: you cannot report your own list.
        break;
    }
  }

  Future<void> _editList() async {
    final list = _localList();
    if (list == null) return;
    await showListInfoSheet(context, existingList: list);
  }

  Future<void> _shareList() async {
    final list = _localList() ?? widget.discoveredList;
    final authorPubkey = list?.pubkey;
    if (list == null || !list.isPublic || authorPubkey == null) return;

    await shareListLink(
      context,
      name: list.name,
      path: CuratedListByAuthorScreen.pathFor(
        pubkey: authorPubkey,
        listId: list.id,
      ),
    );
  }

  Future<void> _confirmDeleteList() async {
    final l10n = context.l10n;
    final isSeries = _localList()?.isSeries ?? false;
    final shouldDelete = isSeries
        ? await _confirmDeleteSeries()
        : await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              backgroundColor: context.vineColors.surfaceContainer,
              title: Text(
                l10n.curatedListDeleteConfirmTitle,
                style: VineTheme.titleMediumFont(
                  color: context.vineColors.primaryText,
                ),
              ),
              content: Text(
                l10n.curatedListDeleteConfirmBody,
                style: VineTheme.bodyMediumFont(
                  color: context.vineColors.secondaryText,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => dialogContext.popModalIfMounted(false),
                  child: Text(
                    l10n.commonCancel,
                    style: VineTheme.labelMediumFont(
                      color: context.vineColors.secondaryText,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => dialogContext.popModalIfMounted(true),
                  child: Text(
                    l10n.commonDelete,
                    style: VineTheme.labelMediumFont(color: VineTheme.error),
                  ),
                ),
              ],
            ),
          );

    if (shouldDelete != true || !mounted) {
      return;
    }

    await _deleteOwnedList(isSeries: isSeries);
  }

  /// Asks in a sheet, as removing one of its episodes does.
  Future<bool?> _confirmDeleteSeries() {
    final l10n = context.l10n;
    final navigator = Navigator.of(context, rootNavigator: true);
    return VineBottomSheetPrompt.show<bool>(
      context: context,
      sticker: .videoClapBoard,
      title: l10n.seriesDeleteConfirmTitle,
      subtitle: l10n.seriesDeleteConfirmBody,
      primaryButtonText: l10n.commonDelete,
      onPrimaryPressed: () => navigator.pop(true),
      secondaryButtonText: l10n.commonCancel,
      onSecondaryPressed: navigator.pop,
    );
  }

  Future<void> _deleteOwnedList({required bool isSeries}) async {
    final service = ref.read(curatedListsStateProvider.notifier).service;
    // The last try may still say that nothing was changed.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _isDeletingList = true);
    RelayGap? relayGap;
    final bool didDelete;
    try {
      didDelete =
          await service?.deleteOwnedList(
            widget.listId,
            onRelayGap: (gap) => relayGap = gap,
          ) ??
          false;
    } finally {
      if (mounted) setState(() => _isDeletingList = false);
    }

    if (!mounted) {
      return;
    }

    if (!didDelete) {
      if (relayGap case final gap?) {
        showRelayGapSnackBar(context, gap);
        return;
      }
      final message = isSeries
          ? context.l10n.seriesDeleteFailed
          : context.l10n.curatedListDeleteFailed;
      announceDetached(
        context,
        message,
        description: 'announce list deletion failure',
        logName: 'CuratedListFeedScreen',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: VineTheme.error),
      );
      return;
    }

    final message = context.l10n.curatedListDeletedSnack;
    announceDetached(
      context,
      message,
      description: 'announce list deletion',
      logName: 'CuratedListFeedScreen',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: VineTheme.vineGreen),
    );

    if (context.canPop()) {
      context.pop();
    }
  }

  Future<void> _toggleSubscription() async {
    final service = ref.read(curatedListsStateProvider.notifier).service;
    if (service == null || _isTogglingSubscription) {
      return;
    }
    final openingOwner = ref.read(authServiceProvider).currentPublicKeyHex;
    bool isSessionCurrent() =>
        mounted &&
        ref.read(authServiceProvider).currentPublicKeyHex == openingOwner &&
        identical(
          ref.read(curatedListsStateProvider.notifier).service,
          service,
        );

    setState(() {
      _isTogglingSubscription = true;
    });

    try {
      final wasSubscribed = service.isSubscribedToList(_cacheListId);
      final bool didUpdate;
      if (wasSubscribed) {
        didUpdate = await service.unsubscribeFromList(_cacheListId);
      } else {
        // Prefer the relay-resolved record: the synthetic fallback has no
        // description or image, and whatever subscribes here is what the
        // cache serves from then on.
        final list =
            _localList() ??
            widget.discoveredList ??
            CuratedList(
              id: widget.listId,
              name: widget.listName,
              pubkey: widget.authorPubkey,
              videoEventIds: widget.videoIds ?? const [],
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            );
        didUpdate = await service.subscribeToList(_cacheListId, list);
      }
      if (!isSessionCurrent()) return;
      if (!didUpdate) {
        _showSubscriptionFailure();
        return;
      }
      Log.info(
        '${wasSubscribed ? 'Unsubscribed from' : 'Subscribed to'} list: '
        '${widget.listName}',
        category: LogCategory.ui,
      );
    } catch (e) {
      Log.error('Failed to toggle subscription: $e', category: LogCategory.ui);
      if (isSessionCurrent()) _showSubscriptionFailure();
    } finally {
      if (mounted) {
        setState(() {
          _isTogglingSubscription = false;
        });
      }
    }
  }

  void _showSubscriptionFailure() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.discoverListsFailedToUpdateSubscription),
        backgroundColor: VineTheme.likeRed,
      ),
    );
  }
}

/// The list page below the app bar: the grid with the hero header.
///
/// The header stays mounted whatever state the videos are in, so Follow and
/// Share remain usable while they load or after they fail; only the area
/// under the header switches between the grid, a spinner and the error.
class _ListBody extends ConsumerWidget {
  const _ListBody({
    required this.videosAsync,
    required this.manageCubit,
    required this.series,
    required this.header,
    required this.revealedVideo,
    required this.onVideoTap,
    required this.onRefresh,
  });

  final AsyncValue<List<VideoEvent>> videosAsync;
  final CuratedListManagePostsCubit? manageCubit;

  /// The list when it is a series, so its tiles show their episode numbers;
  /// null for any other list.
  final CuratedList? series;

  final Widget header;

  /// See [ComposableVideoGrid.revealedVideo].
  final ValueListenable<VideoEvent?> revealedVideo;
  final void Function(List<VideoEvent> videoList, int index) onVideoTap;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // An error routes to the error view even when a previous value is kept,
    // while a reload keeps the current grid on screen instead of flashing
    // the spinner and resetting scroll (#5104).
    final videos = videosAsync.hasError ? null : videosAsync.value;
    if (videos != null) {
      ref
          .read(screenAnalyticsServiceProvider)
          .markDataLoaded(
            PageLoadObserver.screenNameOf(context),
            dataMetrics: {'video_count': videos.length},
          );
    }

    final episodeNumberOf = series == null ? null : _episodeNumberOf;
    // The system navigation bar covers the grid's end. While managing, the
    // button bar stands above it and this inset is zero.
    final gridPadding = EdgeInsets.only(
      bottom: 4 + MediaQuery.paddingOf(context).bottom,
    );
    final cubit = manageCubit;
    if (cubit != null && videos != null) {
      return BlocSelector<
        CuratedListManagePostsCubit,
        CuratedListManagePostsState,
        Set<String>
      >(
        bloc: cubit,
        selector: (state) => state.selectedVideoIds,
        builder: (context, selectedVideoIds) => RoundedGridViewport(
          child: ComposableVideoGrid(
            videos: videos,
            useMasonryLayout: true,
            // Edge-to-edge like the Explore grids: the 4px column gap comes
            // from the grid's spacing, not outer side padding. No top
            // padding, so the first row sits flush on the panel's rounded
            // top edge.
            padding: gridPadding,
            topOuterRadius: VineTheme.shellInnerCornerRadius,
            backgroundColor: context.vineColors.surfaceContainerHigh,
            selectedVideoIds: selectedVideoIds,
            episodeNumberOf: episodeNumberOf,
            onVideoTap: (videoList, index, _) => cubit.togglePost(
              videoList[index].id,
              videoAddress: videoList[index].addressableId,
            ),
            emptyBuilder: () => const _EmptyListMessage(),
          ),
        ),
      );
    }

    return RoundedGridViewport(
      child: ComposableVideoGrid(
        videos: videos ?? const <VideoEvent>[],
        useMasonryLayout: true,
        // Edge-to-edge like the Explore grids: the 4px column gap comes from
        // the grid's spacing, not outer side padding. No top padding, so the
        // first row sits flush on the panel's rounded top edge.
        padding: gridPadding,
        topOuterRadius: VineTheme.shellInnerCornerRadius,
        backgroundColor: context.vineColors.surfaceContainerHigh,
        headerSlivers: [SliverToBoxAdapter(child: header)],
        revealedVideo: revealedVideo,
        episodeNumberOf: episodeNumberOf,
        onVideoTap: (videoList, index, _) => onVideoTap(videoList, index),
        onRefresh: () async => onRefresh(),
        emptyBuilder: () {
          // hasError rather than an AsyncError match: while the provider
          // retries, the failure rides on a loading value.
          if (videosAsync.hasError) {
            return _ListErrorView(
              error: videosAsync.error!,
              onRetry: onRefresh,
            );
          }
          if (videos == null) return const _ListLoadingView();
          return const _EmptyListMessage();
        },
      ),
    );
  }

  int? _episodeNumberOf(VideoEvent video) {
    final series = this.series;
    return series == null
        ? null
        : ListVideoOrder.episodeNumberOf(series, video);
  }
}

/// Fullscreen playback of the list, from the video tapped in its grid or the
/// one a link's position names.
class _ListPlayback extends ConsumerWidget {
  const _ListPlayback({
    required this.videos,
    required this.activeVideoIndex,
    required this.listName,
    required this.series,
    required this.offersSeriesStart,
    required this.seriesFollow,
    required this.onExit,
    required this.onVideoShown,
  });

  final List<VideoEvent> videos;
  final int activeVideoIndex;
  final String listName;

  /// The list when it is a series, which has a player of its own while
  /// [FeatureFlag.seriesPlayer] is on; null for any other list.
  final CuratedList? series;

  /// Whether the player may offer to start [series] from its first episode:
  /// not on the viewer's own series, whose earlier episodes they need not
  /// have watched on this device.
  final bool offersSeriesStart;

  /// Following [series] from its episode strip, or null where the viewer
  /// cannot follow it.
  final SeriesFollowControl? seriesFollow;

  final VoidCallback onExit;

  /// See [ListVideoPlayerMode.onVideoShown].
  final ValueChanged<VideoEvent> onVideoShown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = this.series;
    final playsSeries =
        series != null &&
        ref.watch(isFeatureEnabledProvider(FeatureFlag.seriesPlayer));
    if (!playsSeries) {
      return ListVideoPlayerMode(
        videos: videos,
        activeIndex: activeVideoIndex,
        listName: listName,
        onExit: onExit,
        onVideoShown: onVideoShown,
        unavailableMessage: context.l10n.curatedListVideoNotAvailable,
        trafficSource: ViewTrafficSource.search,
        followListUpdates: true,
      );
    }
    // Only the series player reads these, so any other list does not
    // rebuild its player when they change.
    final communityWarningsEnabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    );
    final communityLabels = communityWarningsEnabled
        ? ref.watch(communityContentLabelServiceProvider)
        : null;
    ref.watch(contentFilterVersionProvider);
    final contentFilter = ref.watch(contentFilterServiceProvider);
    final reactionsEnabled = context.select<FeedReactionsCubit?, bool>(
      (cubit) => cubit?.state ?? false,
    );
    final videosRepository = ref.watch(videosRepositoryProvider);
    final brokenVideos = ref.watch(brokenVideoTrackerProvider);
    bool isEpisodeUnavailable(VideoEvent video) =>
        videosRepository.isVideoKnownDeleted(video) ||
        videosRepository.isBlockedOrSourceHidden(video) ||
        (brokenVideos.value?.isVideoBroken(video.id) ?? false);
    // Windows reports only global time for playlists, which cannot position
    // captions within an episode. Single-clip playback has a local clock.
    final needsWindowsCaptionTiming =
        defaultTargetPlatform == TargetPlatform.windows &&
        videos.length > 1 &&
        videos.any((video) => video.hasSubtitles);
    return ListVideoPlayerMode(
      videos: videos,
      activeIndex: activeVideoIndex,
      listName: listName,
      onExit: onExit,
      onVideoShown: onVideoShown,
      unavailableMessage: context.l10n.curatedListVideoNotAvailable,
      trafficSource: ViewTrafficSource.search,
      followListUpdates: true,
      series: series,
      lastSeenAt: ref.watch(seenVideosServiceProvider).lastSeenAt,
      startNudges: offersSeriesStart
          ? ref.watch(seriesStartNudgesProvider)
          : null,
      seriesFollow: seriesFollow,
      isThumbnailWarned: (video) =>
          video.warnLabels.isNotEmpty ||
          (communityLabels != null &&
              communityLabels.warnLabelsFor(video).isNotEmpty) ||
          contentFilter.getPreferenceForLabels(video.contentWarningLabels) !=
              ContentFilterPreference.show,
      // The web player holds only one clip, and Linux cannot trim to
      // common track ends. Keep the feed's per-episode lookup while
      // any community warning result is missing or expired.
      continuousPlaybackEnabled:
          hasNativeVideoPlayer &&
          !reactionsEnabled &&
          !needsWindowsCaptionTiming &&
          !brokenVideos.isLoading &&
          !videos.any(isEpisodeUnavailable) &&
          ref.watch(
            isFeatureEnabledProvider(FeatureFlag.seriesContinuousPlayback),
          ),
      isEpisodeUnavailable: isEpisodeUnavailable,
      communityWarningValidity: communityLabels == null
          ? null
          : (video) => communityLabels.hasCompleteResultFor(video)
                ? communityLabels.remainingValidity(video)
                : null,
    );
  }
}

/// Hero block scrolled with the grid: list title, the creator's byline,
/// video count, description, for an owned list its visibility, and the
/// list's action buttons.
class _ListHeroHeader extends StatelessWidget {
  const _ListHeroHeader({
    required this.name,
    required this.videoCount,
    this.description,
    this.authorPubkey,
    this.isPublic,
    this.onAuthorTap,
    this.actions = const [],
  });

  final String name;
  final int videoCount;
  final String? description;

  /// Creator to credit; `null` for an owned list (no self-attribution).
  final String? authorPubkey;

  /// List visibility; `null` when the list is not in local storage.
  final bool? isPublic;

  final ValueChanged<String>? onAuthorTap;

  /// Buttons sharing the header's last row, right above the grid.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final description = this.description;
    final authorPubkey = this.authorPubkey;
    final isPublic = this.isPublic;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, kListHeroBottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            name,
            style: VineTheme.headlineSmallFont(
              color: context.vineColors.primaryText,
            ),
          ),
          if (authorPubkey != null)
            ListAuthorByline(
              authorPubkey: authorPubkey,
              onTap: () => onAuthorTap?.call(authorPubkey),
            ),
          Text(
            context.l10n.listVideoCount(videoCount),
            style: VineTheme.labelLargeFont(
              color: context.vineColors.primaryText,
            ),
          ),
          if (description != null && description.isNotEmpty)
            Text(
              description,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.secondaryText,
              ),
            ),
          if (authorPubkey == null && isPublic != null)
            Text(
              isPublic
                  ? context.l10n.listVisibilityPublic
                  : context.l10n.listVisibilityPrivate,
              style: VineTheme.bodySmallFont(
                color: context.vineColors.secondaryText,
              ),
            ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ListActionButtons(buttons: actions),
            ),
        ],
      ),
    );
  }
}

/// Bottom bar in manage-posts mode: removes the selected posts or, while
/// none is selected, adds episodes to a series.
class _ManageBar extends StatelessWidget {
  const _ManageBar({required this.cubit, required this.onAddEpisodes});

  final CuratedListManagePostsCubit cubit;

  /// Opens the episode picker, or null for a list that takes no episodes.
  final VoidCallback? onAddEpisodes;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child:
          BlocBuilder<CuratedListManagePostsCubit, CuratedListManagePostsState>(
            bloc: cubit,
            builder: (context, state) {
              final count = state.selectedVideoIds.length;
              final removing =
                  state.status == CuratedListManagePostsStatus.removing;
              if (onAddEpisodes != null && count == 0 && !removing) {
                return DivineButton(
                  label: context.l10n.seriesAddEpisodesAction,
                  type: DivineButtonType.secondary,
                  leadingIcon: DivineIconName.plus,
                  expanded: true,
                  onPressed: onAddEpisodes,
                );
              }
              return DivineButton(
                label: context.l10n.listRemoveVideosButton(count),
                type: DivineButtonType.secondary,
                expanded: true,
                isLoading: removing,
                onPressed: count == 0 || removing ? null : cubit.removeSelected,
              );
            },
          ),
    );
  }
}

/// Empty-list body rendered under the hero header.
class _EmptyListMessage extends StatelessWidget {
  const _EmptyListMessage();

  @override
  Widget build(BuildContext context) {
    // The design's empty-state component: title/medium over body/medium,
    // both on on-surface-muted, centered with 48px side margins and an 8px
    // gap. The icon and copy stay ours; the component's button is omitted.
    final muted = context.vineColors.onSurfaceMuted;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            DivineIcon(
              icon: DivineIconName.filmSlate,
              size: 64,
              color: context.vineColors.secondaryText,
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.curatedListEmptyTitle,
              style: VineTheme.titleMediumFont(color: muted),
              textAlign: TextAlign.center,
            ),
            Text(
              context.l10n.curatedListEmptySubtitle,
              style: VineTheme.bodyMediumFont(color: muted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Loading body shown while the list's videos resolve.
class _ListLoadingView extends StatelessWidget {
  const _ListLoadingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 16,
        children: [
          const DivineCircularProgressIndicator(color: VineTheme.vineGreen),
          Text(
            context.l10n.curatedListLoadingVideos,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Error body with a retry affordance.
class _ListErrorView extends StatelessWidget {
  const _ListErrorView({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          const DivineIcon(
            icon: DivineIconName.warningCircle,
            size: 64,
            color: VineTheme.likeRed,
          ),
          Text(
            context.l10n.curatedListFailedToLoad,
            style: VineTheme.titleMediumFont(color: VineTheme.likeRed),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              error.toString(),
              style: VineTheme.bodySmallFont(
                color: context.vineColors.secondaryText,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          DivineButton(
            label: context.l10n.commonRetry,
            leadingIcon: DivineIconName.arrowClockwise,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
