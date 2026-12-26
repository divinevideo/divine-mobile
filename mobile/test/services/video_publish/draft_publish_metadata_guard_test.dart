// ABOUTME: Unit tests for resolveDraftPublishMetadata sticker extraction and
// ABOUTME: 64 KiB UTF-8 outbound metadata budget enforcement.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show AspectRatio;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/metadata_size_limit.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/services/video_editor/draft_render_parameters_service.dart'
    show DraftOverlayRestoreException;
import 'package:openvine/services/video_publish/draft_publish_metadata_guard.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  DivineVideoDraft createDraft({
    String title = '',
    String description = '',
    Set<String> hashtags = const {},
    Map<String, dynamic> editorStateHistory = const {},
  }) => DivineVideoDraft.create(
    id: 'draft-1',
    clips: [
      DivineVideoClip(
        id: 'clip-1',
        video: EditorVideo.file('/test/video.mp4'),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime(2026),
        targetAspectRatio: AspectRatio.square,
        originalAspectRatio: 9 / 16,
      ),
    ],
    title: title,
    description: description,
    hashtags: hashtags,
    selectedApproach: 'camera',
    editorStateHistory: editorStateHistory,
  );

  Map<String, dynamic> historyWith(SocialStickerData sticker) => {
    'version': '6.5.0',
    'position': 0,
    'references': {
      'sticker-1': {
        'id': 'sticker-1',
        'type': 'widget',
        'exportConfigs': {'id': 'sticker-1', 'meta': sticker.toMeta()},
      },
    },
    'history': [
      {
        'layers': [
          {'id': 'sticker-1'},
        ],
      },
    ],
  };

  group('resolveDraftPublishMetadata', () {
    test('returns canonical hashtags and exceedsLimit=false within 64 KiB', () {
      final draft = createDraft(
        title: 'Hello',
        description: 'World',
        hashtags: const {'Vine', 'loop'},
      );

      final resolved = resolveDraftPublishMetadata(draft);

      expect(resolved.exceedsLimit, isFalse);
      expect(resolved.stickerCredits, equals(const SocialStickerCredits()));
      expect(resolved.hashtags, equals(const ['vine', 'loop']));
    });

    test('returns exceedsLimit=false at the exact 64 KiB UTF-8 boundary', () {
      final draft = createDraft(description: 'x' * maxVideoMetadataBytes);

      final resolved = resolveDraftPublishMetadata(draft);

      expect(resolved.exceedsLimit, isFalse);
    });

    test('returns exceedsLimit=true when metadata exceeds 64 KiB', () {
      final draft = createDraft(description: 'x' * (maxVideoMetadataBytes + 1));

      final resolved = resolveDraftPublishMetadata(draft);

      expect(resolved.exceedsLimit, isTrue);
    });

    test(
      'merges Hashtag and Add Yours sticker tags and counts them against '
      'the 64 KiB budget',
      () {
        final exactLimitCaption = 'x' * maxVideoMetadataBytes;

        for (final sticker in const [
          SocialStickerData(
            kind: SocialStickerKind.hashtag,
            hashtag: 'Summer',
          ),
          SocialStickerData(
            kind: SocialStickerKind.addYours,
            prompt: 'Show your desk',
            hashtag: 'DeskSetup',
          ),
        ]) {
          final expectedTag = sticker.hashtag!.toLowerCase();

          final withinLimit = resolveDraftPublishMetadata(
            createDraft(
              hashtags: const {'loop'},
              editorStateHistory: historyWith(sticker),
            ),
          );
          expect(withinLimit.exceedsLimit, isFalse);
          expect(withinLimit.stickerCredits.hashtags, equals({expectedTag}));
          expect(withinLimit.hashtags, containsAll(['loop', expectedTag]));

          final overLimit = resolveDraftPublishMetadata(
            createDraft(
              description: exactLimitCaption,
              editorStateHistory: historyWith(sticker),
            ),
          );
          expect(
            overLimit.exceedsLimit,
            isTrue,
            reason:
                'distinct ${sticker.kind.name} sticker hashtag must count '
                'toward the 64 KiB budget',
          );
          expect(overLimit.hashtags, equals([expectedTag]));
        }
      },
    );

    test(
      'throws DraftOverlayRestoreException when editorStateHistory is corrupt',
      () {
        final draft = createDraft(
          editorStateHistory: const {
            'version': '6.5.0',
            'position': 0,
            'history': 'not a history',
          },
        );

        expect(
          () => resolveDraftPublishMetadata(draft),
          throwsA(isA<DraftOverlayRestoreException>()),
        );
      },
    );
  });
}
