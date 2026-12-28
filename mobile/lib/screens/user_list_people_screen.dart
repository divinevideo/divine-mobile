// ABOUTME: Screen for displaying people from a NIP-51 kind 30000 user list with their videos
// ABOUTME: Selects the UserList by id from PeopleListsBloc so it reacts to repository updates.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/people_lists/bloc/people_list_follow_cubit.dart';
import 'package:openvine/features/people_lists/bloc/people_list_members_cubit.dart';
import 'package:openvine/features/people_lists/people_lists.dart';
import 'package:openvine/features/people_lists/view/people_list_hero_header.dart';
import 'package:openvine/features/people_lists/view/people_list_info_sheet.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/utils/share_list_link.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/follow_list_button.dart';
import 'package:openvine/widgets/list_owner_action_tile.dart';
import 'package:openvine/widgets/list_playback_layers.dart';
import 'package:openvine/widgets/list_video_player_mode.dart';
import 'package:openvine/widgets/report_content_dialog.dart';
import 'package:openvine/widgets/rounded_grid_viewport.dart';
import 'package:openvine/widgets/share_list_button.dart';
import 'package:unified_logger/unified_logger.dart';

/// Owner actions offered by the `...` bottom sheet.
enum _PeopleListAction { editInfo, delete, report }

/// Screen that renders a single NIP-51 kind 30000 people list.
///
/// The screen is addressed by [listId] and selects the matching [UserList]
/// from [PeopleListsBloc] with a [BlocSelector], so edits made elsewhere
/// (add/remove member, rename) are reflected without rebuilding the route.
class UserListPeopleScreen extends StatefulWidget {
  const UserListPeopleScreen({
    required this.listId,
    this.ownerPubkey,
    super.key,
  });

  /// GoRouter name for this route.
  static const routeName = 'people-list-members';

  /// GoRouter path template for this route.
  static const path = '/people-lists/:listId';

  /// Full list id (NIP-51 addressable identifier). Never truncated.
  final String listId;

  /// Author of a discovered list (lowercase hex), from the route's `owner`
  /// query param. When set to someone other than the signed-in owner, the
  /// list resolves from relays read-only instead of the owner-scoped bloc.
  final String? ownerPubkey;

  @override
  State<UserListPeopleScreen> createState() => _UserListPeopleScreenState();
}

class _UserListPeopleScreenState extends State<UserListPeopleScreen> {
  bool _deleting = false;

  /// Deletes the list and reports only what its own operation settled to.
  ///
  /// The bloc resolves the operation as `cancelled` when it tears the request
  /// down — an account switch or a
  /// repository swap — so nothing is announced and the route stays put. A
  /// teardown also clears the pending mutations, which is indistinguishable
  /// from the delete settling if read from state alone (#6504).
  Future<void> _deleteList(String listId) async {
    if (_deleting) return;
    setState(() => _deleting = true);
    final result = await context.read<PeopleListsBloc>().submit(
      PeopleListsDeleteRequested(listId: listId),
    );
    if (!mounted) return;
    setState(() => _deleting = false);
    switch (result) {
      case PeopleListsOperationResult.cancelled:
        return;
      case PeopleListsOperationResult.failed:
        final message = context.l10n.peopleListsDeleteFailed;
        announceDetached(
          context,
          message,
          description: 'announce people list deletion failure',
          logName: 'UserListPeopleScreen',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: VineTheme.error),
        );
      case PeopleListsOperationResult.succeeded:
        announceDetached(
          context,
          context.l10n.curatedListDeletedSnack,
          description: 'announce people list deletion',
          logName: 'UserListPeopleScreen',
        );
        if (context.canPop()) {
          context.pop();
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocOwner = context.select(
      (PeopleListsBloc bloc) => bloc.state.ownerPubkey,
    );
    if (widget.ownerPubkey case final owner? when owner != blocOwner) {
      return _DiscoveredPeopleListLoader(
        ownerPubkey: owner,
        listId: widget.listId,
      );
    }

    return BlocSelector<
      PeopleListsBloc,
      PeopleListsState,
      ({bool listsKnown, bool readFailed, UserList? list})
    >(
      selector: (state) => (
        listsKnown: state.listsKnown,
        readFailed:
            state.activeOwnerPubkey != null &&
            state.ownerReadStatus == PeopleListsOwnerReadStatus.failed,
        list: _ownListById(state, widget.listId),
      ),
      builder: (context, selected) {
        final userList = selected.list;
        if (userList != null) {
          return _UserListPeopleView(
            userList: userList,
            onDeleteConfirmed: _deleteList,
          );
        }
        // The bloc removes optimistically before the relay acknowledges.
        // Until this operation settles, absence is not a missing-list result.
        if (_deleting) return const _ListLoadingView();
        // Absence is known only after both the cached snapshot and the owner
        // relay read settle. Existing cached lists render above while the read
        // is pending or failed.
        if (selected.readFailed) {
          return _ListLoadFailedView(
            onRetry: () => context.read<PeopleListsBloc>().add(
              const PeopleListsOwnerSyncRequested(),
            ),
          );
        }
        if (!selected.listsKnown) return const _ListLoadingView();
        return const _ListNotFoundView();
      },
    );
  }
}

UserList? _ownListById(PeopleListsState state, String listId) {
  for (final list in state.lists) {
    if (list.id == listId) return list;
  }
  return null;
}

/// Resolves a discovered (someone else's) list from relays and renders the
/// members view read-only — the repository returns it with
/// `isEditable: false`, which hides every owner affordance.
class _DiscoveredPeopleListLoader extends ConsumerWidget {
  const _DiscoveredPeopleListLoader({
    required this.ownerPubkey,
    required this.listId,
  });

  final String ownerPubkey;
  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listAsync = ref.watch(
      publicPeopleListProvider(ownerPubkey: ownerPubkey, listId: listId),
    );
    // Before the list resolves there is no header, so Follow waits in the
    // app bar as a compact pill.
    final followAction = _FollowPeopleListAction(
      ownerPubkey: ownerPubkey,
      listId: listId,
      compact: true,
    );
    return listAsync.when(
      skipLoadingOnRefresh: false,
      data: (userList) {
        if (userList == null) {
          return _ListNotFoundView(followAction: followAction);
        }
        return _UserListPeopleView(
          userList: userList,
          // Unreachable: the owner actions sheet only renders for editable
          // lists.
          onDeleteConfirmed: (_) {},
          ownerPubkey: ownerPubkey,
        );
      },
      loading: () => _ListLoadingView(followAction: followAction),
      // A relay failure is not "this list does not exist": keep the two
      // apart and let the viewer try again without leaving the screen.
      error: (error, stackTrace) => _ListLoadFailedView(
        followAction: followAction,
        onRetry: () => ref.invalidate(
          publicPeopleListProvider(ownerPubkey: ownerPubkey, listId: listId),
        ),
      ),
    );
  }
}

/// Fullscreen playback of the members' videos, resolved from the provider
/// the grid reads, so the tile tapped there is the video played here.
class _MemberVideoPlayback extends ConsumerWidget {
  const _MemberVideoPlayback({
    required this.userList,
    required this.videoKey,
    required this.onExit,
    required this.onVideoShown,
  });

  final UserList userList;
  final String videoKey;
  final VoidCallback onExit;
  final ValueChanged<VideoEvent> onVideoShown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ref
        .watch(userListMemberVideosProvider(userList.pubkeys))
        .when(
          data: (videos) {
            final index = videos.indexWhere(
              (video) => video.feedDedupKey == videoKey,
            );
            return ListVideoPlayerMode(
              videos: videos,
              activeIndex: index == -1 ? videos.length : index,
              listName: userList.name,
              onExit: onExit,
              onVideoShown: onVideoShown,
              unavailableMessage: l10n.peopleListsVideoNotAvailable,
            );
          },
          loading: () => const Center(
            child: DivineCircularProgressIndicator(color: VineTheme.vineGreen),
          ),
          error: (_, _) => Center(
            child: Text(
              l10n.peopleListsErrorLoadingVideos,
              style: VineTheme.bodyMediumFont(color: VineTheme.error),
            ),
          ),
        );
  }
}

/// Shown while the list is still on its way: someone else's from relays,
/// or the viewer's own before cache and the owner read have both settled.
class _ListLoadingView extends StatelessWidget {
  const _ListLoadingView({this.followAction});

  /// The viewer's follow control for someone else's list, if there is one.
  final Widget? followAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.vineColors.background,
      appBar: DiVineAppBar(
        title: context.l10n.peopleListsRouteTitle,
        showBackButton: true,
        // safePop: a cold deep link here is the only route on the stack,
        // and a raw pop would throw GoError (#6112).
        onBackPressed: context.safePop,
        customActions: [?followAction],
      ),
      body: const Center(child: BrandedLoadingIndicator(size: 60)),
    );
  }
}

/// Shown when a list could not be read from the relays.
class _ListLoadFailedView extends StatelessWidget {
  const _ListLoadFailedView({required this.onRetry, this.followAction});

  /// The viewer's follow control for someone else's list, if there is one.
  final Widget? followAction;

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.vineColors.background,
      appBar: DiVineAppBar(
        title: context.l10n.peopleListsRouteTitle,
        showBackButton: true,
        onBackPressed: context.safePop,
        customActions: [?followAction],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 16,
            children: [
              DivineIcon(
                icon: DivineIconName.warningCircle,
                size: 48,
                color: context.vineColors.secondaryText,
              ),
              Text(
                context.l10n.peopleListsLoadFailed,
                style: VineTheme.bodyMediumFont(
                  color: context.vineColors.secondaryText,
                ),
                textAlign: TextAlign.center,
              ),
              DivineButton(
                label: context.l10n.commonRetry,
                type: DivineButtonType.secondary,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when a settled read confirms the selected [UserList] is absent.
class _ListNotFoundView extends StatelessWidget {
  const _ListNotFoundView({this.followAction});

  /// The viewer's follow control for someone else's list, if there is one.
  final Widget? followAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.vineColors.background,
      appBar: DiVineAppBar(
        title: context.l10n.peopleListsRouteTitle,
        showBackButton: true,
        onBackPressed: context.safePop,
        customActions: [?followAction],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.group_off,
              size: 64,
              color: context.vineColors.secondaryText,
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.peopleListsListNotFoundTitle,
              style: TextStyle(
                color: context.vineColors.primaryText,
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.peopleListsListDeletedSubtitle,
              style: TextStyle(
                color: context.vineColors.secondaryText,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Body view for a resolved [UserList].
class _UserListPeopleView extends ConsumerStatefulWidget {
  const _UserListPeopleView({
    required this.userList,
    required this.onDeleteConfirmed,
    this.ownerPubkey,
  });

  final UserList userList;
  final ValueChanged<String> onDeleteConfirmed;

  /// Author of a discovered list, carried into the roster route; `null` for
  /// the viewer's own list.
  final String? ownerPubkey;

  @override
  ConsumerState<_UserListPeopleView> createState() =>
      _UserListPeopleViewState();
}

class _UserListPeopleViewState extends ConsumerState<_UserListPeopleView> {
  String? _activeVideoKey;

  /// The video the player moved on to, for the grid behind it to follow.
  final _revealedVideo = ValueNotifier<VideoEvent?>(null);

  @override
  void dispose() {
    _revealedVideo.dispose();
    super.dispose();
  }

  void _exitVideoMode() {
    _revealedVideo.value = null;
    setState(() => _activeVideoKey = null);
  }

  void _openMembers(UserList userList) {
    runDetached(
      PeopleListMembersRouteData(
        listId: userList.id,
        owner: widget.ownerPubkey,
      ).push<void>(context),
      'open people list members',
      logName: 'UserListPeopleScreen',
      category: LogCategory.ui,
    );
  }

  void _shareList(UserList userList, String ownerPubkey) {
    runDetached(
      shareListLink(
        context,
        name: userList.name,
        path: RoutePaths.peopleListByAuthorFor(
          pubkey: ownerPubkey,
          listId: userList.id,
        ),
      ),
      'share people list',
      logName: 'UserListPeopleScreen',
      category: LogCategory.ui,
    );
  }

  Future<void> _showViewerActions(
    UserList userList,
    ({String eventId, String owner}) target,
  ) async {
    final action = await VineBottomSheet.show<_PeopleListAction>(
      context: context,
      expanded: false,
      scrollable: false,
      children: [
        ListOwnerActionTile(
          identifier: 'people_list_report_option',
          label: context.l10n.listReportAction,
          icon: DivineIconName.flag,
          action: _PeopleListAction.report,
        ),
      ],
    );
    if (!mounted || action != _PeopleListAction.report) return;
    await ReportContentDialog.showForList(
      context,
      kind: ReportedListKind.people,
      eventId: target.eventId,
      authorPubkey: target.owner,
      dTag: userList.id,
      title: userList.name,
    );
  }

  Future<void> _showOwnerActions(UserList userList) async {
    final action = await VineBottomSheet.show<_PeopleListAction>(
      context: context,
      expanded: false,
      scrollable: false,
      children: [
        ListOwnerActionTile(
          identifier: 'people_list_edit_info_option',
          label: context.l10n.listEditInfoAction,
          icon: DivineIconName.info,
          action: _PeopleListAction.editInfo,
        ),
        ListOwnerActionTile(
          identifier: 'people_list_delete_option',
          label: context.l10n.listDeleteAction,
          icon: DivineIconName.trash,
          action: _PeopleListAction.delete,
          isDestructive: true,
        ),
      ],
    );

    if (!mounted || action == null) {
      return;
    }
    switch (action) {
      case _PeopleListAction.editInfo:
        await showPeopleListInfoSheet(context, list: userList);
      case _PeopleListAction.delete:
        await _confirmDeleteList(userList);
      case _PeopleListAction.report:
        break;
    }
  }

  Future<void> _confirmDeleteList(UserList userList) async {
    final l10n = context.l10n;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.vineColors.surfaceContainer,
        title: Text(
          l10n.peopleListsDeleteConfirmTitle,
          style: VineTheme.titleMediumFont(
            color: dialogContext.vineColors.primaryText,
          ),
        ),
        content: Text(
          l10n.peopleListsDeleteConfirmBody,
          style: VineTheme.bodyMediumFont(
            color: dialogContext.vineColors.secondaryText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => dialogContext.popModalIfMounted(false),
            child: Text(
              l10n.commonCancel,
              style: VineTheme.labelMediumFont(
                color: dialogContext.vineColors.secondaryText,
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

    if (shouldDelete != true || !mounted) return;

    widget.onDeleteConfirmed(userList.id);
  }

  /// What a report on this list names, or null when the list cannot be
  /// reported: the viewer's own list, a built-in list with no owner, or one
  /// with no event to point at. Reporting your own list stays disabled, as
  /// it is for videos.
  ({String eventId, String owner})? _reportTarget(UserList userList) {
    final owner = widget.ownerPubkey;
    final eventId = userList.nostrEventId;
    if (userList.isEditable || owner == null || eventId == null) return null;
    return (eventId: eventId, owner: owner);
  }

  @override
  Widget build(BuildContext context) {
    final userList = widget.userList;
    final profileRepository = ref.watch(profileRepositoryProvider);
    final blocklist = ref.watch(contentBlocklistRepositoryProvider);
    final viewerPubkey = context.select(
      (PeopleListsBloc bloc) => bloc.state.activeOwnerPubkey,
    );
    final shareOwner = userList.isEditable ? viewerPubkey : widget.ownerPubkey;
    final headerButtons = <Widget>[
      if (userList.isEditable)
        DivineButton(
          label: context.l10n.listManageButton,
          semanticLabel: context.l10n.peopleListsManagePeopleButton,
          type: DivineButtonType.secondary,
          leadingIcon: DivineIconName.users,
          expanded: true,
          onPressed: () => _openMembers(userList),
        ),
      // Follows are kept per viewer, so signed out there is nobody to follow
      // as and Share takes the whole row.
      if (widget.ownerPubkey case final owner?
          when !userList.isEditable && viewerPubkey != null)
        _FollowPeopleListAction(
          ownerPubkey: owner,
          listId: userList.id,
          userList: userList,
        ),
      if (shareOwner != null && (!userList.isEditable || userList.isPublic))
        ShareListButton(onPressed: () => _shareList(userList, shareOwner)),
    ];
    final activeVideoKey = _activeVideoKey;
    final appBar = DiVineAppBar(
      // The list title lives in the hero header below; the empty widget
      // satisfies the bar's title-or-titleWidget contract without drawing
      // anything.
      titleWidget: const SizedBox.shrink(),
      showBackButton: true,
      onBackPressed: context.safePop,
      actions: [
        if (userList.isEditable)
          DiVineAppBarAction(
            icon: SvgIconSource(DivineIconName.dotsThree.assetPath),
            tooltip: context.l10n.peopleListsActionsTooltip,
            onPressed: () => _showOwnerActions(userList),
          )
        else if (_reportTarget(userList) case final target?)
          DiVineAppBarAction(
            icon: SvgIconSource(DivineIconName.dotsThree.assetPath),
            tooltip: context.l10n.peopleListsActionsTooltip,
            onPressed: () => runDetached(
              _showViewerActions(userList, target),
              'open people list viewer actions',
              logName: 'UserListPeopleScreen',
              category: LogCategory.ui,
            ),
          ),
      ],
    );
    return BlocProvider<PeopleListMembersCubit>(
      key: ValueKey((
        profileRepository,
        blocklist,
        Object.hashAll(userList.pubkeys),
      )),
      create: (_) {
        final cubit = PeopleListMembersCubit(
          profileRepository: profileRepository,
          contentBlocklistRepository: blocklist,
          pubkeys: userList.pubkeys,
        );
        unawaited(cubit.load());
        return cubit;
      },
      child: ListPlaybackLayers(
        list: Scaffold(
          // One surface for app bar, hero and grid, like the video list screen.
          backgroundColor: context.vineColors.nav,
          appBar: appBar,
          body: _MemberVideos(
            userList: userList,
            ownerPubkey: widget.ownerPubkey,
            actions: headerButtons,
            revealedVideo: _revealedVideo,
            onVideoTap: (video) => setState(() {
              // A relay update can insert a video before playback builds.
              _activeVideoKey = video.feedDedupKey;
            }),
          ),
        ),
        // Fullscreen playback draws its own chrome over the whole screen.
        player: activeVideoKey == null
            ? null
            : Scaffold(
                backgroundColor: context.vineColors.nav,
                body: _MemberVideoPlayback(
                  userList: userList,
                  videoKey: activeVideoKey,
                  onExit: _exitVideoMode,
                  onVideoShown: (video) => _revealedVideo.value = video,
                ),
              ),
      ),
    );
  }
}

/// The list's video grid with the hero header scrolled above it.
///
/// The header, and with it the members preview and "View all", renders in
/// every state of the videos fetch, so a list whose members have posted
/// nothing still leads to its people instead of a dead end.
class _MemberVideos extends ConsumerWidget {
  const _MemberVideos({
    required this.userList,
    required this.ownerPubkey,
    required this.actions,
    required this.revealedVideo,
    required this.onVideoTap,
  });

  final UserList userList;
  final String? ownerPubkey;

  /// Buttons for the last row of the hero header, right above the grid.
  final List<Widget> actions;

  /// See [ComposableVideoGrid.revealedVideo].
  final ValueListenable<VideoEvent?> revealedVideo;
  final ValueChanged<VideoEvent> onVideoTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userListMemberVideosProvider(userList.pubkeys);
    final videosAsync = ref.watch(provider);
    final videos = videosAsync.value ?? const <VideoEvent>[];

    return RoundedGridViewport(
      child: ComposableVideoGrid(
        videos: videos,
        useMasonryLayout: true,
        // Edge-to-edge like the video list screen: the 4px column gap comes
        // from the grid's spacing, and the first row sits flush on the
        // panel's rounded top edge.
        padding: const EdgeInsets.only(bottom: 4),
        topOuterRadius: VineTheme.shellInnerCornerRadius,
        backgroundColor: context.vineColors.surfaceContainerHigh,
        headerSlivers: [
          SliverToBoxAdapter(
            child: _RosterHero(
              userList: userList,
              ownerPubkey: ownerPubkey,
              actions: actions,
            ),
          ),
        ],
        revealedVideo: revealedVideo,
        onVideoTap: (videoList, index, _) {
          final video = videoList[index];
          Log.info(
            'Tapped video in user list: ${video.id}',
            category: LogCategory.ui,
          );
          onVideoTap(video);
        },
        onRefresh: () async {
          ref.invalidate(provider);
          await context.read<PeopleListMembersCubit>().load();
        },
        emptyBuilder: () {
          if (userList.pubkeys.isEmpty) return const _NoPeopleView();
          if (videosAsync.isLoading) return const _MemberVideosLoadingView();
          return switch (videosAsync) {
            AsyncError() => _MemberVideosFailedView(
              onRetry: () => ref.invalidate(provider),
            ),
            AsyncData() => const _NoMemberVideosView(),
            _ => const _MemberVideosLoadingView(),
          };
        },
      ),
    );
  }
}

/// The Follow pill on someone else's list. Following it adds the list to the
/// feed selector in Home, as following a video list does.
///
/// Page half of the split: bridges the repository and the signed-in viewer
/// into a [PeopleListFollowCubit], re-keyed on both so an account switch
/// follows on behalf of the right viewer.
class _FollowPeopleListAction extends ConsumerWidget {
  const _FollowPeopleListAction({
    required this.ownerPubkey,
    required this.listId,
    this.userList,
    this.compact = false,
  });

  final String ownerPubkey;
  final String listId;
  final UserList? userList;

  /// See [FollowListButton.compact].
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewerPubkey = context.select(
      (PeopleListsBloc bloc) => bloc.state.activeOwnerPubkey,
    );
    // Follows are kept per viewer, so signed out there is nobody to follow as.
    if (viewerPubkey == null) return const SizedBox.shrink();

    final repository = ref.watch(peopleListsRepositoryProvider);
    return BlocProvider<PeopleListFollowCubit>(
      key: ValueKey((repository, viewerPubkey, ownerPubkey, listId)),
      create: (_) {
        final cubit = PeopleListFollowCubit(
          repository: repository,
          viewerPubkey: viewerPubkey,
          ownerPubkey: ownerPubkey,
          listId: listId,
        );
        runDetached(
          cubit.started(),
          'watch people list follow',
          logName: 'FollowPeopleListAction',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: _FollowPeopleListButton(userList: userList, compact: compact),
    );
  }
}

class _FollowPeopleListButton extends StatelessWidget {
  const _FollowPeopleListButton({
    required this.userList,
    required this.compact,
  });

  final UserList? userList;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PeopleListFollowCubit, PeopleListFollowState>(
      // Only a failed follow or unfollow: a failed read of the stored
      // follows has nothing the viewer did to report on.
      listenWhen: (previous, current) =>
          previous.status == PeopleListFollowStatus.updating &&
          current.status == PeopleListFollowStatus.failure,
      listener: (context, state) {
        final message = context.l10n.discoverListsFailedToUpdateSubscription;
        announceDetached(
          context,
          message,
          description: 'announce people list follow failure',
          logName: 'FollowPeopleListButton',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: VineTheme.error),
        );
      },
      builder: (context, state) {
        // Nothing until the follows are read, rather than a Follow label that
        // flips to Following a frame later.
        if (!state.hasReadFollowing &&
            state.status == PeopleListFollowStatus.failure) {
          return DivineIconButton(
            key: const ValueKey('retry-people-list-follow'),
            icon: DivineIconName.arrowClockwise,
            type: DivineIconButtonType.ghost,
            semanticLabel: context.l10n.commonRetry,
            tooltip: context.l10n.commonRetry,
            onPressed: () => runDetached(
              context.read<PeopleListFollowCubit>().retryRead(),
              'retry durable people list follow read',
              logName: 'FollowPeopleListButton',
              category: LogCategory.ui,
            ),
          );
        }
        if (!state.hasReadFollowing ||
            state.status == PeopleListFollowStatus.loading ||
            (userList == null && !state.isFollowing)) {
          return const SizedBox.shrink();
        }
        return FollowListButton(
          compact: compact,
          isFollowing: state.isFollowing,
          isBusy: state.status == PeopleListFollowStatus.updating,
          onPressed: () => runDetached(
            userList == null
                ? context.read<PeopleListFollowCubit>().unfollowed()
                : context.read<PeopleListFollowCubit>().toggled(userList!),
            'toggle people list follow',
            logName: 'FollowPeopleListButton',
            category: LogCategory.ui,
          ),
        );
      },
    );
  }
}

/// The hero header fed by the roster cubit: ranked members in the preview,
/// totals in the stats line, "View all" into the roster route.
class _RosterHero extends StatelessWidget {
  const _RosterHero({
    required this.userList,
    required this.ownerPubkey,
    required this.actions,
  });

  final UserList userList;
  final String? ownerPubkey;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PeopleListMembersCubit, PeopleListMembersState>(
      builder: (context, state) => PeopleListHeroHeader(
        name: userList.name,
        description: userList.description,
        memberCount: userList.pubkeys.length,
        previewPubkeys: [for (final member in state.members) member.pubkey],
        totalVideos: state.totalVideos,
        totalLoops: state.totalLoops,
        authorPubkey: userList.isEditable ? null : ownerPubkey,
        onAuthorTap: () => _openAuthorProfile(context),
        actions: actions,
        onViewAll: () => runDetached(
          PeopleListMembersRouteData(
            listId: userList.id,
            owner: ownerPubkey,
          ).push<void>(context),
          'open people list roster',
          logName: 'RosterHero',
          category: LogCategory.ui,
        ),
      ),
    );
  }

  void _openAuthorProfile(BuildContext context) {
    final owner = ownerPubkey;
    if (owner == null) return;
    runDetached(
      OtherProfileRouteData(
        npub: NostrKeyUtils.encodePubKey(owner),
      ).push<void>(context),
      'open people list author profile',
      logName: 'RosterHero',
      category: LogCategory.ui,
    );
  }
}

class _MemberVideosLoadingView extends StatelessWidget {
  const _MemberVideosLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: DivineCircularProgressIndicator(color: VineTheme.vineGreen),
      ),
    );
  }
}

class _NoMemberVideosView extends StatelessWidget {
  const _NoMemberVideosView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            DivineIcon(
              icon: DivineIconName.play,
              size: 64,
              color: context.vineColors.secondaryText,
            ),
            Text(
              l10n.peopleListsNoVideosTitle,
              style: VineTheme.titleMediumFont(
                color: context.vineColors.primaryText,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              l10n.peopleListsNoVideosSubtitle,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.secondaryText,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberVideosFailedView extends StatelessWidget {
  const _MemberVideosFailedView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 16,
          children: [
            Text(
              l10n.peopleListsFailedToLoadVideos,
              style: VineTheme.titleMediumFont(
                color: context.vineColors.primaryText,
              ),
              textAlign: TextAlign.center,
            ),
            DivineButton(
              label: l10n.commonRetry,
              type: DivineButtonType.secondary,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty state of a list with no members yet; the owner adds people through
/// Manage in the header above it.
class _NoPeopleView extends StatelessWidget {
  const _NoPeopleView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            DivineIcon(
              icon: DivineIconName.users,
              size: 64,
              color: context.vineColors.secondaryText,
            ),
            Text(
              l10n.peopleListsNoPeopleTitle,
              style: VineTheme.titleMediumFont(
                color: context.vineColors.primaryText,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              l10n.peopleListsNoPeopleSubtitle,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.secondaryText,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
