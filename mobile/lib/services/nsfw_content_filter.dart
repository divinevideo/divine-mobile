// ABOUTME: Creates a VideoEventFilter for NSFW content filtering.
// ABOUTME: Bridges app-level ContentFilterService to repository-level filter.

import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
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

/// Creates a filter for repost events: whether the labels its reposter put on
/// a repost hide it.
///
/// Only those count. What a trusted labeler says about the reposter's account
/// is not about the video, which somebody else made.
bool Function(Event repost) createRepostLabelFilter(
  ContentFilterService contentFilterService, {
  String? Function()? viewerPubkey,
}) =>
    (repost) =>
        resolveEffectiveContentFilterDecision(
          sources: (creator: contentLabelsOnEvent(repost), trusted: const []),
          moderationLabels: const [],
          contentFilterService: contentFilterService,
          isOwner: contentOwnerMatches(repost.pubkey, viewerPubkey?.call()),
        ).preference ==
        ContentFilterPreference.hide;

/// Creates a resolver for the whole content-preference decision on one video,
/// for a surface that explains why it is hidden.
EffectiveContentFilterDecision Function(VideoEvent video)
createContentFilterDecision(
  ContentFilterService contentFilterService, {
  ModerationLabelService? moderationLabelService,
  String? Function()? viewerPubkey,
}) =>
    (video) => _decide(
      video,
      contentFilterService,
      moderationLabelService,
      viewerPubkey,
    );

/// Creates a function that applies the viewer's content preferences to one
/// video, as the feeds do: null when they hide it, otherwise the video
/// carrying the labels its warning overlay names.
///
/// For category galleries, which load videos outside [VideosRepository].
VideoEvent? Function(VideoEvent video) createContentPreferenceApplier(
  ContentFilterService contentFilterService, {
  ModerationLabelService? moderationLabelService,
  String? Function()? viewerPubkey,
}) =>
    (video) => applyContentFilterDecision(
      video,
      _decide(
        video,
        contentFilterService,
        moderationLabelService,
        viewerPubkey,
      ),
    );
