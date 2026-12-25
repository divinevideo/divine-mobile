// ABOUTME: Tests the audio visualizer sheet: its styles and colors, and what
// ABOUTME: it returns for a new visualizer and for one being changed.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/audio_visualizer_look.dart';
import 'package:openvine/widgets/video_editor/audio_visualizer/audio_visualizer_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';

void main() {
  group(AudioVisualizerSheet, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    /// Opens the sheet from a button and records what it resolves with.
    Future<List<AudioVisualizerLayerData?>> pumpSheet(
      WidgetTester tester, {
      AudioVisualizerLayerData? initial,
      VideoEditorAudioVisualizerCubit? soundLevels,
    }) async {
      final results = <AudioVisualizerLayerData?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          // The preview loops for as long as the sheet is open; with reduced
          // motion it holds still, so the sheet can settle.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => results.add(
                  await showAudioVisualizerSheet(
                    context,
                    initial: initial,
                    soundLevels: soundLevels,
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return results;
    }

    final carousel = find.byType(PageView);
    Finder confirm() =>
        find.bySemanticsLabel(l10n.videoEditorAudioVisualizerAdd);

    Future<void> openSetting(WidgetTester tester, String name) async {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    group('renders', () {
      testWidgets('the default style by name, a color row and a slider for '
          'one setting at a time', (tester) async {
        await pumpSheet(tester);

        expect(
          find.text(l10n.videoEditorAudioVisualizerStyleBars),
          findsOneWidget,
        );
        expect(find.byType(VideoEditorColorRow), findsOneWidget);
        expect(find.byType(DivineSlider), findsOneWidget);
        expect(
          find.text(l10n.videoEditorAudioVisualizerDensityFewer),
          findsOneWidget,
        );

        await openSetting(
          tester,
          l10n.videoEditorAudioVisualizerReactionLabel,
        );
        expect(find.byType(DivineSlider), findsOneWidget);
        expect(
          find.text(l10n.videoEditorAudioVisualizerReactionLively),
          findsOneWidget,
        );
      });

      for (final style in [
        AudioVisualizerLook.wave,
        AudioVisualizerLook.blob,
      ]) {
        testWidgets('no bar width for a ${style.name}, which has no bars', (
          tester,
        ) async {
          await pumpSheet(
            tester,
            initial: AudioVisualizerLayerData(style: style),
          );

          expect(
            find.text(l10n.videoEditorAudioVisualizerBarWidthLabel),
            findsNothing,
          );
          expect(
            find.text(l10n.videoEditorAudioVisualizerReactionLabel),
            findsOneWidget,
          );
        });
      }

      testWidgets('that the styles move with a sample beat without the '
          "video's sound", (tester) async {
        await pumpSheet(tester);

        expect(
          find.text(l10n.videoEditorAudioVisualizerPreviewSampleBeat),
          findsOneWidget,
        );
      });

      for (final (name, size, textScale) in [
        ('a small phone', const Size(320, 568), 1.0),
        ('a small phone with large text', const Size(320, 568), 2.0),
        ('a phone on its side', const Size(812, 375), 1.0),
      ]) {
        testWidgets('without overflow on $name', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = textScale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpSheet(tester);

          expect(tester.takeException(), isNull);
          expect(tester.getRect(confirm()).bottom, lessThan(size.height));
          await tester.ensureVisible(find.byType(DivineSlider));
          await tester.pumpAndSettle();
          expect(
            tester.getRect(find.byType(DivineSlider)).bottom,
            lessThanOrEqualTo(size.height),
          );
        });
      }
    });

    group('interactions', () {
      testWidgets('previews the sound it is given while it is open', (
        tester,
      ) async {
        final soundLevels = VideoEditorAudioVisualizerCubit();
        addTearDown(soundLevels.close);
        await pumpSheet(tester, soundLevels: soundLevels);

        expect(soundLevels.state.isPreviewing, isTrue);
        // Styles that leave the row take nothing down with them.
        await tester.fling(carousel, const Offset(-200, 0), 1000);
        await tester.pumpAndSettle();
        expect(soundLevels.state.isPreviewing, isTrue);

        await tester.tap(confirm());
        await tester.pumpAndSettle();
        expect(soundLevels.state.isPreviewing, isFalse);
      });

      testWidgets('goes on previewing the sound when the window changes its '
          'size', (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final soundLevels = VideoEditorAudioVisualizerCubit();
        addTearDown(soundLevels.close);
        await pumpSheet(tester, soundLevels: soundLevels);
        final width = tester.getSize(carousel).width;

        tester.view.physicalSize = const Size(360, 800);
        await tester.pumpAndSettle();

        expect(tester.getSize(carousel).width, lessThan(width));
        expect(soundLevels.state.isPreviewing, isTrue);
      });

      testWidgets('adds the default look when nothing is changed', (
        tester,
      ) async {
        final results = await pumpSheet(tester);

        await tester.tap(confirm());
        await tester.pumpAndSettle();

        expect(results, [const AudioVisualizerLayerData()]);
      });

      testWidgets('returns nothing when it is closed', (tester) async {
        final results = await pumpSheet(tester);
        await tester.fling(carousel, const Offset(-200, 0), 1000);
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(l10n.commonClose));
        await tester.pumpAndSettle();

        expect(results, [null]);
      });

      testWidgets('returns the style and color picked', (tester) async {
        final results = await pumpSheet(tester);
        final yellow = VideoEditorConstants.colors[4];

        await tester.fling(carousel, const Offset(-200, 0), 1000);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byWidgetPredicate(
            (widget) =>
                widget is VideoEditorColorTile &&
                !widget.isCustom &&
                widget.color == yellow,
          ),
        );
        await tester.pump();
        await tester.tap(confirm());
        await tester.pumpAndSettle();

        expect(results, [
          AudioVisualizerLayerData(
            style: AudioVisualizerLook.mirroredBars,
            color: yellow,
          ),
        ]);
      });

      testWidgets('returns the band count, reaction and bar width set', (
        tester,
      ) async {
        final results = await pumpSheet(tester);
        Future<void> slideTo(double value) async {
          tester.widget<DivineSlider>(find.byType(DivineSlider)).onChanged!(
            value,
          );
          await tester.pump();
        }

        // Bands move one at a time.
        await slideTo(40.4);
        await openSetting(
          tester,
          l10n.videoEditorAudioVisualizerReactionLabel,
        );
        await slideTo(0.9);
        await openSetting(
          tester,
          l10n.videoEditorAudioVisualizerBarWidthLabel,
        );
        await slideTo(0.4);
        await tester.tap(confirm());
        await tester.pumpAndSettle();

        expect(results, [
          const AudioVisualizerLayerData(
            bands: 40,
            reaction: 0.9,
            barFill: 0.4,
          ),
        ]);
      });

      testWidgets('sets the density in place of the bar width while a style '
          'without bars is picked', (tester) async {
        final results = await pumpSheet(
          tester,
          initial: const AudioVisualizerLayerData(
            style: AudioVisualizerLook.mirroredBars,
          ),
        );
        await openSetting(
          tester,
          l10n.videoEditorAudioVisualizerBarWidthLabel,
        );
        expect(
          find.text(l10n.videoEditorAudioVisualizerBarWidthThin),
          findsOneWidget,
        );

        // On to the wave, which has no bars, and back.
        await tester.fling(carousel, const Offset(-200, 0), 1000);
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.videoEditorAudioVisualizerDensityFewer),
          findsOneWidget,
        );
        await tester.fling(carousel, const Offset(200, 0), 1000);
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.videoEditorAudioVisualizerBarWidthThin),
          findsOneWidget,
        );

        await tester.tap(find.bySemanticsLabel(l10n.videoEditorDoneLabel));
        await tester.pumpAndSettle();
        expect(results.single?.barFill, isNull);
        expect(results.single?.bands, isNull);
      });

      testWidgets('starts from the visualizer being changed and confirms '
          'with Done', (tester) async {
        const initial = AudioVisualizerLayerData(
          style: AudioVisualizerLook.blob,
          color: VineTheme.whiteText,
        );
        final results = await pumpSheet(tester, initial: initial);

        expect(
          find.text(l10n.videoEditorAudioVisualizerStyleBlob),
          findsOneWidget,
        );
        expect(confirm(), findsNothing);
        await tester.tap(find.bySemanticsLabel(l10n.videoEditorDoneLabel));
        await tester.pumpAndSettle();

        expect(results, [initial]);
      });
    });
  });
}
