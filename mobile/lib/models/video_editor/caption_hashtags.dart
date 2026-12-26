// ABOUTME: Reads the hashtags in a video's title and caption as tags, so the
// ABOUTME: editor can tell the tags its caption added from the ones it held.

import 'package:hashtag_repository/hashtag_repository.dart';

final _hashtagPattern = RegExp('#([a-zA-Z0-9]+)(?![a-zA-Z0-9])');

/// The tags the hashtags in [title] and [description] name, normalized.
///
/// A hashtag counts once a non-alphanumeric character or the end of the text
/// follows it: `#hot`, `#hot ` and `#hot.` all count.
Set<String> captionHashtags({
  required String title,
  required String description,
}) => _hashtagPattern
    .allMatches('$title $description')
    .map((match) => match.group(1))
    .whereType<String>()
    .map(HashtagExtractor.normalizeVideoHashtag)
    .nonNulls
    .toSet();
