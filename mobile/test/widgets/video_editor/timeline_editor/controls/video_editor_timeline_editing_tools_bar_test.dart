// ABOUTME: Widget tests for TimelineEditingToolsBar.
// ABOUTME: Covers the Edit button's label and the series cut of a 60s take.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_editing_tools_bar.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../../../helpers/text_lines.dart';

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

final _clip = DivineVideoClip(
  id: 'a',
  video: EditorVideo.file('video.mp4'),
  duration: const Duration(seconds: 15),
  recordedAt: DateTime(2025),
  targetAspectRatio: model.AspectRatio.vertical,
  originalAspectRatio: 9 / 16,
);

void main() {
  group(TimelineEditingToolsBar, () {
    group('renders', () {
      // The button floats over the timeline's tracks, so a label wrapping
      // onto a second line covers one of them.
      testWidgets('keeps the German label on one line at the largest text '
          'size on a small phone', (tester) async {
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(3.12)),
              child: child!,
            ),
            home: const Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: TimelineEditingToolsBar(),
              ),
            ),
          ),
        );

        final de = lookupAppLocalizations(const Locale('de'));
        expect(lineCountOf(tester, find.text(de.videoActionEdit)), 1);
      });
    });

    group('series cut', () {
      late _MockClipEditorBloc clipBloc;
      late ValueNotifier<Duration> playhead;
      final l10n = lookupAppLocalizations(const Locale('en'));

      setUp(() {
        clipBloc = _MockClipEditorBloc();
        playhead = ValueNotifier(Duration.zero);
      });

      tearDown(() => playhead.dispose());

      Future<void> pumpBar(
        WidgetTester tester, {
        required Duration at,
        Duration maxOutputDuration = VideoEditorConstants.seriesMaxDuration,
        List<Duration> seriesCuts = const [],
        Locale? locale,
      }) async {
        playhead.value = at;
        when(() => clipBloc.state).thenReturn(
          ClipEditorState(
            clips: [_clip],
            maxOutputDuration: maxOutputDuration,
            seriesCuts: seriesCuts,
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: BlocProvider<ClipEditorBloc>.value(
                value: clipBloc,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: TimelineEditingToolsBar(playheadPosition: playhead),
                ),
              ),
            ),
          ),
        );
      }

      DivineButton buttonLabelled(WidgetTester tester, String label) =>
          tester.widget<DivineButton>(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(DivineButton),
            ),
          );

      testWidgets('is not offered on a single video', (tester) async {
        await pumpBar(
          tester,
          maxOutputDuration: VideoEditorConstants.maxDuration,
          at: const Duration(seconds: 3),
        );

        expect(find.text(l10n.videoEditorSeriesAddCut), findsNothing);
        expect(find.text(l10n.videoActionEdit), findsOneWidget);
      });

      testWidgets('cuts the series at the playhead', (tester) async {
        await pumpBar(tester, at: const Duration(seconds: 3));

        await tester.tap(find.text(l10n.videoEditorSeriesAddCut));

        verify(
          () => clipBloc.add(
            ClipEditorSeriesCutsEdited([_ms(3000), _ms(6000), _ms(12000)]),
          ),
        ).called(1);
      });

      testWidgets('removes the cut the playhead sits on', (tester) async {
        await pumpBar(
          tester,
          seriesCuts: [_ms(3000), _ms(6000)],
          at: _ms(3050),
        );

        await tester.tap(find.text(l10n.videoEditorSeriesRemoveCut));

        // 6 s to 12 s and on to the end are cut as before.
        verify(
          () => clipBloc.add(
            ClipEditorSeriesCutsEdited([_ms(6000), _ms(12000)]),
          ),
        ).called(1);
      });

      testWidgets('keeps a cut whose parts would not fit in one post', (
        tester,
      ) async {
        await pumpBar(tester, at: _ms(6000));

        expect(
          buttonLabelled(tester, l10n.videoEditorSeriesRemoveCut).onPressed,
          isNull,
        );
      });

      for (final locale in ['de', 'fr', 'nl', 'ro', 'bg', 'tr']) {
        testWidgets('fits a small phone in $locale', (tester) async {
          tester.view.physicalSize = const Size(360, 667);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          for (final position in [_ms(3000), _ms(6000)]) {
            await pumpBar(tester, at: position, locale: Locale(locale));

            expect(tester.takeException(), isNull);
          }
        });
      }

      testWidgets('follows the playhead', (tester) async {
        await pumpBar(tester, at: const Duration(seconds: 3));
        expect(find.text(l10n.videoEditorSeriesAddCut), findsOneWidget);

        playhead.value = _ms(12000);
        await tester.pump();

        expect(find.text(l10n.videoEditorSeriesRemoveCut), findsOneWidget);
      });
    });
  });
}
