// ABOUTME: Builds the video visibility policy from the viewer's block list,
// ABOUTME: settings and content labels, for relay and REST videos alike.

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:openvine/services/broken_video_tracker.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/effective_content_labels.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/nsfw_content_filter.dart';
import 'package:openvine/services/proof_verdict_gate.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:openvine/services/video_source_visibility_policy.dart';
import 'package:videos_repository/videos_repository.dart';

/// Creates the app's [VideoVisibilityPolicy].
///
/// Every service is read when the policy judges a video, so a changed setting
/// applies to the next one. [brokenVideoTracker] answers null until the marks
/// have loaded, and [viewerPubkey] while signed out. A relay copy is judged by
/// the verdict [proofVerdicts] learned for another copy; the policy asks for
/// none, as it also judges videos outside the public feeds.
VideoVisibilityPolicy createVideoVisibilityPolicy({
  required ContentBlocklistRepository blocklistRepository,
  required ContentFilterService contentFilterService,
  required ModerationLabelService moderationLabelService,
  required DivineHostFilterService divineHostFilterService,
  required VideoProvenanceFilterService provenanceFilterService,
  required FeedAspectRatioPreferenceService feedAspectRatioPreferenceService,
  required BrokenVideoTracker? Function() brokenVideoTracker,
  required String? Function() viewerPubkey,
  ProofVerdictGate? proofVerdicts,
}) {
  final decideLabels = createContentFilterDecision(
    contentFilterService,
    moderationLabelService: moderationLabelService,
    viewerPubkey: viewerPubkey,
  );
  // A malformed list that names the viewer must not hide their videos (#2192).
  bool isViewer(String pubkey) => contentOwnerMatches(pubkey, viewerPubkey());

  return VideoVisibilityPolicy(
    isAuthorBlocked: (pubkey) =>
        blocklistRepository.shouldFilterFromFeeds(pubkey) && !isViewer(pubkey),
    // Someone else made the video, so only the viewer's own block or mute of
    // the account that reposted it hides it, not a block by that account.
    isReposterBlocked: (pubkey) =>
        (blocklistRepository.isBlocked(pubkey) ||
            blocklistRepository.isMutedByUs(pubkey)) &&
        !isViewer(pubkey),
    canUnblock: blocklistRepository.canUnblock,
    isUnavailable: (videoId) =>
        brokenVideoTracker()?.isVideoBroken(videoId) ?? false,
    isSourceHidden: (video) =>
        VideoSourceVisibilityPolicy.isHiddenBySourcePreferences(
          proofVerdicts?.withKnownVerdict(video) ?? video,
          divineHostedOnly: divineHostFilterService.showDivineHostedOnly,
          verifiedOnly: provenanceFilterService.showVerifiedOnly,
          viewerPubkey: viewerPubkey(),
        ),
    hiddenSourceReason: (video) =>
        VideoSourceVisibilityPolicy.isHiddenByHostingPreference(
          video,
          divineHostedOnly: divineHostFilterService.showDivineHostedOnly,
          viewerPubkey: viewerPubkey(),
        )
        ? FeedHiddenReason.hosting
        : FeedHiddenReason.camera,
    resolveLabels: (video) {
      final decision = decideLabels(video);
      return (
        hide: decision.preference == ContentFilterPreference.hide,
        warnLabels: decision.warnLabels,
      );
    },
    isShapeHidden: feedAspectRatioPreferenceService.shouldHideVideo,
    isRepostHiddenByLabels: createRepostLabelFilter(
      contentFilterService,
      viewerPubkey: viewerPubkey,
    ),
  );
}
