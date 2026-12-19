// ABOUTME: Short profile card over the player: who made this video, with
// ABOUTME: follow, badges and the way into the full profile.

import 'dart:math' as math;

import 'package:badge_repository/badge_repository.dart';
import 'package:clock/clock.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/badges/badge_creator_cubit.dart';
import 'package:openvine/blocs/my_following/my_following_bloc.dart';
import 'package:openvine/blocs/new_profile_videos/new_profile_videos_cubit.dart';
import 'package:openvine/blocs/other_profile/other_profile_bloc.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';
import 'package:openvine/blocs/profile_card_pages/profile_card_pages_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/feed_repository_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/profile_visits_repository_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/profile/follow_from_profile_button.dart';
import 'package:openvine/widgets/profile/other_profile_actions.dart';
import 'package:openvine/widgets/profile/profile_about_text.dart';
import 'package:openvine/widgets/profile/profile_badge_chip.dart';
import 'package:openvine/widgets/profile/profile_card_expansion.dart';
import 'package:openvine/widgets/profile/profile_card_pages.dart';
import 'package:openvine/widgets/profile/profile_header_stats_row.dart';
import 'package:openvine/widgets/profile/profile_link_scope.dart';
import 'package:openvine/widgets/profile/profile_unique_identifier.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/user_name.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';

const double _inset = 16;
const double _avatarSize = 72;
const double _chipRadius = 16;

/// Height until the signed-in account is known, close to a short card's.
const double _loadingHeight = 220;

/// Where the viewer chose to go from a profile card.
sealed class ProfileCardResult {
  const ProfileCardResult();
}

/// The full profile, with no card to grow from: reduced motion is on.
final class ProfileCardViewProfile extends ProfileCardResult {
  /// Creates the result.
  const ProfileCardViewProfile();
}

/// The screen that awards one of the viewer's badges to this person.
final class ProfileCardAwardBadge extends ProfileCardResult {
  /// Creates the result.
  const ProfileCardAwardBadge();
}

/// The player, with only what this person posted since the last visit.
final class ProfileCardPlayNewVideos extends ProfileCardResult {
  /// Creates the result for [videos], which are never empty.
  const ProfileCardPlayNewVideos(this.videos, {required this.title});

  /// The videos to play, in order.
  final List<VideoEvent> videos;

  /// Name of the person, shown over the player.
  final String title;
}

/// Opens the profile card for [pubkey] over the video and follows the viewer
/// to the screen they pick in it.
///
/// [displayNameHint] and [avatarUrlHint] stand in until the profile loads.
/// [playingVideoId] is the video under the card, left out of the new ones.
/// Not for the viewer's own account, whose profile is the Profile tab.
Future<void> showProfileCard(
  BuildContext context, {
  required String pubkey,
  String? displayNameHint,
  String? avatarUrlHint,
  String? playingVideoId,
}) async {
  final hostMessenger = ScaffoldMessenger.of(context);
  // The player item that opened the card can leave the tree while it is
  // open, as a feed refreshes, so everything the card opens goes through
  // what outlives it.
  final router = GoRouter.of(context);
  final providers = ProviderScope.containerOf(context, listen: false);
  final npub = NostrKeyUtils.encodePubKey(pubkey);
  final expansion = ProfileCardExpansion(
    displayNameHint: displayNameHint,
    avatarUrlHint: avatarUrlHint,
  );
  Future<void>? profile;

  void viewProfile(BuildContext sheetContext) {
    if (MediaQuery.disableAnimationsOf(sheetContext)) {
      Navigator.of(sheetContext).pop(const ProfileCardViewProfile());
      return;
    }
    // After the frame, when the pressed button or the dragged card is painted.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        // Already growing.
        if (expansion.cardRect != null) return;
        // Closed meanwhile, or not painted: a dragged card goes back down.
        if (!expansion.capture()) {
          expansion.onReturned?.call();
          return;
        }
        final sheet = ModalRoute.of(expansion.cardKey.currentContext!);
        expansion.onCovered = () {
          if (sheet != null && sheet.isActive) {
            sheet.navigator?.removeRoute(sheet);
          }
        };
        profile = router.push<void>(
          OtherProfileRouteData(npub: npub).location,
          extra: expansion,
        );
      })
      ..scheduleFrame();
  }

  final result = await context
      .showVideoPausingVineBottomSheet<ProfileCardResult>(
        scrollable: false,
        showHeader: false,
        showHeaderDivider: false,
        contentWrapper: (sheetContext, sheet) => BlocProvider(
          create: (_) => ProfileCardPagesCubit(),
          child: _BackToPreviousPageOnPop(
            child: _ProfileCardFrame(
              expansion: expansion,
              onViewProfile: () => viewProfile(sheetContext),
              child: sheet,
            ),
          ),
        ),
        body: Builder(
          builder: (context) => ProfileCard(
            pubkey: pubkey,
            displayNameHint: displayNameHint,
            avatarUrlHint: avatarUrlHint,
            playingVideoId: playingVideoId,
            hostMessenger: hostMessenger,
            onViewProfile: () => viewProfile(context),
          ),
        ),
      );
  // The sheet was removed from under the profile, which is still open.
  if (expansion.hasCovered) return profile;
  if (result == null) return;

  switch (result) {
    case ProfileCardViewProfile():
      await router.push<void>(
        OtherProfileRouteData(npub: npub).location,
        extra: expansion,
      );
    case ProfileCardAwardBadge():
      await router.push<void>(ProfileBadgeAwardRouteData(npub: npub).location);
    case ProfileCardPlayNewVideos(:final videos, :final title):
      await router.push<void>(
        PooledFullscreenVideoFeedRouteData(video: videos.first.id).location,
        extra: PooledFullscreenVideoFeedArgs(
          source: VideoListViewSource(videos),
          feedRepository: providers.read(feedRepositoryProvider),
          initialIndex: 0,
          initialVideoId: videos.first.id,
          contextTitle: title,
          trafficSource: ViewTrafficSource.profile,
        ),
      );
  }
}

/// Sends a back gesture on a page opened over the card to the page before it,
/// rather than closing the sheet.
class _BackToPreviousPageOnPop extends StatelessWidget {
  const _BackToPreviousPageOnPop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isOnCard = context.select(
      (ProfileCardPagesCubit pages) => pages.state.page == .card,
    );
    return PopScope(
      canPop: isOnCard,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.read<ProfileCardPagesCubit>().wentBack();
      },
      child: child,
    );
  }
}

/// Gives the card its own snackbars, and grows it under a finger that swipes
/// it up to the full profile.
class _ProfileCardFrame extends StatefulWidget {
  const _ProfileCardFrame({
    required this.expansion,
    required this.onViewProfile,
    required this.child,
  });

  final ProfileCardExpansion expansion;
  final VoidCallback onViewProfile;
  final Widget child;

  @override
  State<_ProfileCardFrame> createState() => _ProfileCardFrameState();
}

class _ProfileCardFrameState extends State<_ProfileCardFrame>
    with SingleTickerProviderStateMixin {
  /// Let go past this, or faster than [_openVelocity], the profile opens.
  static const double _openDistance = 80;
  static const double _openVelocity = 300;
  static const _settleDuration = Duration(milliseconds: 260);

  /// How much taller the drag has made the card.
  late final AnimationController _growth = AnimationController.unbounded(
    vsync: this,
  );

  /// How far up the card can go, to the bottom of the status bar.
  double _room = 0;

  @override
  void initState() {
    super.initState();
    widget.expansion.onReturned = _settle;
  }

  @override
  void dispose() {
    widget.expansion.onReturned = null;
    _growth.dispose();
    super.dispose();
  }

  void _start(DragStartDetails details) {
    final card = widget.expansion.cardKey.currentContext?.findRenderObject();
    if (card is! RenderBox) return;
    _growth.stop();
    final restingTop = card.localToGlobal(Offset.zero).dy + _growth.value;
    // The sheet's own MediaQuery has this padding removed.
    final view = MediaQueryData.fromView(View.of(context));
    _room = math.max(0, restingTop - view.viewPadding.top);
  }

  void _update(DragUpdateDetails details) {
    _growth.value = (_growth.value - details.delta.dy).clamp(0, _room);
  }

  void _end(DragEndDetails details) {
    final velocity = -(details.primaryVelocity ?? 0);
    // Dragged up and then back down is a change of mind.
    final opens =
        velocity > _openVelocity ||
        (velocity >= 0 && _growth.value > math.min(_openDistance, _room / 2));
    if (opens) {
      widget.onViewProfile();
    } else {
      _settle();
    }
  }

  void _settle() {
    if (!mounted || _growth.value == 0) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _growth.value = 0;
      return;
    }
    runDetached(
      _growth
          .animateTo(0, duration: _settleDuration, curve: Curves.easeOutCubic)
          .orCancel
          // A new drag, or the card closing, cuts it short.
          .catchError((_) {}, test: (error) => error is TickerCanceled),
      'settle the profile card',
      logName: 'ProfileCard',
      category: LogCategory.ui,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOnCard = context.select(
      (ProfileCardPagesCubit pages) => pages.state.page == .card,
    );
    return RawGestureDetector(
      // "View profile" does the same for assistive technology.
      excludeFromSemantics: true,
      gestures: {
        // The menu is not the profile in short, so it opens into nothing.
        if (isOnCard)
          _SwipeUpRecognizer:
              GestureRecognizerFactoryWithHandlers<_SwipeUpRecognizer>(
                _SwipeUpRecognizer.new,
                (recognizer) => recognizer
                  ..onStart = _start
                  ..onUpdate = _update
                  ..onEnd = _end
                  ..onCancel = _settle,
              ),
      },
      // The page's own messenger would draw underneath the sheet. This one
      // draws in a Scaffold laid over the card, which takes no taps and, being
      // positioned, does not stretch the card to the height of the screen.
      child: ScaffoldMessenger(
        child: Stack(
          children: [
            _DraggedCard(
              growth: _growth,
              child: RepaintBoundary(
                key: widget.expansion.cardKey,
                child: widget.child,
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: Scaffold(
                  backgroundColor: VineTheme.transparent,
                  resizeToAvoidBottomInset: false,
                  body: SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Raises [child] by [growth] and fills in the card below it.
///
/// Moves the card as it was last painted, so following the finger costs no
/// layout.
class _DraggedCard extends AnimatedWidget {
  const _DraggedCard({
    required Animation<double> growth,
    required this.child,
  }) : super(listenable: growth);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final growth = (listenable as Animation<double>).value;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          // Tucked under the card, so no seam shows between both.
          height: growth == 0 ? 0 : growth + 1,
          child: ColoredBox(color: context.vineColors.surface),
        ),
        Transform.translate(offset: Offset(0, -growth), child: child),
      ],
    );
  }
}

/// Takes upward drags only, leaving downward ones to the sheet, which they
/// dismiss.
class _SwipeUpRecognizer extends VerticalDragGestureRecognizer {
  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) =>
      globalDistanceMoved < 0 &&
      super.hasSufficientGlobalDistanceToAccept(
        pointerDeviceKind,
        deviceTouchSlop,
      );
}

/// Wires the blocs a [ProfileCardView] reads.
class ProfileCard extends ConsumerWidget {
  /// Creates the card for the account at [pubkey].
  const ProfileCard({
    required this.pubkey,
    required this.hostMessenger,
    required this.onViewProfile,
    this.displayNameHint,
    this.avatarUrlHint,
    this.playingVideoId,
    super.key,
  });

  /// Hex pubkey of the person on the card.
  final String pubkey;

  /// Name to show until the profile loads.
  final String? displayNameHint;

  /// Avatar to show until the profile loads.
  final String? avatarUrlHint;

  /// Event id of the video under the card.
  final String? playingVideoId;

  /// Messenger of the page under the card, for a message that outlives it.
  final ScaffoldMessengerState hostMessenger;

  /// Opens the full profile.
  final VoidCallback onViewProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The read-only one: profile reads sign nothing, and waiting for the
    // relays would leave the card empty for seconds after a cold start.
    // Follow and block publish through their own repositories.
    final profileRepository = ref.watch(profileReadRepositoryProvider);
    if (profileRepository == null) {
      return const SizedBox(
        height: _loadingHeight,
        child: Center(child: BrandedLoadingIndicator(size: 60)),
      );
    }

    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
    final followRepository = ref.watch(followRepositoryProvider);
    final badgeRepository = ref.watch(badgeRepositoryProvider);
    final visitsRepository = ref.watch(profileVisitsRepositoryProvider);
    final videosRepository = ref.watch(videosRepositoryProvider);
    final watchHistory = ref.watch(seenVideosServiceProvider);
    final viewerPubkey = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );

    return MultiBlocProvider(
      key: ValueKey((
        profileRepository,
        blocklistRepository,
        followRepository,
        badgeRepository,
        visitsRepository,
        videosRepository,
        watchHistory,
        viewerPubkey,
        pubkey,
      )),
      providers: [
        BlocProvider(
          // No identity claims repository: the card shows no verified accounts.
          create: (_) => OtherProfileBloc(
            pubkey: pubkey,
            profileRepository: profileRepository,
            contentBlocklistRepository: blocklistRepository,
            currentUserPubkey: viewerPubkey,
            followRepository: followRepository,
          )..add(const OtherProfileLoadRequested()),
        ),
        BlocProvider(
          create: (_) => OthersFollowersBloc(
            followRepository: followRepository,
            contentBlocklistRepository: blocklistRepository,
            currentUserPubkey: viewerPubkey,
          )..add(OthersFollowersListLoadRequested(pubkey)),
        ),
        BlocProvider(
          create: (_) => MyFollowingBloc(
            followRepository: followRepository,
            contentBlocklistRepository: blocklistRepository,
            consumptionAnalytics: ref.read(consumptionAnalyticsTrackerProvider),
          )..add(const MyFollowingListLoadRequested()),
        ),
        BlocProvider(
          create: (_) {
            final cubit = BadgeCreatorCubit(repository: badgeRepository);
            runDetached(
              cubit.load(),
              'check whether the viewer has badges to award',
              logName: 'ProfileCard',
              category: LogCategory.ui,
            );
            return cubit;
          },
        ),
        BlocProvider(
          create: (_) {
            final cubit = NewProfileVideosCubit(
              visitsRepository: visitsRepository,
              videosRepository: videosRepository,
              loadWatchHistory: watchHistory.initialize,
              lastSeenAt: watchHistory.lastSeenAt,
              profilePubkey: pubkey,
              playingVideoId: playingVideoId,
            );
            runDetached(
              cubit.load(),
              'look for videos posted since the last visit',
              logName: 'ProfileCard',
              category: LogCategory.ui,
            );
            return cubit;
          },
        ),
      ],
      child: ProfileCardView(
        pubkey: pubkey,
        displayNameHint: displayNameHint,
        avatarUrlHint: avatarUrlHint,
        hostMessenger: hostMessenger,
        onViewProfile: onViewProfile,
        viewerPubkey: viewerPubkey,
      ),
    );
  }
}

/// Body of the profile card.
class ProfileCardView extends ConsumerStatefulWidget {
  /// Creates the view for the account at [pubkey].
  @visibleForTesting
  const ProfileCardView({
    required this.pubkey,
    required this.hostMessenger,
    required this.onViewProfile,
    required this.viewerPubkey,
    this.displayNameHint,
    this.avatarUrlHint,
    super.key,
  });

  /// Hex pubkey of the person on the card.
  final String pubkey;

  /// Name to show until the profile loads.
  final String? displayNameHint;

  /// Avatar to show until the profile loads.
  final String? avatarUrlHint;

  /// Messenger of the page under the card, for a message that outlives it.
  final ScaffoldMessengerState hostMessenger;

  /// Opens the full profile.
  final VoidCallback onViewProfile;

  /// The signed-in viewer, or null when signed out.
  final String? viewerPubkey;

  @override
  ConsumerState<ProfileCardView> createState() => _ProfileCardViewState();
}

class _ProfileCardViewState extends ConsumerState<ProfileCardView>
    with OtherProfileActions<ProfileCardView> {
  GoRouterDelegate? _routerDelegate;
  Uri? _openedAt;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routerDelegate != null) return;
    _routerDelegate = GoRouter.maybeOf(context)?.routerDelegate
      ?..addListener(_closeOnceLocationChanges);
    _openedAt = _routerDelegate?.currentConfiguration.uri;
  }

  @override
  void dispose() {
    _routerDelegate?.removeListener(_closeOnceLocationChanges);
    super.dispose();
  }

  /// Closes the card when the page under it is left.
  ///
  /// A pushed screen covers the card and gives it back, and leaves the
  /// location alone. A `go`, such as the viewer's own name opening the Profile
  /// tab, replaces the page while the sheet would stay on top of the new one.
  void _closeOnceLocationChanges() {
    if (!mounted) return;
    if (_routerDelegate?.currentConfiguration.uri == _openedAt) return;
    _routerDelegate?.removeListener(_closeOnceLocationChanges);
    final route = ModalRoute.of(context);
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
  }

  @override
  String get actionsPubkey => widget.pubkey;

  @override
  String? get actionsDisplayNameHint => widget.displayNameHint;

  @override
  ScaffoldMessengerState get lastingMessenger => widget.hostMessenger;

  @override
  void showBlockedReceipt(SnackBar receipt) {
    if (widget.hostMessenger.mounted) {
      widget.hostMessenger.showSnackBar(receipt);
    }
    Navigator.of(context).pop();
  }

  void _openMenu() {
    final profile = context.read<OtherProfileBloc>();
    context.read<ProfileCardPagesCubit>().menuOpened(
      isFollowing: profile.isFollowing,
      isBlocked: profile.isBlocked,
    );
  }

  /// Asks again for what only relays hold, once they are connected.
  ///
  /// The card opens before that, so its first reads can come back empty.
  void _readAgainOnceConnected() {
    ref.invalidate(profileAcceptedBadgesProvider(widget.pubkey));
    runDetached(
      context.read<BadgeCreatorCubit>().load(),
      'check again whether the viewer has badges to award',
      logName: 'ProfileCard',
      category: LogCategory.ui,
    );
    // No row for a deleted or blocked account, so nothing to read for it;
    // reading the cubit here would create it just to look.
    final showsNewVideos =
        !ref.read(profileVanishedProvider(widget.pubkey)) &&
        !ref.read(contentBlocklistRepositoryProvider).canUnblock(widget.pubkey);
    if (showsNewVideos) {
      runDetached(
        context.read<NewProfileVideosCubit>().load(),
        'look again for videos posted since the last visit',
        logName: 'ProfileCard',
        category: LogCategory.ui,
      );
    }
    final profileBloc = context.read<OtherProfileBloc>();
    if (profileBloc.state is OtherProfileError) {
      profileBloc.add(const OtherProfileLoadRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final pubkey = widget.pubkey;
    ref.listen(
      nostrSessionProvider.select((session) => session.isReadyForActiveClient),
      (_, isReady) {
        if (isReady) _readAgainOnceConnected();
      },
    );
    // Rebuild when a block or unblock lands.
    ref.watch(blocklistVersionProvider);
    final isBlocked = ref
        .watch(contentBlocklistRepositoryProvider)
        .canUnblock(pubkey);
    final canTarget = ref.watch(canTargetUserProvider(pubkey));
    final isVanished = ref.watch(profileVanishedProvider(pubkey));
    final loadedProfile = context.select(
      (OtherProfileBloc bloc) => switch (bloc.state) {
        OtherProfileInitial() => null,
        OtherProfileLoading(:final profile) => profile,
        OtherProfileLoaded(:final profile) => profile,
        OtherProfileError(:final profile) => profile,
      },
    );
    // The player already holds this profile, so the card opens filled in. The
    // menu reads the same provider for its labels, so it is watched even once
    // the bloc has loaded.
    final heldProfile = ref.watch(userProfileReactiveProvider(pubkey)).value;
    final profile = isVanished ? null : loadedProfile ?? heldProfile;
    final nameHint = isVanished ? null : widget.displayNameHint;
    final displayName =
        profile?.bestDisplayName ??
        nameHint ??
        context.l10n.profileUserFallback;
    final about = profile?.about?.trim() ?? '';
    final badges =
        ref.watch(profileAcceptedBadgesProvider(pubkey)).value ??
        const <ProfileBadgeViewData>[];
    final showsAward =
        context.watch<BadgeCreatorCubit>().state && canTarget && !isBlocked;
    final hasBadgeRow = showsAward || badges.isNotEmpty;

    final card = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Identity(
          pubkey: pubkey,
          profile: profile,
          isVanished: isVanished,
          displayNameHint: nameHint,
          avatarUrlHint: isVanished ? null : widget.avatarUrlHint,
          onViewProfile: widget.onViewProfile,
          onMore: _openMenu,
        ),
        if (about.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(_inset, 16, _inset, 0),
            child: ProfileAboutText(about: about),
          ),
        if (!isVanished) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 0),
            child: ProfileHeaderStatsRow(
              userIdHex: pubkey,
              displayName: displayName,
              isOwnProfile: false,
              profileStats: ref
                  .watch(userProfileStatsReactiveProvider(pubkey))
                  .value,
            ),
          ),
          if (hasBadgeRow) _Badges(badges: badges, showsAward: showsAward),
          // Hiding someone hides their videos too.
          if (!isBlocked)
            _NewVideos(
              displayName: displayName,
              // The badges' tap boxes already reach 8 into this gap.
              topGap: hasBadgeRow ? 8 : 16,
            ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
          child: Row(
            spacing: 4,
            children: [
              Expanded(
                child: DivineButton(
                  expanded: true,
                  size: .small,
                  label: context.l10n.inboxConversationViewProfileButton,
                  onPressed: widget.onViewProfile,
                ),
              ),
              if (canTarget && !isVanished)
                Expanded(
                  child: FollowFromProfileButtonView(
                    pubkey: pubkey,
                    displayName: displayName,
                    currentUserPubkey: widget.viewerPubkey,
                    isBlocked: isBlocked,
                    onBlockedTap: confirmUnblock,
                    isSecondary: true,
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    return ProfileLinkScope(
      pubkey: pubkey,
      profile: profile,
      enabled: !isVanished,
      child: SingleChildScrollView(
        child: _GrowingCard(
          child: ProfileCardPages(
            card: card,
            displayName: displayName,
            onAction: (action) => runDetached(
              carryOut(action),
              'carry out an action from the profile card menu',
              logName: 'ProfileCard',
              category: LogCategory.ui,
            ),
          ),
        ),
      ),
    );
  }
}

/// Eases the card to its new height when the bio or the badges arrive late.
class _GrowingCard extends StatelessWidget {
  const _GrowingCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // A zero-duration AnimatedSize re-dirties itself during layout, so it is
    // left out rather than shortened.
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({
    required this.pubkey,
    required this.profile,
    required this.isVanished,
    required this.displayNameHint,
    required this.avatarUrlHint,
    required this.onViewProfile,
    required this.onMore,
  });

  final String pubkey;
  final UserProfile? profile;
  final bool isVanished;
  final String? displayNameHint;
  final String? avatarUrlHint;
  final VoidCallback onViewProfile;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final picture = profile?.picture;
    final nameStyle = VineTheme.headlineSmallFont(
      color: context.vineColors.primaryText,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: _inset, end: 12),
      child: Row(
        children: [
          // The name beside it does the same for assistive technology.
          ExcludeSemantics(
            child: UserAvatar(
              imageUrl: picture != null && picture.isNotEmpty
                  ? picture
                  : avatarUrlHint,
              placeholderSeed: pubkey,
              size: _avatarSize,
              onTap: onViewProfile,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  hint: l10n.inboxConversationViewProfileButton,
                  child: GestureDetector(
                    // The whole line, not just the name, which can be short.
                    behavior: HitTestBehavior.opaque,
                    onTap: onViewProfile,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: switch (profile) {
                        _ when isVanished => Text(
                          l10n.profileDeletedAccountName,
                          style: nameStyle,
                        ),
                        final profile? => UserName.fromUserProfile(
                          profile,
                          style: nameStyle,
                        ),
                        null => UserName.fromPubKey(
                          pubkey,
                          embeddedName: displayNameHint,
                          style: nameStyle,
                        ),
                      },
                    ),
                  ),
                ),
                ProfileUniqueIdentifier(
                  userIdHex: pubkey,
                  profile: profile,
                  isOwnProfile: false,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          DivineIconButton(
            icon: DivineIconName.dotsThree,
            type: DivineIconButtonType.secondary,
            size: DivineIconButtonSize.small,
            semanticLabel: l10n.profileMoreTooltip,
            semanticIdentifier: SemanticIds.profileMoreButton,
            onPressed: onMore,
          ),
        ],
      ),
    );
  }
}

/// "Award a badge", for a viewer who has one to give, then the badges this
/// person shows.
class _Badges extends StatelessWidget {
  const _Badges({required this.badges, required this.showsAward});

  final List<ProfileBadgeViewData> badges;
  final bool showsAward;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // The chips' tap boxes reach 8 above and below what they paint.
      padding: const EdgeInsets.only(top: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: _inset),
        child: Row(
          spacing: 8,
          children: [
            if (showsAward)
              _ChipTapTarget(
                onTap: () => _award(context),
                child: _AwardChip(onTap: () => _award(context)),
              ),
            for (final badge in badges)
              _ChipTapTarget(
                onTap: () => showProfileBadgeSheet(context, badge),
                child: ProfileBadgeChip(
                  badge: badge,
                  compact: true,
                  backgroundColor: context.vineColors.surfaceContainer,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _award(BuildContext context) =>
      Navigator.of(context).pop(const ProfileCardAwardBadge());
}

/// Grows a chip's tap box to the minimum height without growing the chip.
class _ChipTapTarget extends StatelessWidget {
  const _ChipTapTarget({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // The chip carries the semantics.
      excludeFromSemantics: true,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      ),
    );
  }
}

class _AwardChip extends StatelessWidget {
  const _AwardChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = context.vineColors.accentPositive;
    return Semantics(
      button: true,
      child: Material(
        color: context.vineColors.surfaceContainer,
        borderRadius: BorderRadius.circular(_chipRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(_chipRadius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 10, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                DivineIcon(
                  icon: DivineIconName.sealCheck,
                  color: color,
                  size: 20,
                ),
                Text(
                  context.l10n.profileCardAwardBadge,
                  style: VineTheme.labelMediumFont(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The way into what this person posted since the viewer's last visit.
/// Nothing at all when there is nothing new.
class _NewVideos extends StatelessWidget {
  const _NewVideos({required this.displayName, required this.topGap});

  static const double _radius = 24;

  final String displayName;
  final double topGap;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NewProfileVideosCubit>().state;
    final videos = state.videos;
    final since = state.since;
    if (videos.isEmpty || since == null) return const SizedBox.shrink();

    final colors = context.vineColors;
    return Padding(
      padding: EdgeInsets.fromLTRB(_inset, topGap, _inset, 0),
      child: Semantics(
        button: true,
        child: Material(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(_radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(
              context,
            ).pop(ProfileCardPlayNewVideos(videos, title: displayName)),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 16, 12),
              child: Row(
                spacing: 12,
                children: [
                  ExcludeSemantics(child: _NewVideoThumbnails(videos: videos)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        Text(
                          context.l10n.exploreNewVideosCount(videos.length),
                          style: VineTheme.titleSmallFont(
                            color: colors.primaryText,
                          ),
                        ),
                        Text(
                          context.l10n.profileCardSinceLastVisit(
                            NewProfileVideosState.calendarDaysSince(
                              since,
                              now: clock.now(),
                            ),
                          ),
                          style: VineTheme.bodySmallFont(
                            color: colors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  DivineIcon(
                    icon: DivineIconName.playFill,
                    color: colors.accentPositive,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The first few of the new videos, fanned out.
///
/// A thumbnail cannot carry the player's content warning, so a video the
/// viewer would be warned about shows a plain tile instead of its picture.
class _NewVideoThumbnails extends ConsumerStatefulWidget {
  const _NewVideoThumbnails({required this.videos});

  final List<VideoEvent> videos;

  @override
  ConsumerState<_NewVideoThumbnails> createState() =>
      _NewVideoThumbnailsState();
}

class _NewVideoThumbnailsState extends ConsumerState<_NewVideoThumbnails> {
  static const int _max = 3;
  static const double _width = 36;
  static const double _height = 56;
  static const double _step = 24;
  static const double _ring = 2;
  static const double _radius = 10;

  @override
  void initState() {
    super.initState();
    // Fires now and again whenever the service is rebuilt, which it is once
    // its repository becomes ready; a prefetch before then is a no-op.
    ref
      ..listenManual(
        communityContentLabelServiceProvider,
        (_, _) => _prefetchCommunityLabels(),
        fireImmediately: true,
      )
      ..listenManual(
        isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
        (previous, next) {
          if (next && previous != true) _prefetchCommunityLabels();
        },
      );
  }

  @override
  void didUpdateWidget(_NewVideoThumbnails oldWidget) {
    super.didUpdateWidget(oldWidget);
    // More videos can arrive once the relays answer.
    _prefetchCommunityLabels();
  }

  /// Fetches the community warnings for the videos shown, which are known
  /// only once fetched. Costs nothing while the service holds a fresh answer.
  void _prefetchCommunityLabels() {
    final enabled = ref.read(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    );
    if (!enabled) return;
    final communityLabels = ref.read(communityContentLabelServiceProvider);
    for (final video in widget.videos.take(_max)) {
      runDetached(
        communityLabels.prefetch(video),
        'prefetch community content warnings for a new video',
        logName: 'ProfileCard',
        category: LogCategory.ui,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.videos.take(_max).toList();
    final background = context.vineColors.surfaceContainer;
    final communityLabels =
        ref.watch(
          isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
        )
        ? ref.watch(communityContentLabelServiceProvider)
        : null;
    ref.watch(contentFilterVersionProvider);
    final contentFilter = ref.watch(contentFilterServiceProvider);
    bool warned(VideoEvent video) =>
        video.warnLabels.isNotEmpty ||
        (communityLabels?.warnLabelsFor(video).isNotEmpty ?? false) ||
        contentFilter.getPreferenceForLabels(video.contentWarningLabels) !=
            ContentFilterPreference.show;
    return SizedBox(
      width: _width + _step * (shown.length - 1),
      height: _height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (index, video) in shown.indexed)
            PositionedDirectional(
              start: _step * index - _ring,
              top: -_ring,
              width: _width + _ring * 2,
              height: _height + _ring * 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(_radius + _ring),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(_ring),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(_radius),
                    child: warned(video)
                        ? ColoredBox(color: context.vineColors.containerLow)
                        : VideoThumbnailWidget(video: video),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
