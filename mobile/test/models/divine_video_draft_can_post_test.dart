// ABOUTME: Tests for DivineVideoDraft.canPost getter
// ABOUTME: Validates library draft post eligibility mirrors publish behavior

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

DivineVideoClip _createTestClip([String id = 'clip_1']) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/tmp/test.mp4'),
  duration: const Duration(seconds: 6),
  recordedAt: DateTime(2025),
  originalAspectRatio: 9 / 16,
  targetAspectRatio: .vertical,
);

DivineVideoDraft _draft({
  List<DivineVideoClip>? clips,
  DivineVideoClip? finalRenderedClip,
}) => DivineVideoDraft(
  id: 'draft_1',
  clips: clips ?? [_createTestClip()],
  title: '',
  description: '',
  hashtags: const {},
  selectedApproach: 'camera',
  createdAt: DateTime(2025),
  lastModified: DateTime(2025),
  publishStatus: PublishStatus.draft,
  publishAttempts: 0,
  finalRenderedClip: finalRenderedClip,
);

void main() {
  group(DivineVideoDraft, () {
    group('canPost', () {
      test(
        'a local-only recording and its duplicate stay off all delivery paths',
        () {
          final stored = _draft().toJson()..['publishStatus'] = 'localOnly';
          final restored = DivineVideoDraft.fromJson(stored, '/tmp');
          for (final kept in [
            restored,
            restored.copyWith(title: 'Updated'),
            restored.duplicate(),
          ]) {
            expect(kept.toJson()['publishStatus'], 'localOnly');
            expect(kept.canPost, isFalse);
            expect(kept.hasBeenEdited, isTrue);
            final summary = DraftSummary.fromDraft(kept);
            expect(summary.canPost, isFalse);
            expect(summary.canAddToSeries, isFalse);
          }
        },
      );

      test('a private post stays private through a restart and a retry', () {
        final private = _draft()
            .copyWith(
              publishStatus: PublishStatus.localOnly,
              expireTime: const Duration(days: 1),
              allowAudioReuse: true,
              collaboratorPubkeys: {'someone'},
            )
            .asPrivatePost();
        expect(private.publishStatus, PublishStatus.draft);
        expect(private.expireTime, isNull);
        expect(private.allowAudioReuse, isFalse);
        expect(private.collaboratorPubkeys, isEmpty);

        final failed = private.copyWith(publishStatus: PublishStatus.failed);
        final restored = DivineVideoDraft.fromJson(failed.toJson(), '/tmp');
        expect(restored.postsPrivately, isTrue);
        expect(restored.duplicate().postsPrivately, isTrue);
        expect(
          DivineVideoDraft.fromJson(_draft().toJson(), '/tmp').postsPrivately,
          isFalse,
        );
      });

      test('a post made for others cannot be private', () {
        expect(_draft().canPostPrivately, isTrue);
        expect(
          _draft()
              .copyWith(maxOutputDuration: const Duration(minutes: 1))
              .canPostPrivately,
          isFalse,
        );
      });

      test('old recordings still default to a regular draft', () {
        final stored = _draft().toJson()..remove('publishStatus');
        final restored = DivineVideoDraft.fromJson(stored, '/tmp');
        expect(restored.publishStatus, PublishStatus.draft);
        expect(restored.canPost, isTrue);
      });

      test(
        'successful-video recovery is never offered as another video post',
        () {
          expect(
            _draft().copyWith(publishStatus: PublishStatus.published).canPost,
            isFalse,
          );
        },
      );
      // #5203 hid Post for these drafts because the publish path shipped the
      // raw recording, dropping every editor layer. Publish now renders them
      // with their layers restored, so gating on a cached render would only
      // hide a working action.
      test('allows posting a single-clip draft with no final render', () {
        expect(_draft().canPost, isTrue);
      });

      test('allows posting a multi-clip draft with no final render', () {
        expect(
          _draft(
            clips: [_createTestClip(), _createTestClip('clip_2')],
          ).canPost,
          isTrue,
        );
      });

      test('refuses a draft with nothing to publish', () {
        expect(_draft(clips: const []).canPost, isFalse);
      });
    });
  });
}
