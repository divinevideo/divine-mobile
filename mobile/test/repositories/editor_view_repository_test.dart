// ABOUTME: Tests for EditorViewRepository: the tool last picked and whether the
// ABOUTME: timeline was open.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/video_editor_tool.dart';
import 'package:openvine/repositories/editor_view_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group(EditorViewRepository, () {
    Future<EditorViewRepository> buildRepository([String? stored]) async {
      SharedPreferences.setMockInitialValues({
        EditorViewRepository.lastToolKey: ?stored,
      });
      return EditorViewRepository(await SharedPreferences.getInstance());
    }

    test('offers audio until a tool was picked', () async {
      final repository = await buildRepository();

      expect(repository.lastTool, VideoEditorTool.audio);
    });

    test('keeps the picked tool for the next editor', () async {
      final repository = await buildRepository();

      await repository.saveLastTool(VideoEditorTool.stickers);

      final next = EditorViewRepository(
        await SharedPreferences.getInstance(),
      );
      expect(next.lastTool, VideoEditorTool.stickers);
    });

    test('offers audio for a tool this build does not know', () async {
      final repository = await buildRepository('hologram');

      expect(repository.lastTool, VideoEditorTool.audio);
    });

    test('knows whether the timeline was open', () async {
      final repository = await buildRepository();
      expect(repository.wasTimelineOpen, isFalse);

      await repository.saveTimelineOpen(isOpen: true);
      expect(repository.wasTimelineOpen, isTrue);

      await repository.saveTimelineOpen(isOpen: false);
      expect(repository.wasTimelineOpen, isFalse);
    });
  });
}
