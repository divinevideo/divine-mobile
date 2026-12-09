// ABOUTME: Tests identity-safe recovery of invalidated final renders.
// ABOUTME: Covers failure, missing renderers and account switches in flight.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/services/video_publish/legacy_draft_render_recovery.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

DivineVideoClip clip() => DivineVideoClip(
  id: 'render',
  video: EditorVideo.file('/tmp/render.mp4'),
  duration: const Duration(seconds: 12),
  recordedAt: DateTime(2026),
  originalAspectRatio: 9 / 16,
  targetAspectRatio: .vertical,
);
DivineVideoDraft draft() => DivineVideoDraft(
  id: 'draft',
  clips: [clip()],
  title: '',
  description: '',
  hashtags: const {},
  selectedApproach: 'camera',
  createdAt: DateTime(2026),
  lastModified: DateTime(2026),
  publishStatus: .failed,
  publishAttempts: 1,
  finalRenderVersion: 1,
);
void main() {
  group('recoverLegacyDraftRender', () {
    test(
      'requires a usable renderer for a storage-invalidated render',
      () async {
        await expectLater(
          recoverLegacyDraftRender(
            draft(),
            currentPubkey: () => 'owner',
            render: null,
          ),
          throwsStateError,
        );
        await expectLater(
          recoverLegacyDraftRender(
            draft(),
            currentPubkey: () => 'owner',
            render: (draft) async => draft,
          ),
          throwsStateError,
        );
      },
    );
    test('keeps a current render without invoking recovery', () async {
      final current = draft().copyWith(finalRenderedClip: clip());
      expect(
        await recoverLegacyDraftRender(
          current,
          currentPubkey: () => 'owner',
          render: (_) => throw StateError('unneeded'),
        ),
        same(current),
      );
    });
    test(
      'propagates a render failure while its owner remains active',
      () async {
        final failure = StateError('encoder failed');
        await expectLater(
          recoverLegacyDraftRender(
            draft(),
            currentPubkey: () => 'owner',
            render: (_) async => throw failure,
          ),
          throwsA(same(failure)),
        );
      },
    );
    for (final fails in [false, true]) {
      test(
        'an account switch discards a ${fails ? 'failed' : 'completed'} render',
        () async {
          var owner = 'first';
          final started = Completer<void>();
          final finished = Completer<DivineVideoDraft>();
          final result = recoverLegacyDraftRender(
            draft(),
            currentPubkey: () => owner,
            render: (_) {
              started.complete();
              return finished.future;
            },
          );
          await started.future;
          owner = 'second';
          if (fails) {
            finished.completeError(StateError('encoder failed'));
          } else {
            finished.complete(draft().copyWith(finalRenderedClip: clip()));
          }
          expect(await result, isNull);
        },
      );
    }
  });
}
