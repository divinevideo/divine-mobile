// ABOUTME: Profile grid view with header, stats, action buttons, and tabbed content
// ABOUTME: Reusable between own profile and others' profile screens

import 'dart:async';
import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/my_profile/my_profile_bloc.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';
import 'package:openvine/blocs/private_videos/private_videos_cubit.dart';
import 'package:openvine/blocs/profile_collab_videos/profile_collab_videos_bloc.dart';
import 'package:openvine/blocs/profile_comments/profile_comments_bloc.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_liked_videos/profile_liked_videos_bloc.dart';
import 'package:openvine/blocs/profile_reposted_videos/profile_reposted_videos_bloc.dart';
import 'package:openvine/blocs/profile_saved_videos/profile_saved_videos_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/reduced_motion_tab_controller_mixin.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/providers/profile_lists_kind_provider.dart';
import 'package:openvine/providers/profile_tab_index_provider.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/active_tab_bar_view.dart';
import 'package:openvine/widgets/profile/profile_banner_layer.dart';
import 'package:openvine/widgets/profile/profile_collabs_grid.dart';
import 'package:openvine/widgets/profile/profile_comments_grid.dart';
import 'package:openvine/widgets/profile/profile_header_widget.dart';
import 'package:openvine/widgets/profile/profile_liked_grid.dart';
import 'package:openvine/widgets/profile/profile_lists_grid.dart';
import 'package:openvine/widgets/profile/profile_masonry_grid.dart';
import 'package:openvine/widgets/profile/profile_outer_scroll_physics.dart';
import 'package:openvine/widgets/profile/profile_reposts_grid.dart';
import 'package:openvine/widgets/profile/profile_saved_grid.dart';
import 'package:openvine/widgets/profile/profile_series_shelf.dart';
import 'package:openvine/widgets/profile/profile_tab_bar.dart';
import 'package:openvine/widgets/profile/profile_tab_bloc_lifetime.dart';
import 'package:openvine/widgets/profile/profile_tab_ground.dart';
import 'package:openvine/widgets/profile/profile_tab_kind.dart';
import 'package:openvine/widgets/profile/profile_tab_loading_state.dart';
import 'package:openvine/widgets/profile/profile_videos_grid.dart';
import 'package:openvine/widgets/profile/profile_videos_grid_skeleton.dart';
import 'package:openvine/widgets/screen_frame_trace_scope.dart';

/// Profile grid view showing header, stats, action buttons, and tabbed content.
class ProfileGridView extends ConsumerStatefulWidget {
  const ProfileGridView({
    required this.userIdHex,
    required this.isOwnProfile,
    required this.videos,
    this.profile,
    this.profileStats,
    this.displayName,
    this.onEditProfile,
    this.onBack,
    this.onMore,
    this.onOpenClips,
    this.onMessageUser,
    this.isMessageRestricted = false,
    this.onShareProfile,
    this.onBlockedTap,
    this.scrollController,
    this.displayNameHint,
    this.avatarUrlHint,
    this.refreshNotifier,
    this.isLoadingVideos = false,
    super.key,
  });

  /// The hex public key of the profile being displayed.
  final String userIdHex;

  /// Whether this is the current user's own profile.
  final bool isOwnProfile;

  /// Display name for unfollow confirmation (only used for other profiles).
  final String? displayName;

  /// List of videos to display in the videos tab.
  final List<VideoEvent> videos;

  /// Optional profile owned by the parent widget.
  final UserProfile? profile;

  /// Optional cached profile stats owned by the parent widget.
  final ProfileStats? profileStats;

  /// Callback when edit profile is tapped (own profile only).
  final VoidCallback? onEditProfile;

  /// Callback for back navigation (other profiles only).
  final VoidCallback? onBack;

  /// Callback for more options menu (other profiles only).
  final VoidCallback? onMore;

  /// Callback when "Clips" button is tapped (own profile only).
  final VoidCallback? onOpenClips;

  /// Callback when "Message" button is tapped (other profiles only).
  final VoidCallback? onMessageUser;

  /// Whether the Message affordance should be hidden for policy reasons.
  final bool isMessageRestricted;

  /// Callback when share button is tapped.
  final void Function(BuildContext context)? onShareProfile;

  /// Callback when the Blocked button is tapped (other profiles only).
  final VoidCallback? onBlockedTap;

  /// Optional scroll controller for the NestedScrollView.
  final ScrollController? scrollController;

  /// Optional display name hint for users without Kind 0 profiles (e.g., classic Viners).
  final String? displayNameHint;

  /// Optional avatar URL hint for users without Kind 0 profiles.
  final String? avatarUrlHint;

  /// Notifier that triggers BLoC refresh when its value changes.
  /// Parent should call `notifier.value++` to trigger refresh.
  final ValueNotifier<int>? refreshNotifier;

  /// Whether videos are currently being loaded.
  /// When true and [videos] is empty, shows a loading indicator
  /// in the videos tab instead of the empty state.
  final bool isLoadingVideos;

  @override
  ConsumerState<ProfileGridView> createState() => _ProfileGridViewState();
}

class _ProfileGridViewState extends ConsumerState<ProfileGridView>
    with TickerProviderStateMixin, ReducedMotionTabControllerMixin {
  final _avatarLightbox = ValueNotifier<PageRoute<void>?>(null);

  void _runDetached(Future<void> operation, String description) {
    runDetached(
      operation,
      description,
      logName: 'ProfileGridView',
      category: LogCategory.ui,
    );
  }

  void _observeCancellation(Future<void>? cancellation, String description) {
    if (cancellation == null) return;
    _runDetached(cancellation, description);
  }

  @override
  int get tabCount => _tabKinds.length;

  /// Restores the previously selected tab so navigating back from a fullscreen
  /// video doesn't drop the user on Videos. The mixin clamps it.
  @override
  int get initialTabIndex =>
      ref.read(profileTabIndexProvider)[_tabIndexKey] ?? 0;

  /// Direct references to BLoCs for refresh capability.
  ProfileLikedVideosBloc? _likedVideosBloc;
  ProfileRepostedVideosBloc? _repostedVideosBloc;
  ProfileCollabVideosBloc? _collabVideosBloc;
  ProfileCommentsBloc? _commentsBloc;

  /// Own profile only: this is the viewer's own bookmark list, so another
  /// user's profile has neither the tab nor the bloc behind it.
  ProfileSavedVideosBloc? _savedVideosBloc;

  /// Own profile only, and only while the account can hide its videos.
  PrivateVideosCubit? _privateVideosCubit;

  /// Keeps a tab bloc alive if a fullscreen feed still leases it after this
  /// grid replaces its captured repository dependencies.
  final Map<BlocBase<Object?>, ProfileTabBlocLifetime> _blocLifetimes =
      Map<BlocBase<Object?>, ProfileTabBlocLifetime>.identity();

  /// Mirrors each cached tab's `isRefreshing` so the pinned tab bar can show a
  /// sticky cache-revalidation bar directly under the tabs while that grid
  /// scrolls (a body overlay would be drawn behind the header).
  bool _likedRefreshing = false;
  StreamSubscription<ProfileLikedVideosState>? _likedRefreshSub;
  bool _repostsRefreshing = false;
  StreamSubscription<ProfileRepostedVideosState>? _repostsRefreshSub;
  bool _collabsRefreshing = false;
  StreamSubscription<ProfileCollabVideosState>? _collabsRefreshSub;
  bool _savedRefreshing = false;
  StreamSubscription<ProfileSavedVideosState>? _savedRefreshSub;

  /// Whether the currently-selected tab is revalidating cached content.
  ///
  /// Resolved by tab [ProfileTabKind] rather than raw index: the own profile's
  /// tab order differs from other profiles' (Collabs is inserted at index 1 on
  /// the own profile, per #5213), so a fixed index would track the wrong tab.
  /// Videos reads the [ProfileFeedCubit]'s refreshing flag, passed in from
  /// [build] because that cubit is provided by the ancestor `ProfileFeedScope`.
  bool _activeTabRefreshing(bool videosRefreshing) =>
      switch (_tabKinds[tabController.index]) {
        ProfileTabKind.videos => videosRefreshing,
        ProfileTabKind.liked => _likedRefreshing,
        ProfileTabKind.reposts => _repostsRefreshing,
        ProfileTabKind.collabs => _collabsRefreshing,
        ProfileTabKind.bookmarks => _savedRefreshing,
        ProfileTabKind.lists => false,
        ProfileTabKind.comments => false,
      };

  /// The dependency identities the tab BLoCs were last created for.
  ///
  /// The BLoCs capture these at construction (in [build]), so when any of
  /// them changes identity — profile switch, auth flip, account switch,
  /// sign-out, or an explicit provider invalidation — the BLoCs must be torn
  /// down and rebuilt, otherwise they keep operating on a stale signer /
  /// repository (see `rules/state_management.md`, captured-dependency trap).
  /// Strings/bools compare by value; repositories don't override `==` so they
  /// compare by identity, which is exactly the swap signal we need.
  /// [isOwnProfile] is tracked too: an own↔other flip on the same mounted
  /// profile changes the tab set and which BLoCs exist (#5213).
  ({
    String userIdHex,
    bool isOwnProfile,
    String currentUserPubkey,
    Object likesRepository,
    Object repostsRepository,
    Object videosRepository,
    Object commentsRepository,
    Object contentBlocklistRepository,
    Object? bookmarksRepository,
    Object? privateVideosRepository,
  })?
  _blocsDeps;

  /// Track which tabs have been synced (lazy loading).
  final Set<ProfileTabKind> _syncedKinds = <ProfileTabKind>{};

  /// Ordered tabs for the current profile. The own profile adds a Collabs
  /// tab (between Videos and Liked, #5213) on top of its Bookmarks and Lists
  /// tabs; other profiles keep their existing order.
  List<ProfileTabKind> get _tabKinds =>
      profileTabKinds(isOwnProfile: widget.isOwnProfile);

  ProfileTabIndexKey get _tabIndexKey => (
    viewerPubkeyHex: ref.read(authServiceProvider).currentPublicKeyHex,
    targetPubkeyHex: widget.userIdHex,
  );

  /// Key attached to the ProfileHeaderWidget so we can measure its height
  /// and compute the tab bar top inset accordingly.
  final GlobalKey _headerKey = GlobalKey();

  /// Measure the inputs of [_outerScrollLimit]: the whole scrolling header
  /// (banner included), the tab bar at rest, and each tab's content.
  ///
  /// Renewed by [_renewScrollKeys] when the viewed profile changes.
  GlobalKey _headerSliverKey = GlobalKey();
  GlobalKey _tabBarKey = GlobalKey();
  GlobalKey<NestedScrollViewState> _nestedScrollKey = GlobalKey();
  final Map<ProfileTabKind, GlobalKey> _tabContentKeys = {};

  /// Notifies the series shelf to read the series again on a refresh.
  final _seriesShelfReloads = ValueNotifier<int>(0);

  /// Cached in [build] so the scroll physics can read them mid-layout.
  double _safeAreaTop = 0;
  double _safeAreaBottom = 0;
  AdaptiveLayout _adaptiveLayout = const AdaptiveLayout(
    enabled: false,
    size: Size.zero,
  );

  /// The active tab's layout sizes, measured after layout by
  /// [_scheduleScrollMeasurement] and read by [_outerScrollLimit].
  _ProfileScrollMeasurements? _scrollMeasurements;
  bool _scrollMeasurementScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.refreshNotifier?.addListener(_onRefreshRequested);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncTabController();
    if (!TickerMode.valuesOf(context).enabled) _stopHiddenScrollActivities();
  }

  /// Muting tickers freezes a nested fling rather than ending it: on return it
  /// jumps to its end, and if the outer scroll range changes meanwhile, it
  /// re-plans from an inner scrollable a finished load just swapped in, which
  /// has no extents yet. End that momentum as soon as the profile is hidden.
  void _stopHiddenScrollActivities() {
    final nested = _nestedScrollKey.currentState;
    if (nested == null) return;
    for (final position in [
      ...nested.outerController.positions,
      ...nested.innerController.positions,
    ]) {
      if (position.isScrollingNotifier.value &&
          position is ScrollActivityDelegate) {
        (position as ScrollActivityDelegate).goIdle();
      }
    }
  }

  @override
  void didUpdateWidget(ProfileGridView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshNotifier != widget.refreshNotifier) {
      oldWidget.refreshNotifier?.removeListener(_onRefreshRequested);
      widget.refreshNotifier?.addListener(_onRefreshRequested);
    }
    // An own↔other flip changes the tab set (#5213).
    syncTabController();
    if (oldWidget.userIdHex != widget.userIdHex) _renewScrollKeys();
  }

  /// A GlobalKey re-attaches its subtree even where an ancestor is re-keyed,
  /// so these would carry the previous profile's scroll position into the
  /// next one instead of starting it at the top.
  void _renewScrollKeys() {
    _headerSliverKey = GlobalKey();
    _tabBarKey = GlobalKey();
    _nestedScrollKey = GlobalKey();
    _tabContentKeys.clear();
  }

  @override
  void onTabChanged() {
    // Trigger rebuild to update SVG icon colors
    if (mounted) setState(() {});

    // Persist the current index so a remount (triggered by navigation
    // transitions that briefly take the URL off the profile route) can
    // restore the user to the tab they were on.
    final notifier = ref.read(profileTabIndexProvider.notifier);
    notifier.state = {...notifier.state, _tabIndexKey: tabController.index};

    _syncCurrentTabIfNeeded();

    if (!tabController.indexIsChanging) {
      _scrollMeasurements = null;
      _scheduleScrollMeasurement();
      if (_tabKinds[tabController.index] == ProfileTabKind.lists) {
        _showStartOfLists();
      }
    }
  }

  /// How far the header may scroll for the active tab, so a tab with only a
  /// row or two cannot be pushed up into an empty screen.
  ///
  /// The scroll physics call this mid-layout, so it only does arithmetic on
  /// [_scrollMeasurements]; reading a render box here would trip Flutter's
  /// layout-scope assertion.
  double? _outerScrollLimit(double viewportExtent) {
    final measurements = _scrollMeasurements;
    if (measurements == null) return null;
    return profileOuterScrollExtentFor(
      header: measurements.header,
      tabBar: measurements.tabBar,
      safeAreaTop: _safeAreaTop,
      content: math.max(measurements.content, measurements.minimumContent),
      viewport: viewportExtent,
    );
  }

  /// Measures the inputs of [_outerScrollLimit] once the current frame has
  /// been laid out, then brings the header down if the active tab shrank.
  void _scheduleScrollMeasurement() {
    if (_scrollMeasurementScheduled) return;
    _scrollMeasurementScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollMeasurementScheduled = false;
      if (!mounted) return;
      _scrollMeasurements = _measureScrollInputs();
      _settleOuterScrollToLimit();
    });
  }

  /// Brings the header down for the kind of list that comes on screen, when it
  /// is short, or when its switch and first cards would be behind the pinned
  /// tab bar.
  void _showStartOfLists() {
    // Every mounted profile hears the chosen kind, but only one showing its
    // Lists tab may move its header for it.
    if (_tabKinds[tabController.index] != ProfileTabKind.lists) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollMeasurements = _measureScrollInputs();
      final inner = _nestedScrollKey.currentState?.innerController.positions;
      final startsAtTop = inner?.every((list) => list.pixels <= 0) ?? false;
      _settleOuterScrollToLimit(
        furthest: startsAtTop ? _scrollMeasurements?.header : null,
      );
    });
  }

  _ProfileScrollMeasurements? _measureScrollInputs() {
    final tabContext = _activeTabContext;
    final content = profileTabContentExtent(tabContext);
    final tabBox = tabContext?.findRenderObject();
    final header = _measuredHeight(_headerSliverKey);
    final tabBar = _measuredHeight(_tabBarKey);
    if (content == null ||
        tabBox is! RenderBox ||
        !tabBox.hasSize ||
        header == null ||
        tabBar == null) {
      return null;
    }
    return (
      header: header,
      tabBar: tabBar,
      content: content,
      minimumContent: profileTabMinimumContentExtent(
        tabWidth: tabBox.size.width,
        columns: ProfileMasonryGrid.columnsFor(
          _adaptiveLayout,
          tabBox.size.width,
        ),
        bottomSafeArea: _safeAreaBottom,
      ),
    );
  }

  BuildContext? get _activeTabContext =>
      _tabContentKeys[_tabKinds[tabController.index]]?.currentContext;

  double? _measuredHeight(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size.height : null;
  }

  /// Whether the active tab is still showing its loading placeholder, whose
  /// height says nothing about the content on its way.
  bool _activeTabIsLoading() {
    final tabContext = _activeTabContext;
    if (tabContext is! Element) return false;
    var loading = false;
    void visit(Element element) {
      if (loading) return;
      final widget = element.widget;
      if (widget is ProfileTabLoadingState ||
          widget is ProfileVideosGridSkeleton) {
        loading = true;
        return;
      }
      element.visitChildren(visit);
    }

    tabContext.visitChildren(visit);
    return loading;
  }

  bool _onTabScrollNotification(Notification notification) {
    if (notification is ScrollEndNotification) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _releaseInnerOverscroll(),
      );
    } else if (notification is ScrollMetricsNotification) {
      _scheduleScrollMeasurement();
    }
    return false;
  }

  /// A tab's viewport is sized a frame behind the header, so a gesture that
  /// meets [_outerScrollLimit] can hand the tab a few pixels it no longer has
  /// once the header settles. Ease the tab back to its end.
  void _releaseInnerOverscroll() {
    final inner = _nestedScrollKey.currentState?.innerController;
    if (!mounted || inner == null) return;
    for (final position in inner.positions) {
      if (position is ScrollActivityDelegate &&
          position.pixels > position.maxScrollExtent &&
          !position.isScrollingNotifier.value) {
        (position as ScrollActivityDelegate).goBallistic(0);
      }
    }
  }

  /// Identifies the running animation of [_settleOuterScrollToLimit].
  Object? _settling;

  /// Brings the header back down when the active tab became shorter than
  /// the offset the header is scrolled to: after a switch from a longer tab,
  /// or when a tab's content shrinks. A tab that is still loading is left
  /// alone until its content arrives.
  ///
  /// With [furthest], the header also comes down to that offset.
  void _settleOuterScrollToLimit({double? furthest}) {
    final controller = widget.scrollController;
    if (controller == null || !controller.hasClients) return;
    final position = controller.position;
    // A profile built beneath an opaque route is not laid out, so its
    // position has no viewport yet. The tabs' first layout reports metrics
    // to _onTabScrollNotification, which schedules this again.
    if (!position.hasViewportDimension) return;
    // A scroll in progress is left alone, unless it is this method's own
    // settle and [furthest] asks for more.
    final canRedirect = furthest != null && _settling != null;
    if (position.isScrollingNotifier.value && !canRedirect) return;
    final tabLimit = _outerScrollLimit(position.viewportDimension);
    final limit = furthest == null
        ? tabLimit
        : math.min(furthest, tabLimit ?? furthest);
    if (limit == null || position.pixels <= limit) return;
    if (_activeTabIsLoading()) return;
    final duration = kThemeAnimationDuration.autoReduceMotion(context);
    if (duration == Duration.zero) {
      controller.jumpTo(limit);
    } else {
      final settling = _settling = Object();
      _runDetached(
        controller
            .animateTo(limit, duration: duration, curve: Curves.easeOut)
            .whenComplete(() {
              if (_settling == settling) _settling = null;
            }),
        'settle profile header to tab height',
      );
    }
  }

  /// Dispatch the lazy-load event for the currently selected tab, unless it
  /// has already been synced this session. Extracted so it can also be
  /// triggered after BLoCs are created on first build — [_onTabChanged]
  /// doesn't fire for the initial [TabController] index.
  void _syncCurrentTabIfNeeded() {
    final kind = _tabKinds[tabController.index];
    if (_syncedKinds.contains(kind)) return;
    switch (kind) {
      case ProfileTabKind.videos:
        // Videos render from [widget.videos]; only the hidden ones among them
        // are read here. Opening a profile must not make a signer app ask.
        final cubit = _privateVideosCubit;
        if (cubit == null) return;
        _runDetached(
          cubit.load(allowUserInteraction: false),
          'load private videos',
        );
      case ProfileTabKind.collabs:
        final bloc = _collabVideosBloc;
        if (bloc == null) return;
        bloc.add(const ProfileCollabVideosFetchRequested());
      case ProfileTabKind.liked:
        final bloc = _likedVideosBloc;
        if (bloc == null) return;
        bloc.add(const ProfileLikedVideosSyncRequested());
      case ProfileTabKind.reposts:
        final bloc = _repostedVideosBloc;
        if (bloc == null) return;
        bloc.add(const ProfileRepostedVideosSyncRequested());
      case ProfileTabKind.bookmarks:
        final bloc = _savedVideosBloc;
        if (bloc == null) return;
        bloc.add(const ProfileSavedVideosSyncRequested());
      case ProfileTabKind.lists:
        // Lists render from [CuratedListService], which already synced during
        // its own initialization. Nothing to dispatch on first view, but the
        // tab still counts as synced so pull-to-refresh reaches it below.
        break;
      case ProfileTabKind.comments:
        final bloc = _commentsBloc;
        if (bloc == null) return;
        bloc.add(const ProfileCommentsSyncRequested());
    }
    _syncedKinds.add(kind);
  }

  void _onRefreshRequested() {
    _runDetached(_refreshSyncedTabs(), 'refresh synced profile tabs');
  }

  /// Re-syncs every tab the user has viewed and resolves once all of them have
  /// finished.
  ///
  /// Each sync event carries its own [Completer], which its handler completes
  /// in a `finally`. Watching the state stream instead cannot express this: an
  /// unchanged re-sync emits a state equal to the current one and bloc
  /// suppresses it, and a handler stays busy past its terminal emit while it
  /// writes its snapshot to the cache — so a settled-looking tab could still be
  /// mid-handler. Holding the indicator until the completers fire also keeps
  /// the next pull from landing on a bloc that is still working.
  Future<void> _refreshSyncedTabs() async {
    // The shelf shows on the Videos tab and decides what the Lists tab leaves
    // out, so it reads again whichever tab is showing.
    _seriesShelfReloads.value++;
    // Re-dispatch sync only for tabs that have been viewed (lazy load still
    // applies).
    final refreshes = <Future<void>>[];
    for (final kind in _syncedKinds) {
      switch (kind) {
        case ProfileTabKind.videos:
          final cubit = _privateVideosCubit;
          if (cubit != null) refreshes.add(cubit.load());
        case ProfileTabKind.collabs:
          final bloc = _collabVideosBloc;
          if (bloc == null) break;
          final completer = Completer<void>();
          bloc.add(ProfileCollabVideosFetchRequested(completer: completer));
          refreshes.add(completer.future);
        case ProfileTabKind.liked:
          final bloc = _likedVideosBloc;
          if (bloc == null) break;
          final completer = Completer<void>();
          bloc.add(ProfileLikedVideosSyncRequested(completer: completer));
          refreshes.add(completer.future);
        case ProfileTabKind.reposts:
          final bloc = _repostedVideosBloc;
          if (bloc == null) break;
          final completer = Completer<void>();
          bloc.add(ProfileRepostedVideosSyncRequested(completer: completer));
          refreshes.add(completer.future);
        case ProfileTabKind.bookmarks:
          final bloc = _savedVideosBloc;
          if (bloc == null) break;
          final completer = Completer<void>();
          bloc.add(ProfileSavedVideosSyncRequested(completer: completer));
          refreshes.add(completer.future);
        case ProfileTabKind.lists:
          final service = ref.read(curatedListsStateProvider.notifier).service;
          if (service == null) break;
          ref.invalidate(myListsWithThumbnailsProvider);
          // Forced: the service syncs once per session, so an unforced call
          // returns without querying and a list made on another device would
          // stay invisible until the next cold start.
          refreshes.add(service.fetchUserListsFromRelays(force: true));
        case ProfileTabKind.comments:
          final bloc = _commentsBloc;
          if (bloc == null) break;
          final completer = Completer<void>();
          bloc.add(ProfileCommentsSyncRequested(completer: completer));
          refreshes.add(completer.future);
      }
    }
    await Future.wait(refreshes);
  }

  Future<void> _refreshProfileContent() async {
    final profileRefresh = Completer<void>();

    if (widget.isOwnProfile) {
      try {
        context.read<MyProfileBloc>().add(
          MyProfileRefreshRequested(completer: profileRefresh),
        );
      } on ProviderNotFoundException {
        profileRefresh.complete();
      }
    } else {
      profileRefresh.complete();
    }

    // The Videos tab uses the same completer handshake as the other tabs, for
    // the same reason: its terminal emit is not the end of the handler, and a
    // refresh that changes nothing would emit a suppressed state.
    final feedRefresh = Completer<void>();
    context.read<ProfileFeedCubit>().add(
      ProfileFeedRefreshRequested(completer: feedRefresh),
    );

    final tabRefresh = _refreshSyncedTabs();

    await Future.wait([profileRefresh.future, feedRefresh.future, tabRefresh]);
  }

  @override
  void dispose() {
    _avatarLightbox.dispose();
    _seriesShelfReloads.dispose();
    widget.refreshNotifier?.removeListener(_onRefreshRequested);
    _observeCancellation(
      _likedRefreshSub?.cancel(),
      'cancel liked videos refresh subscription',
    );
    _observeCancellation(
      _repostsRefreshSub?.cancel(),
      'cancel reposts refresh subscription',
    );
    _observeCancellation(
      _collabsRefreshSub?.cancel(),
      'cancel collabs refresh subscription',
    );
    _observeCancellation(
      _savedRefreshSub?.cancel(),
      'cancel saved videos refresh subscription',
    );
    // Close the BLoCs we created
    _closeBloc(_likedVideosBloc, 'liked videos');
    _closeBloc(_repostedVideosBloc, 'reposted videos');
    _closeBloc(_collabVideosBloc, 'collab videos');
    _closeBloc(_commentsBloc, 'profile comments');
    _closeBloc(_savedVideosBloc, 'saved videos');
    _closeBloc(_privateVideosCubit, 'private videos');
    super.dispose();
  }

  void _closeBloc(BlocBase<Object?>? bloc, String name) {
    if (bloc == null) return;
    final lifetime = _blocLifetimes.remove(bloc);
    if (lifetime == null) {
      _runDetached(bloc.close(), 'close $name BLoC');
      return;
    }
    lifetime.releaseOwner();
  }

  T _ownBloc<T extends BlocBase<Object?>>(T bloc, String name) {
    _blocLifetimes[bloc] = ProfileTabBlocLifetime(
      bloc: bloc,
      observeClose: (close) => _runDetached(close, 'close $name BLoC'),
    );
    return bloc;
  }

  VoidCallback? _acquireFeedLease(BlocBase<Object?> bloc) =>
      _blocLifetimes[bloc]?.acquire();

  VoidCallback? _acquireLikedFeedLease() =>
      _acquireFeedLease(_likedVideosBloc!);

  VoidCallback? _acquireRepostsFeedLease() =>
      _acquireFeedLease(_repostedVideosBloc!);

  VoidCallback? _acquireCollabsFeedLease() =>
      _acquireFeedLease(_collabVideosBloc!);

  VoidCallback? _acquireSavedFeedLease() =>
      _acquireFeedLease(_savedVideosBloc!);

  /// The grid widget for a given tab [kind].
  Widget _gridForKind(ProfileTabKind kind) {
    switch (kind) {
      case ProfileTabKind.liked when _likedVideosBloc == null:
      case ProfileTabKind.reposts when _repostedVideosBloc == null:
      case ProfileTabKind.bookmarks when _savedVideosBloc == null:
        // Nobody is signed in, so there is no viewer whose list to show.
        return const SizedBox.shrink();
      case ProfileTabKind.videos:
        final privateVideosCubit = _privateVideosCubit;
        if (privateVideosCubit == null) {
          return ProfileVideosGrid(
            videos: widget.videos,
            userIdHex: widget.userIdHex,
            isLoading: widget.isLoadingVideos,
          );
        }
        return BlocSelector<
          PrivateVideosCubit,
          PrivateVideosState,
          List<PrivateVideo>
        >(
          bloc: privateVideosCubit,
          selector: (state) => state.videos,
          builder: (context, hiddenVideos) => ProfileVideosGrid(
            videos: widget.videos,
            hiddenVideos: hiddenVideos,
            userIdHex: widget.userIdHex,
            isLoading: widget.isLoadingVideos,
          ),
        );
      case ProfileTabKind.collabs:
        return ProfileCollabsGrid(
          isOwnProfile: widget.isOwnProfile,
          userIdHex: widget.userIdHex,
          acquireFeedLease: _acquireCollabsFeedLease,
        );
      case ProfileTabKind.liked:
        return ProfileLikedGrid(
          isOwnProfile: widget.isOwnProfile,
          userIdHex: widget.userIdHex,
          acquireFeedLease: _acquireLikedFeedLease,
        );
      case ProfileTabKind.reposts:
        return ProfileRepostsGrid(
          isOwnProfile: widget.isOwnProfile,
          userIdHex: widget.userIdHex,
          acquireFeedLease: _acquireRepostsFeedLease,
        );
      case ProfileTabKind.bookmarks:
        return ProfileSavedGrid(
          userIdHex: widget.userIdHex,
          acquireFeedLease: _acquireSavedFeedLease,
        );
      case ProfileTabKind.lists:
        return const ProfileListsGrid();
      case ProfileTabKind.comments:
        return ProfileCommentsGrid(isOwnProfile: widget.isOwnProfile);
    }
  }

  /// The tab-bar anchor, localized name and icon for a given tab [kind].
  ProfileTab _tabPresentationFor(ProfileTabKind kind) {
    final l10n = context.l10n;
    return switch (kind) {
      ProfileTabKind.videos => (
        semanticId: SemanticIds.profileVideosTab,
        label: l10n.profileVideosLabel,
        icon: DivineIconName.play,
      ),
      ProfileTabKind.collabs => (
        semanticId: SemanticIds.profileCollabsTab,
        label: l10n.profileCollabsLabel,
        icon: DivineIconName.users,
      ),
      ProfileTabKind.liked => (
        semanticId: SemanticIds.profileLikedTab,
        label: l10n.profileLikedLabel,
        icon: DivineIconName.heart,
      ),
      ProfileTabKind.reposts => (
        semanticId: SemanticIds.profileRepostsTab,
        label: l10n.profileRepostsLabel,
        icon: DivineIconName.repeat,
      ),
      ProfileTabKind.bookmarks => (
        semanticId: SemanticIds.profileBookmarksTab,
        label: l10n.shareMenuBookmarks,
        icon: DivineIconName.bookmarkSimple,
      ),
      ProfileTabKind.lists => (
        semanticId: SemanticIds.profileListsTab,
        label: l10n.profileListsLabel,
        icon: DivineIconName.squaresFour,
      ),
      ProfileTabKind.comments => (
        semanticId: SemanticIds.profileCommentsTab,
        label: l10n.profileCommentsLabel,
        icon: DivineIconName.chatCircle,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(profileListsKindProvider, (_, _) => _showStartOfLists());
    _safeAreaTop = MediaQuery.paddingOf(context).top;
    _safeAreaBottom = MediaQuery.viewPaddingOf(context).bottom;
    _adaptiveLayout = context.adaptiveLayout;
    _scheduleScrollMeasurement();
    final followRepository = ref.watch(followRepositoryProvider);
    final likesRepository = ref.watch(likesRepositoryProvider);
    final repostsRepository = ref.watch(repostsRepositoryProvider);
    final videosRepository = ref.watch(videosRepositoryProvider);
    final commentsRepository = ref.watch(commentsRepositoryProvider);
    // Own profile only, so visiting someone else never builds the viewer's
    // bookmark repository just to leave it unused.
    final bookmarksRepository = widget.isOwnProfile
        ? ref.watch(bookmarksRepositoryProvider)
        : null;
    final privateVideosRepository = widget.isOwnProfile
        ? ref.watch(privateVideosRepositoryProvider)
        : null;
    if (privateVideosRepository != null) {
      // A remote signer can come online after the list could not be signed for.
      ref.listen(currentAuthRpcCapabilityProvider, (_, _) {
        final cubit = _privateVideosCubit;
        if (cubit == null || !_syncedKinds.contains(ProfileTabKind.videos)) {
          return;
        }
        _runDetached(
          cubit.load(allowUserInteraction: false),
          'load private videos after a signer change',
        );
      });
    }
    final contentBlocklistRepository = ref.watch(
      contentBlocklistRepositoryProvider,
    );
    final viewerPubkey = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    // The own profile's Liked, Reposts and Bookmarks are the viewer's own
    // lists, cached under the viewer's key, so with nobody signed in their
    // blocs are not built at all.
    final buildsViewerTabs = !widget.isOwnProfile || viewerPubkey != null;
    // Empty only while nobody is signed in: the tab blocs take a non-null
    // viewer.
    final currentUserPubkey = viewerPubkey ?? '';

    // The Videos tab's BLoC is provided by the ancestor `ProfileFeedScope`, so
    // its revalidation flag is read here (rather than via a stored stream
    // subscription like the tabs created below) to drive the sticky bar.
    final videosRefreshing = context.select<ProfileFeedCubit, bool>(
      (cubit) => cubit.state.isRefreshing,
    );

    final blocsDeps = (
      userIdHex: widget.userIdHex,
      isOwnProfile: widget.isOwnProfile,
      currentUserPubkey: currentUserPubkey,
      likesRepository: likesRepository as Object,
      repostsRepository: repostsRepository as Object,
      videosRepository: videosRepository as Object,
      commentsRepository: commentsRepository as Object,
      contentBlocklistRepository: contentBlocklistRepository as Object,
      bookmarksRepository: bookmarksRepository,
      privateVideosRepository: privateVideosRepository,
    );

    // Create the tab BLoCs on first build, and recreate them whenever any
    // captured dependency changes identity (profile switch, auth flip,
    // account switch, sign-out, own↔other flip). Store references for
    // refresh capability.
    if (_blocsDeps != blocsDeps) {
      _closeBloc(_likedVideosBloc, 'stale liked videos');
      _closeBloc(_repostedVideosBloc, 'stale reposted videos');
      _closeBloc(_collabVideosBloc, 'stale collab videos');
      _closeBloc(_commentsBloc, 'stale profile comments');
      _closeBloc(_savedVideosBloc, 'stale saved videos');
      _closeBloc(_privateVideosCubit, 'stale private videos');

      // Reset lazy load flags when switching profiles
      _syncedKinds.clear();

      // Create BLoCs but DON'T sync yet - lazy load when tab is viewed
      // VideosRepository handles cache-first lookups via SQLite localStorage
      _likedVideosBloc = buildsViewerTabs
          ? _ownBloc(
              ProfileLikedVideosBloc(
                likesRepository: likesRepository,
                videosRepository: videosRepository,
                contentBlocklistRepository: contentBlocklistRepository,
                currentUserPubkey: currentUserPubkey,
                targetUserPubkey: widget.userIdHex,
                removedVideoIds: videosRepository.removedVideoIds,
                deletedVideoFilter: videosRepository.isVideoKnownDeleted,
              )..add(const ProfileLikedVideosSubscriptionRequested()),
              'liked videos',
            )
          : null;
      // Sync deferred until user views Liked tab

      // Mirror the Liked bloc's refreshing flag so the pinned tab bar can
      // render the sticky revalidation bar.
      _observeCancellation(
        _likedRefreshSub?.cancel(),
        'cancel stale liked videos refresh subscription',
      );
      _likedRefreshing = false;
      _likedRefreshSub = _likedVideosBloc?.stream.listen((likedState) {
        if (likedState.isRefreshing != _likedRefreshing && mounted) {
          setState(() => _likedRefreshing = likedState.isRefreshing);
        }
      });

      _repostedVideosBloc = buildsViewerTabs
          ? _ownBloc(
              ProfileRepostedVideosBloc(
                repostsRepository: repostsRepository,
                videosRepository: videosRepository,
                currentUserPubkey: currentUserPubkey,
                targetUserPubkey: widget.userIdHex,
                removedVideoIds: videosRepository.removedVideoIds,
                deletedVideoFilter: videosRepository.isVideoKnownDeleted,
              )..add(const ProfileRepostedVideosSubscriptionRequested()),
              'reposted videos',
            )
          : null;
      // Sync deferred until user views Reposts tab

      _observeCancellation(
        _repostsRefreshSub?.cancel(),
        'cancel stale reposts refresh subscription',
      );
      _repostsRefreshing = false;
      _repostsRefreshSub = _repostedVideosBloc?.stream.listen((repostsState) {
        if (repostsState.isRefreshing != _repostsRefreshing && mounted) {
          setState(() => _repostsRefreshing = repostsState.isRefreshing);
        }
      });

      // Collabs render on every profile (#5213); Bookmarks and Lists are
      // own-profile only.
      _collabVideosBloc = _ownBloc(
        ProfileCollabVideosBloc(
          videosRepository: videosRepository,
          targetUserPubkey: widget.userIdHex,
          removedVideoIds: videosRepository.removedVideoIds,
          deletedVideoFilter: videosRepository.isVideoKnownDeleted,
        ),
        'collab videos',
      );
      _observeCancellation(
        _collabsRefreshSub?.cancel(),
        'cancel stale collabs refresh subscription',
      );
      _collabsRefreshing = false;
      _collabsRefreshSub = _collabVideosBloc!.stream.listen((collabsState) {
        if (collabsState.isRefreshing != _collabsRefreshing && mounted) {
          setState(() => _collabsRefreshing = collabsState.isRefreshing);
        }
      });

      // Sync deferred until the user views the Collabs tab.

      _commentsBloc = _ownBloc(
        ProfileCommentsBloc(
          commentsRepository: commentsRepository,
          targetUserPubkey: widget.userIdHex,
        ),
        'profile comments',
      );
      // Sync deferred until user views Comments tab

      _observeCancellation(
        _savedRefreshSub?.cancel(),
        'cancel stale saved videos refresh subscription',
      );
      _savedRefreshing = false;
      _savedVideosBloc = bookmarksRepository == null || viewerPubkey == null
          ? null
          : _ownBloc(
              ProfileSavedVideosBloc(
                bookmarksRepository: bookmarksRepository,
                videosRepository: videosRepository,
                currentUserPubkey: viewerPubkey,
                removedVideoIds: videosRepository.removedVideoIds,
                deletedVideoFilter: videosRepository.isVideoKnownDeleted,
              ),
              'saved videos',
            );
      // Sync deferred until user views Bookmarks tab
      _savedRefreshSub = _savedVideosBloc?.stream.listen((savedState) {
        if (savedState.isRefreshing != _savedRefreshing && mounted) {
          setState(() => _savedRefreshing = savedState.isRefreshing);
        }
      });

      _privateVideosCubit = privateVideosRepository == null
          ? null
          : _ownBloc(
              PrivateVideosCubit(repository: privateVideosRepository),
              'private videos',
            );
      // Loading deferred until user views Videos tab

      _blocsDeps = blocsDeps;

      // Kick off the lazy sync for the currently selected tab. On a fresh
      // mount tab 0 reads only the hidden videos (the others come from
      // [widget.videos]); any other restored tab fires its own sync event.
      // Deferred to a post-frame callback so we don't emit new BLoC states
      // during this build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncCurrentTabIfNeeded();
      });
    }

    // Build the base widget with the tab BLoCs using .value() to provide
    // our managed instances. Collabs is provided on every profile. The tab
    // order is resolved from
    // [_tabKinds].
    final tabContent = MultiBlocProvider(
      providers: [
        if (_likedVideosBloc case final likedVideosBloc?)
          BlocProvider<ProfileLikedVideosBloc>.value(value: likedVideosBloc),
        if (_repostedVideosBloc case final repostedVideosBloc?)
          BlocProvider<ProfileRepostedVideosBloc>.value(
            value: repostedVideosBloc,
          ),
        BlocProvider<ProfileCollabVideosBloc>.value(value: _collabVideosBloc!),
        BlocProvider<ProfileCommentsBloc>.value(value: _commentsBloc!),
        if (_savedVideosBloc case final savedVideosBloc?)
          BlocProvider<ProfileSavedVideosBloc>.value(value: savedVideosBloc),
      ],
      child: ColoredBox(
        color: profileTabGround(context.vineColors),
        child: NotificationListener<Notification>(
          onNotification: _onTabScrollNotification,
          child: _SeriesShelfAbove(
            creatorPubkey: widget.userIdHex,
            reloads: _seriesShelfReloads,
            child: ActiveTabBarView(
              controller: tabController,
              children: [
                for (final kind in _tabKinds)
                  KeyedSubtree(
                    key: _tabContentKeys.putIfAbsent(kind, GlobalKey.new),
                    child: _gridForKind(kind),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    final content = RefreshIndicator(
      color: context.vineColors.accentPositive,
      backgroundColor: context.vineColors.surfaceContainer,
      notificationPredicate: (_) => true,
      onRefresh: _refreshProfileContent,
      child: ClipRRect(
        borderRadius: const .vertical(bottom: .circular(30)),
        child: ColoredBox(
          color: context.vineColors.surface,
          child: DefaultTabController(
            length: _tabKinds.length,
            child: NestedScrollView(
              key: _nestedScrollKey,
              controller: widget.scrollController,
              physics: ProfileOuterScrollPhysics(
                scrollLimit: _outerScrollLimit,
                parent: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
              ),
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                // Profile Header (GlobalKey for measuring height)
                SliverToBoxAdapter(
                  child: ProfileAvatarLightboxScope(
                    openRoute: _avatarLightbox,
                    child: Stack(
                      key: _headerSliverKey,
                      children: [
                        ProfileBannerLayer(
                          userIdHex: widget.userIdHex,
                          isOwnProfile: widget.isOwnProfile,
                          profile: widget.profile,
                        ),
                        ProfileHeaderWidget(
                          key: _headerKey,
                          userIdHex: widget.userIdHex,
                          isOwnProfile: widget.isOwnProfile,
                          videoCount: widget.videos.length,
                          profile: widget.profile,
                          profileStats: widget.profileStats,
                          onEditProfile: widget.onEditProfile,
                          onBack: widget.onBack,
                          onMore: widget.onMore,
                          displayNameHint: widget.displayNameHint,
                          avatarUrlHint: widget.avatarUrlHint,
                          displayName: widget.displayName,
                          onOpenClips: widget.onOpenClips,
                          onMessageUser: widget.onMessageUser,
                          isMessageRestricted: widget.isMessageRestricted,
                          onShareProfile: widget.onShareProfile,
                          onBlockedTap: widget.onBlockedTap,
                        ),
                      ],
                    ),
                  ),
                ),

                // Sticky Tab Bar
                ProfileTabBar(
                  controller: tabController,
                  scrollController: widget.scrollController,
                  tabs: [
                    for (final kind in _tabKinds) _tabPresentationFor(kind),
                  ],
                  headerKey: _headerKey,
                  barKey: _tabBarKey,
                  // Sticky cache-revalidation bar for the active cached tab.
                  isRefreshing: _activeTabRefreshing(videosRefreshing),
                ),
              ],
              body: tabContent,
            ),
          ),
        ),
      ),
    );

    // Provide OthersFollowersBloc only for other profiles so the follow
    // button can optimistically update the followers count after a
    // follow/unfollow action.
    Widget grid = content;
    if (!widget.isOwnProfile) {
      grid = BlocProvider<OthersFollowersBloc>(
        key: ValueKey((
          followRepository,
          contentBlocklistRepository,
          currentUserPubkey,
          widget.userIdHex,
        )),
        create: (_) => OthersFollowersBloc(
          followRepository: followRepository,
          contentBlocklistRepository: contentBlocklistRepository,
          currentUserPubkey: currentUserPubkey,
        )..add(OthersFollowersListLoadRequested(widget.userIdHex)),
        child: content,
      );
    }

    return ScreenFrameTraceScope(screen: .profile, child: grid);
  }
}

/// Layout sizes the profile's outer scroll limit is computed from.
typedef _ProfileScrollMeasurements = ({
  double header,
  double tabBar,
  double content,
  double minimumContent,
});

/// The [SeriesShelfScope] above the profile's tabs while series play in the
/// series player, so the shelf on the Videos tab and the Lists tab read the
/// same series.
class _SeriesShelfAbove extends ConsumerWidget {
  const _SeriesShelfAbove({
    required this.creatorPubkey,
    required this.reloads,
    required this.child,
  });

  final String creatorPubkey;

  final Listenable reloads;

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isFeatureEnabledProvider(FeatureFlag.seriesPlayer))) {
      return child;
    }
    return SeriesShelfScope(
      creatorPubkey: creatorPubkey,
      reloads: reloads,
      child: child,
    );
  }
}
