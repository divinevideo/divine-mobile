// ABOUTME: Widget tests for VideoEditorMainBottomBar.
// ABOUTME: Verifies the dock's tools, their callbacks and that they fit phones.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/last_editor_tool/last_editor_tool_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_availability/loop_availability_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/video_editor_tool.dart';
import 'package:openvine/repositories/editor_view_repository.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../../../helpers/video_editor/loop_repair.dart';

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

class _MockLastEditorToolCubit extends MockCubit<VideoEditorTool>
    implements LastEditorToolCubit {}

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

      testWidgets('Video leads back to the start view', (tester) async {
        mainBloc.add(const VideoEditorTimelineOpened());
        await tester.runAsync(pumpEventQueue);
        await tester.pumpWidget(_buildWidget(mainBloc, isTimeline: true));

        await tester.tap(find.text(l10n.videoEditorVideoLabel));
        await tester.runAsync(pumpEventQueue);

        expect(mainBloc.state.isQuickEdit, isTrue);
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

      testWidgets('does not overflow vertically on two-line labels with '
          'large text', (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        // Spanish start view has a multi-word side pill ("Línea de tiempo").
        await tester.pumpWidget(
          _buildWidget(mainBloc, locale: const Locale('es'), textScale: 2),
        );
        expect(tester.takeException(), isNull);

        // Timeline tools with multi-word names wrap onto two lines at 2x scale.
        for (final tool in const [
          VideoEditorTool.alignLoop,
          VideoEditorTool.voiceOver,
          VideoEditorTool.audioVisualizer,
        ]) {
          await tester.pumpWidget(
            KeyedSubtree(
              key: UniqueKey(),
              child: _buildWidget(
                mainBloc,
                isTimeline: true,
                lastTool: tool,
                textScale: 2,
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$tool');
        }
      });

      for (final (name, maxOutputDuration, tools) in [
        (
          'a single video',
          VideoEditorConstants.maxDuration,
          VideoEditorTool.values,
        ),
        (
          'a series',
          VideoEditorConstants.seriesMaxDuration,
          [EditorViewRepository.defaultTool],
        ),
      ]) {
        testWidgets('keeps the timeline tools of $name legible on a small '
            'phone in every language', (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          final tiny = <String>{};
          for (final locale in AppLocalizations.supportedLocales) {
            for (final tool in tools) {
              await tester.pumpWidget(
                KeyedSubtree(
                  key: UniqueKey(),
                  child: _buildWidget(
                    mainBloc,
                    locale: locale,
                    isTimeline: true,
                    lastTool: tool,
                    maxOutputDuration: maxOutputDuration,
                  ),
                ),
              );
              await tester.pump();

              expect(tester.takeException(), isNull);
              // Telugu's "Align loop" is by far the longest name, two words of
              // it on one line.
              final isLongest =
                  locale.languageCode == 'te' && tool == .alignLoop;
              final least = isLongest ? 0.5 : 0.55;
              for (final label in find.byType(Text).evaluate()) {
                final text = find.byWidget(label.widget);
                final scale =
                    tester.getRect(text).width / tester.getSize(text).width;
                if (scale <= least) {
                  tiny.add(
                    '$locale "${(label.widget as Text).data}" '
                    '${scale.toStringAsFixed(2)}',
                  );
                }
              }
            }
          }
          expect(tiny, isEmpty);
        });
      }
    });
  });
}

Widget _buildWidget(
  VideoEditorMainBloc mainBloc, {
  List<String>? opened,
  Locale locale = const Locale('en'),
  double textScale = 1,
  bool isTimeline = false,
  VideoEditorTool lastTool = EditorViewRepository.defaultTool,
  Duration maxOutputDuration = VideoEditorConstants.maxDuration,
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
      child: MultiBlocProvider(
        providers: [
          BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
          BlocProvider<ClipEditorBloc>(
            create: (_) {
              final clipBloc = _MockClipEditorBloc();
              when(() => clipBloc.state).thenReturn(
                ClipEditorState(maxOutputDuration: maxOutputDuration),
              );
              return clipBloc;
            },
          ),
          BlocProvider(create: (_) => TimelineOverlayBloc()),
          BlocProvider(
            create: (_) =>
                LoopAvailabilityCubit(repository: noMatchLoopRepository()),
          ),
          BlocProvider<LastEditorToolCubit>(
            create: (_) {
              final lastToolCubit = _MockLastEditorToolCubit();
              when(() => lastToolCubit.state).thenReturn(lastTool);
              return lastToolCubit;
            },
          ),
        ],
        child: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: VideoEditorMainBottomBar(
              isTimeline: isTimeline,
              playheadPosition: ValueNotifier(Duration.zero),
            ),
          ),
        ),
      ),
    ),
  );
}
