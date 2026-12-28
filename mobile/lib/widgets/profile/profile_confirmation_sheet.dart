// ABOUTME: Bottom sheet opened from the clickable Confirmed checkmark on a
// ABOUTME: profile header, listing each verified external account and stating
// ABOUTME: that Divine Confirmation confirms account control, not legal identity.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/verify/verify_platform_labels.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/profile/verified_account_chip.dart';
import 'package:openvine/widgets/profile/verified_account_platform_icon.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:verifier_client/verifier_client.dart';

Future<bool> _defaultLauncher(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// Opens the confirmation detail sheet for a Confirmed profile's verified
/// external [claims].
///
/// Uses [showVideoPausingVineBottomSheet] so background playback pauses while
/// the sheet is open. Override [launcher] in widget tests.
Future<void> showProfileConfirmationSheet(
  BuildContext context, {
  required List<IdentityClaim> claims,
  bool isOwnProfile = false,
  VoidCallback? onGetConfirmation,
  ChipUrlLauncher launcher = _defaultLauncher,
}) {
  return context.showVideoPausingVineBottomSheet<void>(
    contentTitle: context.l10n.profileConfirmedBadgeTitle,
    children: [
      ProfileConfirmationSheetContent(
        claims: claims,
        launcher: launcher,
        onGetConfirmation: isOwnProfile ? null : onGetConfirmation,
      ),
    ],
  );
}

/// Content of the confirmation detail sheet showing how a profile is confirmed.
class ProfileConfirmationSheetContent extends StatefulWidget {
  /// Creates [ProfileConfirmationSheetContent] for [claims].
  const ProfileConfirmationSheetContent({
    required this.claims,
    this.onGetConfirmation,
    this.launcher = _defaultLauncher,
    super.key,
  });

  /// Verifier-confirmed external account claims backing this profile's
  /// Confirmed checkmark.
  final List<IdentityClaim> claims;

  /// External URL launcher, injectable for tests.
  final ChipUrlLauncher launcher;

  /// Opens the purchase screen when sign-in linking is available.
  final VoidCallback? onGetConfirmation;

  @override
  State<ProfileConfirmationSheetContent> createState() =>
      _ProfileConfirmationSheetContentState();
}

class _ProfileConfirmationSheetContentState
    extends State<ProfileConfirmationSheetContent> {
  bool _launchFailed = false;

  Future<void> _openProfileUrl(Uri uri) async {
    if (_launchFailed) {
      setState(() => _launchFailed = false);
    }
    var launched = false;
    try {
      launched = await widget.launcher(uri);
    } on Object {
      launched = false;
    }
    if (!launched && mounted) {
      setState(() => _launchFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              DivineIcon(
                icon: DivineIconName.sealCheckFill,
                color: colors.accentPositive,
              ),
              Expanded(
                child: Text(
                  l10n.profileConfirmedSheetSubtitle,
                  style: VineTheme.bodyMediumFont(
                    color: colors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final claim in widget.claims)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _ConfirmedAccountTile(
                claim: claim,
                onOpenUrl: _openProfileUrl,
              ),
            ),
          if (_launchFailed) ...[
            const SizedBox(height: 4),
            Semantics(
              liveRegion: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: DivineIcon(
                          icon: DivineIconName.info,
                          size: 16,
                          color: colors.onErrorContainer,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          l10n.profileCouldNotOpenWebsite,
                          style: VineTheme.bodySmallFont(
                            color: colors.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: DivineIcon(
                      icon: DivineIconName.info,
                      size: 16,
                      color: colors.mutedText,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      l10n.profileConfirmedAccountControlDisclaimer,
                      style: VineTheme.bodySmallFont(
                        color: colors.mutedText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (widget.onGetConfirmation case final onGetConfirmation?) ...[
            DivineButton(
              label: l10n.verifyGetConfirmation,
              expanded: true,
              onPressed: () {
                Navigator.of(context).pop();
                onGetConfirmation();
              },
            ),
            const SizedBox(height: 8),
          ],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: DivineButton(
              label: l10n.commonClose,
              onPressed: () => Navigator.of(context).pop(),
              type: DivineButtonType.secondary,
              size: DivineButtonSize.small,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmedAccountTile extends StatelessWidget {
  const _ConfirmedAccountTile({
    required this.claim,
    required this.onOpenUrl,
  });

  final IdentityClaim claim;
  final Future<void> Function(Uri uri) onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final platformName = verifyPlatformLabel(claim.platform);
    final uri = platformProfileUrl(claim.platform, claim.identity);

    final rowContent = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          spacing: 12,
          children: [
            DivineIcon(
              icon: verifiedAccountPlatformIcon(claim.platform),
              size: 20,
              color: colors.primaryText,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  Text(
                    platformName,
                    style: VineTheme.labelMediumFont(
                      color: colors.mutedText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    claim.identity,
                    style: VineTheme.bodyMediumFont(
                      color: colors.primaryText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (uri != null)
              DivineIcon(
                icon: DivineIconName.arrowUpRight,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );

    final labeledContent = ExcludeSemantics(child: rowContent);

    return Semantics(
      button: uri != null,
      label: uri != null
          ? l10n.profileConfirmedAccountOpenSemanticLabel(
              platformName,
              claim.identity,
            )
          : l10n.verifiedAccountChipSemanticLabel(
              platformName,
              claim.identity,
            ),
      child: Material(
        color: colors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: colors.isLight ? colors.outlineMuted : VineTheme.neutral10,
          ),
        ),
        child: uri == null
            ? labeledContent
            : InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => unawaited(onOpenUrl(uri)),
                child: labeledContent,
              ),
      ),
    );
  }
}
