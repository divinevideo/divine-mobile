// ABOUTME: Router-driven Instagram-style profile screen implementation
// ABOUTME: Uses CustomScrollView with slivers for smooth scrolling, URL is source of truth

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/my_profile/my_profile_bloc.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_scope.dart';
import 'package:openvine/blocs/profile_feed/profile_tab_retap_cubit.dart';
import 'package:openvine/blocs/profile_link/profile_link_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/router/routes/library_routes.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/npub_hex.dart';
import 'package:openvine/utils/profile_share_url.dart';
import 'package:openvine/utils/share_position_origin.dart';
import 'package:openvine/utils/share_sheet.dart';
import 'package:openvine/widgets/profile/blocked_user_screen.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_content.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_result.dart';
import 'package:openvine/widgets/profile/profile_grid.dart';
import 'package:openvine/widgets/profile/profile_video_feed_view.dart';
import 'package:unified_logger/unified_logger.dart';

/// Router-driven ProfileScreen - Instagram-style scrollable profile
class ProfileScreenRouter extends ConsumerStatefulWidget {
  /// Route name for this screen.
  static const routeName = 'profile';

  /// Base path for profile routes.
  static const String path = RoutePaths.profile;

  /// Path for this route (grid mode).
  static const pathWithNpub = '/profile/:npub';

  /// Path for this route (feed mode).
  static const pathWithIndex = '/profile/:npub/:index';

  /// Build path for grid mode or specific npub.
  static String pathForNpub(String npub) => RoutePaths.profileForNpub(npub);

  /// Build path for feed mode with specific npub and index.
  static String pathForIndex(String npub, int index) =>
      RoutePaths.profileForIndex(npub, index);

  /// Resolves the concrete destination for the `/profile/me` placeholder.
  ///
  /// A null [videoIndex] means grid mode and resolves to [pathForNpub]; any
  /// non-null index means fullscreen feed mode at that video and resolves to
  /// [pathForIndex]. Index 0 is the first video of the feed, not the grid.
  ///
  /// [isAuthenticated] and [currentPublicKeyHex] come from two independent
  /// AuthService fields and can disagree: on a cold start with a restored
  /// identity the pubkey is already known while the auth state is still
  /// `checking`. Either one being absent sends the caller to the home feed,
  /// so a signed-out session never lands on a profile.
  @visibleForTesting
  static String meProfileRedirectPath({
    required bool isAuthenticated,
    required String? currentPublicKeyHex,
    required int? videoIndex,
  }) {
    if (!isAuthenticated || currentPublicKeyHex == null) {
      return VideoFeedPage.pathForIndex(0);
    }

    final currentUserNpub = NostrKeyUtils.encodePubKey(currentPublicKeyHex);
    return videoIndex == null
        ? pathForNpub(currentUserNpub)
        : pathForIndex(currentUserNpub, videoIndex);
  }

  const ProfileScreenRouter({super.key});

  @override
  ConsumerState<ProfileScreenRouter> createState() =>
      _ProfileScreenRouterState();
}

class _ProfileScreenRouterState extends ConsumerState<ProfileScreenRouter>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();

  /// Notifier to trigger refresh of profile BLoCs (likes, reposts).
  final _refreshNotifier = ValueNotifier<int>(0);

  @override
  void dispose() {
    _scrollController.dispose();
    _refreshNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Log.info('🧭 ProfileScreenRouter.build', name: 'ProfileScreenRouter');

    // Resolve this branch's route context. Until the scoped provider's
    // Stream.value emits (the very first sub-frame), fall back to parsing the
    // branch's own location synchronously so the first frame already renders
    // the real profile layout — settings button included — instead of a blank
    // placeholder. GoRouterState.of(context) is a direct widget read, so it
    // observes this branch's route (matching the scoped override in
    // app_router.dart), not the globally-active tab's.
    final routeContext =
        ref.watch(pageContextProvider).asData?.value ??
        parseRoute(GoRouterState.of(context).uri.path);

    // Check if this is own profile grid view (needs own scaffold)
    final currentUserHex = ref.read(authServiceProvider).currentPublicKeyHex;
    final isOwnProfileGrid = isOwnProfileGridRoute(
      routeContext,
      currentUserHex,
    );

    final content = _ProfileContentView(
      routeContext: routeContext,
      scrollController: _scrollController,
      onEditProfile: _editProfile,
      onOpenClips: _openClips,
      onMore: _more,
      onShareProfile: _shareProfile,
      refreshNotifier: _refreshNotifier,
    );

    if (isOwnProfileGrid) {
      final userIdHex = ref.read(authServiceProvider).currentPublicKeyHex;
      // Read-only handle: available at identity-known, so the own-profile
      // header renders the user's real cached name and avatar instead of a
      // generated placeholder while relays connect (#6423). MyProfileBloc
      // only reads.
      final profileRepository = ref.watch(profileReadRepositoryProvider);
      final identityClaimsRepository = ref.watch(
        identityClaimsRepositoryProvider,
      );

      if (userIdHex == null || profileRepository == null) {
        // No identity at all yet. Render the real profile layout — its header,
        // stats, and video grid degrade to skeletons while MyProfileBloc is
        // absent — instead of a separate loading view. Once the identity
        // resolves, the BlocProvider below mounts and the layout fills in.
        return ProfileScaffold(body: content);
      }

      return BlocProvider<MyProfileBloc>(
        key: ValueKey((userIdHex, profileRepository, identityClaimsRepository)),
        create: (context) =>
            MyProfileBloc(
                profileRepository: profileRepository,
                pubkey: userIdHex,
                identityClaimsRepository: identityClaimsRepository,
              )
              ..add(const MyProfileSubscriptionRequested())
              ..add(const MyProfileFetchRequested()),
        child: ProfileScaffold(body: content),
      );
    }

    return content;
  }

  // Action methods

  Future<void> _editProfile() async {
    // Navigate directly to edit-profile route (defined outside ShellRoute)
    await const EditProfileRouteData().push<void>(context);
  }

  Future<void> _shareProfile(
    BuildContext shareButtonContext,
    String userIdHex,
  ) async {
    // Capture l10n callable functions before any awaits to avoid
    // use_build_context_synchronously warnings.
    final l10n = context.l10n;
    final shareTextFn = l10n.profileShareText;
    final shareSubjectFn = l10n.profileShareSubject;
    final sharePositionOrigin = shareAnchorForContext(shareButtonContext);
    final linkCubit = shareButtonContext.read<ProfileLinkCubit>();

    try {
      // Get profile info for better share text
      final profile = await ref
          .read(profileReadRepositoryProvider)
          ?.getCachedProfile(pubkey: userIdHex);
      final displayName = profile?.bestDisplayName ?? 'User';

      if (!mounted) return;
      final profileUrl = await resolveProfileShareUrl(
        ref,
        pubkey: userIdHex,
        profile: profile,
        linkCubit: linkCubit,
      );
      if (!mounted) return;
      final shareText = shareTextFn(displayName, profileUrl);

      final result = await showShareSheetAtOrigin(
        ShareParams(text: shareText, subject: shareSubjectFn(displayName)),
        sharePositionOrigin: sharePositionOrigin,
      );

      if (result.status == ShareResultStatus.success) {
        Log.info(
          'Profile shared successfully',
          name: 'ProfileScreenRouter',
          category: LogCategory.ui,
        );
      }
    } catch (e) {
      Log.error(
        'Error sharing profile: $e',
        name: 'ProfileScreenRouter',
        category: LogCategory.ui,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            context.l10n.profileShareFailed,
            error: true,
          ),
        );
      }
    }
  }

  void _openClips() {
    // Navigate to clips route (defined outside ShellRoute)
    runDetached(
      const LibraryDraftsRouteData().push<void>(context),
      'open profile clips',
      logName: 'ProfileScreenRouter',
      category: LogCategory.ui,
    );
  }

  Future<void> _more(String userIdHex) async {
    final result = await VineBottomSheet.show<MoreSheetResult>(
      context: context,
      scrollable: false,
      body: MoreSheetContent(
        userIdHex: userIdHex,
        displayName:
            '', // unused on own profile (no Report/Block/Unfollow labels)
        isFollowing: false,
        isBlocked: false,
        showBlock: false,
        showEmbedCode: true,
      ),
      children: const [],
    );

    if (!mounted) return;
    switch (result) {
      case MoreSheetResult.copy:
        await _copyNpub(userIdHex);
      case MoreSheetResult.embedCode:
        await _copyEmbedCode(userIdHex);
      case null:
      case MoreSheetResult.unfollow:
      case MoreSheetResult.report:
      case MoreSheetResult.blockConfirmed:
      case MoreSheetResult.unblockConfirmed:
      case MoreSheetResult.addToList:
      case MoreSheetResult.awardBadge:
        break;
    }
  }

  Future<void> _copyNpub(String userIdHex) async {
    final npub = NostrKeyUtils.encodePubKey(userIdHex);
    await Clipboard.setData(ClipboardData(text: npub));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(context.l10n.profilePublicKeyCopied),
      );
    }
  }

  Future<void> _copyEmbedCode(String userIdHex) async {
    final npub = NostrKeyUtils.encodePubKey(userIdHex);
    final embedSnippet =
        '<iframe\n'
        '  src="https://divine.video/embed?npub=$npub"\n'
        '  width="350"\n'
        '  height="380"\n'
        '  style="border-radius: 12px; border: none;"\n'
        '  title="Divine Video Widget"\n'
        '></iframe>';
    await Clipboard.setData(ClipboardData(text: embedSnippet));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(context.l10n.profileEmbedCodeCopied),
      );
    }
  }
}

/// The scaffold the own-profile grid renders inside, and nothing else does.
///
/// Public only so a test can assert the screen took the own-profile branch by
/// finding the real widget, rather than re-implementing the predicate and
/// proving nothing about the screen.
@visibleForTesting
class ProfileScaffold extends StatelessWidget {
  /// Creates the own-profile grid's scaffold around [body].
  const ProfileScaffold({required this.body, super.key});

  /// The profile content this scaffold wraps.
  final Widget body;

  @override
  Widget build(BuildContext context) {
    // No bottom nav here — the enclosing AppShell provides the shared
    // VineBottomNav for every tab (own-profile no longer bypasses the shell).
    return Scaffold(
      backgroundColor: context.vineColors.surface,
      body: body,
    );
  }
}

/// Private widget that handles profile content based on route context.
class _ProfileContentView extends ConsumerWidget {
  const _ProfileContentView({
    required this.routeContext,
    required this.scrollController,
    required this.onEditProfile,
    required this.onOpenClips,
    required this.onMore,
    required this.onShareProfile,
    required this.refreshNotifier,
  });

  final RouteContext routeContext;
  final ScrollController scrollController;
  final VoidCallback onEditProfile;
  final VoidCallback onOpenClips;
  final void Function(String userIdHex) onMore;
  final void Function(BuildContext context, String userIdHex) onShareProfile;
  final ValueNotifier<int> refreshNotifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (routeContext.type != RouteType.profile) {
      // During navigation transitions, we may briefly see non-profile routes.
      // Just show nothing rather than an error message.
      return const SizedBox.shrink();
    }

    // Convert npub to hex for profile feed provider
    final npub = routeContext.npub ?? '';

    // Handle "me" special case - redirect to actual user profile
    if (npub == 'me') {
      return _MeProfileRedirect(videoIndex: routeContext.videoIndex);
    }

    final userIdHex = npubToHexOrNull(npub);

    if (userIdHex == null) {
      return Center(child: Text(context.l10n.profileInvalidId));
    }

    // Get current user for comparison
    final authService = ref.watch(authServiceProvider);
    final currentUserHex = authService.currentPublicKeyHex;
    if (currentUserHex == null || currentUserHex.isEmpty) {
      return const Center(child: DivineCircularProgressIndicator());
    }

    // The top-level router redirects every other-user visit before this
    // branch builds. During an account switch, fail closed until that redirect
    // settles instead of briefly exposing own-profile actions for another user.
    if (!routeIdentifiesUser(npub, currentUserHex)) {
      return const Center(child: DivineCircularProgressIndicator());
    }

    // Check if this user has muted us (mutual mute blocking)
    // Note: We only block profile viewing for users who muted US, not users WE blocked.
    // Users can still view profiles of people they blocked (to unblock them).
    ref.watch(blocklistVersionProvider);
    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
    if (blocklistRepository.hasMutedUs(userIdHex) ||
        blocklistRepository.hasBlockedUs(userIdHex)) {
      // safePop: a deep link to a profile whose owner blocked or muted the
      // viewer lands here with a one-entry stack, where a raw pop throws.
      return BlockedUserScreen(onBack: context.safePop, userIdHex: userIdHex);
    }

    // Opening a video from the grid is not opening the profile.
    final isGrid = routeContext.videoIndex == null;
    final profile = ProfileFeedScope(
      userIdHex: userIdHex,
      loadEntryPoint: isGrid ? ScreenLoadEntryPoint.ownProfile : null,
      child: _ProfileDataView(
        npub: npub,
        userIdHex: userIdHex,
        isOwnProfile: true,
        videoIndex: routeContext.videoIndex,
        scrollController: scrollController,
        onEditProfile: onEditProfile,
        onOpenClips: onOpenClips,
        onMore: onMore,
        onShareProfile: onShareProfile,
        refreshNotifier: refreshNotifier,
      ),
    );

    if (!isGrid) return profile;
    return _OwnProfileLoadSession(child: profile);
  }
}

/// Screen-analytics session name for the own profile.
const _ownProfileScreenName = 'own_profile';

/// Starts the own profile's screen-load session.
///
/// The profile tab is a shell branch, and the root `PageLoadObserver` sees no
/// branch navigation, so nothing else starts one and every `markDataLoaded`
/// for the own profile was dropped.
class _OwnProfileLoadSession extends ConsumerStatefulWidget {
  const _OwnProfileLoadSession({required this.child});

  final Widget child;

  @override
  ConsumerState<_OwnProfileLoadSession> createState() =>
      _OwnProfileLoadSessionState();
}

class _OwnProfileLoadSessionState
    extends ConsumerState<_OwnProfileLoadSession> {
  late final ScreenAnalyticsService _screenAnalytics;

  @override
  void initState() {
    super.initState();
    _screenAnalytics = ref.read(screenAnalyticsServiceProvider)
      ..startScreenLoad(_ownProfileScreenName);
  }

  @override
  void dispose() {
    _screenAnalytics.endScreen(_ownProfileScreenName);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Handles redirect when npub is "me".
class _MeProfileRedirect extends ConsumerWidget {
  const _MeProfileRedirect({required this.videoIndex});

  final int? videoIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authServiceProvider);
    final redirectPath = ProfileScreenRouter.meProfileRedirectPath(
      isAuthenticated: authService.isAuthenticated,
      currentPublicKeyHex: authService.currentPublicKeyHex,
      videoIndex: videoIndex,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The enclosing route body returns SizedBox.shrink() whenever the
      // location is briefly non-profile during a transition, so this widget
      // can be unmounted before the frame ends.
      if (!context.mounted) return;
      context.go(redirectPath);
    });

    // Show loading while redirecting
    return const Center(child: DivineCircularProgressIndicator());
  }
}

/// Displays profile data after loading videos and stats.
class _ProfileDataView extends ConsumerWidget {
  const _ProfileDataView({
    required this.npub,
    required this.userIdHex,
    required this.isOwnProfile,
    required this.videoIndex,
    required this.scrollController,
    required this.onEditProfile,
    required this.onOpenClips,
    required this.onMore,
    required this.onShareProfile,
    required this.refreshNotifier,
  });

  final String npub;
  final String userIdHex;
  final bool isOwnProfile;
  final int? videoIndex;
  final ScrollController scrollController;
  final VoidCallback onEditProfile;
  final VoidCallback onOpenClips;
  final void Function(String userIdHex) onMore;
  final void Function(BuildContext context, String userIdHex) onShareProfile;
  final ValueNotifier<int> refreshNotifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Get video data and stats from providers
    final feedState = context.watch<ProfileFeedCubit>().state;
    final profileStats = ref
        .watch(userProfileStatsReactiveProvider(userIdHex))
        .value;
    final profile = ref.watch(userProfileReactiveProvider(userIdHex)).value;

    if (feedState.status == ProfileFeedStatus.ready) {
      ref
          .read(screenAnalyticsServiceProvider)
          .markDataLoaded(
            _ownProfileScreenName,
            dataMetrics: {'video_count': feedState.videos.length},
          );
    }

    return _RetryOnProfileTabRetap(
      child: BlocListener<BackgroundPublishBloc, BackgroundPublishState>(
        listenWhen: (_, current) => current.recentlyPublished.isNotEmpty,
        listener: (context, state) {
          // Refresh the feed when a background publish succeeds.
          context.read<ProfileFeedCubit>().add(
            const ProfileFeedRefreshRequested(),
          );
        },
        // The profile stays on screen whatever the feed's status: a failed load
        // shows its error and retry inside the Videos tab, so the header,
        // Settings and pull-to-refresh remain reachable (#9773).
        child: ProfileViewSwitcher(
          npub: npub,
          userIdHex: userIdHex,
          isOwnProfile: isOwnProfile,
          profile: profile,
          profileStats: profileStats,
          videos: feedState.videos,
          isLoadingVideos: feedState.isLoadingVideos,
          videoIndex: videoIndex,
          scrollController: scrollController,
          onEditProfile: onEditProfile,
          onOpenClips: onOpenClips,
          onMore: onMore,
          onShareProfile: onShareProfile,
          refreshNotifier: refreshNotifier,
        ),
      ),
    );
  }
}

/// Retries a failed profile load when the user re-taps the Profile tab.
///
/// The retap cubit is provided only above the app shell, so the lookup is
/// lenient for a profile shown outside it.
class _RetryOnProfileTabRetap extends StatelessWidget {
  const _RetryOnProfileTabRetap({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final retaps = context.read<ProfileTabRetapCubit?>();
    if (retaps == null) return child;
    return BlocListener<ProfileTabRetapCubit, int>(
      bloc: retaps,
      listener: (context, _) => context.read<ProfileFeedCubit>().add(
        const ProfileFeedRetryRequested(),
      ),
      child: child,
    );
  }
}

/// Switches between grid view and video feed view based on videoIndex.
class ProfileViewSwitcher extends StatelessWidget {
  /// Creates a ProfileViewSwitcher widget.
  @visibleForTesting
  const ProfileViewSwitcher({
    required this.npub,
    required this.userIdHex,
    required this.isOwnProfile,
    required this.videos,
    required this.videoIndex,
    required this.scrollController,
    required this.onOpenClips,
    required this.onMore,
    required this.onShareProfile,
    this.onEditProfile,
    this.profileStats,
    this.profile,
    this.refreshNotifier,
    this.displayName,
    this.isLoadingVideos = false,
    super.key,
  });

  final String npub;
  final String userIdHex;
  final bool isOwnProfile;
  final String? displayName;
  final UserProfile? profile;
  final ProfileStats? profileStats;
  final List<VideoEvent> videos;
  final int? videoIndex;
  final ScrollController scrollController;
  final VoidCallback? onEditProfile;
  final VoidCallback onOpenClips;
  final void Function(String userIdHex) onMore;
  final void Function(BuildContext context, String userIdHex) onShareProfile;

  /// Whether the videos fetch (Nostr relay + Funnelcake REST) is still in
  /// flight. Drives the videos-tab loading-vs-empty branch in
  /// [ProfileGridView] / [ProfileVideosGrid] so we don't render "No
  /// videos" while the cold-start fetch is still running.
  final bool isLoadingVideos;

  /// Optional notifier to trigger BLoC refresh when its value changes.
  final ValueNotifier<int>? refreshNotifier;

  @override
  Widget build(BuildContext context) {
    // If videoIndex is set, show fullscreen video mode
    // Note: videoIndex maps directly to list index (0 = first video, etc.)
    // When videoIndex is null, show grid mode
    return (videoIndex != null && videos.isNotEmpty)
        ? ProfileVideoFeedView(
            userIdHex: userIdHex,
            videos: videos,
            videoIndex: videoIndex!,
            onPageChanged: (newIndex) {
              context.go(ProfileScreenRouter.pathForIndex(npub, newIndex));
            },
          )
        :
          // Otherwise show Instagram-style grid view
          ProfileGridView(
            userIdHex: userIdHex,
            isOwnProfile: isOwnProfile,
            displayName: displayName,
            profile: profile,
            profileStats: profileStats,
            videos: videos,
            isLoadingVideos: isLoadingVideos,
            scrollController: scrollController,
            onEditProfile: onEditProfile,
            onOpenClips: onOpenClips,
            onMore: () => onMore(userIdHex),
            onShareProfile: (context) => onShareProfile(context, userIdHex),
            refreshNotifier: refreshNotifier,
          );
  }
}
