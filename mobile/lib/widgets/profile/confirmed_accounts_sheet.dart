// ABOUTME: Clickable Divine Confirmation checkmark beside a profile display name
// ABOUTME: and the detail sheet showing how the profile is confirmed.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/verify/verify_platform_labels.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/profile/verified_account_chip.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:verifier_client/verifier_client.dart' show platformProfileUrl;

Future<bool> _defaultUrlLauncher(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// The Divine Green seal-check badge rendered beside a confirmed profile's
/// display name. Visually distinct from the blue team checkmark and the avatar
/// Supporter halo.
class ConfirmedProfileCheckmark extends StatelessWidget {
  /// Creates a [ConfirmedProfileCheckmark].
  const ConfirmedProfileCheckmark({
    super.key,
    this.size = 22,
  });

  /// Icon diameter.
  final double size;

  @override
  Widget build(BuildContext context) {
    return DivineIcon(
      icon: DivineIconName.sealCheckFill,
      color: VineTheme.vineGreen,
      size: size,
    );
  }
}

/// Opens the confirmation sheet listing the verified external accounts backing
/// a profile's Divine Confirmed checkmark.
Future<void> showConfirmedAccountsSheet(
  BuildContext context, {
  required List<IdentityClaim> claims,
  required bool isOwnProfile,
  bool showGetConfirmationCta = false,
  VoidCallback? onGetConfirmation,
  ChipUrlLauncher launcher = _defaultUrlLauncher,
}) {
  return context.showVideoPausingVineBottomSheet<void>(
    initialChildSize: claims.length <= 2 ? 0.45 : 0.6,
    contentTitle: context.l10n.profileConfirmedSheetTitle,
    children: [
      _ConfirmedAccountsSheetContent(
        claims: claims,
        isOwnProfile: isOwnProfile,
        showGetConfirmationCta: showGetConfirmationCta,
        onGetConfirmation: onGetConfirmation,
        launcher: launcher,
      ),
    ],
  );
}

class _ConfirmedAccountsSheetContent extends StatelessWidget {
  const _ConfirmedAccountsSheetContent({
    required this.claims,
    required this.isOwnProfile,
    required this.showGetConfirmationCta,
    required this.onGetConfirmation,
    required this.launcher,
  });

  final List<IdentityClaim> claims;
  final bool isOwnProfile;
  final bool showGetConfirmationCta;
  final VoidCallback? onGetConfirmation;
  final ChipUrlLauncher launcher;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              const ConfirmedProfileCheckmark(size: 24),
              Expanded(
                child: Text(
                  l10n.profileConfirmedSheetBody,
                  style: VineTheme.bodyMediumFont(color: colors.secondaryText),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final claim in claims)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _ConfirmedAccountRow(claim: claim, launcher: launcher),
            ),
          const SizedBox(height: 12),
          if (showGetConfirmationCta &&
              !isOwnProfile &&
              onGetConfirmation != null) ...[
            DivineButton(
              label: l10n.verifyGetConfirmation,
              expanded: true,
              onPressed: () {
                Navigator.of(context).pop();
                onGetConfirmation!();
              },
            ),
            const SizedBox(height: 8),
          ],
          Align(
            alignment: Alignment.centerRight,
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

class _ConfirmedAccountRow extends StatelessWidget {
  const _ConfirmedAccountRow({required this.claim, required this.launcher});

  final IdentityClaim claim;
  final ChipUrlLauncher launcher;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final uri = platformProfileUrl(claim.platform, claim.identity);
    final label = verifyPlatformLabel(claim.platform);

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          const DivineIcon(
            icon: DivineIconName.checkCircle,
            color: VineTheme.vineGreen,
            size: 20,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: VineTheme.labelMediumFont(color: colors.secondaryText),
                ),
                Text(
                  claim.identity,
                  style: VineTheme.bodyMediumFont(color: colors.primaryText),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (uri != null)
            DivineIcon(
              icon: DivineIconName.arrowUpRight,
              color: colors.mutedText,
              size: 18,
            ),
        ],
      ),
    );

    return Semantics(
      button: uri != null,
      label: context.l10n.verifiedAccountChipSemanticLabel(
        label,
        claim.identity,
      ),
      child: Material(
        color: colors.groupedCard,
        borderRadius: BorderRadius.circular(12),
        child: uri == null
            ? ExcludeSemantics(child: row)
            : InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => unawaited(_openProfile(uri)),
                child: ExcludeSemantics(child: row),
              ),
      ),
    );
  }

  Future<void> _openProfile(Uri uri) async {
    try {
      await launcher(uri);
    } on Object catch (e) {
      Log.warning(
        'Could not open confirmed account profile: ${e.runtimeType}',
        name: 'ConfirmedAccountsSheet',
      );
    }
  }
}
