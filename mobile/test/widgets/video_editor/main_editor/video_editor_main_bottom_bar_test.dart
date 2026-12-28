// ABOUTME: Widget tests for VideoEditorMainBottomBar.
// ABOUTME: Verifies the dock's tools, their callbacks and that they fit phones.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoEditorMainBottomBar, () {
    late VideoEditorMainBloc mainBloc;

    setUp(() => mainBloc = VideoEditorMainBloc(startWithQuickTools: true));
    tearDown(() => mainBloc.close());

    group('interactions', () {
      testWidgets('each tool opens its own editor', (tester) async {
        final opened = <String>[];
        await tester.pumpWidget(_buildWidget(mainBloc, opened: opened));

        for (final label in [
          l10n.videoEditorLibraryLabel,
          l10n.videoEditorEffectsLabel,
          l10n.videoEditorStickers,
        ]) {
          await tester.tap(find.bySemanticsLabel(label));
        }

        expect(opened, ['library', 'effects', 'stickers']);
      });

      testWidgets('Timeline opens the timeline', (tester) async {
        await tester.pumpWidget(_buildWidget(mainBloc));

        await tester.tap(find.text(l10n.videoEditorTimelineLabel));
        await tester.runAsync(pumpEventQueue);

        expect(mainBloc.state.isQuickEdit, isFalse);
      });
    });

    group('renders', () {
      testWidgets('keeps every tool in view with a full tap target on a '
          'narrow phone with large text', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final fr = lookupAppLocalizations(const Locale('fr'));
        await tester.pumpWidget(
          _buildWidget(mainBloc, locale: const Locale('fr'), textScale: 2),
        );

        for (final label in [
          fr.videoEditorLibraryLabel,
          fr.videoEditorTextLabel,
          fr.videoEditorEffectsLabel,
          fr.videoEditorStickers,
          fr.videoEditorTimelineLabel,
        ]) {
          expect(find.text(label).hitTestable(), findsOneWidget);
          final button = tester.getSize(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(InkWell),
            ),
          );
          expect(button.width, greaterThanOrEqualTo(48));
          expect(button.height, greaterThanOrEqualTo(48));
        }
        expect(tester.takeException(), isNull);
      });
    });
  });
}

Widget _buildWidget(
  VideoEditorMainBloc mainBloc, {
  List<String>? opened,
  Locale locale = const Locale('en'),
  double textScale = 1,
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: VideoEditorScope(
      editorKey: GlobalKey<ProImageEditorState>(),
      removeAreaKey: GlobalKey(),
      onOpenCamera: () {},
      onAddStickers: () => opened?.add('stickers'),
      onOpenClipsEditor: () => opened?.add('library'),
      onAddEditTextLayer: ([layer]) async => null,
      onOpenMusicLibrary: () {},
      onOpenVoiceOver: () {},
      onOpenCaptions: () {},
      onOpenEffects: () => opened?.add('effects'),
      originalClipAspectRatio: 9 / 16,
      bodySizeNotifier: ValueNotifier(const Size(400, 800)),
      zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
      playTimeNotifier: ValueNotifier(Duration.zero),
      playheadAdvancingNotifier: ValueNotifier<bool>(false),
      fromLibrary: false,
      child: BlocProvider<VideoEditorMainBloc>.value(
        value: mainBloc,
        child: const Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: VideoEditorMainBottomBar(),
          ),
        ),
      ),
    ),
  );
}
