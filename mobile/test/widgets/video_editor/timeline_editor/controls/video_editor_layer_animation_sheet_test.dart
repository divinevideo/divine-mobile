// ABOUTME: Behavior tests for the layer enter/leave animation picker view.

import 'dart:ui' show Tristate;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/extensions/layer_animation_storage.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/layer_slide_point.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_layer_animation_sheet.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show Layer, PaintLayer, PaintMode, PaintedModel, ProImageEditorState;
import 'package:pro_video_editor/pro_video_editor.dart' as editor;

class _MockProImageEditorState extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockProImageEditorState';
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(LayerAnimationPickerView, () {
    late _LayerAnimationResult? result;
    late bool returned;

    Future<void> openPicker(
      WidgetTester tester, {
      List<editor.LayerAnimation> initialEnter = const [],
      List<editor.LayerAnimation> initialLeave = const [],
      List<editor.LayerAnimation> initialLoop = const [],
      bool allowTextReveal = false,
      bool allowDrawOn = false,
      int drawOnMaxDurationMs = 2000,
      double viewWidth = 500,
      double viewHeight = 1600,
      bool disableAnimations = false,
      ThemeData? theme,
      Offset? initialEnterPoint,
      Offset? initialLeavePoint,
      Offset layerAnchor = Offset.zero,
      bool canPickPoint = true,
      editor.AnimationPhase initialPhase = editor.AnimationPhase.animateIn,
    }) async {
      result = null;
      returned = false;
      // Tall viewport by default so the full picker (type tiles + curve wrap +
      // direction row + Done) fits without scrolling; individual tests shrink
      // it to exercise the scroll/pinned-Done behaviour.
      tester.view.physicalSize = Size(viewWidth, viewHeight);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: disableAnimations),
            child: child!,
          ),
          theme: theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context)
                      .push<_LayerAnimationResult>(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            body: LayerAnimationPickerView(
                              initialEnter: initialEnter,
                              initialLeave: initialLeave,
                              initialLoop: initialLoop,
                              allowTextReveal: allowTextReveal,
                              allowDrawOn: allowDrawOn,
                              drawOnMaxDurationMs: drawOnMaxDurationMs,
                              initialEnterPoint: initialEnterPoint,
                              initialLeavePoint: initialLeavePoint,
                              layerAnchor: layerAnchor,
                              canPickPoint: canPickPoint,
                              initialPhase: initialPhase,
                            ),
                          ),
                        ),
                      );
                  returned = true;
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      // The preview loops forever, so never pumpAndSettle — advance manually.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    testWidgets('stops preview loops when animations are disabled', (
      tester,
    ) async {
      await openPicker(tester, disableAnimations: true);

      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('keeps fade previews visible when animations are disabled', (
      tester,
    ) async {
      await openPicker(tester, disableAnimations: true);
      await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
      await tester.pump();

      final visibleFade = find.byWidgetPredicate(
        (widget) =>
            widget is Opacity && widget.opacity > 0 && widget.opacity < 1,
      );
      // The fade and the zoom both fade their placeholder.
      expect(visibleFade, findsNWidgets(2));
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('lists every animation type', (tester) async {
      await openPicker(tester);

      expect(find.text(l10n.videoEditorTransitionNone), findsOneWidget);
      expect(find.text(l10n.videoEditorLayerAnimationFade), findsOneWidget);
      expect(find.text(l10n.videoEditorTransitionSlide), findsOneWidget);
      expect(find.text(l10n.videoEditorLayerAnimationScale), findsOneWidget);
    });

    testWidgets('shows enter and leave toggles', (tester) async {
      await openPicker(tester);

      expect(find.text(l10n.videoEditorLayerAnimationEnter), findsOneWidget);
      expect(find.text(l10n.videoEditorLayerAnimationLeave), findsOneWidget);
    });

    testWidgets('picker chrome follows the light palette', (tester) async {
      await openPicker(tester, theme: VineTheme.lightTheme);

      const colors = VineTheme.lightColors;

      // Anchored on the two phase segments rather than "any box carrying this
      // token" — the sheet paints a dozen boxes in `containerLow`, so a
      // predicate over all of them stays green when a single site regresses.
      // Enter is the initially selected phase.
      final enter = _segmentDecoration(
        tester,
        l10n.videoEditorLayerAnimationEnter,
      );
      expect(enter.color, colors.controlSelectedFill);
      expect((enter.border! as Border).top.color, colors.accentBrand);

      final leave = _segmentDecoration(
        tester,
        l10n.videoEditorLayerAnimationLeave,
      );
      expect(leave.color, isNull);
      expect((leave.border! as Border).top.color, VineTheme.transparent);

      // The toggle these two segments sit in is the `containerLow` surface.
      final toggle = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text(l10n.videoEditorLayerAnimationEnter),
              matching: find.byType(DecoratedBox),
            )
            .last,
      );
      expect((toggle.decoration as BoxDecoration).color, colors.controlFill);
    });

    testWidgets(
      'type tiles carry the selected-control ring language in light mode',
      (tester) async {
        // Wide enough for the type row to build every tile.
        await openPicker(tester, theme: VineTheme.lightTheme, viewWidth: 1000);

        const colors = VineTheme.lightColors;
        // The type tiles are the only width-2 borders in this sheet, so the
        // rings can be asserted by predicate: "None" is selected initially,
        // while Fade/Slide/Scale/Zoom/Bounce/Wiggle/Spin/Flip are not.
        Finder tileRings(Color ring) => find.byWidgetPredicate((w) {
          if (w is! DecoratedBox || w.decoration is! BoxDecoration) {
            return false;
          }
          final border = (w.decoration as BoxDecoration).border;
          return border is Border &&
              border.top.width == 2 &&
              border.top.color == ring;
        });

        expect(tileRings(colors.accentBrand), findsOneWidget);
        expect(tileRings(colors.controlOutline), findsNWidgets(8));
      },
    );

    testWidgets('shows duration + curve even for None', (tester) async {
      await openPicker(tester);

      // "None" is selected initially — duration and curve are still shown so
      // the values persist when a type is picked.
      expect(find.text(l10n.videoEditorTransitionDuration), findsOneWidget);
      expect(find.text(l10n.videoEditorTransitionCurve), findsOneWidget);
      // Type-specific controls stay hidden for None.
      expect(find.text(l10n.videoEditorTransitionDirection), findsNothing);
      expect(find.text(l10n.videoEditorLayerAnimationScaleFrom), findsNothing);
    });

    testWidgets('returns no animations when None stays selected', (
      tester,
    ) async {
      await openPicker(tester);

      await tester.tap(find.text(l10n.videoEditorDoneLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(returned, isTrue);
      expect(result?.enter, isEmpty);
      expect(result?.leave, isEmpty);
    });

    testWidgets('builds an enter animation for the chosen type', (
      tester,
    ) async {
      await openPicker(tester);

      await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text(l10n.videoEditorDoneLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(result?.enter.single.type, editor.LayerAnimationType.fade);
      expect(result?.enter.single.phase, editor.AnimationPhase.animateIn);
      expect(result?.leave, isEmpty);
    });

    testWidgets('edits the leave phase independently of enter', (tester) async {
      await openPicker(
        tester,
        initialEnter: const [
          editor.LayerAnimation(
            type: editor.LayerAnimationType.fade,
            phase: editor.AnimationPhase.animateIn,
            duration: Duration(milliseconds: 400),
          ),
        ],
      );

      await tester.tap(find.text(l10n.videoEditorLayerAnimationLeave));
      await tester.pump();
      await tester.tap(find.text(l10n.videoEditorLayerAnimationScale));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text(l10n.videoEditorDoneLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(result?.enter.single.type, editor.LayerAnimationType.fade);
      expect(result?.leave.single.type, editor.LayerAnimationType.scale);
      expect(result?.leave.single.phase, editor.AnimationPhase.animateOut);
    });

    group('zoom', () {
      Future<void> tapDone(WidgetTester tester) async {
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      testWidgets('leaves towards the viewer, growing while it fades', (
        tester,
      ) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationLeave));
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorLayerAnimationZoom));
        await tester.pump();
        await tapDone(tester);

        expect(result?.leave.map((a) => a.type), [
          editor.LayerAnimationType.fade,
          editor.LayerAnimationType.scale,
        ]);
        expect(
          result?.leave.map((a) => a.phase),
          everyElement(editor.AnimationPhase.animateOut),
        );
        expect(result?.leave.last.scaleFrom, 3);
        expect(result?.enter, isEmpty);
      });

      testWidgets('takes the place of a scale and a fade', (tester) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorLayerAnimationScale));
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorLayerAnimationZoom));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          find.text(l10n.videoEditorLayerAnimationScaleFrom),
          findsNothing,
        );
        await tapDone(tester);

        expect(result?.enter.map((a) => a.type), [
          editor.LayerAnimationType.fade,
          editor.LayerAnimationType.scale,
        ]);
        expect(result?.enter.last.scaleFrom, 3);
      });

      testWidgets('gives way to a scale', (tester) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationZoom));
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorLayerAnimationScale));
        await tester.pump();
        await tapDone(tester);

        expect(result?.enter.single.type, editor.LayerAnimationType.scale);
        expect(result?.enter.single.scaleFrom, 0);
      });

      testWidgets('keeps the size it was opened with', (tester) async {
        await openPicker(
          tester,
          initialPhase: editor.AnimationPhase.animateOut,
          initialLeave: const [
            editor.LayerAnimation(
              type: editor.LayerAnimationType.fade,
              phase: editor.AnimationPhase.animateOut,
              duration: Duration(milliseconds: 700),
            ),
            editor.LayerAnimation(
              type: editor.LayerAnimationType.scale,
              phase: editor.AnimationPhase.animateOut,
              duration: Duration(milliseconds: 700),
              scaleFrom: 2.5,
            ),
          ],
        );

        expect(find.text(l10n.videoEditorDropsSizeLabel), findsOneWidget);
        expect(find.text('250%'), findsOneWidget);
        await tapDone(tester);

        expect(result?.leave.map((a) => a.type), [
          editor.LayerAnimationType.fade,
          editor.LayerAnimationType.scale,
        ]);
        expect(result?.leave.last.scaleFrom, 2.5);
        expect(
          result?.leave.last.duration,
          const Duration(milliseconds: 700),
        );
      });

      testWidgets('grows as far as the slider says', (tester) async {
        await openPicker(tester);
        await tester.tap(find.text(l10n.videoEditorLayerAnimationZoom));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        tester
            .widgetList<DivineSlider>(find.byType(DivineSlider))
            .last
            .onChanged!(500);
        await tester.pump();
        expect(find.text('500%'), findsOneWidget);
        await tapDone(tester);

        expect(result?.enter.last.scaleFrom, 5);
      });

      testWidgets('is not offered in a loop', (tester) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationLoop));
        await tester.pump();

        expect(find.text(l10n.videoEditorLayerAnimationZoom), findsNothing);
      });
    });

    group('loop', () {
      testWidgets('offers a wiggle, a hop, a pulse and a spin', (tester) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationLoop));
        await tester.pump();

        expect(find.text(l10n.videoEditorLayerAnimationWiggle), findsOneWidget);
        expect(find.text(l10n.videoEditorLayerAnimationBounce), findsOneWidget);
        expect(find.text(l10n.videoEditorLayerAnimationPulse), findsOneWidget);
        expect(find.text(l10n.videoEditorTransitionSpin), findsOneWidget);
        expect(find.text(l10n.videoEditorLayerAnimationFade), findsNothing);
        expect(find.text(l10n.videoEditorTransitionSlide), findsNothing);
        expect(find.text(l10n.videoEditorTransitionFlip), findsNothing);
      });

      testWidgets('builds a spin that turns on at an even pace', (
        tester,
      ) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationLoop));
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorTransitionSpin));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('360°'), findsOneWidget);
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final spin = result!.loop.single;
        expect(spin.type, editor.LayerAnimationType.spin);
        expect(spin.curve, editor.AnimationCurve.linear);
        expect(spin.duration, const Duration(milliseconds: 1800));
        expect(spin.turns, 1);
      });

      testWidgets('builds a wiggle that swings like a pendulum', (
        tester,
      ) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationLoop));
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorLayerAnimationWiggle));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          find.text(l10n.videoEditorLayerAnimationWiggleAngle),
          findsOneWidget,
        );
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final wiggle = result!.loop.single;
        expect(wiggle.type, editor.LayerAnimationType.wiggle);
        expect(wiggle.phase, editor.AnimationPhase.loop);
        expect(wiggle.curve, editor.AnimationCurve.easeIn);
        expect(wiggle.wiggleAngle, editor.LayerAnimation.defaultWiggleAngle);
        expect(result!.enter, isEmpty);
        expect(result!.leave, isEmpty);
      });

      testWidgets('keeps the loop it was opened with', (tester) async {
        const bounce = editor.LayerAnimation(
          type: editor.LayerAnimationType.bounce,
          phase: editor.AnimationPhase.loop,
          duration: Duration(milliseconds: 700),
          curve: editor.AnimationCurve.easeIn,
          bounceHeight: 1.2,
        );
        await openPicker(tester, initialLoop: const [bounce]);

        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(result!.loop, [bounce]);
      });
    });

    group('text reveals', () {
      testWidgets('are not offered for another layer', (tester) async {
        await openPicker(tester, viewWidth: 800);

        expect(
          find.text(l10n.videoEditorLayerAnimationTypewriter),
          findsNothing,
        );
      });

      testWidgets('are offered for a text layer', (tester) async {
        await openPicker(tester, viewWidth: 800, allowTextReveal: true);

        expect(
          find.text(l10n.videoEditorLayerAnimationTypewriter),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoEditorLayerAnimationWordByWord),
          findsOneWidget,
        );
      });

      testWidgets('type at an even pace and exclude each other', (
        tester,
      ) async {
        await openPicker(tester, viewWidth: 800, allowTextReveal: true);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationTypewriter));
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorLayerAnimationWordByWord));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final reveal = result!.enter.single;
        expect(reveal.type, editor.LayerAnimationType.wordByWord);
        expect(reveal.curve, editor.AnimationCurve.linear);
        expect(reveal.duration, const Duration(seconds: 1));
      });
    });

    group('draw on', () {
      testWidgets('is not offered for another layer', (tester) async {
        await openPicker(tester, viewWidth: 800, allowTextReveal: true);

        expect(find.text(l10n.videoEditorLayerAnimationDrawOn), findsNothing);
      });

      testWidgets('comes first, right after None', (tester) async {
        await openPicker(tester, viewWidth: 800, allowDrawOn: true);

        double left(String label) => tester.getTopLeft(find.text(label)).dx;
        final none = left(l10n.videoEditorTransitionNone);
        final drawOn = left(l10n.videoEditorLayerAnimationDrawOn);
        final fade = left(l10n.videoEditorLayerAnimationFade);

        expect(none, lessThan(drawOn));
        expect(drawOn, lessThan(fade));
      });

      testWidgets('draws a drawing at an even pace', (tester) async {
        await openPicker(tester, viewWidth: 800, allowDrawOn: true);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationDrawOn));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final drawOn = result!.enter.single;
        expect(drawOn.type, editor.LayerAnimationType.drawOn);
        expect(drawOn.curve, editor.AnimationCurve.linear);
        expect(drawOn.duration, const Duration(seconds: 1));
      });

      group('duration', () {
        /// Drags the duration slider past its end, so it lands on its maximum
        /// whatever the surface width, and confirms the picker.
        Future<void> slideToMaxAndConfirm(WidgetTester tester) async {
          final slider = find.byType(DivineSlider);
          await tester.drag(
            slider,
            Offset(tester.getSize(slider).width * 2, 0),
          );
          await tester.pump();
          await tester.tap(find.text(l10n.videoEditorDoneLabel));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
        }

        testWidgets('lets a drawing draw itself as long as it shows', (
          tester,
        ) async {
          await openPicker(
            tester,
            viewWidth: 800,
            allowDrawOn: true,
            drawOnMaxDurationMs: 6300,
          );

          await tester.tap(find.text(l10n.videoEditorLayerAnimationDrawOn));
          await tester.pump();
          await slideToMaxAndConfirm(tester);

          expect(
            result!.enter.single.duration,
            const Duration(milliseconds: 6300),
          );
        });

        testWidgets('keeps every other effect to two seconds', (tester) async {
          await openPicker(
            tester,
            viewWidth: 800,
            allowDrawOn: true,
            drawOnMaxDurationMs: 6300,
          );

          await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
          await tester.pump();
          await slideToMaxAndConfirm(tester);

          expect(result!.enter.single.duration, const Duration(seconds: 2));
        });

        testWidgets('never offers less than two seconds', (tester) async {
          await openPicker(
            tester,
            viewWidth: 800,
            allowDrawOn: true,
            drawOnMaxDurationMs: 500,
          );

          await tester.tap(find.text(l10n.videoEditorLayerAnimationDrawOn));
          await tester.pump();
          await slideToMaxAndConfirm(tester);

          expect(result!.enter.single.duration, const Duration(seconds: 2));
        });

        testWidgets('cuts a long phase back once the draw-on is dropped', (
          tester,
        ) async {
          const long = Duration(milliseconds: 5000);
          await openPicker(
            tester,
            viewWidth: 800,
            allowDrawOn: true,
            drawOnMaxDurationMs: 6300,
            initialEnter: const [
              editor.LayerAnimation(
                type: editor.LayerAnimationType.fade,
                phase: editor.AnimationPhase.animateIn,
                duration: long,
              ),
              editor.LayerAnimation(
                type: editor.LayerAnimationType.drawOn,
                phase: editor.AnimationPhase.animateIn,
                duration: long,
              ),
            ],
          );

          await tester.tap(find.text(l10n.videoEditorLayerAnimationDrawOn));
          await tester.pump();
          await tester.tap(find.text(l10n.videoEditorDoneLabel));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));

          final fade = result!.enter.single;
          expect(fade.type, editor.LayerAnimationType.fade);
          expect(fade.duration, const Duration(seconds: 2));
        });
      });

      testWidgets('is not offered in a loop', (tester) async {
        await openPicker(tester, viewWidth: 800, allowDrawOn: true);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationLoop));
        await tester.pump();

        expect(find.text(l10n.videoEditorLayerAnimationDrawOn), findsNothing);
      });
    });

    testWidgets('lands a first bounce with a bounce curve', (tester) async {
      await openPicker(tester);

      await tester.tap(find.text(l10n.videoEditorLayerAnimationBounce));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        find.text(l10n.videoEditorLayerAnimationBounceHeight),
        findsOneWidget,
      );
      await tester.tap(find.text(l10n.videoEditorDoneLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final bounce = result!.enter.single;
      expect(bounce.type, editor.LayerAnimationType.bounce);
      expect(bounce.curve, editor.AnimationCurve.bounceOut);
      expect(bounce.bounceHeight, editor.LayerAnimation.defaultBounceHeight);
    });

    testWidgets('keeps the timing chosen for the effects already there', (
      tester,
    ) async {
      await openPicker(tester);

      await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
      await tester.pump();
      await tester.tap(find.text(l10n.videoEditorLayerAnimationBounce));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text(l10n.videoEditorDoneLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(result!.enter.map((a) => a.curve).toSet(), {
        editor.AnimationCurve.easeOut,
      });
    });

    group('spin and flip', () {
      // Wide enough for every enter tile to be built in the type row.
      Future<void> openWide(
        WidgetTester tester, {
        List<editor.LayerAnimation> initialEnter = const [],
      }) => openPicker(tester, viewWidth: 1000, initialEnter: initialEnter);

      Future<void> done(WidgetTester tester) async {
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      testWidgets('spins into place once around', (tester) async {
        await openWide(tester);

        await tester.tap(find.text(l10n.videoEditorTransitionSpin));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('360°'), findsOneWidget);
        await done(tester);

        final spin = result!.enter.single;
        expect(spin.type, editor.LayerAnimationType.spin);
        expect(spin.turns, 1);
        expect(spin.flipAxis, isNull);
        expect(spin.curve, editor.AnimationCurve.easeOutCubic);
      });

      testWidgets('flips a quarter turn sideways, or over on request', (
        tester,
      ) async {
        await openWide(tester);

        await tester.tap(find.text(l10n.videoEditorTransitionFlip));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('90°'), findsOneWidget);
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorLayerAnimationFlipOver),
        );
        await tester.pump();
        await done(tester);

        final flip = result!.enter.single;
        expect(flip.type, editor.LayerAnimationType.flip);
        expect(flip.turns, 0.25);
        expect(flip.flipAxis, editor.FlipAxis.horizontal);
      });

      testWidgets('keeps the turns and axis it was opened with', (
        tester,
      ) async {
        const flip = editor.LayerAnimation(
          type: editor.LayerAnimationType.flip,
          phase: editor.AnimationPhase.animateIn,
          duration: Duration(milliseconds: 500),
          curve: editor.AnimationCurve.easeOut,
          turns: 2,
          flipAxis: editor.FlipAxis.horizontal,
        );
        await openWide(tester, initialEnter: const [flip]);

        expect(find.text('720°'), findsOneWidget);
        await done(tester);

        expect(result!.enter, [flip]);
      });
    });

    testWidgets('shows direction options for a slide, not a fade', (
      tester,
    ) async {
      await openPicker(tester);

      await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text(l10n.videoEditorTransitionDirection), findsNothing);

      await tester.tap(find.text(l10n.videoEditorTransitionSlide));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text(l10n.videoEditorTransitionDirection), findsOneWidget);
    });

    testWidgets('shows the scale-from control only for scale', (tester) async {
      await openPicker(tester);

      await tester.tap(find.text(l10n.videoEditorLayerAnimationScale));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        find.text(l10n.videoEditorLayerAnimationScaleFrom),
        findsOneWidget,
      );
    });

    testWidgets('carries the chosen slide direction into the result', (
      tester,
    ) async {
      await openPicker(tester);

      await tester.tap(find.text(l10n.videoEditorTransitionSlide));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is DivineIcon && w.icon == DivineIconName.arrowUp,
        ),
      );
      await tester.pump();
      await tester.tap(find.text(l10n.videoEditorDoneLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(result?.enter.single.type, editor.LayerAnimationType.slide);
      expect(result?.enter.single.slideDirection, editor.SlideDirection.top);
    });

    testWidgets('combines fade and slide into one phase', (tester) async {
      await openPicker(tester);

      await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
      await tester.pump();
      await tester.tap(find.text(l10n.videoEditorTransitionSlide));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text(l10n.videoEditorDoneLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        result?.enter.map((a) => a.type),
        containsAll(<editor.LayerAnimationType>[
          editor.LayerAnimationType.fade,
          editor.LayerAnimationType.slide,
        ]),
      );
      expect(result?.enter, hasLength(2));
      expect(
        result?.enter.every((a) => a.phase == editor.AnimationPhase.animateIn),
        isTrue,
      );
      expect(result?.leave, isEmpty);
    });

    testWidgets('toggling a selected type removes it', (tester) async {
      await openPicker(tester);

      await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
      await tester.pump();
      await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text(l10n.videoEditorDoneLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(result?.enter, isEmpty);
    });

    testWidgets('keeps Done reachable on a short viewport with slide + scale', (
      tester,
    ) async {
      // Short enough that the tallest combination (slide + scale shows both the
      // direction and scale-from rows) overflows the body and must scroll.
      await openPicker(tester, viewHeight: 620);

      await tester.tap(find.text(l10n.videoEditorTransitionSlide));
      await tester.pump();
      await tester.tap(find.text(l10n.videoEditorLayerAnimationScale));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Done is pinned below the scrollable controls, so it stays hittable even
      // though the controls overflow the viewport.
      await tester.tap(find.text(l10n.videoEditorDoneLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(returned, isTrue);
      expect(
        result?.enter.map((a) => a.type),
        containsAll(<editor.LayerAnimationType>[
          editor.LayerAnimationType.slide,
          editor.LayerAnimationType.scale,
        ]),
      );
    });

    testWidgets('a type tile announces its label once, not twice', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openPicker(tester);

      // The tile keeps an explicit Semantics(label:) and a visible Text(label).
      // The text is excluded from semantics so the merged node reads the label
      // once — "Fade", not "Fade\nFade".
      final node = tester.getSemantics(
        find.text(l10n.videoEditorLayerAnimationFade),
      );
      expect(node.label, l10n.videoEditorLayerAnimationFade);

      handle.dispose();
    });
    group('custom slide point', () {
      Finder customChip() =>
          find.bySemanticsLabel(l10n.videoEditorLayerAnimationCustomPoint);

      Finder edgeChip() =>
          find.bySemanticsLabel(l10n.videoEditorTransitionDirectionLeft);

      testWidgets('offers a point of your own beside the four edges', (
        tester,
      ) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorTransitionSlide));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(customChip(), findsOneWidget);
      });

      // A point is placed on the canvas, so with no canvas to place it on the
      // option is hidden rather than offered as a dead end.
      testWidgets('hides the option when there is no canvas', (tester) async {
        await openPicker(tester, canPickPoint: false);

        await tester.tap(find.text(l10n.videoEditorTransitionSlide));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(customChip(), findsNothing);
        expect(edgeChip(), findsOneWidget);
      });

      testWidgets('offers the option only while slide is selected', (
        tester,
      ) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(customChip(), findsNothing);

        await tester.tap(find.text(l10n.videoEditorTransitionSlide));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(customChip(), findsOneWidget);
      });

      // The sheet sits on top of the canvas the point is placed on, so it closes
      // and asks its caller to hand over — carrying the edits made so far.
      testWidgets('closes to the point picker, keeping the edits so far', (
        tester,
      ) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorTransitionSlide));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(customChip());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(returned, isTrue);
        expect(result?.pickPoint, isTrue);
        expect(result?.phase, editor.AnimationPhase.animateIn);
        expect(result?.enter.single.type, editor.LayerAnimationType.slide);
      });

      testWidgets('hands over on the phase being edited', (tester) async {
        await openPicker(tester);

        await tester.tap(find.text(l10n.videoEditorLayerAnimationLeave));
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorTransitionSlide));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(customChip());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(result?.phase, editor.AnimationPhase.animateOut);
      });

      testWidgets('a placed point deselects the edge chips', (tester) async {
        await openPicker(
          tester,
          initialEnter: const [
            editor.LayerAnimation(
              type: editor.LayerAnimationType.slide,
              phase: editor.AnimationPhase.animateIn,
              duration: Duration(milliseconds: 400),
              slideDirection: editor.SlideDirection.left,
            ),
          ],
          initialEnterPoint: const Offset(-0.25, 0.25),
        );

        expect(
          tester.getSemantics(customChip()).flagsCollection.isSelected,
          Tristate.isTrue,
        );
        expect(
          tester.getSemantics(edgeChip()).flagsCollection.isSelected,
          Tristate.isFalse,
        );
      });

      // The two are alternatives, so picking an edge is how the custom point is
      // deselected again — there is no separate clear.
      testWidgets('picking an edge again drops the point', (tester) async {
        await openPicker(
          tester,
          initialEnter: const [
            editor.LayerAnimation(
              type: editor.LayerAnimationType.slide,
              phase: editor.AnimationPhase.animateIn,
              duration: Duration(milliseconds: 400),
              slideDirection: editor.SlideDirection.right,
            ),
          ],
          initialEnterPoint: const Offset(-0.25, 0.25),
        );

        await tester.tap(edgeChip());
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(result?.enterPoint, isNull);
        expect(
          result?.enter.single.slideDirection,
          editor.SlideDirection.left,
        );
      });

      // pro_image_editor requires a direction on every slide and drives its own
      // preview from it, so the closest edge to the point is carried alongside.
      testWidgets('carries the edge the point leans towards', (tester) async {
        await openPicker(
          tester,
          initialEnter: const [
            editor.LayerAnimation(
              type: editor.LayerAnimationType.slide,
              phase: editor.AnimationPhase.animateIn,
              duration: Duration(milliseconds: 400),
              slideDirection: editor.SlideDirection.left,
            ),
          ],
          // Well below the layer's resting place, barely to the left of it.
          initialEnterPoint: const Offset(-0.05, 0.4),
        );

        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(
          result?.enter.single.slideDirection,
          editor.SlideDirection.bottom,
        );
        expect(result?.enterPoint, const Offset(-0.05, 0.4));
      });

      // A point means nothing to a fade, so dropping the slide drops the point
      // rather than leaving an origin nothing reads.
      testWidgets('a phase that stops sliding hands back no point', (
        tester,
      ) async {
        await openPicker(
          tester,
          initialEnter: const [
            editor.LayerAnimation(
              type: editor.LayerAnimationType.slide,
              phase: editor.AnimationPhase.animateIn,
              duration: Duration(milliseconds: 400),
              slideDirection: editor.SlideDirection.left,
            ),
          ],
          initialEnterPoint: const Offset(-0.25, 0.25),
        );

        await tester.tap(find.text(l10n.videoEditorTransitionSlide));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(result?.enter, isEmpty);
      });
    });
  });

  group('editLayerAnimation', () {
    const total = Duration(seconds: 5);
    const leaveFade = editor.LayerAnimation(
      type: editor.LayerAnimationType.fade,
      phase: editor.AnimationPhase.animateOut,
      duration: Duration(milliseconds: 300),
    );

    late _MockProImageEditorState mockEditor;

    setUp(() {
      mockEditor = _MockProImageEditorState();
      when(
        () => mockEditor.addHistory(layers: any(named: 'layers')),
      ).thenAnswer((_) {});
    });

    late VideoEditorMainBloc mainBloc;

    setUp(() {
      mainBloc = VideoEditorMainBloc();
      addTearDown(mainBloc.close);
    });

    /// The canvas body the picker maps a touch against. Sized and positioned
    /// so its centre is the canvas centre — the fraction `Offset.zero`.
    const canvasBody = Rect.fromLTWH(0, 0, 400, 600);

    Future<void> openEditor(
      WidgetTester tester,
      Layer layer, {
      bool withCanvas = false,
      double viewWidth = 500,
    }) async {
      when(() => mockEditor.activeLayers).thenReturn([layer]);
      tester.view.physicalSize = Size(viewWidth, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final canvasBodyKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider<VideoEditorMainBloc>.value(
            value: mainBloc,
            child: VideoEditorScope(
              editorKey: GlobalKey(),
              removeAreaKey: GlobalKey(),
              canvasBodyKey: withCanvas ? canvasBodyKey : null,
              originalClipAspectRatio: 9 / 16,
              bodySizeNotifier: ValueNotifier(const Size(400, 600)),
              zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
              playTimeNotifier: ValueNotifier(Duration.zero),
              playheadAdvancingNotifier: ValueNotifier<bool>(false),
              fromLibrary: false,
              onOpenCamera: () {},
              onOpenClipsEditor: () {},
              onAddStickers: () {},
              onAddEditTextLayer: ([layer]) async => null,
              onOpenMusicLibrary: () {},
              onOpenVoiceOver: () {},
              onOpenCaptions: () {},
              onOpenEffects: () {},
              editorOverride: mockEditor,
              child: Scaffold(
                body: Stack(
                  children: [
                    Positioned.fromRect(
                      rect: canvasBody,
                      child: SizedBox(key: canvasBodyKey),
                    ),
                    Builder(
                      builder: (context) => ElevatedButton(
                        onPressed: () => editLayerAnimation(
                          context,
                          layer,
                          totalDuration: total,
                        ),
                        child: const Text('open'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      // The preview loops forever, so never pumpAndSettle — advance manually.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    Future<void> tapDone(WidgetTester tester) async {
      await tester.tap(find.text(l10n.videoEditorDoneLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    List<Layer> capturedLayers() {
      final result = verify(
        () => mockEditor.addHistory(layers: captureAny(named: 'layers')),
      )..called(1);
      return result.captured.single as List<Layer>;
    }

    testWidgets('writes a loop onto the layer', (tester) async {
      await openEditor(tester, Layer(id: 'l1'));

      await tester.tap(find.text(l10n.videoEditorLayerAnimationLoop));
      await tester.pump();
      await tester.tap(find.text(l10n.videoEditorLayerAnimationPulse));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tapDone(tester);

      final pulse = capturedLayers().single.divineLoopAnimations.single;
      expect(pulse.type, editor.LayerAnimationType.scale);
      expect(pulse.scaleFrom, 0.8);
    });

    testWidgets('anchors endTime to the window when a leave is added', (
      tester,
    ) async {
      await openEditor(tester, Layer(id: 'l1'));

      await tester.tap(find.text(l10n.videoEditorLayerAnimationLeave));
      await tester.pump();
      await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tapDone(tester);

      expect(capturedLayers().single.endTime, equals(total));
    });

    testWidgets('clears endTime to null when the leave is removed', (
      tester,
    ) async {
      // Untrimmed layer previously anchored to the window for a leave
      // animation; removing the leave must drop the stale end back to null so
      // copyWith's `endTime ?? this.endTime` can't keep it pinned.
      final layer = Layer(id: 'l1', animations: [leaveFade].toLayerAnimations())
        ..endTime = total;
      await openEditor(tester, layer);

      await tester.tap(find.text(l10n.videoEditorLayerAnimationLeave));
      await tester.pump();
      await tester.tap(find.text(l10n.videoEditorTransitionNone));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tapDone(tester);

      expect(capturedLayers().single.endTime, isNull);
    });

    testWidgets('preserves a genuine trim when only an enter is added', (
      tester,
    ) async {
      // A layer trimmed to 2s (< total) gets an enter-only animation. Because
      // totalDuration is the true video length (not the layer's own end), the
      // 2s trim reads as a real trim and survives — it isn't mistaken for a
      // stale full-length anchor and dropped.
      final layer = Layer(id: 'l1')..endTime = const Duration(seconds: 2);
      await openEditor(tester, layer);

      await tester.tap(find.text(l10n.videoEditorLayerAnimationFade));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tapDone(tester);

      expect(
        capturedLayers().single.endTime,
        equals(const Duration(seconds: 2)),
      );
    });

    testWidgets('lets a drawing draw itself for as long as it shows', (
      tester,
    ) async {
      final drawing = PaintLayer(
        id: 'd1',
        rawSize: const Size(10, 10),
        opacity: 1,
        item: PaintedModel(
          mode: PaintMode.freeStyle,
          offsets: const [Offset.zero, Offset(10, 10)],
          erasedOffsets: const [],
          color: const Color(0xFFFF0000),
          strokeWidth: 6,
          opacity: 1,
        ),
        startTime: const Duration(seconds: 1),
        endTime: const Duration(milliseconds: 4505),
      );
      await openEditor(tester, drawing, viewWidth: 800);

      await tester.tap(find.text(l10n.videoEditorLayerAnimationDrawOn));
      await tester.pump();
      final slider = find.byType(DivineSlider);
      await tester.drag(slider, Offset(tester.getSize(slider).width * 2, 0));
      await tester.pump();
      await tapDone(tester);

      // On screen from 1 s to 4.505 s, rounded down to the slider's step.
      expect(
        capturedLayers().single.divineEnterAnimations.single.duration,
        const Duration(milliseconds: 3500),
      );
    });

    group('custom slide point', () {
      /// Walks the whole hand-over: pick Slide, ask for a point, tap the
      /// canvas, confirm, then close the sheet that comes back.
      Future<void> placePoint(WidgetTester tester, Offset at) async {
        await tester.tap(find.text(l10n.videoEditorTransitionSlide));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorLayerAnimationCustomPoint),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.tapAt(at);
        await tester.pump();
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorDoneLabel).last,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      testWidgets('stores the placed point on the layer meta', (tester) async {
        await openEditor(tester, Layer(id: 'l1'), withCanvas: true);

        await placePoint(tester, canvasBody.center);
        await tapDone(tester);

        expect(
          LayerSlidePoints.of(capturedLayers().single).enter,
          equals(Offset.zero),
        );
      });

      // The point rides along on the animation as well, in canvas pixels, so
      // the editor's own preview travels the path the export will.
      testWidgets('writes the point onto the slide animation too', (
        tester,
      ) async {
        await openEditor(tester, Layer(id: 'l1'), withCanvas: true);

        await placePoint(tester, canvasBody.center);
        await tapDone(tester);

        final slide = capturedLayers().single.animations.singleWhere(
          (a) => a.slideFrom != null,
        );
        expect(slide.slideFrom, equals(Offset.zero));
      });

      testWidgets('gives the canvas the screen while the point is placed', (
        tester,
      ) async {
        await openEditor(tester, Layer(id: 'l1'), withCanvas: true);

        await tester.tap(find.text(l10n.videoEditorTransitionSlide));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorLayerAnimationCustomPoint),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(mainBloc.state.isPlacingSlidePoint, isTrue);

        await tester.tapAt(canvasBody.center);
        await tester.pump();
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorDoneLabel).last,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(mainBloc.state.isPlacingSlidePoint, isFalse);
      });

      // Cancelling leaves the phase's origin alone — including the absence of
      // one, which is what deselects the custom option again.
      testWidgets('a cancelled placement stores no point', (tester) async {
        await openEditor(tester, Layer(id: 'l1'), withCanvas: true);

        await tester.tap(find.text(l10n.videoEditorTransitionSlide));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorLayerAnimationCustomPoint),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.tapAt(canvasBody.center);
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.commonCancel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tapDone(tester);

        expect(LayerSlidePoints.of(capturedLayers().single).isEmpty, isTrue);
        expect(mainBloc.state.isPlacingSlidePoint, isFalse);
      });

      // Without a canvas the option is never offered, so the editor stays in
      // its normal layout rather than collapsing for a picker that can't open.
      testWidgets('offers nothing to place when there is no canvas', (
        tester,
      ) async {
        await openEditor(tester, Layer(id: 'l1'));

        await tester.tap(find.text(l10n.videoEditorTransitionSlide));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(
          find.bySemanticsLabel(l10n.videoEditorLayerAnimationCustomPoint),
          findsNothing,
        );
        expect(mainBloc.state.isPlacingSlidePoint, isFalse);
      });
    });
  });
}

typedef _LayerAnimationResult = ({
  List<editor.LayerAnimation> enter,
  List<editor.LayerAnimation> leave,
  List<editor.LayerAnimation> loop,
  Offset? enterPoint,
  Offset? leavePoint,
  editor.AnimationPhase phase,
  bool pickPoint,
});

/// The decoration of the phase segment labelled [label].
BoxDecoration _segmentDecoration(WidgetTester tester, String label) {
  final container = tester.widget<Container>(
    find.ancestor(of: find.text(label), matching: find.byType(Container)).first,
  );
  return container.decoration! as BoxDecoration;
}
