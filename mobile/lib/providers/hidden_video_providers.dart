// ABOUTME: Why a video is hidden from the viewer, and whether a block hides it.
// ABOUTME: Lets a screen explain a hidden video without reading filter services.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/services/nsfw_content_filter.dart';
import 'package:openvine/services/video_block_policy.dart';

/// Which preference or rule hid a video.
enum HiddenVideoReason {
  divineHostedOnly,
  verifiedOnly,
  otherContentFilter,

  /// The viewer's own choice about adult content, where the storefront keeps
  /// that setting on the website.
  adultPreferenceOnWebsite,

  /// The age gate, for a viewer who has not confirmed they are an adult.
  ageVerificationRequired,

  /// The age gate, for a protected minor.
  protectedMinor,

  /// A category Divine always filters.
  alwaysFiltered;

  /// Whether the viewer chose the filter and may override it for one video.
  bool get allowsOverride => switch (this) {
    divineHostedOnly || verifiedOnly || otherContentFilter => true,
    adultPreferenceOnWebsite ||
    ageVerificationRequired ||
    protectedMinor ||
    alwaysFiltered => false,
  };
}

/// Resolves why a hidden video is hidden, the way the feeds decide it. The age
/// gate and the categories Divine always filters come first, so a video that
/// the viewer's own choice also hides is never offered as a per-video
/// override.
///
/// Answers from the viewer's settings and age verification at each call.
final hiddenVideoReasonProvider =
    Provider<HiddenVideoReason Function(VideoEvent)>((ref) {
      final labelReason = createContentFilterHideReason(
        ref.watch(contentFilterServiceProvider),
        moderationLabelService: ref.watch(moderationLabelServiceProvider),
        viewerPubkey: () =>
            ref.mounted ? ref.read(nostrSessionProvider).signedInPubkey : null,
      );
      final videoEventService = ref.watch(videoEventServiceProvider);
      final provenanceFilter = ref.watch(videoProvenanceFilterServiceProvider);
      return (video) {
        switch (labelReason(video)) {
          case ContentFilterHideReason.alwaysFiltered:
            return HiddenVideoReason.alwaysFiltered;
          case ContentFilterHideReason.protectedMinor:
            return HiddenVideoReason.protectedMinor;
          case ContentFilterHideReason.ageVerificationRequired:
            return HiddenVideoReason.ageVerificationRequired;
          case ContentFilterHideReason.adultPreferenceOnWebsite:
            return HiddenVideoReason.adultPreferenceOnWebsite;
          case ContentFilterHideReason.viewerPreference:
          case ContentFilterHideReason.none:
            break;
        }
        if (videoEventService.isHiddenByHostingPreference(video)) {
          return HiddenVideoReason.divineHostedOnly;
        }
        if (!video.hasProofMode &&
            !video.countsAsArchiveVine &&
            provenanceFilter.showVerifiedOnly) {
          return HiddenVideoReason.verifiedOnly;
        }
        return HiddenVideoReason.otherContentFilter;
      };
    });

/// Whether a block or mute hides a video, leaving out the viewer's other
/// filters: the one check that still applies to a video they chose to see
/// past those.
final blockedVideoFilterProvider = Provider<bool Function(VideoEvent)>((ref) {
  final blocklist = ref.watch(contentBlocklistRepositoryProvider);
  return (video) => VideoBlockPolicy.isHiddenByBlocklist(video, blocklist);
});
