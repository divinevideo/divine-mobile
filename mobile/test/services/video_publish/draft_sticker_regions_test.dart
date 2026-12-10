// ABOUTME: Tests publish-time hit targets against the video's actual sound
// ABOUTME: and reply, keeping unrelated sticker regions intact.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart'
    show AudioEvent, VideoStickerKind, VideoStickerRegion;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/services/video_publish/draft_sticker_regions.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

VideoStickerRegion region(
  VideoStickerKind kind,
  String target, {
  String? label,
}) => VideoStickerRegion(
  kind: kind,
  target: target,
  label: label,
  centerX: .5,
  centerY: .4,
  width: .3,
  height: .1,
);
DivineVideoDraft draft(List<VideoStickerRegion> regions) => DivineVideoDraft(
  id: 'draft',
  clips: const [],
  title: '',
  description: '',
  hashtags: const {},
  selectedApproach: 'camera',
  createdAt: DateTime(2026),
  lastModified: DateTime(2026),
  publishStatus: .draft,
  publishAttempts: 0,
  finalRenderedClip: DivineVideoClip(
    id: 'render',
    video: EditorVideo.file('/tmp/render.mp4'),
    duration: const Duration(seconds: 6),
    recordedAt: DateTime(2026),
    originalAspectRatio: 9 / 16,
    targetAspectRatio: .vertical,
    stickerRegions: regions,
  ),
);
void main() {
  group('publishedDraftStickerRegions', () {
    test('keeps named sounds and matching credits, removing misleading sound targets', () {
      final credited = region(
        VideoStickerKind.sound,
        '',
        label: 'Song\nArtist',
      );
      final unrelated = region(
        VideoStickerKind.sound,
        '',
        label: 'Another song',
      );
      final named = region(VideoStickerKind.sound, 'library-sound');
      final link = region(VideoStickerKind.link, 'https://example.org');
      final original = draft([credited, unrelated, named, link]);
      expect(publishedDraftStickerRegions(original), [named, link]);
      expect(
        publishedDraftStickerRegions(
          original.copyWith(
            selectedSound: AudioEvent(
              id: 'sound',
              pubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
              createdAt: 0,
              title: 'Song',
              creatorName: 'Artist',
            ),
          ),
        ),
        [credited, named, link],
      );
      expect(original.finalRenderedClip!.stickerRegions, [
        credited,
        unrelated,
        named,
        link,
      ]);
    });
    test('keeps only the reply target actually addressed by this post', () {
      final parent = 'b' * 64;
      final root = 'c' * 64;
      final matching = region(VideoStickerKind.reply, parent);
      final wrong = region(VideoStickerKind.reply, root);
      final original = draft([matching, wrong]);
      expect(publishedDraftStickerRegions(original), isEmpty);
      expect(
        publishedDraftStickerRegions(
          original.copyWith(
            videoReplyContext: VideoReplyContext(
              rootEventId: root,
              rootEventKind: 34236,
              rootAuthorPubkey: 'a' * 64,
              parentCommentId: parent.toUpperCase(),
            ),
          ),
        ),
        [matching],
      );
    });
  });
}
