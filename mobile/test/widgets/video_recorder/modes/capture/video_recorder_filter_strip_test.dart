// ABOUTME: Tests the filter row through the record button, whose middle is the
// ABOUTME: picked filter, and the picked filter shown in the button on a change.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_camera/divine_camera.dart' show CameraPreviewWidget;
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
      VideoRecorderBlocState state, {
      Widget child = const VideoRecorderFilterStrip(),
    }) async {
      whenListen(recorderBloc, states.stream, initialState: state);
      await tester.pumpWidget(
        BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Align(alignment: .bottomCenter, child: child),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Finder tile(String label) => find.bySemanticsLabel(label);

    /// The round picture of the tile [label], where it is drawn.
    Finder circleOf(String label) =>
        find.descendant(of: tile(label), matching: find.byType(ClipOval));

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

      testWidgets('shows the live camera through its filter in every tile', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(showFilters: true),
        );

        final filtered = find.descendant(
          of: circleOf(firstFilter),
          matching: find.byType(ColorFiltered),
        );
        expect(
          tester.widget<ColorFiltered>(filtered).colorFilter,
          ColorFilter.matrix(
            CaptureLook(filter: firstFilter).previewMatrix!,
          ),
        );
        expect(
          find.descendant(
            of: filtered,
            matching: find.byType(CameraPreviewWidget),
          ),
          findsOneWidget,
        );
      });

      testWidgets('hides the picked tile behind the record button', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(filter: 'Noir'),
          ),
        );

        double opacityOf(String label) => tester
            .widget<Opacity>(
              find.ancestor(
                of: circleOf(label),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Opacity && widget.alwaysIncludeSemantics,
                ),
              ),
            )
            .opacity;
        final next = CaptureLook
            .filterChoices[CaptureLook.filterChoices.indexOf('Noir') + 1]!;
        expect(opacityOf('Noir'), 0);
        expect(opacityOf(next), 1);
      });

      testWidgets('leaves room for the record button around the middle', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(showFilters: true),
        );

        // Half the 96px button and a 12px gap.
        expect(
          tester.getRect(circleOf(firstFilter)).left - middleOf(tester),
          greaterThanOrEqualTo(48 + 12 - 0.5),
        );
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
      testWidgets('a batched drag reversal keeps the original filter', (
        tester,
      ) async {
        const original = VideoRecorderBlocState(showFilters: true);
        await pumpStrip(tester, original);
        final finger = TestPointer(17);
        final start = tester.getCenter(tile('Juno'));
        final dispatch = tester.binding.handlePointerEvent;
        dispatch(finger.down(start));
        dispatch(finger.move(start - const Offset(24, 0)));
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        expect(position.isScrollingNotifier.value, isTrue);

        // Both moves reach the strip before the Bloc can acknowledge either.
        final aim = finger.location! + Offset(position.pixels, 0);
        dispatch(finger.move(aim - const Offset(36, 0)));
        dispatch(finger.move(aim - const Offset(30, 0)));
        final picks = verify(
          () => recorderBloc.add(captureAny()),
        ).captured.cast<VideoRecorderCaptureLookChanged>();
        expect(picks.map((event) => event.look.filter), [firstFilter, null]);

        for (final event in picks) {
          states.add(
            original.copyWith(
              captureLook: event.look,
              captureLookFromFilterScroll: event.fromFilterScroll,
            ),
          );
        }
        await tester.pump();
        dispatch(finger.move(aim - const Offset(20, 0)));
        expect(position.pixels, closeTo(20, 0.5));
        dispatch(finger.up(timeStamp: const Duration(seconds: 1)));
        await tester.pumpAndSettle();
        expect(position.pixels, 0);
      });
      testWidgets('centers a viewfinder pick made while holding a drag', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(showFilters: true),
        );
        final finger = await tester.startGesture(
          tester.getCenter(tile('Juno')),
        );
        await finger.moveBy(const Offset(-24, 0)); // Clear touch slop.
        await finger.moveBy(const Offset(-68, 0)); // One slot.
        states.add(
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );
        await tester.pump();
        expect(tester.getCenter(tile('Clarendon')).dx, middleOf(tester));
        expect(
          tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position
              .isScrollingNotifier
              .value,
          isTrue,
        );
        clearInteractions(recorderBloc);

        // A second finger steps forward on the viewfinder.
        states.add(
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(filter: 'Juno'),
          ),
        );
        await tester.pump();
        await finger.up();
        await tester.pumpAndSettle();

        expect(tester.getCenter(tile('Juno')).dx, middleOf(tester));
        verifyNever(() => recorderBloc.add(any()));
      });

      testWidgets(
        'a touch interrupting a swipe keeps the selected tile centered',
        (
          tester,
        ) async {
          await pumpStrip(
            tester,
            const VideoRecorderBlocState(showFilters: true),
          );
          states.add(
            const VideoRecorderBlocState(
              showFilters: true,
              captureLook: CaptureLook(filter: 'Clarendon'),
            ),
          );
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 30));
          final position = tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position;
          expect(position.pixels, inExclusiveRange(0, 34));

          // Touch the strip outside a tile before the swipe reaches halfway.
          await tester.tapAt(
            tester.getTopLeft(find.byType(ListView)) + const Offset(100, 10),
          );
          await tester.pumpAndSettle();

          expect(tester.getCenter(tile('Clarendon')).dx, middleOf(tester));
          verifyNever(() => recorderBloc.add(any()));
        },
      );

      testWidgets('reverses a swipe before the next tile reaches the middle', (
        tester,
      ) async {
        const original = VideoRecorderBlocState(showFilters: true);
        await pumpStrip(tester, original);
        states.add(
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 30));
        final picture = tile(l10n.videoRecorderFilterOriginal);
        expect(tester.getCenter(picture).dx, lessThan(middleOf(tester)));

        states.add(original);
        await tester.pumpAndSettle();

        expect(tester.getCenter(picture).dx, middleOf(tester));
        verifyNever(() => recorderBloc.add(any()));
      });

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
              fromFilterScroll: true,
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
            fromFilterScroll: true,
          ),
        );
      });

      testWidgets('a fling still running when a take starts keeps the '
          "take's filter", (tester) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(showFilters: true),
        );

        await tester.fling(find.byType(ListView), const Offset(-300, 0), 1500);
        await tester.pump(const Duration(milliseconds: 50));
        // The fling is still under way.
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        expect(position.isScrollingNotifier.value, isTrue);
        clearInteractions(recorderBloc);

        states.add(
          const VideoRecorderBlocState(
            showFilters: true,
            recordingState: VideoRecorderState.recording,
          ),
        );
        await tester.pumpAndSettle();

        verifyNever(
          () => recorderBloc.add(
            any(that: isA<VideoRecorderCaptureLookChanged>()),
          ),
        );
        expect(position.pixels, 0);
      });

      final choices = CaptureLook.filterChoices;
      for (final direction in TextDirection.values) {
        for (final (picked, target) in [
          (null, 'Clarendon'),
          ('Clarendon', null),
          (choices[choices.length - 2], choices.last),
        ]) {
          final label = target ?? l10n.videoRecorderFilterOriginal;
          testWidgets(
            'tapping the outer edge selects $label in ${direction.name}',
            (
              tester,
            ) async {
              await pumpStrip(
                tester,
                VideoRecorderBlocState(
                  showFilters: true,
                  captureLook: CaptureLook(filter: picked),
                ),
                child: Directionality(
                  textDirection: direction,
                  child: const VideoRecorderFilterStrip(),
                ),
              );

              final center = tester.getCenter(circleOf(label));
              final outward = (center.dx - middleOf(tester)).sign;
              await tester.tapAt(center + Offset(20 * outward, 0));

              verify(
                () => recorderBloc.add(
                  VideoRecorderCaptureLookChanged(CaptureLook(filter: target)),
                ),
              ).called(1);
            },
          );
        }
      }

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

      testWidgets('ignores a filter tap released after recording starts', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(showFilters: true),
        );
        final finger = await tester.startGesture(
          tester.getCenter(tile(firstFilter)),
        );
        states.add(
          const VideoRecorderBlocState(
            showFilters: true,
            recordingState: VideoRecorderState.recording,
          ),
        );
        await tester.pump();
        await finger.up();
        await tester.pump();

        verifyNever(
          () => recorderBloc.add(
            any(that: isA<VideoRecorderCaptureLookChanged>()),
          ),
        );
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

    group(VideoRecorderFilterButtonPreview, () {
      const preview = VideoRecorderFilterButtonPreview();
      final camera = find.descendant(
        of: find.byType(VideoRecorderFilterButtonPreview),
        matching: find.byType(CameraPreviewWidget),
      );

      double previewOpacity(WidgetTester tester) => tester
          .widget<Opacity>(
            find.descendant(
              of: find.byType(VideoRecorderFilterButtonPreview),
              matching: find.byType(Opacity),
            ),
          )
          .opacity;

      testWidgets('grows the picked filter into the button for a moment', (
        tester,
      ) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(showFilters: true),
          child: preview,
        );
        expect(camera, findsNothing);

        states.add(
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );
        // The change arrives, the growth starts, then runs its course.
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(camera, findsOneWidget);
        expect(previewOpacity(tester), 1);
        final shape = tester.widget<ClipRRect>(
          find.descendant(
            of: find.byType(VideoRecorderFilterButtonPreview),
            matching: find.byType(ClipRRect),
          ),
        );
        // Grown into the button's inner square, not a tile's circle.
        expect(shape.borderRadius, BorderRadius.circular(20));

        await tester.pump(VideoRecorderFilterButtonPreview.showFor);
        await tester.pumpAndSettle();
        expect(camera, findsNothing);
      });

      testWidgets('stays hidden while a take runs', (tester) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(showFilters: true),
          child: preview,
        );

        states.add(
          const VideoRecorderBlocState(
            showFilters: true,
            recordingState: VideoRecorderState.recording,
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );
        await tester.pumpAndSettle();

        expect(camera, findsNothing);
      });

      testWidgets('shows nothing while the filters are off', (tester) async {
        await pumpStrip(
          tester,
          const VideoRecorderBlocState(),
          child: preview,
        );

        states.add(
          const VideoRecorderBlocState(
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );
        await tester.pumpAndSettle();

        expect(camera, findsNothing);
      });
    });
  });
}
