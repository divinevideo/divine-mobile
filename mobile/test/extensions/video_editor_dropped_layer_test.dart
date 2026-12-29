// ABOUTME: Tests dropping a layer on the trash against the real image editor,
// ABOUTME: whose drag adds the history entry that one undo has to take back.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/video_editor_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

const _track = CaptionTrack(
  presetId: 'classic',
  languageTag: 'en-US',
  cues: [
    CaptionCue(
      id: 'cue-1',
      text: 'Hello there',
      start: Duration.zero,
      end: Duration(seconds: 1),
    ),
    CaptionCue(
      id: 'cue-2',
      text: 'Bye',
      start: Duration(seconds: 1),
      end: Duration(seconds: 2),
    ),
  ],
);

TextLayer _text({Map<String, dynamic>? meta}) =>
    TextLayer(text: 'Hello there', fontScale: 3, meta: meta);

/// The real editor, which drops a dragged layer on the trash wherever the
/// drag ends, as the canvas does over its trash.
Future<ProImageEditorState> _pumpEditor(WidgetTester tester) async {
  final key = GlobalKey<ProImageEditorState>();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProImageEditor.blank(
        const Size(400, 600),
        key: key,
        configs: const ProImageEditorConfigs(
          imageGeneration: ImageGenerationConfigs(
            enableIsolateGeneration: false,
            enableBackgroundGeneration: false,
          ),
        ),
        callbacks: ProImageEditorCallbacks(
          onImageEditingComplete: (_) async {},
          mainEditorCallbacks: MainEditorCallbacks(
            onScaleEnd: (_) {
              final editor = key.currentState!;
              editor.removeDroppedLayer(editor.selectedLayer!);
            },
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(key.currentState!.decodeImage);
  await tester.pump(const Duration(seconds: 1));
  return key.currentState!;
}

/// Drags the layer, which covers the middle of the editor, onto the trash.
Future<void> _dropOnTrash(WidgetTester tester) async {
  await tester.dragFrom(
    tester.getCenter(find.byType(ProImageEditor)),
    const Offset(0, 150),
  );
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  group('removeDroppedLayer', () {
    testWidgets('one undo puts a burned-in caption back in its place', (
      tester,
    ) async {
      final editor = await _pumpEditor(tester);
      editor.commitCaptionState(
        track: _track,
        captionLayers: [
          _text(
            meta: {
              VideoEditorConstants.captionCueMetaKey: true,
              VideoEditorConstants.captionCueIdMetaKey: 'cue-1',
            },
          ),
        ],
      );
      await tester.pump(const Duration(seconds: 1));
      final place = editor.activeLayers.single.offset;

      await _dropOnTrash(tester);
      expect(editor.activeLayers, isEmpty);
      expect(
        editor.stateManager.captionTrack?.cues.map((cue) => cue.id),
        ['cue-2'],
      );

      editor.undoAction();
      await tester.pump(const Duration(seconds: 1));
      expect(editor.activeLayers.single.offset, place);
      expect(editor.stateManager.captionTrack, _track);

      editor.redoAction();
      await tester.pump(const Duration(seconds: 1));
      expect(editor.activeLayers, isEmpty);
      expect(
        editor.stateManager.captionTrack?.cues.map((cue) => cue.id),
        ['cue-2'],
      );
    });

    testWidgets('one undo puts any other layer back in its place', (
      tester,
    ) async {
      final editor = await _pumpEditor(tester);
      editor.addLayer(_text());
      await tester.pump(const Duration(seconds: 1));
      final place = editor.activeLayers.single.offset;

      await _dropOnTrash(tester);
      expect(editor.activeLayers, isEmpty);

      editor.undoAction();
      await tester.pump(const Duration(seconds: 1));
      expect(editor.activeLayers.single.offset, place);
    });
  });
}
