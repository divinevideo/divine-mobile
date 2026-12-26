// ABOUTME: Provenance card at the foot of the panel beside the video: that a
// ABOUTME: person made it, and which component checks passed

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/proofmode_helpers.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_verification_info_sheet.dart';

/// The panel's version of the sheet's verification section.
///
/// Shows the verified proof and the component checks that passed. The
/// backend's verified level determines whether to mention the Divine camera.
/// Stays hidden until the backend verifies the proof.
class MetadataProvenanceCard extends StatelessWidget {
  const MetadataProvenanceCard({required this.video, super.key});

  final VideoEvent video;

  @override
  Widget build(BuildContext context) {
    if (!video.hasAcceptedProof) return const SizedBox.shrink();

    final summary = video.proofSummary;
    final l10n = context.l10n;
    final colors = context.vineColors;
    final isHumanMade = video.shouldShowProofModeBadge;
    final isVerified = video.hasVerifiedProof;
    return Semantics(
      identifier: SemanticIds.verificationSection,
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Row(
                spacing: 8,
                children: [
                  if (isHumanMade)
                    const DivineIcon(
                      icon: DivineIconName.sealCheckFill,
                      color: VineTheme.vineGreen,
                    ),
                  Expanded(
                    child: Text(
                      isHumanMade
                          ? l10n.metadataBadgeHumanMade
                          : l10n.metadataVerificationLabel,
                      style: VineTheme.titleSmallFont(color: colors.onSurface),
                    ),
                  ),
                  if (isVerified) const _VerifiedPill(),
                ],
              ),
              if (video.hasVerifiedMobileProof)
                Text(
                  l10n.desktopProvenanceRecordedInDivine,
                  style: VineTheme.bodySmallFont(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              Column(
                spacing: 8,
                children: [
                  _ProvenanceCheck(
                    label: l10n.metadataDeviceAttestation,
                    passed: summary?.deviceAttestationValid == true,
                  ),
                  _ProvenanceCheck(
                    label: l10n.metadataPgpSignature,
                    passed: summary?.pgpSignatureValid == true,
                  ),
                  _ProvenanceCheck(
                    label: l10n.metadataC2paCredentials,
                    passed: summary?.c2paManifestValid == true,
                  ),
                  _ProvenanceCheck(
                    label: l10n.metadataProofManifest,
                    passed: summary?.proofmodeParseOk == true,
                  ),
                ],
              ),
              const _HowWeVerifyLink(),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerifiedPill extends StatelessWidget {
  const _VerifiedPill();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: VineTheme.vineGreen,
      borderRadius: BorderRadius.circular(100),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Text(
        context.l10n.desktopProvenanceVerified,
        style: VineTheme.labelSmallFont(color: VineTheme.onPrimary),
      ),
    ),
  );
}

/// A green tick marks a passed check. A muted cross means unconfirmed.
/// A screen reader hears the row as one label that says which it is.
class _ProvenanceCheck extends StatelessWidget {
  const _ProvenanceCheck({required this.label, required this.passed});

  final String label;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final l10n = context.l10n;
    return Semantics(
      container: true,
      label: passed
          ? l10n.metadataVerificationCheckPassedSemanticsLabel(label)
          : l10n.metadataVerificationCheckUnconfirmedSemanticsLabel(label),
      excludeSemantics: true,
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Text(
              label,
              style: VineTheme.bodySmallFont(
                color: passed ? colors.onSurface : colors.onSurfaceMuted,
              ),
            ),
          ),
          DivineIcon(
            icon: passed ? DivineIconName.check : DivineIconName.x,
            size: 16,
            color: passed ? colors.accentPositive : colors.onSurfaceMuted,
          ),
        ],
      ),
    );
  }
}

/// Opens the explainer of the four checks.
class _HowWeVerifyLink extends StatelessWidget {
  const _HowWeVerifyLink();

  @override
  Widget build(BuildContext context) {
    final color = context.vineColors.accentPositive;
    return Semantics(
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => MetadataVerificationInfoSheet.show(context),
          child: Text(
            context.l10n.desktopProvenanceHowWeVerify,
            style: VineTheme.labelMediumFont(color: color).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: color,
            ),
          ),
        ),
      ),
    );
  }
}
