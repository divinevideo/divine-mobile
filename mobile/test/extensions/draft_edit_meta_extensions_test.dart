// ABOUTME: Tests DraftEditMeta.editMeta, the editor metadata a draft renders
// ABOUTME: and publishes with, for drafts saved by Next and by backing out.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/draft_edit_meta_extensions.dart';
import 'package:openvine/models/divine_video_draft.dart';

const String _effectsKey = VideoEditorConstants.effectsStateHistoryKey;

DivineVideoDraft _draft({
  Map<String, dynamic>? editorStateHistory,
  Map<String, dynamic>? editorEditingParameters,
}) => DivineVideoDraft.create(
  clips: const [],
  title: '',
  description: '',
  hashtags: const {},
  selectedApproach: 'video',
  editorStateHistory: editorStateHistory,
  editorEditingParameters: editorEditingParameters,
);

Map<String, dynamic> _history(
  List<Map<String, dynamic>> metas, {
  required int position,
}) => {
  'position': position,
  'history': [
    for (final meta in metas) {'meta': meta},
  ],
};

const Map<String, dynamic> _atNext = {
  'meta': {
    _effectsKey: ['strobe'],
  },
};

void main() {
  group('DraftEditMeta', () {
    group('editMeta', () {
      test('reads the active entry of a draft saved by backing out', () {
        final draft = _draft(
          editorStateHistory: _history(
            [
              {
                _effectsKey: ['strobe'],
              },
              {
                _effectsKey: ['strobe', 'vhs'],
              },
            ],
            position: 0,
          ),
        );

        expect(draft.editMeta, {
          _effectsKey: ['strobe'],
        });
      });

      test('prefers the active entry over the parameters of an earlier '
          'Next', () {
        final draft = _draft(
          editorEditingParameters: _atNext,
          // Removing the last effect drops the key from the entry.
          editorStateHistory: _history([const {}], position: 0),
        );

        expect(draft.editMeta, isEmpty);
      });

      test('reads the parameters when the history has no active entry', () {
        final draft = _draft(
          editorEditingParameters: _atNext,
          editorStateHistory: _history(const [], position: -1),
        );

        expect(draft.editMeta, {
          _effectsKey: ['strobe'],
        });
      });

      test('is empty for a draft that was never edited', () {
        expect(_draft().editMeta, isEmpty);
      });
    });
  });
}
