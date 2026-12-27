// ABOUTME: A fresh, event-bound preview for a manual TikTok post.
// ABOUTME: Keeps editable caption text separate from per-post consent.

/// Parsed from the two authenticated preview responses. Never persisted.
final class TikTokReview {
  TikTokReview._(
    this.eventId,
    this.connectionId,
    this.creator,
    this.mediaUrl,
    this.caption,
    this.privacyLevels,
  );

  factory TikTokReview.parse(
    String eventId,
    String connectionId,
    Map<String, dynamic> account,
    Map<String, dynamic> preview,
  ) {
    final creator = account['creatorInfo'];
    final media = preview['mediaUrl'];
    final caption = preview['caption'];
    final duration = preview['durationSeconds'];
    if (connectionId.isEmpty ||
        account['connectionId'] != connectionId ||
        creator is! Map<String, dynamic> ||
        media is! String ||
        Uri.tryParse(media)?.scheme != 'https' ||
        Uri.parse(media).host.isEmpty ||
        caption is! String ||
        duration is! num ||
        !duration.isFinite ||
        duration <= 0) {
      throw const FormatException('Invalid preview or changed account');
    }
    final limit = creator['max_video_post_duration_sec'];
    final levels = creator['privacy_level_options'];
    final username = creator['creator_username'];
    if (username is! String ||
        username.isEmpty ||
        creator['creator_nickname'] is! String ||
        limit is! num ||
        !limit.isFinite ||
        duration > limit ||
        levels is! List<dynamic> ||
        levels.isEmpty ||
        levels.toSet().length != levels.length ||
        !levels.every(privacy.contains) ||
        [
          'comment_disabled',
          'duet_disabled',
          'stitch_disabled',
        ].any((key) => creator[key] is! bool)) {
      throw const FormatException('Invalid creator settings or duration');
    }
    final choices = List<String>.unmodifiable(levels);
    return TikTokReview._(
      eventId,
      connectionId,
      Map.unmodifiable({
        ...creator,
        'privacy_level_options': choices,
      }),
      media,
      caption,
      choices,
    );
  }

  static const privacy = {
    'PUBLIC_TO_EVERYONE',
    'MUTUAL_FOLLOW_FRIENDS',
    'FOLLOWER_OF_CREATOR',
    'SELF_ONLY',
  };
  static const brandedPrivacy = {'PUBLIC_TO_EVERYONE', 'MUTUAL_FOLLOW_FRIENDS'};
  final String eventId;
  final String connectionId;
  final Map<String, dynamic> creator;
  final String mediaUrl;
  final String caption;
  final List<String> privacyLevels;

  TikTokConfirmation? confirm({
    required String text,
    required String? visibility,
    required bool agreed,
    bool comment = false,
    bool duet = false,
    bool stitch = false,
    bool commercial = false,
    bool ownBrand = false,
    bool otherBrand = false,
  }) {
    if (!agreed ||
        !privacyLevels.contains(visibility) ||
        text.length > 2200 ||
        commercial != (ownBrand || otherBrand) ||
        (otherBrand && !brandedPrivacy.contains(visibility)) ||
        (comment && creator['comment_disabled'] == true) ||
        (duet && creator['duet_disabled'] == true) ||
        (stitch && creator['stitch_disabled'] == true)) {
      return null;
    }
    return TikTokConfirmation._(
      eventId,
      Map.unmodifiable({
        'connectionId': connectionId,
        'creatorInfo': creator,
        'privacyLevel': visibility,
        'allowComment': comment,
        'allowDuet': duet,
        'allowStitch': stitch,
        'commercialContent': commercial,
        'brandOrganic': ownBrand,
        'brandContent': otherBrand,
        'confirmedCaption': text,
        'musicUsageConfirmed': true,
        'brandedContentConfirmed': otherBrand,
      }),
    );
  }
}

/// A one-post snapshot. Only a valid [TikTokReview.confirm] can create it.
final class TikTokConfirmation {
  const TikTokConfirmation._(this.eventId, this.options);
  final String eventId;
  final Map<String, dynamic> options;
}
