// ABOUTME: Tests reading a draft's stored caption track for publishing, and
// ABOUTME: the empty and malformed values that publish no captions.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/services/video_publish/draft_caption_track.dart';

void main() {
  const track = CaptionTrack(
    presetId: 'classic',
    languageTag: 'de-CH',
    cues: [
      CaptionCue(
        id: 'cue-0',
        text: 'Hallo.',
        start: Duration.zero,
        end: Duration(seconds: 1),
      ),
    ],
  );

  DivineVideoDraft draftWith(Map<String, dynamic> editingParameters) =>
      DivineVideoDraft.create(
        clips: const [],
        title: 'Captioned',
        description: '',
        hashtags: const {},
        selectedApproach: 'video',
        editorEditingParameters: editingParameters,
      );

  Map<String, dynamic> withCaptions(Object? captions) => {
    'meta': {VideoEditorConstants.captionsStateHistoryKey: captions},
  };

  group('draftCaptionTrack', () {
    test('returns the stored track', () {
      expect(draftCaptionTrack(draftWith(withCaptions(track.toJson()))), track);
    });

    test('returns the track of a draft saved by backing out', () {
      // Backing out stores the history alone: the parameters are written on
      // Next.
      final draft = draftWith(const {}).copyWith(
        editorStateHistory: {
          'position': 0,
          'history': [withCaptions(track.toJson())],
        },
      );

      expect(draftCaptionTrack(draft), track);
    });

    test('returns null for a draft with no editor metadata', () {
      expect(draftCaptionTrack(draftWith(const {})), isNull);
    });

    test('returns null for a session with no captions', () {
      expect(
        draftCaptionTrack(
          draftWith(const {
            'meta': {'other': 1},
          }),
        ),
        isNull,
      );
    });

    test('returns null for a track with no cues', () {
      const empty = CaptionTrack(presetId: 'classic', languageTag: 'en-US');

      expect(
        draftCaptionTrack(draftWith(withCaptions(empty.toJson()))),
        isNull,
      );
    });

    test('returns null for a malformed track', () {
      expect(
        draftCaptionTrack(draftWith(withCaptions({'presetId': 42}))),
        isNull,
      );
    });
  });
}
