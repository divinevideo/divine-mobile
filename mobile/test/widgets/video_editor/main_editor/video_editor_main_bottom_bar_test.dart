// ABOUTME: Widget tests for VideoEditorMainBottomBar.
// ABOUTME: Verifies visible actions and callback wiring via VideoEditorScope.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoEditorMainBottomBar, () {
    testWidgets('renders core action labels', (tester) async {
      await tester.pumpWidget(_buildWidget());

      expect(find.text(l10n.videoEditorLibraryLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorTextLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDrawLabel), findsNothing);
      expect(find.text(l10n.videoEditorTuneLabel), findsNothing);
      expect(find.text(l10n.videoEditorStickers), findsOneWidget);
      expect(find.text('Timeline'), findsOneWidget);
      expect(find.text(l10n.videoEditorFilterLabel), findsOneWidget);
    });

    testWidgets('tapping Stickers opens the sticker picker', (tester) async {
      var opened = false;
      await tester.pumpWidget(_buildWidget(onAddStickers: () => opened = true));
      await tester.tap(find.text(l10n.videoEditorStickers));
      expect(opened, isTrue);
    });

    testWidgets('tapping Clips calls onOpenClipsEditor', (tester) async {
      var clipsTapped = false;

      await tester.pumpWidget(
        _buildWidget(onOpenClipsEditor: () => clipsTapped = true),
      );

      await tester.tap(find.bySemanticsLabel(l10n.videoEditorLibraryLabel));
      await tester.pump();

      expect(clipsTapped, isTrue);
    });
  });
}

Widget _buildWidget({
  VoidCallback? onAddStickers,
  VoidCallback? onOpenClipsEditor,
}) {
  final editorKey = GlobalKey<ProImageEditorState>();
  final removeAreaKey = GlobalKey();

  return MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: VideoEditorScope(
      editorKey: editorKey,
      removeAreaKey: removeAreaKey,
      onOpenCamera: () {},
      onAddStickers: onAddStickers ?? () {},
      onOpenClipsEditor: onOpenClipsEditor ?? () {},
      onAddEditTextLayer: ([layer]) async => null,
      onOpenMusicLibrary: () {},
      onOpenVoiceOver: () {},
      onOpenCaptions: () {},
      onOpenEffects: () {},
      originalClipAspectRatio: 9 / 16,
      bodySizeNotifier: ValueNotifier(const Size(400, 800)),
      zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
      playTimeNotifier: ValueNotifier(Duration.zero),
      playheadAdvancingNotifier: ValueNotifier<bool>(false),
      fromLibrary: false,
      child: const Scaffold(body: VideoEditorMainBottomBar()),
    ),
  );
}
