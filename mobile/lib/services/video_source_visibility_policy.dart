// ABOUTME: Shared predicate for the viewer's two video-source preferences.
// ABOUTME: Hosting and provenance are independent axes; neither implies the other.

import 'package:models/models.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/services/effective_content_labels.dart';

/// Decides whether the viewer's source preferences hide a video.
///
/// `createVideoVisibilityPolicy` asks it for every feed, and
/// `videoVisibilityProvider` to explain a hidden video, so the two cannot
/// disagree about the same video.
class VideoSourceVisibilityPolicy {
  const VideoSourceVisibilityPolicy._();

  /// Whether hosting preferences hide [video] from this viewer.
  ///
  /// Creators keep access to their own uploads regardless of media host.
  /// Ownership does not exempt them from provenance or moderation rules.
  static bool isHiddenByHostingPreference(
    VideoEvent video, {
    required bool divineHostedOnly,
    required String? viewerPubkey,
  }) =>
      divineHostedOnly &&
      !video.isFromDivineServer &&
      !(viewerPubkey != null &&
          viewerPubkey.isNotEmpty &&
          contentOwnerMatches(video.pubkey, viewerPubkey));

  /// Whether [video] is hidden by the viewer's source preferences.
  ///
  /// The two axes answer different questions and are deliberately not
  /// collapsed into one rule:
  ///
  /// * [divineHostedOnly] — hosting. Whether we serve the media and can
  ///   therefore moderate or take it down.
  /// * [verifiedOnly] — provenance. Whether the backend has verified the
  ///   media's capture chain (C2PA / ProofMode), by the same rule as the
  ///   Human-Made badge ([VideoEvent.hasAcceptedProof]). A video the backend
  ///   has not answered about is hidden too, even when it carries a chain.
  ///
  /// A creator can publish verified media on their own host, and unverified
  /// media can sit on ours, so satisfying one axis says nothing about the
  /// other.
  ///
  /// Archive Vines are exempt from [verifiedOnly]: they predate content
  /// credentials by a decade, and without the exemption the preference would
  /// hide ~97% of the catalogue. Funnelcake's verification decides which
  /// videos those are ([VideoEvent.countsAsArchiveVine]); a `platform=vine`
  /// tag stands in only while funnelcake cannot check its archive, and on a
  /// [VideoEvent.withArchiveClaim] copy.
  static bool isHiddenBySourcePreferences(
    VideoEvent video, {
    required bool divineHostedOnly,
    required bool verifiedOnly,
    required String? viewerPubkey,
  }) {
    if (isHiddenByHostingPreference(
      video,
      divineHostedOnly: divineHostedOnly,
      viewerPubkey: viewerPubkey,
    )) {
      return true;
    }
    if (verifiedOnly && !video.hasAcceptedProof && !video.countsAsArchiveVine) {
      return true;
    }
    return false;
  }
}
