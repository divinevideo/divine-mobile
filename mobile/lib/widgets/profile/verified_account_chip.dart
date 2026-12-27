// ABOUTME: VerifiedAccountChip — single chip for one verified linked account.
// ABOUTME: Uses the platform's own icon and handle; public profiles open on tap.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/verify/verify_platform_labels.dart';
import 'package:openvine/widgets/profile/verified_account_platform_icon.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:verifier_client/verifier_client.dart';

/// Pluggable URL launcher for tests.
typedef ChipUrlLauncher = Future<bool> Function(Uri uri);

Future<bool> _defaultLauncher(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// Chip rendering a single verified [IdentityClaim] under Linked accounts.
///
/// Shows the platform's own icon and the account handle without a Confirmed
/// checkmark — the clickable Confirmed checkmark on the profile header owns
/// paid Divine Confirmation status. Tapping opens the public profile via
/// [launchUrl] (override [launcher] in tests); platforms without a public
/// profile URL stay informational.
class VerifiedAccountChip extends StatelessWidget {
  /// Creates a chip for [claim]. [launcher] defaults to the system browser.
  const VerifiedAccountChip({
    required this.claim,
    super.key,
    this.launcher = _defaultLauncher,
  });

  /// The verified claim this chip represents.
  final IdentityClaim claim;

  /// URL launcher hook for tests.
  final ChipUrlLauncher launcher;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final uri = platformProfileUrl(claim.platform, claim.identity);
    final platformLogo = verifiedAccountPlatformLogo(claim.platform);
    final platformName = verifyPlatformLabel(claim.platform);
    // When the platform has its own recognizable icon, show the handle alone
    // to match web; fall back to platform/identity for unknown future platforms
    // that share the generic globe icon.
    final displayText = platformLogo != null
        ? claim.identity
        : '${claim.platform}/${claim.identity}';
    final iconColor = uri == null ? colors.mutedText : colors.secondaryText;

    final content = ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            DivineIcon(
              icon: verifiedAccountPlatformIcon(claim.platform),
              size: 14,
              color: iconColor,
            ),
            Text(
              displayText,
              style: VineTheme.labelMediumFont(
                color: uri == null ? colors.mutedText : colors.primaryText,
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: uri != null,
      label: l10n.verifiedAccountChipSemanticLabel(
        platformName,
        claim.identity,
      ),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colors.isLight ? colors.outlineMuted : VineTheme.neutral10,
          ),
        ),
        child: uri == null
            ? content
            : InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => unawaited(_openProfileUrl(context, uri)),
                child: content,
              ),
      ),
    );
  }

  Future<void> _openProfileUrl(BuildContext context, Uri uri) async {
    var launched = false;
    try {
      launched = await launcher(uri);
    } on Object {
      launched = false;
    }
    if (!launched && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.profileCouldNotOpenWebsite,
        ),
      );
    }
  }
}
