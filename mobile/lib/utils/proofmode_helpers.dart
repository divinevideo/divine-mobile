// ABOUTME: ProofMode helper utilities for converting video event data to verification levels
// ABOUTME: Maps raw Nostr event tags to UI-friendly verification badge levels

import 'package:models/models.dart';

/// Verification tier for "Human Made" badge display.
///
/// Tiers reflect the strength of evidence that a video is authentic:
/// - [platinum]: Device proof + AI scan confirms human
/// - [gold]: Device attestation + ProofMode + C2PA (hardware proof)
/// - [silver]: Web crypto proof, or AI scan confirms likely human
/// - [bronze]: Basic proof data present
/// - [unverified]: No proof data available
enum VerificationLevel {
  platinum,
  verifiedMobile,
  verifiedWeb,
  basicProof,
  unverified,
}

/// Extension to get verification level from VideoEvent
extension ProofModeHelpers on VideoEvent {
  /// Get the appropriate verification level for badge display
  VerificationLevel getVerificationLevel() {
    if (isVerifiedMobile) {
      return VerificationLevel.verifiedMobile;
    } else if (isVerifiedWeb) {
      return VerificationLevel.verifiedWeb;
    } else if (hasBasicProof) {
      return VerificationLevel.basicProof;
    } else {
      return VerificationLevel.unverified;
    }
  }

  /// Should show ProofMode badge.
  ///
  /// The badge follows the backend's verdict on the proof
  /// ([VideoEvent.hasAcceptedProof]).
  ///
  /// Archived Vines ([VideoEvent.countsAsArchiveVine]) never show it. A
  /// self-applied `platform=vine` tag counts only while funnelcake cannot
  /// check its archive or must not be asked.
  bool get shouldShowProofModeBadge {
    return hasAcceptedProof && !countsAsArchiveVine;
  }

  /// Whether the backend verified this video's proof, at the mobile or the
  /// web level.
  ///
  /// The `verification` tag does not count on its own: its publisher wrote
  /// it, and [VideoEvent.isVerifiedMobile] and [VideoEvent.isVerifiedWeb]
  /// take their word. Use this where the app says "Verified" in its own
  /// voice.
  bool get hasVerifiedProof =>
      hasVerifiedMobileProof || _verifiedProofLevel == 'verified_web';

  /// Whether the backend verified this video's proof at the mobile level:
  /// recorded with the app's camera and attested by the device.
  bool get hasVerifiedMobileProof => _verifiedProofLevel == 'verified_mobile';

  /// The level of the proof the backend verified, or null when it has not
  /// verified one, whatever the video's own tags say.
  String? get _verifiedProofLevel {
    final summary = proofSummary;
    return summary != null && summary.isVerified ? summary.level : null;
  }
}
