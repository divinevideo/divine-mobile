// ABOUTME: Tests for VideoEditorTuneBottomBar widget.
// ABOUTME: Validates adjustment chips, slider rendering, and selection.

import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/tune_editor/video_editor_tune_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/adjust_color_controls.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/tune_editor/video_editor_tune_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/tune_editor/video_editor_tune_color_panel.dart';
import 'package:openvine/widgets/video_editor/tune_editor/video_editor_tune_curve_panel.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show ProImageEditorState, TuneAdjustmentItem, TuneEditorState;

/// A tune editor that only remembers which adjustment is selected.
class _FakeTuneEditor extends Fake implements TuneEditorState {
  @override
  int selectedIndex = 0;

  @override
  List<TuneAdjustmentItem> tuneAdjustmentList =
      VideoEditorConstants.tuneAdjustments;

  @override
  void onChangedStart(double value) {
    // Intentional no-op: the undo stack is not part of this fake.
  }

  @override
  void onChanged(double value) {
    // Intentional no-op: the values are not part of this fake.
  }

  @override
  void onChangedEnd(double value) {
    // Intentional no-op: the preview is not part of this fake.
  }

  @override
  String toString({DiagnosticLevel minLevel = .info}) => '_FakeTuneEditor';
}

class _TuneEditorKey extends LabeledGlobalKey<TuneEditorState> {
  _TuneEditorKey(this.currentState) : super(null);

  @override
  final TuneEditorState currentState;
}

class _FakeEditor extends Fake implements ProImageEditorState {
  _FakeEditor(TuneEditorState tuneEditor)
    : tuneEditor = _TuneEditorKey(tuneEditor);

  @override
  final GlobalKey<TuneEditorState> tuneEditor;

  @override
  String toString({DiagnosticLevel minLevel = .info}) => '_FakeEditor';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final l10n = lookupAppLocalizations(const Locale('en'));

  Future<VideoEditorTuneBloc> pumpBar(
    WidgetTester tester, {
    TuneEditorState? tuneEditor,
  }) async {
    final bloc = VideoEditorTuneBloc();
    addTearDown(bloc.close);
    final bodySizeNotifier = ValueNotifier(Size.zero);
    addTearDown(bodySizeNotifier.dispose);
    final zoomNotifier = ValueNotifier(Matrix4.identity());
    addTearDown(zoomNotifier.dispose);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider.value(
          value: bloc,
          child: VideoEditorScope(
            editorKey: GlobalKey(),
            editorOverride: tuneEditor == null ? null : _FakeEditor(tuneEditor),
            removeAreaKey: GlobalKey(),
            onOpenCamera: () {},
            onAddStickers: () {},
            onOpenClipsEditor: () {},
            onOpenMusicLibrary: () {},
            onOpenVoiceOver: () {},
            onOpenCaptions: () {},
            onOpenEffects: () {},
            onAddEditTextLayer: ([_]) async => null,
            originalClipAspectRatio: 9 / 16,
            bodySizeNotifier: bodySizeNotifier,
            zoomMatrixNotifier: zoomNotifier,
            playTimeNotifier: ValueNotifier(Duration.zero),
            playheadAdvancingNotifier: ValueNotifier<bool>(false),
            fromLibrary: false,
            child: const Scaffold(body: VideoEditorTuneBottomBar()),
          ),
        ),
      ),
    );
    await tester.pump();
    return bloc;
  }

  group(VideoEditorTuneBottomBar, () {
    testWidgets('renders a slider and the leading adjustment chips', (
      tester,
    ) async {
      await pumpBar(tester);

      // The chips live in a lazy horizontal list, so only the leading ones
      // are laid out; the full set is asserted in the bloc test.
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text(l10n.videoEditorTuneBrightness), findsOneWidget);
      expect(find.text(l10n.videoEditorTuneContrast), findsOneWidget);
    });

    testWidgets('scrolling the chip list reveals the trailing adjustment', (
      tester,
    ) async {
      // Narrow the surface so the chips overflow and the trailing one starts
      // offscreen, independent of chip count and font-load-dependent widths.
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await pumpBar(tester);
      expect(find.text(l10n.videoEditorTuneSharpen), findsNothing);

      await tester.dragUntilVisible(
        find.text(l10n.videoEditorTuneSharpen),
        find.byType(ListView),
        const Offset(-120, 0),
      );

      expect(find.text(l10n.videoEditorTuneSharpen), findsOneWidget);
    });

    testWidgets('selecting a chip updates the bloc selected index', (
      tester,
    ) async {
      final bloc = await pumpBar(tester);
      expect(bloc.state.selectedIndex, 0);

      // Contrast is the second adjustment.
      await tester.tap(find.text(l10n.videoEditorTuneContrast));
      await tester.pump();

      expect(bloc.state.selectedIndex, 1);
      expect(
        bloc.state.selectedAdjustment.id,
        VideoEditorConstants.tuneAdjustments[1].id,
      );
    });

    testWidgets('dragging the slider changes the selected value', (
      tester,
    ) async {
      final bloc = await pumpBar(tester);
      expect(bloc.state.valueOf(bloc.state.selectedAdjustment.id), 0);

      await tester.drag(find.byType(Slider), const Offset(60, 0));
      await tester.pump();

      expect(bloc.state.valueOf(bloc.state.selectedAdjustment.id), isNot(0));
    });

    group('Color section', () {
      testWidgets('the Color chip opens the band swatches and their sliders', (
        tester,
      ) async {
        final bloc = await pumpBar(tester);

        await tester.dragUntilVisible(
          find.text(l10n.videoEditorTuneColor),
          find.byType(ListView),
          const Offset(-200, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorTuneColor));
        await tester.pumpAndSettle();

        expect(bloc.state.section, VideoEditorTuneSection.color);
        expect(find.byType(VideoEditorTuneColorPanel), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.videoEditorTuneColorAqua), findsOne);
        expect(find.byType(Slider), findsNWidgets(3));
        expect(find.text(l10n.videoEditorTuneLightness), findsOneWidget);
      });

      testWidgets("a slider changes only the picked band's value", (
        tester,
      ) async {
        final bloc = await pumpBar(tester);
        bloc.add(const VideoEditorTuneColorBandSelected(AdjustColorBand.red));
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(l10n.videoEditorTuneColorBlue));
        await tester.pumpAndSettle();
        // The second slider is saturation.
        await tester.drag(find.byType(Slider).at(1), const Offset(-80, 0));
        await tester.pumpAndSettle();

        expect(bloc.state.colorBand, AdjustColorBand.blue);
        expect(bloc.state.valueOf('blueSaturation'), lessThan(0));
        expect(
          bloc.state.values.keys.where((kind) => kind != 'blueSaturation'),
          isEmpty,
        );
      });

      testWidgets('marks a changed band and the Color chip for screen readers', (
        tester,
      ) async {
        final bloc = await pumpBar(tester);
        bloc
          ..add(const VideoEditorTuneValueChanged(0.4, id: 'greenHue'))
          ..add(const VideoEditorTuneColorBandSelected(AdjustColorBand.red));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel(
            '${l10n.videoEditorTuneColorGreen}, ${l10n.videoEditorTuneChanged}',
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(l10n.videoEditorTuneColorRed),
          findsOneWidget,
        );
      });
    });

    group('Curve section', () {
      testWidgets('dragging the graph moves the nearest point of the curve', (
        tester,
      ) async {
        final bloc = await pumpBar(tester);
        bloc.add(
          const VideoEditorTuneCurveChannelSelected(AdjustCurveChannel.red),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VideoEditorTuneCurvePanel), findsOneWidget);

        final graph = tester.getRect(
          find
              .descendant(
                of: find.byType(VideoEditorTuneCurvePanel),
                matching: find.byType(CustomPaint),
              )
              .last,
        );
        // Grab the midtones point, in the middle, and pull it up.
        await tester.dragFrom(graph.center, const Offset(0, -30));
        await tester.pumpAndSettle();

        expect(bloc.state.valueOf('curveRedMidtones'), greaterThan(0));
        expect(bloc.state.valueOf('curveRgbMidtones'), 0);
        expect(bloc.state.section, VideoEditorTuneSection.curve);
      });

      testWidgets('a point near the straight line snaps onto it', (
        tester,
      ) async {
        final bloc = await pumpBar(tester);
        bloc.add(
          const VideoEditorTuneCurveChannelSelected(AdjustCurveChannel.rgb),
        );
        await tester.pumpAndSettle();

        final graph = tester.getRect(
          find
              .descendant(
                of: find.byType(VideoEditorTuneCurvePanel),
                matching: find.byType(CustomPaint),
              )
              .last,
        );
        // Up and back down to just beside the line.
        final gesture = await tester.startGesture(graph.center);
        await gesture.moveBy(const Offset(0, -40));
        await gesture.moveBy(const Offset(0, 39));
        await gesture.up();
        await tester.pumpAndSettle();

        expect(bloc.state.valueOf('curveRgbMidtones'), 0);
      });

      testWidgets('a screen reader raises a point a step at a time', (
        tester,
      ) async {
        final bloc = await pumpBar(tester);
        bloc.add(
          const VideoEditorTuneCurveChannelSelected(AdjustCurveChannel.blue),
        );
        await tester.pumpAndSettle();

        // The points are the graph painter's own semantics nodes.
        final midtones = find.semantics.byLabel(
          l10n.videoEditorTuneCurveMidtones,
        );
        final node = midtones.evaluate().single;
        expect(node.value, '50%');
        expect(node.increasedValue, '55%');
        tester.semantics.performAction(midtones, SemanticsAction.increase);
        await tester.pumpAndSettle();

        expect(bloc.state.valueOf('curveBlueMidtones'), closeTo(0.05, 1e-9));
      });

      testWidgets('fades between a section and the slider, each at its own '
          'height', (tester) async {
        final bloc = await pumpBar(tester);
        final curve = find.byType(VideoEditorTuneCurvePanel);
        double opacityOf(Finder controls) => tester
            .widget<FadeTransition>(
              find
                  .ancestor(of: controls, matching: find.byType(FadeTransition))
                  .first,
            )
            .opacity
            .value;

        bloc.add(const VideoEditorTuneCurveChannelSelected(.rgb));
        // The first pump only delivers the state.
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        expect(opacityOf(find.byType(Slider)), inExclusiveRange(0, 1));
        expect(tester.getSize(curve).height, VideoEditorTuneCurvePanel.height);

        await tester.pumpAndSettle();

        expect(find.byType(Slider), findsNothing);
        expect(opacityOf(curve), 1);

        bloc.add(const VideoEditorTuneAdjustmentSelected(0));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        expect(opacityOf(curve), inExclusiveRange(0, 1));
        expect(tester.getSize(curve).height, VideoEditorTuneCurvePanel.height);

        await tester.pumpAndSettle();

        expect(curve, findsNothing);
        expect(opacityOf(find.byType(Slider)), 1);
        expect(tester.takeException(), isNull);
      });

      testWidgets('leaves the slider at its value while it fades out', (
        tester,
      ) async {
        final bloc = await pumpBar(tester);
        final brightness = VideoEditorConstants.tuneAdjustments.first;
        bloc.add(VideoEditorTuneValueChanged(brightness.max));
        await tester.pumpAndSettle();

        bloc.add(const VideoEditorTuneCurveChannelSelected(.rgb));
        // The first pump only delivers the state.
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        final slider = tester.widget<Slider>(find.byType(Slider));
        expect(
          (slider.min, slider.value, slider.max),
          (brightness.min, brightness.max, brightness.max),
        );
      });

      testWidgets('fades through quick taps back and forth', (tester) async {
        final bloc = await pumpBar(tester);
        for (final event in const <VideoEditorTuneEvent>[
          VideoEditorTuneCurveChannelSelected(.rgb),
          VideoEditorTuneAdjustmentSelected(0),
          VideoEditorTuneCurveChannelSelected(.rgb),
        ]) {
          bloc.add(event);
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 60));
        }

        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(find.byType(VideoEditorTuneCurvePanel), findsOneWidget);
        expect(find.byType(Slider), findsNothing);
      });

      testWidgets('drops a slider drag that goes on after the section opens', (
        tester,
      ) async {
        final bloc = await pumpBar(tester);
        final drag = await tester.startGesture(
          tester.getCenter(find.byType(Slider)),
        );
        await drag.moveBy(const Offset(40, 0));
        await tester.pump();
        final values = bloc.state.values;
        expect(values, isNotEmpty);

        bloc.add(const VideoEditorTuneCurveChannelSelected(.rgb));
        await tester.pump();
        await tester.pump();
        await drag.moveBy(const Offset(40, 0));
        await tester.pump();

        expect(bloc.state.values, values);
        await drag.up();
        await tester.pumpAndSettle();
      });

      testWidgets('does not come back for a point drag that goes on after a '
          'slider chip is picked', (tester) async {
        final tuneEditor = _FakeTuneEditor();
        final bloc = await pumpBar(tester, tuneEditor: tuneEditor);
        bloc.add(const VideoEditorTuneCurveChannelSelected(.rgb));
        await tester.pumpAndSettle();
        final drag = await tester.startGesture(
          tester.getCenter(find.byType(VideoEditorTuneCurvePanel)),
        );
        await drag.moveBy(const Offset(0, -40));
        await tester.pump();
        await drag.moveBy(const Offset(0, -5));
        await tester.pump();
        final values = bloc.state.values;
        expect(values, isNotEmpty);
        expect(tuneEditor.selectedIndex, isNot(0));

        await tester.tap(find.text(l10n.videoEditorTuneBrightness));
        await tester.pump();
        await tester.pump();
        await drag.moveBy(const Offset(0, -5));
        await tester.pump();
        await drag.up();

        expect(bloc.state.section, VideoEditorTuneSection.slider);
        expect(bloc.state.values, values);
        // The next slider move goes to the adjustment selected there.
        expect(tuneEditor.selectedIndex, 0);
        await tester.pumpAndSettle();
      });

      testWidgets('the bar grows to fit the open section', (tester) async {
        expect(
          VideoEditorTuneBottomBar.heightFor(VideoEditorTuneSection.slider),
          VideoEditorConstants.bottomBarHeight,
        );
        expect(
          VideoEditorTuneBottomBar.heightFor(VideoEditorTuneSection.curve),
          greaterThan(
            VideoEditorTuneCurvePanel.height,
          ),
        );
        expect(
          VideoEditorTuneBottomBar.heightFor(VideoEditorTuneSection.color),
          greaterThan(VideoEditorTuneColorPanel.height),
        );
      });
    });
  });
}
