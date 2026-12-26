// ABOUTME: Tests for CaptionsLivePreview.
// ABOUTME: Covers what the canvas shows during a captions session and after.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/captions_editor/captions_editor_cubit.dart';
import 'package:openvine/extensions/video_editor_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_layer_mapping.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_live_preview.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

class _MockProImageEditorState extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockProImageEditorState';
}

class _MockStateManager extends Mock implements StateManager {}

final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

Future<ProImageEditorState> _pumpEditor(WidgetTester tester) async {
  final key = GlobalKey<ProImageEditorState>();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProImageEditor.memory(
        _png,
        key: key,
        configs: const ProImageEditorConfigs(
          progressIndicatorConfigs: ProgressIndicatorConfigs(
            widgets: ProgressIndicatorWidgets(
              circularProgressIndicator: SizedBox.shrink(),
            ),
          ),
          imageGeneration: ImageGenerationConfigs(
            enableIsolateGeneration: false,
            enableBackgroundGeneration: false,
          ),
        ),
        callbacks: ProImageEditorCallbacks(
          onImageEditingComplete: (bytes) async {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return key.currentState!;
}

void main() {
  group(CaptionsLivePreview, () {
    const cue = CaptionCue(
      id: 'cue-1',
      text: 'Hello.',
      start: Duration.zero,
      end: Duration(seconds: 1),
    );
    const burnedIn = CaptionsEditorState(
      status: CaptionsEditorStatus.ready,
      burnIn: true,
      presetId: 'classic',
      languageTag: 'en-US',
      cues: [cue],
    );

    late _MockStateManager stateManager;
    late ValueNotifier<CaptionTrack?> liveTrack;
    late ValueNotifier<Size> canvasSize;
    late CaptionsLivePreview preview;
    late TextLayer title;
    late TextLayer committed;
    late List<Layer> shown;

    setUp(() {
      final editor = _MockProImageEditorState();
      stateManager = _MockStateManager();
      title = TextLayer(id: 'title', text: 'My title');
      committed = buildCaptionLayers(
        const CaptionTrack(
          presetId: 'classic',
          languageTag: 'en-US',
          cues: [cue],
        ),
        frameSize: const Size(200, 400),
        scale: 1,
        placed: const [],
      ).single;
      shown = const [];
      when(() => editor.mounted).thenReturn(true);
      when(() => editor.stateManager).thenReturn(stateManager);
      when(() => stateManager.historyPointer).thenReturn(0);
      when(() => stateManager.stateHistory).thenReturn([
        EditorStateHistory(layers: [title, committed]),
      ]);
      when(() => stateManager.activeLayers = any()).thenAnswer(
        (invocation) =>
            shown = invocation.positionalArguments.single as List<Layer>,
      );
      liveTrack = ValueNotifier(null);
      canvasSize = ValueNotifier(const Size(200, 400));
      preview = CaptionsLivePreview(
        editor: editor,
        liveTrack: liveTrack,
        canvasSize: canvasSize,
        buildLayers: (track, splitOrigins) => buildCaptionLayers(
          track,
          frameSize: canvasSize.value,
          scale: canvasSize.value.height / 400,
          placed: const [],
          splitOrigins: splitOrigins,
        ),
      );
      addTearDown(preview.end);
    });

    test('shows burned-in captions in place of the committed ones', () {
      preview.show(
        burnedIn.copyWith(cues: [cue.copyWith(text: 'Changed.')]),
      );

      expect(shown.first, same(title));
      expect((shown.last as TextLayer).text, 'Changed.');
      expect(shown, hasLength(2));
    });

    test('shows CC as the pill alone', () {
      preview.show(burnedIn.copyWith(burnIn: false));

      expect(liveTrack.value?.cues, const [cue]);
      expect(shown, [title]);
    });

    test('keeps the layer of a caption while its text changes', () {
      preview.show(burnedIn);
      final id = shown.last.id;
      final key = shown.last.key;

      preview.show(
        burnedIn.copyWith(cues: [cue.copyWith(text: 'Changed.')]),
      );

      expect((shown.last as TextLayer).text, 'Changed.');
      expect(shown.last.id, id);
      expect(shown.last.key, same(key));
    });

    testWidgets('fits the captions to a canvas that gets smaller', (
      tester,
    ) async {
      preview.show(burnedIn);
      expect(shown.last.scale, 1);

      canvasSize.value = const Size(100, 200);
      tester.binding.scheduleFrame();
      await tester.pump();

      expect(shown.last.scale, 0.5);
    });

    test('shows the committed layers again once it ends', () {
      preview
        ..show(burnedIn)
        ..end();

      expect(shown, [title, committed]);
      expect(liveTrack.value, isNull);

      preview.show(burnedIn);
      expect(shown, [title, committed], reason: 'ended for good');
    });

    test('leaves the canvas alone when no captions were shown', () {
      preview
        ..show(
          const CaptionsEditorState(
            presetId: 'classic',
            languageTag: 'en-US',
          ),
        )
        ..end();

      verifyNever(() => stateManager.activeLayers = any());
    });

    testWidgets('work that ends meanwhile saves the confirmed captions, not '
        'the previewed ones', (tester) async {
      final editor = await _pumpEditor(tester);
      List<String> texts(List<Layer> layers) => [
        for (final layer in layers) (layer as TextLayer).text,
      ];
      editor
        ..addHistory(layers: [title])
        ..commitCaptionState(
          track: burnedIn.committedTrack,
          captionLayers: [committed],
        );
      final session = CaptionsLivePreview(
        editor: editor,
        liveTrack: liveTrack,
        canvasSize: canvasSize,
        buildLayers: (track, splitOrigins) => buildCaptionLayers(
          track,
          frameSize: canvasSize.value,
          scale: 1,
          placed: const [],
          splitOrigins: splitOrigins,
        ),
      );
      addTearDown(session.end);
      session.show(
        burnedIn.copyWith(cues: [cue.copyWith(text: 'Changed.')]),
      );

      editor.addHistoryBehindCaptionPreview(
        () => editor.addHistory(meta: {'sound': 'measured'}),
      );
      await tester.pump();

      expect(texts(editor.activeLayers), ['My title', 'Changed.']);

      session.end();

      expect(editor.stateManager.activeMeta, {'sound': 'measured'});
      expect(texts(editor.activeLayers), ['My title', 'Hello.']);
      await tester.pumpAndSettle();
    });
  });
}
