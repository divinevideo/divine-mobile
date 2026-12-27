part of 'profile_header_widget.dart';

class _ProfileNameAndBio extends StatelessWidget {
  const _ProfileNameAndBio({
    required this.profile,
    required this.userIdHex,
    required this.about,
    required this.isOwnProfile,
    required this.monetizationLinks,
    this.displayNameHint,
    this.isVanished = false,
  });

  final UserProfile? profile;
  final String userIdHex;
  final String? about;
  final bool isOwnProfile;

  /// Storefront-filtered tip/support links for the displayed profile.
  final List<MonetizationLink> monetizationLinks;

  final String? displayNameHint;

  /// Whether the account behind [userIdHex] has requested NIP-62 deletion.
  ///
  /// Suppresses the generated-from-pubkey fallback name: for a deleted account
  /// that fallback reads as a real (if odd) handle rather than as an absence.
  final bool isVanished;

  @override
  Widget build(BuildContext context) {
    final website = context.select<ProfileLinkCubit, String?>(
      (cubit) => cubit.state.link.website,
    );
    final showWebsite = website?.isNotEmpty == true;
    // Every child except the badge row carries the horizontal inset. The
    // badge block spans the full width so its row can scroll edge-to-edge.
    const inset = EdgeInsets.symmetric(
      horizontal: _profileIdentityHorizontalInset,
    );
    return Column(
      children: [
        Padding(
          padding: inset,
          // Bottom-up, so the name row paints over the username and is
          // hit-tested before it: a name badge's tap box hangs over the
          // username, and wins where they meet.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            verticalDirection: VerticalDirection.up,
            children: [
              Skeleton.keep(
                child: ProfileUniqueIdentifier(
                  userIdHex: userIdHex,
                  profile: profile,
                  isOwnProfile: isOwnProfile,
                ),
              ),
              _ProfileHeaderNameRow(
                isVanished: isVanished,
                profile: profile,
                userIdHex: userIdHex,
                isOwnProfile: isOwnProfile,
                displayNameHint: displayNameHint,
              ),
              // The gap below the avatar lives here rather than around the
              // block, so the badge's tap box can hang up into it and still
              // take taps. A sibling, not a wrapper: a wrapper would drop taps
              // on the part hanging over the username.
              const SizedBox(height: _avatarToNameGap),
            ],
          ),
        ),
        Skeleton.keep(child: _ProfileBadgesBlock(userIdHex: userIdHex)),
        Padding(
          padding: inset,
          child: Column(
            children: [
              _ProfileHeaderReveal(
                child: about != null && about!.isNotEmpty
                    ? Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Skeleton.keep(
                          child: ProfileAboutText(about: about!),
                        ),
                      )
                    : null,
              ),
              Skeleton.keep(
                child: _ProfileSupportButton(links: monetizationLinks),
              ),
              _ProfileHeaderReveal(
                child: showWebsite
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Skeleton.keep(
                          child: ProfileWebsiteRow(url: website!),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
        _VerifiedAccountsBlock(isOwnProfile: isOwnProfile),
      ],
    );
  }
}

String? _ownProfileNamePlaceholder({
  required bool isOwnProfile,
  required String? displayNameHint,
  required String userIdHex,
}) {
  if (!isOwnProfile) return null;
  final hint = displayNameHint?.trim();
  if (hint != null && hint.isNotEmpty) return hint;
  return NostrKeyUtils.encodePubKey(userIdHex);
}

/// Horizontal inset applied to the name/bio identity block. Shared so the
/// badge row can break out of it and scroll edge-to-edge.
const double _profileIdentityHorizontalInset = 16;

/// Space between the bottom of the avatar and the display name's line.
const double _avatarToNameGap = 16;

class _ProfileHeaderNameRow extends ConsumerWidget {
  const _ProfileHeaderNameRow({
    required this.isVanished,
    required this.profile,
    required this.userIdHex,
    required this.isOwnProfile,
    required this.displayNameHint,
  });

  final bool isVanished;
  final UserProfile? profile;
  final String userIdHex;
  final bool isOwnProfile;
  final String? displayNameHint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textStyle = VineTheme.headlineSmallFont(
      color: context.vineColors.primaryText,
    );
    // A vanished account renders "Deleted account"; no identity chit belongs
    // beside it, even if cached eligibility or team membership still matches.
    final isOgViner =
        !isVanished &&
        ref.watch(
          ogVinerCacheServiceProvider.select(
            (service) => service.isOgViner(userIdHex),
          ),
        );
    final showCheckmark =
        !isVanished && shouldShowSpecialProfileCheckmark(userIdHex);
    final confirmedClaims = isVanished
        ? const <IdentityClaim>[]
        : _readConfirmedClaims(context, isOwnProfile: isOwnProfile);
    final showConfirmedCheckmark = confirmedClaims.isNotEmpty;
    // The beta chit yields to the checkmarks and the OG Viner chit, so a
    // name never carries too many badges. Team members can also be eligible
    // beta testers, so checkmark precedence is still required.
    final isOgBetaTester =
        !isVanished &&
        !isOgViner &&
        !showCheckmark &&
        !showConfirmedCheckmark &&
        (ref.watch(ogDivinerEligibilityProvider(userIdHex)).value ?? false);
    final name = isVanished
        // Deliberately not a UserName: that widget re-resolves the profile
        // through its own provider and falls back to a generated handle, which
        // is exactly what must not appear.
        ? Text(context.l10n.profileDeletedAccountName, style: textStyle)
        : profile != null
        ? UserName.fromUserProfile(
            profile!,
            style: textStyle,
            // A kind-0 with empty name and display_name still falls through to
            // the generated handle without this (#6423). Use the route hint,
            // then the full npub, as the non-generated steady state so the
            // header never renders a blank title.
            anonymousName: _ownProfileNamePlaceholder(
              isOwnProfile: isOwnProfile,
              displayNameHint: displayNameHint,
              userIdHex: userIdHex,
            ),
            neverGenerateName: isOwnProfile,
            showProfileBadges: false,
          )
        : UserName.fromPubKey(
            userIdHex,
            style: textStyle,
            anonymousName:
                _ownProfileNamePlaceholder(
                  isOwnProfile: isOwnProfile,
                  displayNameHint: displayNameHint,
                  userIdHex: userIdHex,
                ) ??
                displayNameHint,
            // Never show the signed-in user a generated handle in place of
            // their own name — that is the #6423 report verbatim.
            neverGenerateName: isOwnProfile,
            showProfileBadges: false,
          );

    if (!isOgViner &&
        !isOgBetaTester &&
        !showCheckmark &&
        !showConfirmedCheckmark) {
      return name;
    }

    final confirmationSignInOn = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.confirmationSignIn),
    );

    // Names are a single line. The badge's tap box is taller than that line,
    // so it hangs over the gap above and the username below rather than
    // pushing them away.
    final nameLineHeight =
        MediaQuery.textScalerOf(context).scale(textStyle.fontSize ?? 0) *
        (textStyle.height ?? 1);
    return _Overhang(
      by: math.max(0, (_nameBadgeTapTarget - nameLineHeight) / 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: name),
          if (showConfirmedCheckmark)
            _ProfileConfirmedCheckmarkButton(
              claims: confirmedClaims,
              isOwnProfile: isOwnProfile,
              showGetConfirmationCta: confirmationSignInOn,
            ),
          if (showCheckmark)
            const _ProfileHeaderBadgeExplanationButton(
              type: ProfileBadgeExplanationType.profileCheckmark,
            ),
          if (isOgViner)
            const _ProfileHeaderBadgeExplanationButton(
              type: ProfileBadgeExplanationType.ogViner,
            ),
          if (isOgBetaTester)
            const _ProfileHeaderBadgeExplanationButton(
              type: ProfileBadgeExplanationType.ogBetaTester,
            ),
        ],
      ),
    );
  }

  static List<IdentityClaim> _readConfirmedClaims(
    BuildContext context, {
    required bool isOwnProfile,
  }) {
    if (isOwnProfile) {
      try {
        return context.select<MyProfileBloc, List<IdentityClaim>>((bloc) {
          final state = bloc.state;
          if (state is MyProfileLoaded && state.isConfirmed) {
            return state.verifiedClaims;
          }
          if (state is MyProfileUpdated && state.isConfirmed) {
            return state.verifiedClaims;
          }
          if (state is MyProfileLoading && state.isConfirmed) {
            return state.verifiedClaims;
          }
          return const [];
        });
      } on ProviderNotFoundException {
        return const [];
      }
    }
    try {
      return context.select<OtherProfileBloc, List<IdentityClaim>>((bloc) {
        final state = bloc.state;
        if (state is OtherProfileLoaded && state.isConfirmed) {
          return state.verifiedClaims;
        }
        if (state is OtherProfileLoading && state.isConfirmed) {
          return state.verifiedClaims;
        }
        return const [];
      });
    } on ProviderNotFoundException {
      return const [];
    }
  }
}

/// Clickable Divine Confirmed checkmark beside a profile display name.
///
/// Opens [showConfirmedAccountsSheet] showing the verified external accounts
/// that back this profile's confirmation.
class _ProfileConfirmedCheckmarkButton extends StatelessWidget {
  const _ProfileConfirmedCheckmarkButton({
    required this.claims,
    required this.isOwnProfile,
    required this.showGetConfirmationCta,
  });

  final List<IdentityClaim> claims;
  final bool isOwnProfile;
  final bool showGetConfirmationCta;

  @override
  Widget build(BuildContext context) {
    final title = context.l10n.profileConfirmedBadgeLabel;
    return Semantics(
      label: title,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          onTap: () {
            // Resolve GoRouter eagerly before the root-navigator sheet opens so
            // tapping the CTA after this header unmounts never looks up a
            // deactivated ancestor (#7297).
            final router = showGetConfirmationCta
                ? GoRouter.maybeOf(context)
                : null;
            unawaited(
              showConfirmedAccountsSheet(
                context,
                claims: claims,
                isOwnProfile: isOwnProfile,
                showGetConfirmationCta:
                    showGetConfirmationCta && router != null,
                onGetConfirmation: router == null
                    ? null
                    : () => _runProfileDetached(
                        _awaitProfileResult(
                          router.push<Object?>(
                            const VerifyConfirmationRouteData().location,
                          ),
                        ),
                        'open confirmation purchase screen',
                      ),
              ),
            );
          },
          child: Tooltip(
            message: title,
            excludeFromSemantics: true,
            child: const SizedBox.square(
              dimension: _nameBadgeTapTarget,
              child: Center(
                child: ExcludeSemantics(
                  child: ConfirmedProfileCheckmark(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Side of the tap box around a badge beside the display name.
const double _nameBadgeTapTarget = 40;

/// Lays [child] out [by] pixels shorter at the top and at the bottom, while
/// it still paints and takes taps at full size, hanging over its neighbours.
///
/// Keeps a name badge's whole tap box without it pushing the username away
/// from the name. [Column]'s `spacing` cannot go negative, so this is how.
class _Overhang extends SingleChildRenderObjectWidget {
  const _Overhang({required this.by, required super.child});

  final double by;

  @override
  _RenderOverhang createRenderObject(BuildContext context) =>
      _RenderOverhang(by);

  @override
  void updateRenderObject(BuildContext context, _RenderOverhang renderObject) {
    renderObject.by = by;
  }
}

class _RenderOverhang extends RenderProxyBox {
  _RenderOverhang(this._by);

  double _by;

  double get by => _by;

  set by(double value) {
    if (value == _by) return;
    _by = value;
    markNeedsLayout();
  }

  Offset get _childOffset => Offset(0, -_by);

  double _shortened(double height) => math.max(0, height - _by * 2);

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(
      Size(child.size.width, _shortened(child.size.height)),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final childSize = child?.getDryLayout(constraints) ?? Size.zero;
    return constraints.constrain(
      Size(childSize.width, _shortened(childSize.height)),
    );
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _shortened(super.computeMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _shortened(super.computeMaxIntrinsicHeight(width));

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child != null) context.paintChild(child, offset + _childOffset);
  }

  // The child hangs past this box at both ends, and must take taps there.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      hitTestChildren(result, position: position);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintOffset(
      offset: _childOffset,
      position: position,
      hitTest: (result, transformed) =>
          child.hitTest(result, position: transformed),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.translateByDouble(_childOffset.dx, _childOffset.dy, 0, 1);
  }
}

/// Diameter of a header badge, sized for the headline display name beside it,
/// where the inline badges elsewhere sit beside much smaller name rows.
const double _profileHeaderBadgeDiameter = 22;

/// Padding between the checkmark glyph and the edge of its filled circle.
const double _checkmarkRing = 4;

/// A profile badge in the header name row, tappable for its explainer.
///
/// Renders the same badge the feed and inline name rows show, so a checkmark
/// reads identically wherever it appears. The header is the one place with
/// room for a real touch target, so only here it opens the explainer.
class _ProfileHeaderBadgeExplanationButton extends StatelessWidget {
  const _ProfileHeaderBadgeExplanationButton({required this.type});

  final ProfileBadgeExplanationType type;

  @override
  Widget build(BuildContext context) {
    final title = type.title(context.l10n);
    return Semantics(
      label: title,
      value: type.body(context.l10n),
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          onTap: () => showProfileBadgeExplanationSheet(context, type),
          child: Tooltip(
            message: title,
            // Same text as the label; announcing it twice adds nothing.
            excludeFromSemantics: true,
            child: SizedBox.square(
              // The box around the badge, not the badge itself, carries the
              // touch target.
              dimension: _nameBadgeTapTarget,
              child: Center(child: ExcludeSemantics(child: type.badge)),
            ),
          ),
        ),
      ),
    );
  }
}

extension on ProfileBadgeExplanationType {
  String title(AppLocalizations l10n) {
    return switch (this) {
      ProfileBadgeExplanationType.ogViner => l10n.ogVinerBadgeLabel,
      ProfileBadgeExplanationType.ogBetaTester => l10n.ogBetaTesterBadgeLabel,
      ProfileBadgeExplanationType.profileCheckmark =>
        l10n.profileBadgeCheckmarkTitle,
    };
  }

  String body(AppLocalizations l10n) {
    return switch (this) {
      ProfileBadgeExplanationType.ogViner => l10n.profileBadgeOgVinerBody,
      ProfileBadgeExplanationType.ogBetaTester =>
        l10n.profileBadgeOgBetaTesterBody,
      ProfileBadgeExplanationType.profileCheckmark =>
        l10n.profileBadgeCheckmarkBody,
    };
  }

  Widget get badge {
    return switch (this) {
      ProfileBadgeExplanationType.ogViner => const OgVinerBadge(
        size: _profileHeaderBadgeDiameter,
        leadingGap: 0,
      ),
      ProfileBadgeExplanationType.ogBetaTester => const OgBetaBadge(
        size: _profileHeaderBadgeDiameter,
        leadingGap: 0,
      ),
      // The checkmark sizes from the inside out: glyph plus ring padding.
      ProfileBadgeExplanationType.profileCheckmark =>
        const SpecialProfileCheckmark(
          iconSize: _profileHeaderBadgeDiameter - _checkmarkRing * 2,
          padding: _checkmarkRing,
          leadingGap: 0,
        ),
    };
  }
}

/// Grows a late-arriving header block into place instead of snapping it in.
///
/// The profile, its verified claims, and its badges all resolve after the
/// header has painted, each on its own timing. Revealing them over a short
/// window keeps everything below — bio, stats row, action buttons, grid —
/// sliding down smoothly rather than jumping.
///
/// A null [child] is the empty state. The wrapper stays mounted at zero
/// height so the arrival it is waiting for has a size to animate from;
/// dropping it from the tree instead would mount the content at full size.
class _ProfileHeaderReveal extends StatelessWidget {
  const _ProfileHeaderReveal({this.child});

  static const _duration = Duration(milliseconds: 220);

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    // The empty state spans the full width so only the height animates.
    final content = child ?? const SizedBox(width: double.infinity);
    // Drop the animators entirely under reduce motion rather than passing
    // them Duration.zero: a zero-duration AnimatedSize completes its
    // controller synchronously inside performLayout, which re-dirties the
    // render object mid-layout and trips a framework assertion.
    if (MediaQuery.disableAnimationsOf(context)) return content;

    return AnimatedSize(
      duration: _duration,
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(duration: _duration, child: content),
    );
  }
}

class _ProfileBadgesBlock extends ConsumerWidget {
  const _ProfileBadgesBlock({required this.userIdHex});

  final String userIdHex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A refresh keeps the badges it already had; a first load and an outright
    // error read as "no badges". Most profiles have none, so reserving a
    // placeholder row would trade one jump for a worse one.
    final items =
        ref.watch(profileAcceptedBadgesProvider(userIdHex)).value ??
        const <ProfileBadgeViewData>[];
    // Otherwise the badges float over the banner instead.
    final showsRow = items.isNotEmpty && _showsStaticProfileBadgeRow(context);
    return _ProfileHeaderReveal(
      child: showsRow ? _ProfileBadgesRow(items: items) : null,
    );
  }
}

class _ProfileBadgesRow extends StatelessWidget {
  const _ProfileBadgesRow({required this.items});

  final List<ProfileBadgeViewData> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The block spans the full width (its siblings carry the horizontal
          // inset instead), so the row scrolls edge-to-edge. A resting lead
          // keeps chips aligned with the text above while letting them peek
          // past the screen edge once they overflow.
          const inset = _profileIdentityHorizontalInset;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: inset),
            // Centered when the badges fit; scrollable once they overflow.
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: constraints.maxWidth - inset * 2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  for (final item in items) ProfileBadgeChip(badge: item),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VerifiedAccountsBlock extends StatelessWidget {
  const _VerifiedAccountsBlock({required this.isOwnProfile});

  final bool isOwnProfile;

  @override
  Widget build(BuildContext context) {
    final claims = isOwnProfile
        ? _readMyClaims(context)
        : _readOtherClaims(context);
    return _ProfileHeaderReveal(
      child: claims.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 12),
              child: VerifiedAccountsRow(
                claims: claims,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                center: true,
              ),
            ),
    );
  }

  static List<IdentityClaim> _readMyClaims(BuildContext context) {
    try {
      return context.select<MyProfileBloc, List<IdentityClaim>>((bloc) {
        final state = bloc.state;
        if (state is MyProfileLoaded) return state.verifiedClaims;
        if (state is MyProfileUpdated) return state.verifiedClaims;
        if (state is MyProfileLoading) return state.verifiedClaims;
        return const [];
      });
    } on ProviderNotFoundException {
      return const [];
    }
  }

  static List<IdentityClaim> _readOtherClaims(BuildContext context) {
    try {
      return context.select<OtherProfileBloc, List<IdentityClaim>>((bloc) {
        final state = bloc.state;
        if (state is OtherProfileLoaded) return state.verifiedClaims;
        if (state is OtherProfileLoading) return state.verifiedClaims;
        return const [];
      });
    } on ProviderNotFoundException {
      return const [];
    }
  }
}
