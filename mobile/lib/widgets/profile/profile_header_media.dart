part of 'profile_header_widget.dart';

/// Hero tag for the avatar ↔ lightbox shared-element flight, scoped to the
/// user. A global tag would let two profile headers with the same tag in one
/// navigator (e.g. other-profile → other-profile, both on the root navigator)
/// morph one user's avatar into another's during the page transition.
String _avatarHeroTag(String userIdHex) => 'profile_avatar_hero_$userIdHex';

/// Size of the profile header avatar, the Hero flight's starting point.
const double _headerAvatarSize = 144;

/// Size and corner radius of the full-screen lightbox avatar.
const double _lightboxAvatarSize = 288;
const double _lightboxAvatarCornerRadius = 112;

/// Corner-radius-to-size ratio of the lightbox avatar, also matched by the
/// 144px header avatar (56px radius). The Hero flight reproduces this ratio at
/// every interpolated size so the corner stays proportional. The default
/// flight shuttle instead paints the destination's fixed 112px radius onto the
/// shrinking flight box, which clamps to a full circle while the box is smaller
/// than 224px and makes the avatar briefly round mid-flight.
const double _avatarHeroCornerRatio =
    _lightboxAvatarCornerRadius / _lightboxAvatarSize;

/// Matches the profile editor's locked banner crop and upload shape.
const double _profileBannerAspectRatio = 3;

class _AboutText extends StatefulWidget {
  const _AboutText({required this.about});

  final String about;

  /// Maximum lines to show when collapsed.
  static const int _collapsedMaxLines = 3;

  @override
  State<_AboutText> createState() => _AboutTextState();
}

class _AboutTextState extends State<_AboutText> {
  bool _isExpanded = false;
  bool _needsExpansion = false;

  @override
  Widget build(BuildContext context) {
    final textStyle = VineTheme.bodyMediumFont(
      color: context.vineColors.onSurfaceVariant,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Measure if text exceeds max lines
        final textSpan = TextSpan(text: widget.about, style: textStyle);
        final textPainter = TextPainter(
          text: textSpan,
          maxLines: _AboutText._collapsedMaxLines,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: constraints.maxWidth);

        _needsExpansion = textPainter.didExceedMaxLines;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isExpanded)
              SelectableLinkifiedText(text: widget.about, style: textStyle)
            else
              LinkifiedText(
                text: widget.about,
                style: textStyle,
                maxLines: _AboutText._collapsedMaxLines,
                overflow: TextOverflow.ellipsis,
              ),
            if (_needsExpansion)
              GestureDetector(
                onTap: () => setState(() => _isExpanded = !_isExpanded),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _isExpanded
                        ? context.l10n.profileShowLess
                        : context.l10n.profileShowMore,
                    style: VineTheme.bodySmallFont(
                      color: context.vineColors.accentPositive,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The 334px background banner area. Shows a banner image, a color gradient,
/// or a plain dark background depending on what the profile provides.
///
/// Uses a foreground [BoxDecoration] gradient scrim instead of a [Stack] to
/// avoid parentData assertions during route transitions.
class ProfileBanner extends StatelessWidget {
  const ProfileBanner({
    required this.height,
    this.bannerUrl,
    this.profileColor,
    super.key,
  });

  final double height;
  final String? bannerUrl;
  final Color? profileColor;

  @override
  Widget build(BuildContext context) {
    // Gradient scrim that fades to the surface background at the bottom.
    // Applied as foregroundDecoration so it overlays the background content.
    final scrimDecoration = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          context.vineColors.surface.withValues(alpha: 0),
          context.vineColors.surface,
        ],
      ),
    );

    final fallback = _BannerFallback(
      height: height,
      profileColor: profileColor,
      scrimDecoration: scrimDecoration,
    );

    if (bannerUrl != null) {
      return _BannerImage(
        bannerUrl: bannerUrl!,
        height: height,
        scrimDecoration: scrimDecoration,
        fallback: fallback,
      );
    }

    return fallback;
  }
}

class _BannerFallback extends StatelessWidget {
  const _BannerFallback({
    required this.height,
    required this.profileColor,
    required this.scrimDecoration,
  });

  final double height;
  final Color? profileColor;
  final BoxDecoration scrimDecoration;

  @override
  Widget build(BuildContext context) {
    final backgroundGradient = profileColor != null
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [profileColor!, profileColor!],
          )
        : LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              context.vineColors.containerLow,
              context.vineColors.surface,
            ],
          );

    return Container(
      key: const ValueKey('profile_banner_fallback'),
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(gradient: backgroundGradient),
      foregroundDecoration: scrimDecoration,
    );
  }
}

/// Banner with a network image and a gradient scrim overlay.
/// Uses [VineCachedImage] so banner art benefits from the shared on-disk
/// cache layer instead of hitting the network on every rebuild.
class _BannerImage extends StatelessWidget {
  const _BannerImage({
    required this.bannerUrl,
    required this.height,
    required this.scrimDecoration,
    required this.fallback,
  });

  final String bannerUrl;
  final double height;
  final BoxDecoration scrimDecoration;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      foregroundDecoration: scrimDecoration,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(color: context.vineColors.surface),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pixelRatio = MediaQuery.devicePixelRatioOf(context);
          final hasBoundedSize =
              constraints.hasBoundedWidth &&
              constraints.maxWidth > 0 &&
              constraints.hasBoundedHeight &&
              constraints.maxHeight > 0;
          final logicalDecodeHeight = hasBoundedSize
              ? constraints.maxHeight >
                        constraints.maxWidth / _profileBannerAspectRatio
                    ? constraints.maxHeight
                    : constraints.maxWidth / _profileBannerAspectRatio
              : null;
          return VineCachedImage(
            imageUrl: bannerUrl,
            // Decode the app's 3:1 banner shape large enough for BoxFit.cover.
            // A contain-sized decode would be upscaled along the covering axis.
            memCacheWidth: logicalDecodeHeight != null
                ? (logicalDecodeHeight * _profileBannerAspectRatio * pixelRatio)
                      .ceil()
                : constraints.hasBoundedWidth && constraints.maxWidth > 0
                ? (constraints.maxWidth * pixelRatio).ceil()
                : null,
            memCacheHeight: logicalDecodeHeight != null
                ? (logicalDecodeHeight * pixelRatio).ceil()
                : constraints.hasBoundedHeight && constraints.maxHeight > 0
                ? (constraints.maxHeight * pixelRatio).ceil()
                : null,
            resizePolicy: ResizeImagePolicy.fit,
            errorWidget: (_, _, _) => fallback,
          );
        },
      ),
    );
  }
}

/// Stats row displaying Followers, Following, Likes, and Loops with dividers.
///
/// Shows a skeleton for up to [_ProfileStatsRowState._skeletonTimeout] while
/// stats are being fetched. After the timeout the row keeps its columns
/// visible but renders a `—` placeholder for each count, rather than
/// shimmering indefinitely or collapsing the row (which would shift the
/// surrounding profile layout).
///
/// Whether Loops is shown is the viewer's choice ([StatsVisibilityPreferences]
/// `showTotalLoops`, on by default), applied to every profile including the
/// viewer's own. While stats load the column is reserved; a visitor's profile
/// whose total then arrives as zero drops it, so the row can lose a column.
class _ProfileStatsRow extends ConsumerStatefulWidget {
  const _ProfileStatsRow({
    required this.userIdHex,
    required this.displayName,
    required this.isOwnProfile,
    this.profileStats,
  });

  final String userIdHex;

  /// Whether the signed-in viewer owns this profile.
  ///
  /// Owners get the tap-through to the creator dashboard when the Loops column
  /// is visible; visibility itself is governed by the viewer's stats choice.
  final bool isOwnProfile;

  final String? displayName;
  final ProfileStats? profileStats;

  @override
  ConsumerState<_ProfileStatsRow> createState() => _ProfileStatsRowState();
}

class _ProfileStatsRowState extends ConsumerState<_ProfileStatsRow> {
  static const _skeletonTimeout = Duration(seconds: 7);

  /// Two-digit placeholder painted behind the Skeletonizer shimmer while the
  /// real stats load. The number itself is never visible — it only sets the
  /// width of the skeleton bar.
  static const _skeletonPlaceholderCount = 99;

  Timer? _timer;
  bool _timeoutExpired = false;

  @override
  void initState() {
    super.initState();
    if (widget.profileStats == null) {
      _timer = Timer(_skeletonTimeout, () {
        if (mounted) setState(() => _timeoutExpired = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final statsVisibility = ref.watch(statsVisibilityPreferencesProvider);

    return ListenableBuilder(
      listenable: statsVisibility,
      builder: (context, _) {
        final isLoading = widget.profileStats == null;

        final hasLikes = widget.profileStats?.totalLikes != null;
        final totalViews = widget.profileStats?.totalViews;
        // The viewer controls whether totals appear. Keep a known zero hidden
        // on visitor profiles so new creators do not get a public "0 loops"
        // label; creators can still see their own zero as before.
        final showLoopsColumn =
            statsVisibility.showTotalLoops &&
            (isLoading ||
                (totalViews != null &&
                    (widget.isOwnProfile || totalViews > 0)));

        final l10n = context.l10n;
        final columns = <Widget>[
          if (showLoopsColumn)
            ProfileStatColumn(
              count: isLoading ? _skeletonPlaceholderCount : totalViews!,
              label: l10n.profileLoopsLabel,
              isLoading: isLoading && _timeoutExpired,
              // Loops is the owner's own reach figure, so it is where a creator
              // looks first for the detail behind it. Visitors get no tap: the
              // dashboard is the owner's, and Settings keeps its own entry.
              onTap: widget.isOwnProfile && !isLoading
                  ? () => context.push(RoutePaths.creatorAnalytics)
                  : null,
            ),
          if (hasLikes || isLoading)
            ProfileStatColumn(
              count: isLoading
                  ? _skeletonPlaceholderCount
                  : widget.profileStats!.totalLikes,
              label: l10n.profileLikesLabel,
              isLoading: isLoading && _timeoutExpired,
            ),
          // Followers / Following always render: the BLoC-backed columns own
          // their own loading state, and a null cached count means "not known
          // yet" rather than zero.
          if (isLoading)
            ProfileStatColumn(
              count: _skeletonPlaceholderCount,
              label: l10n.profileFollowingLabel,
              isLoading: _timeoutExpired,
              onTap: () => FollowingRouteData(
                pubkey: widget.userIdHex,
              ).push<void>(context),
            )
          else
            ProfileFollowingStat(
              pubkey: widget.userIdHex,
              displayName: widget.displayName,
              isOwnProfile: widget.isOwnProfile,
              initialCount: widget.profileStats!.following,
            ),
          if (isLoading)
            ProfileStatColumn(
              count: _skeletonPlaceholderCount,
              label: l10n.profileFollowersLabel,
              isLoading: _timeoutExpired,
              onTap: () => FollowersRouteData(
                pubkey: widget.userIdHex,
              ).push<void>(context),
            )
          else
            ProfileFollowersStat(
              pubkey: widget.userIdHex,
              displayName: widget.displayName,
              isOwnProfile: widget.isOwnProfile,
              initialCount: widget.profileStats!.followers,
            ),
        ];

        return Skeletonizer(
          enabled: isLoading && !_timeoutExpired,
          enableSwitchAnimation: true,
          effect: vineSkeletonEffectOf(context),
          child: Semantics(
            identifier: SemanticIds.profileStatsRow,
            child: Row(
              children: [
                for (int i = 0; i < columns.length; i++) ...[
                  if (i > 0) const _StatDivider(),
                  Expanded(child: columns[i]),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Vertical divider between stat columns.
class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 2,
      height: 44,
      child: ColoredBox(color: context.vineColors.outlineMuted),
    );
  }
}

/// [_ProfileAvatarWithColor] with the account's pending actions.
///
/// Builds the action list here rather than in the header, because only below
/// the supporter scope is it known whether the account can still become a
/// supporter. Tapping the label opens the account status for a restricted
/// account, and the actions sheet otherwise.
class _ProfileAvatarWithPendingActions extends StatelessWidget {
  const _ProfileAvatarWithPendingActions({
    required this.imageUrl,
    required this.userIdHex,
    required this.showSkeleton,
    required this.profileColor,
    required this.isOwnProfile,
    required this.isAccountEnforced,
    required this.isAnonymous,
    required this.hasRegisteredKeyConflict,
    required this.hasAnyProfileInfo,
    required this.secureAccountPromptDismissal,
    required this.supporterPromptDismissal,
    required this.onShowActions,
  });

  final String? imageUrl;
  final String userIdHex;
  final bool showSkeleton;
  final Color? profileColor;
  final bool isOwnProfile;
  final bool isAccountEnforced;
  final bool isAnonymous;
  final bool hasRegisteredKeyConflict;
  final bool hasAnyProfileInfo;
  final SecureAccountPromptDismissalStore secureAccountPromptDismissal;
  final SupporterPromptDismissalStore supporterPromptDismissal;
  final void Function(List<ProfileActionType> actions) onShowActions;

  @override
  Widget build(BuildContext context) {
    // Only a server-confirmed non-supporter is invited; an unknown or loading
    // membership shows nothing. The cubit is absent outside the owner's
    // SupporterMembershipScope.
    final isConfirmedNonSupporter = context.select<SupporterCubit?, bool>(
      (cubit) {
        final state = cubit?.state;
        return state != null && !state.isSupporter && state.isConfirmedInactive;
      },
    );
    final isEmailUnconfirmed = context.select<EmailConfirmationCubit?, bool>(
      (cubit) => cubit?.state.isUnconfirmed ?? false,
    );
    final isEmailMissing = context.select<EmailConfirmationCubit?, bool>(
      (cubit) => cubit?.state.hasNoEmail ?? false,
    );
    final pendingActions =
        ProfileActionType.pending(
          isOwnProfile: isOwnProfile,
          isAccountEnforced: isAccountEnforced,
          isAnonymous: isAnonymous,
          isEmailUnconfirmed: isEmailUnconfirmed,
          isEmailMissing: isEmailMissing,
          hasRegisteredKeyConflict: hasRegisteredKeyConflict,
          hasAnyProfileInfo: hasAnyProfileInfo,
          canBecomeSupporter: isConfirmedNonSupporter,
        ).where((action) {
          return switch (action) {
            ProfileActionType.secureAccount =>
              !secureAccountPromptDismissal.isDismissed(),
            ProfileActionType.becomeSupporter =>
              !supporterPromptDismissal.isDismissed(),
            ProfileActionType.accountRestricted ||
            ProfileActionType.confirmEmail ||
            ProfileActionType.addEmail ||
            ProfileActionType.recoverAccount ||
            ProfileActionType.completeProfile => true,
          };
        }).toList();

    return _ProfileAvatarWithColor(
      imageUrl: imageUrl,
      userIdHex: userIdHex,
      showSkeleton: showSkeleton,
      profileColor: profileColor,
      pendingActions: pendingActions,
      isOwnProfile: isOwnProfile,
      onActionTap: pendingActions.isEmpty
          ? null
          : pendingActions.first == ProfileActionType.accountRestricted
          ? () => context.push(RoutePaths.accountStatus)
          : () => onShowActions(pendingActions),
    );
  }
}

/// Profile avatar with optional action label overlapping the bottom edge.
///
/// When [pendingActions] is non-empty, a pill-shaped label (e.g. "Secure
/// your account") is centred below the avatar. A red badge on the label
/// counts the pending actions. Tapping the label triggers [onActionTap].
///
/// While [showSkeleton] is set the avatar is swapped for an [_AvatarBone] and
/// the pending-action label is dropped, so neither is tappable during the
/// loading window (#4163).
///
/// The swap is driven by that flag rather than by [Skeleton.replace] because
/// `Skeleton.replace` resolves against the enclosing [Skeletonizer]'s scope,
/// which sits above the switch animation's `AnimatedSwitcher`. The outgoing
/// half of the cross-fade would then rebuild into the real avatar too, putting
/// two [Hero]s with the same tag in the tree for the length of the animation.
class _ProfileAvatarWithColor extends StatelessWidget {
  const _ProfileAvatarWithColor({
    required this.imageUrl,
    required this.userIdHex,
    required this.showSkeleton,
    this.profileColor,
    this.pendingActions = const [],
    this.isOwnProfile = false,
    this.onActionTap,
  });

  final String? imageUrl;

  /// Hex pubkey used as the placeholder tone seed so the same user gets
  /// the same accent color here as in notifications and other surfaces.
  final String userIdHex;

  /// Whether the identity is still resolving. Mirrors the `enabled` flag of
  /// the [Skeletonizer] this widget sits under.
  final bool showSkeleton;

  final Color? profileColor;

  /// Ordered list of pending profile actions. The first action determines
  /// the label text and icon.
  final List<ProfileActionType> pendingActions;

  /// Called when the label or avatar is tapped.
  final VoidCallback? onActionTap;

  /// Whether this is the viewer's own profile, which reflects their own
  /// membership and opens their own supporter view. That view has no public
  /// setting; it lives in Edit Profile and the Supporter screen.
  final bool isOwnProfile;

  @override
  Widget build(BuildContext context) {
    const avatarSize = _headerAvatarSize;
    final Widget avatar;
    if (showSkeleton) {
      avatar = const _AvatarBone(size: avatarSize);
    } else {
      final avatarWidget = UserAvatar(
        imageUrl: imageUrl,
        placeholderSeed: userIdHex,
        size: avatarSize,
      );
      final hasAvatar = imageUrl != null && imageUrl!.isNotEmpty;
      final plainAvatar = hasAvatar
          ? GestureDetector(
              onTap: () => _showAvatarLightbox(
                context,
                imageUrl: imageUrl,
                userIdHex: userIdHex,
              ),
              child: Hero(
                tag: _avatarHeroTag(userIdHex),
                flightShuttleBuilder: (_, _, _, _, _) =>
                    _AvatarHeroFlightShuttle(
                      imageUrl: imageUrl,
                      userIdHex: userIdHex,
                    ),
                child: avatarWidget,
              ),
            )
          : avatarWidget;
      // Status arrives after the header renders; the halo and wings fade in
      // around the avatar, which stays put.
      final isSupporter = _showsSupporterTreatment(
        context,
        isOwnProfile: isOwnProfile,
      );
      avatar = SupporterReveal(
        visible: isSupporter,
        builder: (context, reveal) => isSupporter
            ? _SupporterAvatarHero(
                imageUrl: imageUrl,
                userIdHex: userIdHex,
                avatarSize: avatarSize,
                avatar: avatarWidget,
                reveal: reveal,
                isOwnProfile: isOwnProfile,
              )
            : plainAvatar,
      );
    }

    if (pendingActions.isEmpty) return avatar;

    // The label overlaps the avatar bottom, so we need extra space below.
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // Reserve space for label overflow below the avatar.
        const SizedBox(width: avatarSize, height: avatarSize + 16),
        avatar,
        if (!showSkeleton)
          Positioned(
            bottom: 0,
            child: Semantics(
              identifier: SemanticIds.profilePendingAction,
              button: true,
              child: GestureDetector(
                onTap: onActionTap,
                child: _ProfileActionLabel(
                  action: pendingActions.first,
                  badgeCount: pendingActions.length,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Stand-in painted in place of the avatar while the identity loads: a flat
/// tile in the avatar's own geometry with the brand mark animating on top.
///
/// [Skeletonizer] repaints leaf shapes with the shimmer but keeps the
/// decoration of every container that has children, so shimmering the real
/// [UserAvatar] leaves its generated placeholder — a gradient tile with a
/// person silhouette cut into it — showing through the sweep.
class _AvatarBone extends StatelessWidget {
  const _AvatarBone({required this.size});

  /// Diameter of the brand mark centred on the tile.
  static const double _markSize = 64;

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Positioned.fill because a childless DecoratedBox takes the
          // smallest size its constraints allow, and Stack hands
          // non-positioned children loose ones — the tile would collapse to
          // nothing.
          Positioned.fill(
            child: Skeleton.leaf(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.vineColors.skeleton,
                  borderRadius: BorderRadius.circular(
                    UserAvatar.cornerRadiusForSize(size),
                  ),
                ),
              ),
            ),
          ),
          // Skeleton.keep, not .ignore: `ignore` paints nothing while the
          // enclosing Skeletonizer is enabled, which is the only time this
          // widget is on screen.
          const Skeleton.keep(child: BrandedLoadingIndicator(size: _markSize)),
        ],
      ),
    );
  }
}

/// Pill-shaped label shown below the profile avatar for the highest-priority
/// pending action. Displays an icon and text matching the action type, with
/// a red badge counting the pending actions.
class _ProfileActionLabel extends StatelessWidget {
  const _ProfileActionLabel({required this.action, required this.badgeCount});

  final ProfileActionType action;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (action) {
      ProfileActionType.accountRestricted => (
        DivineIconName.warning,
        context.l10n.profileAccountRestricted,
      ),
      ProfileActionType.confirmEmail => (
        DivineIconName.envelopeSimple,
        context.l10n.emailConfirmationTitle,
      ),
      ProfileActionType.addEmail => (
        DivineIconName.envelopeSimplePlus,
        context.l10n.emailConfirmationAddEmailTitle,
      ),
      ProfileActionType.secureAccount => (
        DivineIconName.lockSimple,
        context.l10n.profileSecureYourAccount,
      ),
      ProfileActionType.recoverAccount => (
        DivineIconName.signIn,
        context.l10n.authSignInButton,
      ),
      ProfileActionType.completeProfile => (
        DivineIconName.pencilSimple,
        context.l10n.profileCompleteYourProfile,
      ),
      // The supporter invitation carries the mascot instead of an icon.
      ProfileActionType.becomeSupporter => (
        null,
        context.l10n.supporterJoinLabel,
      ),
    };

    final chip = switch (action) {
      ProfileActionType.accountRestricted =>
        context.vineColors.accentChipOrange,
      ProfileActionType.confirmEmail ||
      ProfileActionType.addEmail ||
      ProfileActionType.secureAccount ||
      ProfileActionType.recoverAccount ||
      ProfileActionType.completeProfile => context.vineColors.accentChipYellow,
      // A brand fill, the same in both appearances, paired as on primary
      // buttons so the label stays legible.
      ProfileActionType.becomeSupporter => const VineAccentChip(
        container: VineTheme.primary,
        onContainer: VineTheme.onPrimary,
      ),
    };
    final maxWidth = MediaQuery.sizeOf(context).width - 32;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
          decoration: BoxDecoration(
            color: chip.container,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A000000),
                offset: Offset(0.4, 0.4),
                blurRadius: 0.6,
              ),
              BoxShadow(
                color: Color(0x1A000000),
                offset: Offset(1, 1),
                blurRadius: 1,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (icon == null)
                const _ProfileActionMascot()
              else
                DivineIcon(icon: icon, size: 16, color: chip.onContainer),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VineTheme.titleSmallFont(color: chip.onContainer),
                ),
              ),
            ],
          ),
        ),
        if (badgeCount > 0)
          Positioned(
            right: -4,
            top: -8,
            child: Container(
              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: VineTheme.error,
                borderRadius: BorderRadius.circular(1000),
              ),
              alignment: Alignment.center,
              child: Text(
                badgeCount.toString(),
                style: VineTheme.labelSmallFont(color: VineTheme.whiteText),
              ),
            ),
          ),
      ],
    );
  }
}

/// The Divine mascot on a pending-action pill. Decorative: the label beside it
/// carries the meaning.
///
/// The drawing fills only ~73% of its square raster's height, so the image is
/// drawn taller than its slot: the visible mascot then matches the label's line
/// height while the slot, and so the pill, keeps the height of the others.
class _ProfileActionMascot extends StatelessWidget {
  const _ProfileActionMascot();

  /// The mascot's raster, declared with the rest of `assets/icon/`.
  static const asset = 'assets/icon/MascotCropped=yes.png';

  /// The line height of [VineTheme.titleSmallFont], which the label uses.
  static const _slotHeight = 20.0;
  static const _drawnSize = 27.0;

  /// The drawing sits above the raster's centre; this re-centres it.
  static const _drawingOffset = Offset(0, 1);

  @override
  Widget build(BuildContext context) {
    // Decode at the drawn size rather than the 769px source.
    final cacheSize = (_drawnSize * MediaQuery.devicePixelRatioOf(context))
        .round();
    return ExcludeSemantics(
      child: SizedBox(
        width: _drawnSize,
        height: _slotHeight,
        child: OverflowBox(
          maxHeight: _drawnSize,
          child: Transform.translate(
            offset: _drawingOffset,
            child: Image.asset(
              asset,
              width: _drawnSize,
              height: _drawnSize,
              cacheWidth: cacheSize,
              cacheHeight: cacheSize,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Avatar lightbox
// ---------------------------------------------------------------------------

class _AvatarHeroFlightShuttle extends StatelessWidget {
  const _AvatarHeroFlightShuttle({required this.userIdHex, this.imageUrl});

  final String? imageUrl;
  final String userIdHex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxSize = constraints.biggest.shortestSide;
        return UserAvatar(
          imageUrl: imageUrl,
          placeholderSeed: userIdHex,
          size: boxSize,
          cornerRadius: boxSize * _avatarHeroCornerRatio,
          // Reuse the header's decode, already in memory, and scale it.
          decodeSize: _headerAvatarSize,
        );
      },
    );
  }
}

void _showAvatarLightbox(
  BuildContext context, {
  required String userIdHex,
  String? imageUrl,
}) {
  _pushAvatarLightbox(
    context,
    _AvatarLightbox(imageUrl: imageUrl, userIdHex: userIdHex),
    'open avatar lightbox',
  );
}

/// Pushes [lightbox], which the header avatar's Hero flies into, over the
/// whole app.
void _pushAvatarLightbox(
  BuildContext context,
  Widget lightbox,
  String description,
) {
  // Push on the root navigator so the full-screen blurred backdrop covers the
  // bottom navigation bar: on the own-profile tab the nearest navigator is the
  // StatefulShellRoute branch, confined to the Scaffold body. (The previous
  // showGeneralDialog used useRootNavigator: true for the same reason.) The
  // Hero flight still runs across the boundary because Flutter collects heroes
  // from the current PageRoute of nested navigators, so the header avatar
  // (branch) and the lightbox (root) are matched. A PageRoute — not a
  // PopupRoute like showGeneralDialog — is required for the HeroController.
  _runProfileDetached(
    _pushAvatarLightboxRoute(
      context,
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: VineTheme.transparent,
        barrierDismissible: true,
        barrierLabel: context.l10n.profileAvatarLightboxBarrierLabel,
        pageBuilder: (_, _, _) => lightbox,
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    ),
    description,
  );
}

/// Shares lightbox visibility between the header avatar and banner behind it.
/// The lightbox is pushed on the root navigator, which does not change the
/// current route of a profile hosted in a shell branch.
class ProfileAvatarLightboxScope
    extends InheritedNotifier<ValueNotifier<PageRoute<void>?>> {
  const ProfileAvatarLightboxScope({
    required ValueNotifier<PageRoute<void>?> openRoute,
    required super.child,
    super.key,
  }) : super(notifier: openRoute);

  static bool _isOpenOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ProfileAvatarLightboxScope>()
          ?.notifier
          ?.value !=
      null;
}

Future<void> _pushAvatarLightboxRoute(
  BuildContext context,
  PageRoute<void> route,
) async {
  final scope = context
      .getElementForInheritedWidgetOfExactType<ProfileAvatarLightboxScope>();
  final openRoute = (scope?.widget as ProfileAvatarLightboxScope?)?.notifier;
  final popped = Navigator.of(context, rootNavigator: true).push<void>(route);
  openRoute?.value = route;
  await popped;
  if (openRoute == null) return;

  // The blurred backdrop stays on screen through the reverse transition.
  await route.completed;
  if (scope!.mounted && identical(openRoute.value, route)) {
    openRoute.value = null;
  }
}

class _AvatarLightbox extends StatelessWidget {
  const _AvatarLightbox({required this.userIdHex, this.imageUrl});

  final String? imageUrl;

  /// Pubkey used as the placeholder seed so the lightbox's fallback
  /// colour matches the avatar everywhere else when the image fails.
  final String userIdHex;

  @override
  Widget build(BuildContext context) {
    final safeAreaTop = MediaQuery.of(context).padding.top;

    return Semantics(
      label: context.l10n.profileAvatarLightboxCloseSemanticLabel,
      button: true,
      child: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: SizedBox.expand(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
            child: ColoredBox(
              color: VineTheme.scrim65,
              child: Stack(
                children: [
                  Center(
                    child: Hero(
                      tag: _avatarHeroTag(userIdHex),
                      child: UserAvatar(
                        imageUrl: imageUrl,
                        placeholderSeed: userIdHex,
                        size: _lightboxAvatarSize,
                        cornerRadius: _lightboxAvatarCornerRadius,
                        previewDecodeSize: _headerAvatarSize,
                      ),
                    ),
                  ),
                  Positioned(
                    top: safeAreaTop + 12,
                    left: 12,
                    child: DivineIconButton(
                      icon: DivineIconName.x,
                      type: DivineIconButtonType.ghostOverMedia,
                      size: DivineIconButtonSize.small,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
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
