// ABOUTME: Tests the visualizer style carousel: swiping, tapping and stepping
// ABOUTME: through the styles, and the picture of the video behind them.

import 'dart:ui' show SemanticsAction;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/audio_visualizer_look.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_editor/audio_visualizer/audio_visualizer_carousel.dart';
import 'package:openvine/widgets/video_editor/audio_visualizer/audio_visualizer_preview.dart';

void main() {
  group(AudioVisualizerCarousel, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    /// Pumps the carousel, which shows whatever style it reports, and records
    /// those styles.
    Future<List<AudioVisualizerLook>> pumpCarousel(
      WidgetTester tester, {
      AudioVisualizerLook style = AudioVisualizerLook.bars,
      String? picturePath,
      bool reduceMotion = true,
      TextDirection textDirection = TextDirection.ltr,
    }) async {
      final selected = <AudioVisualizerLook>[];
      var data = AudioVisualizerLayerData(style: style);
      await tester.pumpWidget(
        MaterialApp(
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: Directionality(textDirection: textDirection, child: child!),
          ),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 390,
                child: StatefulBuilder(
                  builder: (context, setState) => AudioVisualizerCarousel(
                    data: data,
                    picturePath: picturePath,
                    onStyleSelected: (style) {
                      selected.add(style);
                      setState(() => data = data.copyWith(style: style));
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return selected;
    }

    Finder previewOf(AudioVisualizerLook style) => find.byWidgetPredicate(
      (widget) =>
          widget is AudioVisualizerPreview && widget.data.style == style,
    );

    group('renders', () {
      testWidgets('the picked style between its neighbours, the last one '
          'before the first', (tester) async {
        await pumpCarousel(tester);

        final middle = tester.getCenter(previewOf(AudioVisualizerLook.bars)).dx;
        expect(middle, moreOrLessEquals(400, epsilon: 1));
        expect(
          tester.getCenter(previewOf(AudioVisualizerLook.blob)).dx,
          lessThan(middle),
        );
        expect(
          tester.getCenter(previewOf(AudioVisualizerLook.mirroredBars)).dx,
          greaterThan(middle),
        );
      });

      testWidgets('the picture of the video behind each style', (tester) async {
        await pumpCarousel(tester, picturePath: '/tmp/missing_thumbnail.jpg');

        final pictures = tester.widgetList<ClipThumbnailImage>(
          find.byType(ClipThumbnailImage),
        );
        expect(pictures, hasLength(3));
        expect(
          pictures.map((picture) => picture.path).toSet(),
          {'/tmp/missing_thumbnail.jpg'},
        );
      });

      testWidgets('no picture for a video without one', (tester) async {
        await pumpCarousel(tester);

        expect(previewOf(AudioVisualizerLook.bars), findsOneWidget);
        expect(find.byType(ClipThumbnailImage), findsNothing);
      });
    });

    group('interactions', () {
      testWidgets('a swipe picks the next style', (tester) async {
        final selected = await pumpCarousel(tester);

        await tester.fling(find.byType(PageView), const Offset(-200, 0), 1000);
        await tester.pumpAndSettle();

        expect(selected, [AudioVisualizerLook.mirroredBars]);
        expect(
          find.text(l10n.videoEditorAudioVisualizerStyleMirrored),
          findsOneWidget,
        );
      });

      testWidgets('a swipe back from the first style picks the last', (
        tester,
      ) async {
        final selected = await pumpCarousel(tester);

        await tester.fling(find.byType(PageView), const Offset(200, 0), 1000);
        await tester.pumpAndSettle();

        expect(selected, [AudioVisualizerLook.blob]);
      });

      for (final reduceMotion in [true, false]) {
        testWidgets('a tap on a neighbour picks it, with '
            '${reduceMotion ? 'reduced' : 'full'} motion', (tester) async {
          final selected = await pumpCarousel(
            tester,
            reduceMotion: reduceMotion,
          );
          final carousel = tester.getRect(find.byType(PageView));

          await tester.tapAt(carousel.centerRight - const Offset(12, 0));
          // The previews never settle with full motion.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          expect(selected, [AudioVisualizerLook.mirroredBars]);
        });
      }

      testWidgets('keeps its neighbours on their sides from right to left', (
        tester,
      ) async {
        final selected = await pumpCarousel(
          tester,
          textDirection: TextDirection.rtl,
        );
        final carousel = tester.getRect(find.byType(PageView));

        await tester.tapAt(carousel.centerLeft + const Offset(12, 0));
        await tester.pumpAndSettle();

        expect(selected, [AudioVisualizerLook.mirroredBars]);
      });

      testWidgets('a screen reader steps through the styles by name', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final selected = await pumpCarousel(tester);
        final name = find.bySemanticsLabel(
          l10n.videoEditorAudioVisualizerLabel,
        );
        expect(
          tester.getSemantics(name),
          matchesSemantics(
            label: l10n.videoEditorAudioVisualizerLabel,
            value: l10n.videoEditorAudioVisualizerStyleBars,
            increasedValue: l10n.videoEditorAudioVisualizerStyleMirrored,
            decreasedValue: l10n.videoEditorAudioVisualizerStyleBlob,
            hasIncreaseAction: true,
            hasDecreaseAction: true,
          ),
        );

        tester.semantics.performAction(
          find.semantics.byLabel(l10n.videoEditorAudioVisualizerLabel),
          SemanticsAction.increase,
        );
        await tester.pumpAndSettle();

        expect(selected, [AudioVisualizerLook.mirroredBars]);
        expect(
          tester.getSemantics(name).value,
          l10n.videoEditorAudioVisualizerStyleMirrored,
        );
        semantics.dispose();
      });
    });
  });
}
