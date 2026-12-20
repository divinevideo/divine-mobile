// ABOUTME: Profile screen for viewing other users with bottom navigation
// ABOUTME: Pushed on stack from video feeds, profiles, search results, etc.

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/blocs/other_profile/other_profile_bloc.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_scope.dart';
import 'package:openvine/blocs/profile_link/profile_link_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/profile_visits_repository_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/messaging_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/npub_hex.dart';
import 'package:openvine/utils/profile_share_url.dart';
import 'package:openvine/utils/share_position_origin.dart';
import 'package:openvine/utils/share_sheet.dart';
import 'package:openvine/widgets/branded_loading_scaffold.dart';
import 'package:openvine/widgets/profile/other_profile_actions.dart';
import 'package:openvine/widgets/profile/profile_grid.dart';
import 'package:unified_logger/unified_logger.dart';

/// Fullscreen profile screen for viewing other users' profiles.
///
/// This screen is pushed outside the shell route so it doesn't show
/// the bottom navigation bar. It provides a fullscreen profile viewing
/// experience with back navigation.
class OtherProfileScreen extends ConsumerWidget {
  /// Route name for this screen.
  static const routeName = 'profile-view';

  /// Path pattern for this route.
  static const pathWithNpub = '/profile-view/:npub';

  /// Build path for a specific npub.
  static String pathForNpub(String npub) =>
      RoutePaths.otherProfileForNpub(npub);

  const OtherProfileScreen({
    required this.npub,
    this.displayNameHint,
    this.avatarUrlHint,
    super.key,
  });

  /// The npub of the user whose profile is being viewed.
  final String npub;

  /// Optional display name hint for users without Kind 0 profiles.
  final String? displayNameHint;

  /// Optional avatar URL hint for users without Kind 0 profiles.
  final String? avatarUrlHint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileRepository = ref.watch(profileRepositoryProvider);

    if (profileRepository == null) return const BrandedLoadingScaffold();

    final pubkey = npubToHexOrNull(npub);

    if (pubkey == null) {
      return _ProfileErrorScreen(
        message: context.l10n.profileInvalidId,
        onBack: context.safePop,
      );
    }

    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
    final currentUserPubkey = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    final followRepository = ref.watch(followRepositoryProvider);
    final identityClaimsRepository = ref.watch(
      identityClaimsRepositoryProvider,
    );
    final profileVisitsRepository = ref.watch(profileVisitsRepositoryProvider);

    return BlocProvider(
      // Re-create the bloc when the viewed profile or any captured dependency
      // changes. Navigating directly from one /profile-view/:npub to another
      // reuses the route's pageKey and updates this widget in place; without
      // `pubkey` in the key, the previous profile's OtherProfileBloc (and its
      // name, bio, avatar, and claims) would stay mounted for the new profile.
      key: ValueKey((
        pubkey,
        profileRepository,
        blocklistRepository,
        currentUserPubkey,
        followRepository,
        identityClaimsRepository,
        profileVisitsRepository,
      )),
      create: (context) => OtherProfileBloc(
        pubkey: pubkey,
        profileRepository: profileRepository,
        contentBlocklistRepository: blocklistRepository,
        currentUserPubkey: currentUserPubkey,
        followRepository: followRepository,
        identityClaimsRepository: identityClaimsRepository,
        profileVisitsRepository: profileVisitsRepository,
      )..add(const OtherProfileLoadRequested()),
      child: OtherProfileView(
        pubkey: pubkey,
        displayNameHint: displayNameHint,
        avatarUrlHint: avatarUrlHint,
      ),
    );
  }
}

/// Internal view widget for OtherProfileScreen.
///
/// Contains the actual UI implementation. The parent [OtherProfileScreen]
/// handles BLoC creation and npub validation.
class OtherProfileView extends ConsumerStatefulWidget {
  const OtherProfileView({
    required this.pubkey,
    this.displayNameHint,
    this.avatarUrlHint,
    super.key,
  });

  /// The hex pubkey of the profile being viewed.
  final String pubkey;

  /// Optional display name hint for users without Kind 0 profiles (e.g., classic Viners).
  final String? displayNameHint;

  /// Optional avatar URL hint for users without Kind 0 profiles.
  final String? avatarUrlHint;

  @override
  ConsumerState<OtherProfileView> createState() => _OtherProfileViewState();
}

class _OtherProfileViewState extends ConsumerState<OtherProfileView>
    with OtherProfileActions<OtherProfileView> {
  final ScrollController _scrollController = ScrollController();

  /// Notifier to trigger refresh of profile BLoCs (likes, reposts).
  final _refreshNotifier = ValueNotifier<int>(0);

  /// Whether the profile feed load has been tracked.
  bool _hasTrackedFeedLoad = false;
  late final FeedPerformanceTracker _feedTracker;
  late final FeedLoadHandle _feedLoad;

  @override
  void initState() {
    super.initState();
    _feedTracker = ref.read(feedPerformanceTrackerProvider);
    _feedLoad = _feedTracker.startFeedLoad('profile');
    // The feed cubit cold-loads on mount (via ProfileFeedScope below); reading
    // it here would be a cross-route ProviderNotFoundException because the
    // cubit lives under build.
  }

  @override
  void dispose() {
    _feedTracker.abandonFeedLoad(_feedLoad);
    _scrollController.dispose();
    _refreshNotifier.dispose();
    super.dispose();
  }

  /// Whether the current user may not DM this profile (#176) — DM-restricted
  /// (protected minor, or an unresolved status that fails closed) and this
  /// pubkey is not an approved official recipient. Drives hiding the Message
  /// affordance and guards the tap itself.
  bool _messagingBlockedForProtectedMinor({bool? isDmRestricted}) {
    if (!(isDmRestricted ?? ref.read(isDmRestrictedProvider))) return false;
    return !ref
        .read(officialAccountsServiceProvider)
        .isApprovedMinorDmRecipientSync(widget.pubkey);
  }

  void _messageUser() {
    // Defense-in-depth: the button is hidden when blocked, but a stale tap or
    // programmatic call must not open a conversation the minor can't use.
    if (_messagingBlockedForProtectedMinor()) return;
    final currentPubkey = ref.read(authServiceProvider).currentPublicKeyHex;
    if (currentPubkey == null || currentPubkey.isEmpty) return;
    // The route id must be the canonical sha256 of the sorted participants —
    // the same id `sendMessage` persists under. Passing the raw peer pubkey
    // here opened a thread whose id matched no stored row, so history never
    // rendered and messages sent from this screen never appeared in it.
    runDetached(
      ConversationRouteData(
        id: DmRepository.computeConversationId([currentPubkey, widget.pubkey]),
        $extra: [widget.pubkey],
      ).push<void>(context),
      'open direct message from profile',
      logName: 'OtherProfileView',
      category: LogCategory.ui,
    );
  }

  Future<void> _shareProfile(BuildContext shareButtonContext) async {
    final l10n = context.l10n;
    final shareTextFn = l10n.profileShareText;
    final shareSubjectFn = l10n.profileShareSubject;
    final fallbackName = l10n.profileUserFallback;
    final sharePositionOrigin = shareAnchorForContext(shareButtonContext);
    final linkCubit = shareButtonContext.read<ProfileLinkCubit>();

    try {
      final profile = await ref
          .read(profileRepositoryProvider)
          ?.getCachedProfile(pubkey: widget.pubkey);
      final displayName = profile?.bestDisplayName ?? fallbackName;
      if (!mounted) return;
      final profileUrl = await resolveProfileShareUrl(
        ref,
        pubkey: widget.pubkey,
        profile: profile,
        linkCubit: linkCubit,
      );
      if (!mounted) return;
      final shareText = shareTextFn(displayName, profileUrl);

      await showShareSheetAtOrigin(
        ShareParams(text: shareText, subject: shareSubjectFn(displayName)),
        sharePositionOrigin: sharePositionOrigin,
      );
    } catch (e) {
      Log.error(
        'Error sharing profile: $e',
        name: 'OtherProfileView',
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

  @override
  String get actionsPubkey => widget.pubkey;

  @override
  String? get actionsDisplayNameHint => widget.displayNameHint;

  @override
  void showBlockedReceipt(SnackBar receipt) {
    ScaffoldMessenger.of(context).showSnackBar(receipt);
    context.safePop();
  }

  @override
  Widget build(BuildContext context) {
    Log.info(
      '🧭 OtherProfileView.build for ${pubkeyForLogs(widget.pubkey)}',
      name: 'OtherProfileView',
    );

    // Watch blocklist version to trigger rebuilds when block/unblock occurs
    ref.watch(blocklistVersionProvider);

    return ProfileFeedScope(
      userIdHex: widget.pubkey,
      loadEntryPoint: ScreenLoadEntryPoint.otherProfile,
      child: Builder(
        builder: (context) {
          final feedState = context.watch<ProfileFeedCubit>().state;
          // Track analytics when data is loaded
          if (feedState.status == ProfileFeedStatus.ready) {
            ref
                .read(screenAnalyticsServiceProvider)
                .markDataLoaded(
                  PageLoadObserver.screenNameOf(context),
                  dataMetrics: {'video_count': feedState.videos.length},
                );

            if (!_hasTrackedFeedLoad) {
              _hasTrackedFeedLoad = true;
              final count = feedState.videos.length;
              _feedTracker.markFirstVideosReceived(_feedLoad, count);
              _feedTracker.markFeedDisplayed(_feedLoad, count);
            }
          }

          return BlocBuilder<OtherProfileBloc, OtherProfileState>(
            builder: (context, state) {
              // Name the state rather than pass a deleted account's identity
              // downstream. ProfileHeaderWidget applies the same rule to the
              // avatar and the route hints, which it resolves itself.
              final isVanished = ref.watch(
                profileVanishedProvider(widget.pubkey),
              );
              final headerProfile = isVanished
                  ? null
                  : switch (state) {
                      // What the profile card or the player already shows, so
                      // the first frame is not a skeleton of a known person.
                      OtherProfileInitial() =>
                        ref
                            .watch(userProfileReactiveProvider(widget.pubkey))
                            .value,
                      OtherProfileLoading(:final profile) => profile,
                      OtherProfileLoaded(:final profile) => profile,
                      OtherProfileError(:final profile) => profile,
                    };
              final statsAsync = ref.watch(
                userProfileStatsReactiveProvider(widget.pubkey),
              );
              final headerStats = statsAsync.value;

              final displayName = isVanished
                  ? context.l10n.profileDeletedAccountName
                  : headerProfile?.bestDisplayName ??
                        widget.displayNameHint ??
                        context.l10n.profileTitle;
              final isDmRestricted = ref.watch(isDmRestrictedProvider);
              final isMessageRestricted = _messagingBlockedForProtectedMinor(
                isDmRestricted: isDmRestricted,
              );

              return Scaffold(
                backgroundColor: context.vineColors.surface,
                // A failed load shows its error inside the Videos tab, so the
                // header and its back button stay reachable (#9773).
                body: ProfileGridView(
                  userIdHex: widget.pubkey,
                  isOwnProfile: false,
                  profile: headerProfile,
                  profileStats: headerStats,
                  displayName: displayName,
                  videos: feedState.videos,
                  isLoadingVideos: feedState.isLoadingVideos,
                  scrollController: _scrollController,
                  onBack: context.safePop,
                  onMore: showMoreActions,
                  onMessageUser: _messageUser,
                  isMessageRestricted: isMessageRestricted,
                  onShareProfile: _shareProfile,
                  onBlockedTap: confirmUnblock,
                  displayNameHint: widget.displayNameHint,
                  avatarUrlHint: widget.avatarUrlHint,
                  refreshNotifier: _refreshNotifier,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ProfileErrorScreen extends StatelessWidget {
  const _ProfileErrorScreen({required this.message, required this.onBack});

  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.vineColors.background,
      appBar: DiVineAppBar(
        title: context.l10n.profileTitle,
        showBackButton: true,
        onBackPressed: onBack,
      ),
      body: Center(
        child: Text(
          message,
          style: TextStyle(color: context.vineColors.primaryText),
        ),
      ),
    );
  }
}
