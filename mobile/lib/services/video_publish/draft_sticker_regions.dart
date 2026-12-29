// ABOUTME: Selects the rendered sticker regions that match a published video's
// ABOUTME: sound and reply targets.

import 'package:models/models.dart' show VideoStickerKind, VideoStickerRegion;
import 'package:openvine/extensions/edited_audio_tracks.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';

/// The stickers of [draft]'s final render a viewer can tap, without a
/// sound sticker that names no sound of its own and credits a sound other
/// than the one the video points to: a tap on it opens the video's sound.
/// A reply sticker is kept only on a video published as a reply to what it
/// shows, which a viewer's tap opens through the video's reply tags.
List<VideoStickerRegion> publishedDraftStickerRegions(DivineVideoDraft draft) {
  final sound = draft.playedSelectedSound;
  final repliesTo = draft.videoReplyContext?.replyToEventId.toLowerCase();
  return [
    for (final region
        in draft.finalRenderedClip?.stickerRegions ??
            const <VideoStickerRegion>[])
      if (switch (region.kind) {
        VideoStickerKind.sound =>
          region.target.isNotEmpty ||
              (sound != null &&
                  SocialStickerData.regionCreditsSound(region, sound)),
        VideoStickerKind.reply => region.target == repliesTo,
        _ => true,
      })
        region,
  ];
}
