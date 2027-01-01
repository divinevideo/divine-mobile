// ABOUTME: Turns a finished post details screen into analytics parameters.
// ABOUTME: Counts only the creator's own choices, not what the app filled in.

import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/video_editor/caption_hashtags.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';

/// How the creator left the post details screen.
enum PostDetailsAction {
  /// Tapped Post, or Schedule for a post with a post time.
  post('post'),

  /// Saved the video as a draft, which is also how "Only me" ends while the
  /// app cannot upload private videos.
  saveDraft('save_draft');

  const PostDetailsAction(this.wireName);

  /// The value reported to analytics.
  final String wireName;
}

/// Which fields of the post details screen the creator set in [state], as
/// `1` or `0` per field.
///
/// A field is `1` only for a choice of the creator's own. What the app fills
/// in stays `0`: tags a series brings along, the [accountContentWarnings]
/// every new video starts with, an inspiration credited from a reused sound or
/// clip, and the default cover. The two reuse switches always have a value, so
/// they report whether it was changed.
///
/// A field the screen did not offer is left out rather than sent as `0`, so
/// the average of a parameter is its use among the posts that offered it. The
/// conditions follow `VideoMetadataFormFields`.
///
/// Holds no titles, tags, names or ids.
Map<String, Object> postDetailsUsage(
  VideoEditorProviderState state, {
  required bool isReply,
  required bool isCollabRoomPost,
  required bool postsAsSeries,
  required bool canPostIntoSeries,
  required bool audioReuseByDefault,
  required Set<ContentLabel> accountContentWarnings,
}) {
  final isStandalone = !isReply && !isCollabRoomPost;
  final isPublic = !state.localOnly;
  final coverTimestamp = state.thumbnailTimestamp;

  int? flag(bool isSet, {bool offered = true}) =>
      offered ? (isSet ? 1 : 0) : null;

  return {
    'has_only_me': ?flag(
      state.localOnly,
      offered: isStandalone && state.canChooseAudience,
    ),
    'has_cover': ?flag(
      // A restored draft carries the default cover's position too.
      coverTimestamp != null &&
          coverTimestamp != VideoEditorConstants.defaultThumbnailExtractTime,
    ),
    'has_title': ?flag(state.title.trim().isNotEmpty),
    'has_description': ?flag(state.description.trim().isNotEmpty),
    'has_mentions': ?flag(state.captionMentions.isNotEmpty),
    'has_text_hashtags': ?flag(
      captionHashtags(
        title: state.title,
        description: state.description,
      ).isNotEmpty,
    ),
    'has_tags': ?flag(
      state.tags
          .difference(state.captionTags)
          .difference(state.seriesTags)
          .isNotEmpty,
    ),
    // A 60s recording always goes out as a series, chosen or not.
    'has_series': ?flag(
      state.seriesSelection != null,
      offered: isPublic && isStandalone && canPostIntoSeries && !postsAsSeries,
    ),
    'has_expiration': ?flag(
      state.expiration != .notExpire,
      offered: isPublic,
    ),
    'has_post_time': ?flag(
      state.scheduledAt != null,
      offered: isPublic && isStandalone && !postsAsSeries,
    ),
    // A Together post starts with everyone who filmed a part.
    'has_collaborators': ?flag(
      state.collaboratorPubkeys.isNotEmpty,
      offered: isPublic && !isCollabRoomPost,
    ),
    'has_inspired_by': ?flag(state.inspiredByNpubs.isNotEmpty),
    'has_content_warning': ?flag(
      state.contentWarnings.difference(accountContentWarnings).isNotEmpty,
    ),
    'changed_audio_reuse': ?flag(
      state.allowAudioReuse != audioReuseByDefault,
      offered:
          isPublic &&
          !state.reusesExternalAudio &&
          !state.soundForbidsDerivatives,
    ),
    'changed_video_reuse': ?flag(
      !state.allowVideoReuse,
      offered: isPublic && !state.soundForbidsDerivatives,
    ),
    'has_reply_in_feed': ?flag(state.shareReplyToFeed, offered: isReply),
  };
}
