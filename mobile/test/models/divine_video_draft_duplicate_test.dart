// ABOUTME: Tests for DivineVideoDraft.duplicate
// ABOUTME: Validates fresh id/timestamps, reset publish state, shared content

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show AudioEvent, InspiredByInfo;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

DivineVideoClip _createTestClip([String id = 'clip_1']) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/tmp/test.mp4'),
  duration: const Duration(seconds: 6),
  recordedAt: DateTime(2025),
  originalAspectRatio: 9 / 16,
  targetAspectRatio: .vertical,
);

DivineVideoDraft _createDraft() => DivineVideoDraft(
  id: 'draft_1',
  clips: [_createTestClip(), _createTestClip('clip_2')],
  title: 'My Project',
  description: 'A test draft',
  hashtags: const {'test', 'vine'},
  selectedApproach: 'camera',
  createdAt: DateTime(2025),
  lastModified: DateTime(2025),
  publishStatus: PublishStatus.failed,
  publishAttempts: 3,
  publishError: 'some error',
  sourceDraftId: 'draft_source',
  expireTime: const Duration(days: 7),
  allowAudioReuse: true,
  allowVideoReuse: false,
  proofManifestJson: '{"videoHash":"abc"}',
  editorStateHistory: const {'foo': 'bar'},
  editorEditingParameters: const {'brightness': 0.5},
  collaboratorPubkeys: const {'pubkey1'},
  inspiredByVideo: const InspiredByInfo(addressableId: '34236:pubkey:dtag'),
  inspiredByNpubs: const ['npub_inspired'],
  selectedSound: AudioEvent.fromLocalImport(
    id: 'audio_1',
    filePath: '/tmp/sound.m4a',
    createdAt: 1700000000,
    title: 'A sound',
    mimeType: 'audio/mp4',
  ),
  finalRenderedClip: _createTestClip('rendered'),
  contentWarning: 'sensitive',
  videoReplyContext: const VideoReplyContext(
    rootEventId: 'root_event',
    rootEventKind: 34236,
    rootAuthorPubkey: 'author_pubkey',
  ),
  shareReplyToFeed: true,
  thumbnailTimestamp: const Duration(milliseconds: 500),
  customThumbnailPath: '/tmp/cover.jpg',
  seriesSelection: const NewVideoSeries(name: 'Meet the neighbors'),
);

void main() {
  group('DivineVideoDraft.duplicate', () {
    test('assigns a fresh id distinct from the source', () {
      final draft = _createDraft();
      final copy = draft.duplicate();

      expect(copy.id, isNot(equals(draft.id)));
      expect(copy.id, startsWith('draft_'));
    });

    test('resets publish state', () {
      final copy = _createDraft().duplicate();

      expect(copy.publishStatus, equals(PublishStatus.draft));
      expect(copy.publishAttempts, equals(0));
      expect(copy.publishError, isNull);
      expect(copy.sourceDraftId, isNull);
    });

    test('refreshes createdAt and lastModified', () {
      final draft = _createDraft();
      final copy = draft.duplicate();

      expect(copy.createdAt.isAfter(draft.createdAt), isTrue);
      expect(copy.lastModified.isAfter(draft.lastModified), isTrue);
    });

    test('keeps the original title when none is provided', () {
      final copy = _createDraft().duplicate();

      expect(copy.title, equals('My Project'));
    });

    test('overrides the title when one is provided', () {
      final copy = _createDraft().duplicate(title: 'My Project (copy)');

      expect(copy.title, equals('My Project (copy)'));
    });

    test('shares clips and content with the source', () {
      final draft = _createDraft();
      final copy = draft.duplicate();

      expect(copy.clips, same(draft.clips));
      expect(copy.description, equals(draft.description));
      expect(copy.hashtags, equals(draft.hashtags));
      expect(copy.selectedApproach, equals(draft.selectedApproach));
      expect(copy.editorStateHistory, equals(draft.editorStateHistory));
      expect(copy.collaboratorPubkeys, equals(draft.collaboratorPubkeys));
      expect(copy.proofManifestJson, equals(draft.proofManifestJson));
      expect(copy.contentWarning, equals(draft.contentWarning));
      expect(copy.finalRenderedClip, equals(draft.finalRenderedClip));
    });

    // Guards against a field silently dropped from duplicate(): unlike
    // copyWith, duplicate() has no `?? this.x` fallback, so an omitted argument
    // resets to a default. Every non-publish field the copy must carry is
    // asserted here so a future drop fails loudly.
    test('carries every non-publish field to the copy', () {
      final draft = _createDraft();
      final copy = draft.duplicate();

      expect(copy.expireTime, equals(draft.expireTime));
      expect(copy.allowAudioReuse, equals(draft.allowAudioReuse));
      expect(draft.allowVideoReuse, isFalse);
      expect(copy.allowVideoReuse, equals(draft.allowVideoReuse));
      expect(
        copy.editorEditingParameters,
        equals(draft.editorEditingParameters),
      );
      expect(copy.inspiredByVideo, equals(draft.inspiredByVideo));
      expect(copy.inspiredByNpub, equals(draft.inspiredByNpub));
      expect(copy.selectedSound, equals(draft.selectedSound));
      expect(copy.videoReplyContext, equals(draft.videoReplyContext));
      expect(copy.shareReplyToFeed, equals(draft.shareReplyToFeed));
      expect(copy.thumbnailTimestamp, equals(draft.thumbnailTimestamp));
      expect(copy.customThumbnailPath, equals(draft.customThumbnailPath));
      expect(copy.seriesSelection, equals(draft.seriesSelection));
    });

    test('leaves the address of a series being created to the source', () {
      final draft = _createDraft().copyWith(
        pendingSeries: const NewVideoSeries(
          name: 'Meet the neighbors',
          address: (listId: 'neighbors-d-tag', createdAt: 1798156800),
        ),
      );

      expect(draft.pendingSeries, isNotNull);
      expect(draft.duplicate().pendingSeries, isNull);
    });

    test('gives an RSVP sticker a calendar event of its own', () {
      final rsvp = SocialStickerData.rsvp(
        now: DateTime(2026),
        id: 'skate-1',
      ).copyWith(countdownTitle: 'Skate session');
      Map<String, dynamic> layer() => {
        'id': 'rsvp',
        'type': 'widget',
        'exportConfigs': {'id': 'rsvp', 'meta': rsvp.toMeta()},
      };
      final draft = _createDraft().copyWith(
        editorStateHistory: {
          'version': '6.5.0',
          'position': 0,
          'references': {'rsvp': layer()},
          'history': [
            {
              'layers': [
                {'id': 'rsvp'},
              ],
            },
          ],
        },
        editorEditingParameters: {
          'layers': [layer()],
        },
      );

      final copy = draft.duplicate();
      final copied = copy.stickerCredits.calendarEvent;

      expect(draft.stickerCredits.calendarEvent?.id, equals('skate-1'));
      expect(copied, isNotNull);
      expect(copied!.id, isNot(equals('skate-1')));
      expect(copied.title, equals('Skate session'));
      final rendered =
          ((copy.editorEditingParameters['layers'] as List<dynamic>).single
                  as Map<String, dynamic>)['exportConfigs']
              as Map<String, dynamic>;
      expect(
        SocialStickerData.fromMeta(
          rendered['meta'] as Map<String, dynamic>,
        )?.rsvpId,
        equals(copied.id),
      );
    });

    test('leaves the source draft unchanged', () {
      final draft = _createDraft();
      draft.duplicate(title: 'Something else');

      expect(draft.id, equals('draft_1'));
      expect(draft.title, equals('My Project'));
      expect(draft.publishStatus, equals(PublishStatus.failed));
      expect(draft.sourceDraftId, equals('draft_source'));
    });
  });
}
