// ABOUTME: The app's video visibility policy with every setting off.
// ABOUTME: A test passes only the services whose rule it is about.

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/app_video_visibility_policy.dart';
import 'package:openvine/services/broken_video_tracker.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/proof_verdict_gate.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:videos_repository/videos_repository.dart';

/// Builds the policy the app gives both feed paths, from the services passed
/// here. A service left out hides nothing.
VideoVisibilityPolicy testVideoVisibilityPolicy({
  ContentBlocklistRepository? blocklistRepository,
  ContentFilterService? contentFilterService,
  ModerationLabelService? moderationLabelService,
  DivineHostFilterService? divineHostFilterService,
  VideoProvenanceFilterService? provenanceFilterService,
  FeedAspectRatioPreferenceService? feedAspectRatioPreferenceService,
  BrokenVideoTracker? Function()? brokenVideoTracker,
  String? Function()? viewerPubkey,
  ProofVerdictGate? proofVerdicts,
}) => createVideoVisibilityPolicy(
  blocklistRepository: blocklistRepository ?? _NobodyBlocked(),
  contentFilterService: contentFilterService ?? _EveryLabelShown(),
  moderationLabelService: moderationLabelService ?? _NoTrustedLabels(),
  divineHostFilterService: divineHostFilterService ?? _AnyHost(),
  provenanceFilterService: provenanceFilterService ?? _AnySource(),
  feedAspectRatioPreferenceService:
      feedAspectRatioPreferenceService ?? _AnyShape(),
  brokenVideoTracker: brokenVideoTracker ?? () => null,
  viewerPubkey: viewerPubkey ?? () => null,
  proofVerdicts: proofVerdicts,
);

class _NobodyBlocked extends Fake implements ContentBlocklistRepository {
  @override
  bool shouldFilterFromFeeds(String pubkey) => false;

  @override
  bool isBlocked(String pubkey) => false;

  @override
  bool isMutedByUs(String pubkey) => false;
}

class _EveryLabelShown extends Fake implements ContentFilterService {
  @override
  ContentFilterPreference getPreference(ContentLabel label) =>
      ContentFilterPreference.show;

  @override
  ContentFilterPreference getCreatorSelfLabelPreference(
    ContentLabel label, {
    required bool isOwner,
  }) => ContentFilterPreference.show;
}

class _NoTrustedLabels extends Fake implements ModerationLabelService {
  @override
  List<ModerationLabel> getContentWarnings(String eventId) => const [];

  @override
  List<ModerationLabel> getContentWarningsByAddressableId(
    String addressableId,
  ) => const [];

  @override
  List<ModerationLabel> getContentWarningsByHash(String sha256) => const [];

  @override
  List<ModerationLabel> getLabelsForPubkey(String pubkey) => const [];
}

class _AnyHost extends Fake implements DivineHostFilterService {
  @override
  bool get showDivineHostedOnly => false;
}

class _AnySource extends Fake implements VideoProvenanceFilterService {
  @override
  bool get showVerifiedOnly => false;
}

class _AnyShape extends Fake implements FeedAspectRatioPreferenceService {
  @override
  bool shouldHideVideo(VideoEvent video) => false;
}
