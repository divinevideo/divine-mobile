// ABOUTME: Extracts a draft's sticker credits and validates its canonical
// ABOUTME: outbound metadata against the 64 KiB UTF-8 byte budget before publish.

import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/metadata_size_limit.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/services/video_editor/draft_render_parameters_service.dart'
    show DraftOverlayRestoreException;

/// Sticker credits, canonical outbound hashtags, and 64 KiB budget check for
/// a draft about to be published.
typedef DraftPublishMetadata = ({
  SocialStickerCredits stickerCredits,
  List<String> hashtags,
  bool exceedsLimit,
});

/// Extracts [draft]'s sticker credits, merges its canonical outbound hashtags
/// (including Hashtag and Add Yours stickers), and checks the 64 KiB UTF-8
/// metadata budget.
///
/// Throws a [DraftOverlayRestoreException] when [draft]'s edit history cannot
/// be read: the post would go out without the tags its stickers show.
DraftPublishMetadata resolveDraftPublishMetadata(DivineVideoDraft draft) {
  final SocialStickerCredits stickerCredits;
  try {
    stickerCredits = draft.stickerCredits;
  } catch (error, stackTrace) {
    Error.throwWithStackTrace(
      DraftOverlayRestoreException(
        'The stickers could not be read from the edit history: $error',
      ),
      stackTrace,
    );
  }
  final hashtags = stickerCredits.hashtagsWith(draft.hashtags);
  final exceedsLimit = exceedsMetadataByteLimit(
    title: draft.title,
    description: draft.description,
    tags: hashtags,
  );
  return (
    stickerCredits: stickerCredits,
    hashtags: hashtags,
    exceedsLimit: exceedsLimit,
  );
}
