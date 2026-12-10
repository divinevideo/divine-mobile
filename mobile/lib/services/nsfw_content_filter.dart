// ABOUTME: Creates a VideoEventFilter for NSFW content filtering.
// ABOUTME: Bridges app-level ContentFilterService to repository-level filter.

import 'package:models/models.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/effective_content_labels.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:videos_repository/videos_repository.dart';

export 'package:openvine/services/effective_content_labels.dart'
    show ContentFilterHideReason;

/// Creates a [VideoContentFilter] that filters NSFW content based on
/// per-category preferences from [contentFilterService].
///
/// Returns `true` (filter out) if any content label on the video maps to
/// [ContentFilterPreference.hide] in the user's preferences.
///
/// By default, adult categories (nudity, sexual, porn) are set to [hide],
/// so NSFW content is filtered unless the user explicitly changes preferences.
///
/// This allows the [VideosRepository] to filter NSFW content without
/// depending directly on app-level services.
VideoContentFilter createNsfwFilter(
  ContentFilterService contentFilterService, {
  ModerationLabelService? moderationLabelService,
  String? Function()? viewerPubkey,
}) {
  return (VideoEvent video) =>
      _decide(
        video,
        contentFilterService,
        moderationLabelService,
        viewerPubkey,
      ).preference ==
      ContentFilterPreference.hide;
}

/// Creates a [VideoWarningLabelsResolver] that returns matched labels whose
/// preference is [ContentFilterPreference.warn].
VideoWarningLabelsResolver createNsfwWarnLabels(
  ContentFilterService contentFilterService, {
  ModerationLabelService? moderationLabelService,
  String? Function()? viewerPubkey,
}) {
  return (VideoEvent video) => _decide(
    video,
    contentFilterService,
    moderationLabelService,
    viewerPubkey,
  ).warnLabels;
}

/// Creates a [VideoWarningLabelsResolver] for a list that leaves nothing out,
/// such as a creator's page of their video replies: the labels whose
/// preference is [ContentFilterPreference.warn], and for a video the
/// preferences would hide every label behind it, so it is blurred instead.
VideoWarningLabelsResolver createNsfwReviewLabels(
  ContentFilterService contentFilterService, {
  ModerationLabelService? moderationLabelService,
  String? Function()? viewerPubkey,
}) {
  return (VideoEvent video) {
    final decision = _decide(
      video,
      contentFilterService,
      moderationLabelService,
      viewerPubkey,
    );
    if (decision.preference != ContentFilterPreference.hide) {
      return decision.warnLabels;
    }
    return {
      ...decision.effectiveSources.creator,
      ...decision.effectiveSources.trusted,
      ...video.moderationLabels,
    }.toList();
  };
}

EffectiveContentFilterDecision _decide(
  VideoEvent video,
  ContentFilterService contentFilterService,
  ModerationLabelService? moderationLabelService,
  String? Function()? viewerPubkey,
) => resolveEffectiveContentFilterDecision(
  sources: resolveEffectiveContentLabelSources(
    video,
    moderationLabelService: moderationLabelService,
  ),
  moderationLabels: video.moderationLabels,
  contentFilterService: contentFilterService,
  isOwner: contentOwnerMatches(video.pubkey, viewerPubkey?.call()),
);

/// Creates a resolver for why the viewer's content preferences hide a video,
/// so a surface can tell a choice the viewer may override from the age gate
/// or a category Divine always filters.
ContentFilterHideReason Function(VideoEvent video)
createContentFilterHideReason(
  ContentFilterService contentFilterService, {
  ModerationLabelService? moderationLabelService,
  String? Function()? viewerPubkey,
}) =>
    (video) => resolveContentFilterHideReason(
      sources: resolveEffectiveContentLabelSources(
        video,
        moderationLabelService: moderationLabelService,
      ),
      moderationLabels: video.moderationLabels,
      contentFilterService: contentFilterService,
      isOwner: contentOwnerMatches(video.pubkey, viewerPubkey?.call()),
    );

/// Creates a function that applies the viewer's content preferences to one
/// video, as the feeds do: null when they hide it, otherwise the video
/// carrying the labels its warning overlay names.
///
/// For surfaces that load videos outside [VideosRepository] and
/// `VideoEventService.filterVideoList`.
VideoEvent? Function(VideoEvent video) createContentPreferenceApplier(
  ContentFilterService contentFilterService, {
  ModerationLabelService? moderationLabelService,
  String? Function()? viewerPubkey,
}) => (video) {
  final decision = _decide(
    video,
    contentFilterService,
    moderationLabelService,
    viewerPubkey,
  );
  if (decision.preference == ContentFilterPreference.hide) return null;
  final warnLabels = decision.warnLabels;
  if (warnLabels.isEmpty) {
    return video.warnLabels.isEmpty
        ? video
        : video.copyWith(warnLabels: const <String>[]);
  }
  return video.copyWith(warnLabels: warnLabels);
};
