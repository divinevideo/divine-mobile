// ABOUTME: Tests the filter strip over the record button: shown only while the
// ABOUTME: filters are on, and the filter in its middle is always the picked one.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_filter_category.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/models/video_recorder/video_recorder_state.dart';
import 'package:openvine/widgets/video_recorder/modes/capture/video_recorder_filter_strip.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

void main() {
  group(VideoRecorderFilterStrip, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    Finder strip() => find.bySemanticsIdentifier(SemanticIds.cameraFilterStrip);

    late _MockVideoRecorderBloc recorderBloc;
    late StreamController<VideoRecorderBlocState> states;

    setUpAll(() {
      registerFallbackValue(const VideoRecorderCaptureFilterStepped(0));
    });

    setUp(() {
      recorderBloc = _MockVideoRecorderBloc();
      states = StreamController<VideoRecorderBlocState>();
    });

    tearDown(() => states.close());

    Future<void> pumpStrip(
      WidgetTester tester,
      VideoRecorderBlocState state,
    ) async {
      whenListen(recorderBloc, states.stream, initialState: state);
      await tester.pumpWidget(
        BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Align(
                alignment: .bottomCenter,
                child: VideoRecorderFilterStrip(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Finder tile(String label) => find.bySemanticsLabel(label);

    /// The filter right of the original picture, beside it when the strip
    /// opens.
    final firstFilter = EditorFilterCategory.byPopularity.first.name;

    double middleOf(WidgetTester tester) =>
        tester.getCenter(find.byType(ListView)).dx;

    group('renders', () {
      testWidgets('nothing while the filters are off', (tester) async {
        await pumpStrip(tester, const VideoRecorderBlocState());

        expect(strip(), findsNothing);
      });

      testWidgets('nothing in a mode no editor follows', (tester) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            showFilters: true,
          ),
        );

        expect(strip(), findsNothing);
      });

      testWidgets('the original picture first, then the filters', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(showFilters: true),
        );

        expect(strip(), findsOneWidget);
        expect(tile(l10n.videoRecorderFilterOriginal), findsOneWidget);
        expect(
          tile(EditorFilterCategory.allFilters.first.name),
          findsOneWidget,
        );
      });

      testWidgets('marks the picked filter', (tester) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );

        expect(
          tester.getSemantics(tile('Clarendon')),
          isSemantics(isButton: true, isSelected: true),
        );
        expect(
          tester.getSemantics(tile(l10n.videoRecorderFilterOriginal)),
          isSemantics(isButton: true, isSelected: false),
        );
      });

      testWidgets('opens with the picked filter in the middle', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(filter: 'Noir'),
          ),
        );

        expect(tester.getCenter(tile('Noir')).dx, middleOf(tester));
      });

      testWidgets('brings a filter picked by a swipe to the middle', (
        tester,
      ) async {
        final last = EditorFilterCategory.byPopularity.last.name;
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(showFilters: true),
        );
        expect(tile(last), findsNothing);

        states.add(
          VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(filter: last),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.getCenter(tile(last)).dx, middleOf(tester));
      });

      testWidgets('hides while the rail is unfolded', (tester) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(
            showFilters: true,
            isActionRailExpanded: true,
          ),
        );

        expect(tile(firstFilter), findsNothing);
      });
    });

    group('interactions', () {
      testWidgets('scrolling picks the filter that comes to rest in the '
          'middle', (tester) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(contrast: 0.1),
          ),
        );

        await tester.drag(find.byType(ListView), const Offset(-70, 0));
        await tester.pumpAndSettle();

        verify(
          () => recorderBloc.add(
            VideoRecorderCaptureLookChanged(
              CaptureLook(filter: firstFilter, contrast: 0.1),
            ),
          ),
        ).called(1);
      });

      testWidgets('a fling comes to rest with the picked tile in the middle', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(showFilters: true),
        );

        await tester.fling(find.byType(ListView), const Offset(-300, 0), 1500);
        await tester.pumpAndSettle();

        final scrolled = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position
            .pixels;
        final restingIndex = (scrolled / 68).round();
        expect(restingIndex, greaterThan(1));
        expect(scrolled, closeTo(restingIndex * 68, 0.5));
        final picks = verify(() => recorderBloc.add(captureAny())).captured;
        expect(
          picks.last,
          VideoRecorderCaptureLookChanged(
            CaptureLook(filter: CaptureLook.filterChoices[restingIndex]),
          ),
        );
      });

      testWidgets('tapping a filter picks it and keeps the Adjust values', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(contrast: 0.1),
          ),
        );

        await tester.tap(tile(firstFilter));

        verify(
          () => recorderBloc.add(
            VideoRecorderCaptureLookChanged(
              CaptureLook(filter: firstFilter, contrast: 0.1),
            ),
          ),
        ).called(1);
      });

      testWidgets('tapping the original picture takes the filter off', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(filter: 'Clarendon', contrast: 0.1),
          ),
        );

        await tester.tap(tile(l10n.videoRecorderFilterOriginal));

        verify(
          () => recorderBloc.add(
            const VideoRecorderCaptureLookChanged(CaptureLook(contrast: 0.1)),
          ),
        ).called(1);
      });

      testWidgets('ignores taps while a take runs', (tester) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(
            showFilters: true,
            recordingState: VideoRecorderState.recording,
          ),
        );

        await tester.tap(
          find.byType(VideoRecorderFilterStrip),
          warnIfMissed: false,
        );

        verifyNever(
          () => recorderBloc.add(
            any(that: isA<VideoRecorderCaptureLookChanged>()),
          ),
        );
        expect(tile(firstFilter), findsNothing);
      });
    });
  });
}
