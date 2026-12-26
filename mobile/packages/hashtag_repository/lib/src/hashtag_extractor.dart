// ABOUTME: Hashtag rules: length, the count a new publish may carry,
// ABOUTME: separators and lowercase normalization, plus fallback suggestions.

/// The hashtag rules shared by the editor, publishing and suggestions.
class HashtagExtractor {
  /// Maximum allowed length for a single hashtag.
  static const int maxHashtagLength = 50;

  /// Maximum number of hashtags a new video may carry.
  ///
  /// An edit can keep, and bring back, valid tags above this limit that the
  /// video was published with by older builds or other clients. A new tag
  /// needs room within the limit; see [isWithinCountLimit].
  static const int maxHashtagsPerVideo = 10;

  /// Separators between hashtags in typed or pasted text: any whitespace
  /// (including line breaks and non-breaking or other Unicode spaces), commas
  /// and `#`.
  static final RegExp separatorPattern = RegExp(r'[\s,#]+');

  static final RegExp _nonTagCharacters = RegExp('[^a-zA-Z0-9]');

  /// Whether [hashtag] is short enough to be published, linked or suggested.
  ///
  /// Events from older app versions and other clients can still carry longer
  /// tags, so display and search paths filter with this too.
  static bool isWithinLengthLimit(String hashtag) =>
      hashtag.isNotEmpty && hashtag.length <= maxHashtagLength;

  /// Turns one raw token into the tag a video publishes.
  ///
  /// Strips everything except ASCII letters and digits and lowercases the
  /// rest, because NIP-24 requires `t` tag values to be lowercase. Returns
  /// `null` when nothing is left or the result is longer than
  /// [maxHashtagLength]; an over-long tag is rejected rather than truncated,
  /// since a cut-off tag is just a different, meaningless tag.
  static String? normalizeVideoHashtag(String raw) {
    final tag = raw.replaceAll(_nonTagCharacters, '').toLowerCase();
    return isWithinLengthLimit(tag) ? tag : null;
  }

  /// Whether a video may carry [tags]: at most [maxHashtagsPerVideo], or more
  /// only when every one is among [publishedTags], the tags it was published
  /// with. An edit can keep and restore a legacy video's extra tags, but never
  /// add a new one above the limit.
  static bool isWithinCountLimit(
    Set<String> tags, {
    Set<String> publishedTags = const {},
  }) => tags.length <= maxHashtagsPerVideo || publishedTags.containsAll(tags);

  /// Normalizes every tag with [normalizeVideoHashtag], dropping invalid ones
  /// and duplicates, in order, with no count limit.
  ///
  /// Editing uses this to retain valid tags above [maxHashtagsPerVideo].
  static List<String> normalizeHashtags(Iterable<String> rawTags) =>
      rawTags.map(normalizeVideoHashtag).whereType<String>().toSet().toList();

  /// Applies the new-publish limit to the result of [normalizeHashtags].
  static List<String> normalizeVideoHashtags(Iterable<String> rawTags) =>
      normalizeHashtags(rawTags).take(maxHashtagsPerVideo).toList();

  /// Common hashtags for Divine content, used as a fallback when the
  /// Funnelcake API is unavailable.
  static const List<String> suggestedHashtags = [
    'openvine',
    'nostr',
    'vine',
    'video',
    'shortform',
    'funny',
    'creative',
    'art',
    'meme',
    'dance',
    'music',
    'comedy',
    'tutorial',
    'lifestyle',
    'nature',
    'food',
    'sports',
    'tech',
    'bitcoin',
    'decentralized',
  ];
}
