import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/services/video_publish/draft_mention_resolution_text.dart';

class _MockDraft extends Mock implements DivineVideoDraft {}

void main() {
  group('videoPublishMentionResolutionText', () {
    test(
      'uses the active text layers and their references in display order',
      () {
        final draft = _MockDraft();
        when(() => draft.description).thenReturn('A description');
        when(() => draft.editorStateHistory).thenReturn({
          'position': 0,
          'references': {
            'a': {'type': 'text', 'text': 'Reference text'},
            'b': {'type': 'text', 'text': 'Superseded text'},
          },
          'history': [
            {
              'layers': [
                {'id': 'a'},
                {'id': 'b', 'text': 'Current text'},
                {'type': 'text', 'text': 'Current text'},
                {'type': 'emoji', 'text': 'Ignore this'},
                {'type': 'text', 'text': ' '},
              ],
            },
            {
              'layers': [
                {'type': 'text', 'text': 'A later edit'},
              ],
            },
          ],
        });

        expect(
          videoPublishMentionResolutionText(draft),
          'A description\nReference text\nCurrent text',
        );
      },
    );
  });
}
