// ABOUTME: Whether the viewer's settings or a block hide a video, and why.
// ABOUTME: Lets a screen explain a hidden video without reading filter services.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/models/video_visibility.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/services/nsfw_content_filter.dart';
import 'package:openvine/services/video_block_policy.dart';

/// Resolves what the viewer's settings say about a video, the way the feeds
/// decide it. The age gate and the categories Divine always filters come
/// first, so a video that the viewer's own choice also hides is never offered
/// as a per-video override. A content choice comes before the hosting and
/// camera-verified ones, so the viewer learns of it before showing the video.
///
/// Answers from the current settings, age verification and labels at each
/// call, and is replaced whenever one of them changes, so a watcher asks
/// again.
final Provider<VideoVisibility Function(VideoEvent)> videoVisibilityProvider =
    Provider.autoDispose((ref) {
      ref
        ..watch(contentFilterVersionProvider)
        ..watch(adultContentVerificationVersionProvider)
        ..watch(divineHostFilterVersionProvider)
        ..watch(videoProvenanceFilterVersionProvider);
      final labels = ref.watch(moderationLabelServiceProvider);
      final labelChanges = labels.labelChanges.listen(
        (_) => ref.invalidateSelf(),
      );
      ref.onDispose(labelChanges.cancel);
      final viewer = ref.watch(
        nostrSessionProvider.select((session) => session.signedInPubkey),
      );
      final decide = createContentFilterDecision(
        ref.watch(contentFilterServiceProvider),
        moderationLabelService: labels,
        viewerPubkey: () => viewer,
      );
      final videoEventService = ref.watch(videoEventServiceProvider);
      final provenanceFilter = ref.watch(videoProvenanceFilterServiceProvider);

      Set<HiddenVideoReason> hiddenSources(VideoEvent video) => {
        if (videoEventService.isHiddenByHostingPreference(video))
          HiddenVideoReason.divineHostedOnly,
        if (!video.hasAcceptedProof &&
            !video.countsAsArchiveVine &&
            provenanceFilter.showVerifiedOnly)
          HiddenVideoReason.verifiedOnly,
      };

      return (video) {
        final decision = decide(video);
        final sources = hiddenSources(video);
        return VideoVisibility(
          hiddenReason: switch (decision.hideReason) {
            ContentFilterHideReason.alwaysFiltered =>
              HiddenVideoReason.alwaysFiltered,
            ContentFilterHideReason.protectedMinor =>
              HiddenVideoReason.protectedMinor,
            ContentFilterHideReason.ageVerificationRequired =>
              HiddenVideoReason.ageVerificationRequired,
            ContentFilterHideReason.adultPreferenceOnWebsite =>
              HiddenVideoReason.adultPreferenceOnWebsite,
            ContentFilterHideReason.viewerPreference =>
              HiddenVideoReason.otherContentFilter,
            ContentFilterHideReason.none => sources.firstOrNull,
          },
          hiddenLabels: decision.hiddenLabels,
          hiddenSources: sources,
          warnLabels: decision.warnLabels,
        );
      };
    });

/// Whether a block or mute hides a video, leaving out the viewer's other
/// filters: the one check that still applies to a video they chose to see
/// past those.
final blockedVideoFilterProvider = Provider<bool Function(VideoEvent)>((ref) {
  final blocklist = ref.watch(contentBlocklistRepositoryProvider);
  return (video) => VideoBlockPolicy.isHiddenByBlocklist(video, blocklist);
});
