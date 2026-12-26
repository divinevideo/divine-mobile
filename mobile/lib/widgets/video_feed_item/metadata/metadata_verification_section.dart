// ABOUTME: Verification section for the metadata expanded sheet.
// ABOUTME: Shows which ProofMode/C2PA checks the backend confirmed.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_verification_info_sheet.dart';

/// Shows component results only after the backend verifies the proof.
class MetadataVerificationSection extends StatelessWidget {
  const MetadataVerificationSection({required this.video, super.key});

  final VideoEvent video;

  @override
  Widget build(BuildContext context) {
    if (!video.hasAcceptedProof) return const SizedBox.shrink();

    final summary = video.proofSummary;
    final l10n = context.l10n;
    return Semantics(
      identifier: SemanticIds.verificationSection,
      child: MetadataSection(
        label: l10n.metadataVerificationLabel,
        info: (
          onPressed: () => MetadataVerificationInfoSheet.show(context),
          label: l10n.metadataVerificationInfoTooltip,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            _VerificationCheckItem(
              label: l10n.metadataDeviceAttestation,
              passed: summary?.deviceAttestationValid == true,
            ),
            _VerificationCheckItem(
              label: l10n.metadataPgpSignature,
              passed: summary?.pgpSignatureValid == true,
            ),
            _VerificationCheckItem(
              label: l10n.metadataC2paCredentials,
              passed: summary?.c2paManifestValid == true,
            ),
            _VerificationCheckItem(
              label: l10n.metadataProofManifest,
              passed: summary?.proofmodeParseOk == true,
            ),
          ],
        ),
      ),
    );
  }
}

/// A single check item showing pass/fail status.
///
/// Label sits on the left and the status icon on the right with a
/// `space-between` row layout, matching Figma node `15675:27860`.
/// A green check marks a passed signal; a muted X marks an unconfirmed one.
/// A screen reader hears the row as one label that says which it is.
class _VerificationCheckItem extends StatelessWidget {
  const _VerificationCheckItem({required this.label, required this.passed});

  final String label;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      container: true,
      label: passed
          ? l10n.metadataVerificationCheckPassedSemanticsLabel(label)
          : l10n.metadataVerificationCheckUnconfirmedSemanticsLabel(label),
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: VineTheme.bodyMediumFont(
                color: passed
                    ? context.vineColors.primaryText
                    : context.vineColors.onSurfaceMuted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          DivineIcon(
            icon: passed ? DivineIconName.check : DivineIconName.x,
            color: passed
                ? VineTheme.success
                : context.vineColors.onSurfaceMuted,
          ),
        ],
      ),
    );
  }
}
