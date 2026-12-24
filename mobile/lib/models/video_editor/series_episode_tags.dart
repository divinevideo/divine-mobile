// ABOUTME: Adds the tags a series gives its new episodes to a draft's own,
// ABOUTME: within the hashtag count and metadata size a post may carry.

import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/metadata_size_limit.dart';

/// [draft]'s hashtags with [seriesTags], the tags a series gives its new
/// episodes, added after the draft's own.
///
/// A series tag is left out when it would take the post past
/// [HashtagExtractor.maxHashtagsPerVideo], counting the tags its stickers
/// show, or past the metadata size limit, so a draft that could be posted
/// still can. The draft's own tags always stay.
///
/// Throws whatever [DivineVideoDraft.stickerCredits] throws for an edit
/// history it cannot read.
Set<String> draftHashtagsWithSeriesTags(
  DivineVideoDraft draft,
  Iterable<String> seriesTags,
) {
  final tags = {...draft.hashtags};
  final added = HashtagExtractor.normalizeHashtags(
    seriesTags,
  ).where((tag) => !tags.contains(tag));
  if (added.isEmpty) return tags;

  final stickerTags = draft.stickerCredits.hashtags;
  for (final tag in added) {
    final posted = {...stickerTags, ...tags, tag};
    if (HashtagExtractor.isWithinCountLimit(posted) &&
        !exceedsMetadataByteLimit(
          title: draft.title,
          description: draft.description,
          tags: posted,
        )) {
      tags.add(tag);
    }
  }
  return tags;
}
