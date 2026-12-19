// ABOUTME: The Creator tab of the panel beside the desktop stage: who made the
// ABOUTME: current video, their counts, who you follow follows them, and loops

import 'dart:math';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/followers/follower_visibility.dart';
import 'package:openvine/blocs/local_follow_edits/local_follow_edits_cubit.dart';
import 'package:openvine/blocs/my_following/my_following_bloc.dart';
import 'package:openvine/blocs/other_profile/other_profile_bloc.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_scope.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/nip05_verification_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/string_utils.dart';
import 'package:openvine/utils/user_identifier_line_resolver.dart';
import 'package:openvine/widgets/linkified_text/linkified_text.dart';
import 'package:openvine/widgets/profile/own_follow_count_listener.dart';
import 'package:openvine/widgets/profile/profile_more_actions.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail.dart';
import 'package:openvine/widgets/unfollow_confirmation_sheet.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/user_name.dart';

/// Who made the video on the stage, with what their profile leads with, so
/// the viewer can meet them without leaving the loop.
class DesktopStageCreator extends ConsumerWidget {
  const DesktopStageCreator({required this.video, super.key});

  /// The video on the stage.
  final VideoEvent video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pubkey = video.pubkey;
    final followRepository = ref.watch(followRepositoryProvider);
    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
    final viewerPubkey = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    final profileRepository = ref.watch(profileRepositoryProvider);
    final identityClaimsRepository = ref.watch(
      identityClaimsRepositoryProvider,
    );
    return MultiBlocProvider(
      key: ValueKey((
        pubkey,
        followRepository,
        blocklistRepository,
        viewerPubkey,
        profileRepository,
        identityClaimsRepository,
      )),
      providers: [
        BlocProvider(
          create: (_) => MyFollowingBloc(
            followRepository: followRepository,
            contentBlocklistRepository: blocklistRepository,
            consumptionAnalytics: ref.read(consumptionAnalyticsTrackerProvider),
          )..add(const MyFollowingListLoadRequested()),
        ),
        BlocProvider(
          create: (_) => OthersFollowersBloc(
            followRepository: followRepository,
            contentBlocklistRepository: blocklistRepository,
            currentUserPubkey: viewerPubkey,
          )..add(OthersFollowersListLoadRequested(pubkey)),
        ),
        // The More menu blocks and unblocks through it. It loads nothing
        // here: the tab reads the profile it shows from its own provider.
        if (profileRepository != null)
          BlocProvider(
            create: (_) => OtherProfileBloc(
              pubkey: pubkey,
              profileRepository: profileRepository,
              contentBlocklistRepository: blocklistRepository,
              currentUserPubkey: viewerPubkey,
              followRepository: followRepository,
              identityClaimsRepository: identityClaimsRepository,
            ),
          ),
      ],
      child: ProfileFeedScope(
        userIdHex: pubkey,
        child: DesktopStageCreatorView(
          pubkey: pubkey,
          videoId: video.id,
          viewerPubkey: viewerPubkey,
          canOpenMore: profileRepository != null,
        ),
      ),
    );
  }
}

/// The tab itself, over the blocs [DesktopStageCreator] provides.
@visibleForTesting
class DesktopStageCreatorView extends StatelessWidget {
  const DesktopStageCreatorView({
    required this.pubkey,
    required this.viewerPubkey,
    this.videoId,
    this.canOpenMore = true,
    super.key,
  });

  final String pubkey;

  /// The video the tab stands beside, which a follow made here is counted to.
  final String? videoId;

  /// The signed-in viewer, or null when no one is signed in.
  final String? viewerPubkey;

  /// Whether there is an [OtherProfileBloc] for the More menu to use.
  final bool canOpenMore;

  static const double _sideMargin = 24;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: _sideMargin,
        vertical: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _CreatorIdentity(pubkey: pubkey, viewerPubkey: viewerPubkey),
          _CreatorStats(pubkey: pubkey),
          if (pubkey != viewerPubkey)
            _CreatorActions(
              pubkey: pubkey,
              videoId: videoId,
              canOpenMore: canOpenMore,
            ),
          _FollowedBy(viewerPubkey: viewerPubkey),
          _LatestLoops(pubkey: pubkey),
        ],
      ),
    );
  }
}

/// Avatar, name, identifier and bio.
class _CreatorIdentity extends ConsumerWidget {
  const _CreatorIdentity({required this.pubkey, required this.viewerPubkey});

  final String pubkey;
  final String? viewerPubkey;

  static const double _avatarSize = 72;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.vineColors;
    final profile = ref.watch(userProfileReactiveProvider(pubkey)).value;
    final claim = profile?.nip05;
    final identifier = claim == null || claim.isEmpty
        ? null
        : resolveUserIdentifierLine(
            l10n: context.l10n,
            locale: Localizations.localeOf(context).toLanguageTag(),
            handle: profile?.shortDisplayNip05,
            verificationStatus: ref
                .watch(
                  nip05ClaimVerificationProvider(
                    Nip05Claim(pubkey: pubkey, nip05: claim),
                  ),
                )
                .value,
            isOwnProfile: pubkey == viewerPubkey,
          );
    final bio = profile?.about?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Row(
          spacing: 14,
          children: [
            UserAvatar(
              imageUrl: profile?.picture,
              name: profile?.bestDisplayName,
              placeholderSeed: pubkey,
              size: _avatarSize,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserName.fromPubKey(
                    pubkey,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VineTheme.titleLargeFont(color: colors.onSurface),
                  ),
                  if (identifier != null)
                    Text(
                      identifier,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VineTheme.bodySmallFont(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (bio != null && bio.isNotEmpty)
          LinkifiedText(
            text: bio,
            style: VineTheme.bodyMediumFont(color: colors.onSurface),
          ),
      ],
    );
  }
}

class _CreatorStats extends ConsumerWidget {
  const _CreatorStats({required this.pubkey});

  final String pubkey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final stats = ref.watch(userProfileStatsReactiveProvider(pubkey)).value;
    // The bloc's count first: it follows a Follow made here at once.
    final followers = context.select(
      (OthersFollowersBloc bloc) =>
          bloc.state.status == OthersFollowersStatus.success
          ? bloc.state.followerCount
          : null,
    );
    return Row(
      spacing: 24,
      children: [
        _CreatorStat(count: stats?.videoCount, label: l10n.profileVideosLabel),
        _CreatorStat(
          count: followers ?? stats?.followers,
          label: l10n.profileFollowersLabel,
        ),
        _CreatorStat(
          count: stats?.following,
          label: l10n.profileFollowingStatLabel,
        ),
      ],
    );
  }
}

/// One count over its label; a dash while it is unknown.
class _CreatorStat extends StatelessWidget {
  const _CreatorStat({required this.count, required this.label});

  final int? count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final count = this.count;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count == null ? '—' : StringUtils.formatCompactNumber(count),
            style: VineTheme.titleMediumFont(color: colors.onSurface),
          ),
          Text(
            label,
            style: VineTheme.labelSmallFont(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Follow, Message and the More menu.
///
/// Follow and Message are absent for someone who does not accept them from
/// the viewer, without saying why.
///
/// A follow or unfollow made here, by the button or from More, moves the
/// creator's follower count, and one that fails is reported once. So does
/// one made on the video beside the tab, by the badge on the creator's avatar:
/// the badge has a list of its own, so the row remembers which accounts the
/// viewer edited while it was open.
class _CreatorActions extends ConsumerWidget {
  const _CreatorActions({
    required this.pubkey,
    required this.videoId,
    required this.canOpenMore,
  });

  final String pubkey;
  final String? videoId;
  final bool canOpenMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final canTarget = ref.watch(canTargetUserProvider(pubkey));
    final canMessage =
        canTarget &&
        !isProfileMessagingRestricted(
          ref,
          pubkey: pubkey,
          isDmRestricted: ref.watch(isDmRestrictedProvider),
        );
    final viewer = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    final followRepository = ref.watch(followRepositoryProvider);
    final actions = MultiBlocListener(
      listeners: [
        OwnFollowCountListener(pubkey: pubkey, viewerPubkey: viewer),
        BlocListener<MyFollowingBloc, MyFollowingState>(
          listenWhen: (previous, current) =>
              current.status == MyFollowingStatus.toggleFailure &&
              previous.status != MyFollowingStatus.toggleFailure,
          listener: (context, _) => ScaffoldMessenger.of(context).showSnackBar(
            DivineSnackbarContainer.snackBar(
              l10n.followersUpdateFollowFailed,
              error: true,
            ),
          ),
        ),
      ],
      child: Row(
        spacing: 8,
        children: [
          if (canTarget)
            Expanded(
              child: _FollowButton(pubkey: pubkey, videoId: videoId),
            ),
          if (canMessage)
            DivineButton(
              label: l10n.profileMessageLabel,
              leadingIcon: DivineIconName.chatCircle,
              type: DivineButtonType.secondary,
              size: DivineButtonSize.compact,
              onPressed: () =>
                  openProfileConversation(context, ref, pubkey: pubkey),
            ),
          if (canOpenMore)
            DivineIconButton(
              icon: DivineIconName.dotsThree,
              type: DivineIconButtonType.secondary,
              size: DivineIconButtonSize.compact,
              semanticLabel: l10n.profileMoreSemanticLabel,
              onPressed: () => _runDetached(
                showProfileMoreActions(
                  context,
                  ref,
                  pubkey: pubkey,
                  // What the Following button asks once the viewer confirms.
                  onUnfollow: () => context.read<MyFollowingBloc>().add(
                    MyFollowingUnfollowRequested(pubkey),
                  ),
                ),
                'open creator actions',
              ),
            ),
        ],
      ),
    );
    return BlocProvider(
      key: ValueKey(followRepository),
      // Not lazy: it has to be listening before the edit it remembers.
      lazy: false,
      create: (_) => LocalFollowEditsCubit(followRepository: followRepository),
      child: actions,
    );
  }
}

class _FollowButton extends ConsumerWidget {
  const _FollowButton({required this.pubkey, required this.videoId});

  final String pubkey;
  final String? videoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isFollowing = context.select(
      (MyFollowingBloc bloc) => bloc.state.isFollowing(pubkey),
    );
    return DivineButton(
      label: isFollowing ? l10n.profileFollowingLabel : l10n.profileFollowLabel,
      semanticLabel: isFollowing ? l10n.unfollowUserSemanticLabel : null,
      semanticIdentifier: 'desktop_stage_creator_follow',
      type: isFollowing ? DivineButtonType.secondary : DivineButtonType.primary,
      size: DivineButtonSize.compact,
      expanded: true,
      onPressed: isFollowing
          ? () => _runDetached(
              _confirmUnfollow(context, ref),
              'confirm unfollow',
            )
          : () => context.read<MyFollowingBloc>().add(
              MyFollowingFollowRequested(pubkey, targetVideoId: videoId),
            ),
    );
  }

  Future<void> _confirmUnfollow(BuildContext context, WidgetRef ref) async {
    final profile = ref.read(userProfileReactiveProvider(pubkey)).value;
    final confirmed = await showUnfollowConfirmation(
      context,
      displayName:
          profile?.bestDisplayName ?? UserProfile.defaultDisplayNameFor(pubkey),
    );
    if (confirmed != true || !context.mounted) return;
    context.read<MyFollowingBloc>().add(MyFollowingUnfollowRequested(pubkey));
  }
}

/// The people the viewer follows who follow the creator: up to three faces
/// and two names. Nothing when there are none.
class _FollowedBy extends StatelessWidget {
  const _FollowedBy({required this.viewerPubkey});

  final String? viewerPubkey;

  static const double _avatarSize = 24;
  static const double _avatarStep = 16;
  static const int _maxAvatars = 3;

  @override
  Widget build(BuildContext context) {
    final followers = context.select(
      (OthersFollowersBloc bloc) => bloc.state.followersPubkeys,
    );
    final following = context.select(
      (MyFollowingBloc bloc) => bloc.state.followingPubkeys,
    );
    final known = followersYouFollow(
      followers: followers,
      followingPubkeys: following,
      currentUserPubkey: viewerPubkey,
    );
    if (known.isEmpty) return const SizedBox.shrink();
    final faces = known.take(_maxAvatars).toList();
    return Row(
      spacing: 8,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            width: _avatarSize + _avatarStep * (faces.length - 1),
            height: _avatarSize,
            child: Stack(
              children: [
                for (final (index, pubkey) in faces.indexed)
                  PositionedDirectional(
                    start: _avatarStep * index,
                    child: _FollowerAvatar(pubkey: pubkey, size: _avatarSize),
                  ),
              ],
            ),
          ),
        ),
        Expanded(child: _FollowedByText(pubkeys: known)),
      ],
    );
  }
}

class _FollowerAvatar extends ConsumerWidget {
  const _FollowerAvatar({required this.pubkey, required this.size});

  final String pubkey;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileReactiveProvider(pubkey)).value;
    return UserAvatar(
      imageUrl: profile?.picture,
      placeholderSeed: pubkey,
      size: size,
    );
  }
}

class _FollowedByText extends ConsumerWidget {
  const _FollowedByText({required this.pubkeys});

  final List<String> pubkeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    String nameOf(String pubkey) =>
        ref.watch(userProfileReactiveProvider(pubkey)).value?.bestDisplayName ??
        UserProfile.defaultDisplayNameFor(pubkey);
    final text = switch (pubkeys) {
      [final only] => l10n.desktopCreatorFollowedByOne(nameOf(only)),
      [final first, final second] => l10n.desktopCreatorFollowedByTwo(
        nameOf(first),
        nameOf(second),
      ),
      [final first, final second, ...final others] =>
        l10n.desktopCreatorFollowedByMore(
          nameOf(first),
          nameOf(second),
          StringUtils.formatCompactNumber(others.length),
        ),
      _ => '',
    };
    return Text(
      text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: VineTheme.bodySmallFont(
        color: context.vineColors.onSurfaceVariant,
      ),
    );
  }
}

/// The creator's six newest videos, under a link to the full profile.
class _LatestLoops extends StatelessWidget {
  const _LatestLoops({required this.pubkey});

  final String pubkey;

  static const int _maxVideos = 6;
  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return BlocSelector<ProfileFeedCubit, ProfileFeedState, List<VideoEvent>>(
      selector: (state) => state.newestVideos(_maxVideos),
      builder: (context, latest) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: latest.isEmpty
                    ? const SizedBox.shrink()
                    : Text(
                        context.l10n.desktopCreatorLatestLoops,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: VineTheme.titleSmallFont(
                          color: colors.onSurface,
                        ),
                      ),
              ),
              _OpenProfileLink(pubkey: pubkey),
            ],
          ),
          if (latest.isNotEmpty)
            GridView.builder(
              shrinkWrap: true,
              primary: false,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: _gap,
                crossAxisSpacing: _gap,
                childAspectRatio: 9 / 16,
              ),
              itemCount: latest.length,
              itemBuilder: (context, index) => _LoopTile(
                video: latest[index],
                index: index,
                onTap: () => _open(context, latest[index]),
              ),
            ),
        ],
      ),
    );
  }

  /// Plays [video] among all of the creator's videos, as their profile does.
  void _open(BuildContext context, VideoEvent video) {
    final videos = context.read<ProfileFeedCubit>().state.videos;
    _runDetached(
      PooledFullscreenVideoFeedRouteData(
        video: video.id,
        $extra: ProfilePooledFullscreenVideoFeedArgs(
          userIdHex: pubkey,
          initialIndex: max(0, videos.indexOf(video)),
          seedVideos: videos,
          initialVideoId: video.id,
          initialStableId: video.stableId,
        ),
      ).push<void>(context),
      'open creator video',
    );
  }
}

class _OpenProfileLink extends StatelessWidget {
  const _OpenProfileLink({required this.pubkey});

  final String pubkey;

  @override
  Widget build(BuildContext context) {
    final color = context.vineColors.accentPositive;
    void open() => _runDetached(
      OtherProfileRouteData(
        npub: NostrKeyUtils.encodePubKey(pubkey),
      ).push<void>(context),
      'open creator profile',
    );
    return Semantics(
      container: true,
      button: true,
      identifier: 'desktop_stage_creator_open_profile',
      onTap: open,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: open,
          child: Row(
            spacing: 6,
            children: [
              Text(
                context.l10n.desktopCreatorOpenProfile,
                style: VineTheme.labelLargeFont(color: color),
              ),
              DivineIcon(
                icon: DivineIconName.arrowRight,
                size: 16,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the creator's videos, with its loop count over its poster when the
/// viewer asked for loop counts.
///
/// A video that carries a warning shows no poster, sharp or blurred: the
/// profile feed keeps such videos for the player to cover, and nothing covers
/// a poster here.
class _LoopTile extends ConsumerWidget {
  const _LoopTile({
    required this.video,
    required this.index,
    required this.onTap,
  });

  final VideoEvent video;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsVisibility = ref.watch(statsVisibilityPreferencesProvider);
    final communityWarningsEnabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    );
    final communityWarned =
        communityWarningsEnabled &&
        ref
            .watch(communityContentLabelServiceProvider)
            .warnLabelsFor(video)
            .isNotEmpty;
    ref.watch(contentFilterVersionProvider);
    final filterRestricted =
        ref
            .watch(contentFilterServiceProvider)
            .getPreferenceForLabels(video.contentWarningLabels) !=
        ContentFilterPreference.show;
    final withholdPoster =
        video.warnLabels.isNotEmpty || communityWarned || filterRestricted;
    final loops = video.totalLoops;
    final title = video.title;
    return Semantics(
      container: true,
      button: true,
      label: title == null || title.isEmpty
          ? context.l10n.profileVideoThumbnailLabel(index + 1)
          : title,
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          excludeFromSemantics: true,
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ColoredBox(
              color: context.vineColors.surfaceContainer,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProfileTabThumbnail(
                    thumbnailUrl: withholdPoster ? null : video.thumbnailUrl,
                    blurhash: withholdPoster ? null : video.blurhash,
                  ),
                  ListenableBuilder(
                    listenable: statsVisibility,
                    builder: (context, _) =>
                        statsVisibility.showVideoLoops && loops > 0
                        ? _LoopCount(loops: loops)
                        : const SizedBox.shrink(),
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

/// How often a video looped, over the bottom of its poster.
class _LoopCount extends StatelessWidget {
  const _LoopCount({required this.loops});

  final int loops;

  static const double _scrimHeight = 96;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          height: _scrimHeight,
          width: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  VineTheme.scrim50.withValues(alpha: 0),
                  VineTheme.scrim50,
                ],
              ),
            ),
          ),
        ),
      ),
      Align(
        alignment: AlignmentDirectional.bottomStart,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: MediaQuery.withNoTextScaling(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: VineTheme.scrim30,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    const DivineIcon(
                      icon: DivineIconName.playFill,
                      size: 12,
                      color: VineTheme.whiteText,
                    ),
                    Text(
                      StringUtils.formatCompactNumber(loops),
                      style: VineTheme.labelSmallFont(
                        color: VineTheme.whiteText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

void _runDetached(Future<void> operation, String description) => runDetached(
  operation,
  description,
  logName: 'DesktopStageCreator',
  category: LogCategory.ui,
);
