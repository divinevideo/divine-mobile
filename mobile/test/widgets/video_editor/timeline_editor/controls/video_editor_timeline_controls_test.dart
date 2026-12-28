// ABOUTME: Widget tests for VideoEditorTimelineControls.
// ABOUTME: Verifies optional buttons and callback invocation.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_action_bar.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_controls.dart';

import '../../../../helpers/video_editor_tool_icons.dart';

void main() {
  group(VideoEditorTimelineControls, () {
    testWidgets('renders done and configured optional controls', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onDelete: () {},
              onDuplicated: () {},
              onDone: () {},
            ),
          ),
        ),
      );

      expect(find.text('Delete'), findsOneWidget);
      expect(find.text('Duplicate'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Split'), findsNothing);
    });

    testWidgets('gives every tool an icon of its own', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onDelete: () {},
              onEdit: () {},
              onFitClips: () {},
              onFade: () {},
              onDucking: () {},
              onVoiceEffect: () {},
              onEqualizer: () {},
              onDuplicated: () {},
              onSplit: () {},
              onSeparate: () {},
              onFreezeFrame: () {},
              onDetach: () {},
              onReattach: () {},
              onBackdrop: () {},
              onAnimate: () {},
              onKeyframes: () {},
              onTrack: () {},
              onStyles: () {},
              onSpeed: () {},
              onTransform: () {},
              onChromaKey: () {},
              onShapeMask: () {},
              onOpacity: () {},
              onBlendMode: () {},
              onReversed: () {},
              onBoomerang: () {},
              onStabilize: () {},
              onExtractAudio: () {},
              onSaveToLibrary: () {},
              onCopyStyle: () {},
              onPasteStyle: () {},
              onMultiSelect: () {},
              onSwitchAspectRatio: () {},
              onDone: () {},
            ),
          ),
        ),
      );

      final icons = [
        for (final button in tester.widgetList<TimelineActionButton>(
          find.byType(TimelineActionButton, skipOffstage: false),
        ))
          button.icon,
      ];
      expect(icons, hasLength(34));
      expect(icons.toSet(), hasLength(icons.length));
      expect(icons.toSet().intersection(iconsWithAnotherMeaning), isEmpty);
    });

    group('equalizer placement', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      Future<List<String>> labels(
        WidgetTester tester,
        VideoEditorTimelineControls controls,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: controls),
          ),
        );
        return [
          for (final button in tester.widgetList<TimelineActionButton>(
            find.byType(TimelineActionButton),
          ))
            button.label,
        ];
      }

      testWidgets("sits with a clip's audio, after extract audio", (
        tester,
      ) async {
        final order = await labels(
          tester,
          VideoEditorTimelineControls(
            onDelete: () {},
            onEqualizer: () {},
            onDuplicated: () {},
            onReversed: () {},
            onExtractAudio: () {},
            onFreezeFrame: () {},
            onDone: () {},
          ),
        );

        expect(order, [
          l10n.videoEditorDeleteLabel,
          l10n.videoEditorDuplicateLabel,
          l10n.videoEditorReverseLabel,
          l10n.videoEditorExtractAudioLabel,
          l10n.videoEditorEqualizerLabel,
          l10n.videoEditorFreezeFrameLabel,
          l10n.videoEditorDoneLabel,
        ]);
      });

      testWidgets("sits with a sound's actions, after the voice effect", (
        tester,
      ) async {
        final order = await labels(
          tester,
          VideoEditorTimelineControls(
            onDelete: () {},
            onVoiceEffect: () {},
            onEqualizer: () {},
            onDuplicated: () {},
            onDone: () {},
          ),
        );

        expect(order, [
          l10n.videoEditorDeleteLabel,
          l10n.videoEditorVoiceEffectLabel,
          l10n.videoEditorEqualizerLabel,
          l10n.videoEditorDuplicateLabel,
          l10n.videoEditorDoneLabel,
        ]);
      });

      testWidgets("is followed by a sound's Fit clips", (tester) async {
        final order = await labels(
          tester,
          VideoEditorTimelineControls(
            onDelete: () {},
            onEdit: () {},
            onEqualizer: () {},
            onFitClips: () {},
            onDuplicated: () {},
            onDone: () {},
          ),
        );

        expect(order, [
          l10n.videoEditorDeleteLabel,
          l10n.videoEditorEditLabel,
          l10n.videoEditorEqualizerLabel,
          l10n.videoEditorFitClipsLabel,
          l10n.videoEditorDuplicateLabel,
          l10n.videoEditorDoneLabel,
        ]);
      });
    });

    group('shape mask', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      Future<TimelineActionButton> pumpShapeMask(
        WidgetTester tester, {
        required VoidCallback onShapeMask,
        required bool hasShapeMask,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: VideoEditorTimelineControls(
                onChromaKey: () {},
                onShapeMask: onShapeMask,
                hasShapeMask: hasShapeMask,
                onDone: () {},
              ),
            ),
          ),
        );
        return tester.widget<TimelineActionButton>(
          find.widgetWithText(
            TimelineActionButton,
            l10n.videoEditorShapeMaskLabel,
          ),
        );
      }

      testWidgets('sits right after the color mask and opens the editor', (
        tester,
      ) async {
        var opened = 0;
        await pumpShapeMask(
          tester,
          onShapeMask: () => opened++,
          hasShapeMask: false,
        );

        final labels = [
          for (final button in tester.widgetList<TimelineActionButton>(
            find.byType(TimelineActionButton),
          ))
            button.label,
        ];
        expect(labels, [
          l10n.videoEditorChromaKeyLabel,
          l10n.videoEditorShapeMaskLabel,
          l10n.videoEditorDoneLabel,
        ]);

        await tester.tap(find.text(l10n.videoEditorShapeMaskLabel));
        expect(opened, 1);
      });

      testWidgets('shows as set while the item has a mask', (tester) async {
        final unset = await pumpShapeMask(
          tester,
          onShapeMask: () {},
          hasShapeMask: false,
        );
        expect(unset.type, isNot(TimelineActionButtonType.primary));

        final set = await pumpShapeMask(
          tester,
          onShapeMask: () {},
          hasShapeMask: true,
        );
        expect(set.type, TimelineActionButtonType.primary);
      });
    });

    group('track', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      Future<TimelineActionButton> pumpTrack(
        WidgetTester tester, {
        required VoidCallback onTrack,
        bool hasTrack = false,
        String? trackSemanticLabel,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: VideoEditorTimelineControls(
                onTrack: onTrack,
                hasTrack: hasTrack,
                trackSemanticLabel: trackSemanticLabel,
                onDone: () {},
              ),
            ),
          ),
        );
        return tester.widget<TimelineActionButton>(
          find.byKey(const ValueKey('track')),
        );
      }

      testWidgets('names what it does for a layer unless told otherwise', (
        tester,
      ) async {
        var tracked = 0;
        await pumpTrack(tester, onTrack: () => tracked++);
        expect(
          find.bySemanticsLabel(l10n.videoEditorTrackButtonSemanticLabel),
          findsOneWidget,
        );

        await pumpTrack(
          tester,
          onTrack: () => tracked++,
          trackSemanticLabel: l10n.videoEditorTrackEffectButtonSemanticLabel,
        );
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorTrackEffectButtonSemanticLabel),
        );
        expect(tracked, 1);
      });

      testWidgets('shows as set while the item follows something', (
        tester,
      ) async {
        final unset = await pumpTrack(tester, onTrack: () {});
        expect(unset.type, isNot(TimelineActionButtonType.primary));

        final set = await pumpTrack(tester, onTrack: () {}, hasTrack: true);
        expect(set.type, TimelineActionButtonType.primary);
      });
    });

    group('when a selection drops a tile before another', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      Widget buildSubject({required bool canEdit}) => MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: VideoEditorTimelineControls(
            onEdit: canEdit ? () {} : null,
            onOpacity: () {},
            hasOpacity: true,
            onBlendMode: () {},
            onDone: () {},
          ),
        ),
      );

      Color? fillOf(WidgetTester tester, String label) => tester
          .widget<Material>(
            find.descendant(
              of: find.widgetWithText(TimelineActionButton, label),
              matching: find.byType(Material),
            ),
          )
          .color;

      testWidgets('keeps each tile its own fill', (tester) async {
        await tester.pumpWidget(buildSubject(canEdit: true));
        final off = fillOf(tester, l10n.videoEditorBlendLabel);
        expect(off, isNot(VineTheme.primary));

        await tester.pumpWidget(buildSubject(canEdit: false));

        expect(fillOf(tester, l10n.videoEditorOpacityLabel), VineTheme.primary);
        expect(fillOf(tester, l10n.videoEditorBlendLabel), off);
        expect(tester.hasRunningAnimations, isFalse);
      });
    });

    group('keyframes button', () {
      Widget buildSubject({required bool isOnKeyframe}) => MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: VideoEditorTimelineControls(
            onKeyframes: () {},
            isOnKeyframe: isOnKeyframe,
            onDone: () {},
          ),
        ),
      );

      Finder diamond(DivineIconName icon) => find.byWidgetPredicate(
        (widget) => widget is DivineIcon && widget.icon == icon,
      );

      /// How far the swap scales the [icon] diamond, or `null` when it draws
      /// it as is.
      double? scaleOf(WidgetTester tester, DivineIconName icon) {
        final transform = find.ancestor(
          of: diamond(icon),
          matching: find.descendant(
            of: find.byType(DivineIconSwap),
            matching: find.byType(Transform),
          ),
        );
        if (transform.evaluate().isEmpty) return null;
        return tester.widget<Transform>(transform.first).transform.storage[0];
      }

      testWidgets('grows the fill inside the outline onto a keyframe', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(isOnKeyframe: false));
        await tester.pumpWidget(buildSubject(isOnKeyframe: true));
        await tester.pump(DivineIconSwap.duration * 0.25);

        expect(scaleOf(tester, .diamond), isNull);
        expect(scaleOf(tester, .diamondFill), inExclusiveRange(0, 1));

        await tester.pumpAndSettle();

        expect(diamond(.diamond), findsNothing);
        expect(scaleOf(tester, .diamondFill), isNull);
      });

      testWidgets('shrinks the fill away off a keyframe', (tester) async {
        await tester.pumpWidget(buildSubject(isOnKeyframe: true));
        await tester.pumpWidget(buildSubject(isOnKeyframe: false));
        await tester.pump(DivineIconSwap.duration * 0.25);

        expect(scaleOf(tester, .diamond), isNull);
        expect(scaleOf(tester, .diamondFill), inExclusiveRange(0, 1));

        await tester.pumpAndSettle();

        expect(diamond(.diamondFill), findsNothing);
        expect(scaleOf(tester, .diamond), isNull);
      });
    });

    group('aspect ratio switch', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      Future<void> pumpSwitch(
        WidgetTester tester, {
        required VoidCallback onSwitchAspectRatio,
        bool isSquareVideo = false,
        bool isAspectRatioSwitchDisabled = false,
      }) => tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onMultiSelect: () {},
              onSwitchAspectRatio: onSwitchAspectRatio,
              isSquareVideo: isSquareVideo,
              isAspectRatioSwitchDisabled: isAspectRatioSwitchDisabled,
              onDone: () {},
            ),
          ),
        ),
      );

      testWidgets('sits right before Done and makes a 9:16 video square', (
        tester,
      ) async {
        var switched = 0;
        await pumpSwitch(tester, onSwitchAspectRatio: () => switched++);

        final labels = [
          for (final button in tester.widgetList<TimelineActionButton>(
            find.byType(TimelineActionButton),
          ))
            button.label,
        ];
        expect(labels, [
          l10n.videoEditorMultiSelectLabel,
          l10n.videoEditorMakeSquareLabel,
          l10n.videoEditorDoneLabel,
        ]);
        expect(
          find.bySemanticsLabel(l10n.videoEditorMakeSquareSemanticLabel),
          findsOneWidget,
        );

        await tester.tap(find.text(l10n.videoEditorMakeSquareLabel));
        expect(switched, 1);
      });

      testWidgets('offers 9:16 while the video is square', (tester) async {
        await pumpSwitch(
          tester,
          onSwitchAspectRatio: () {},
          isSquareVideo: true,
        );

        expect(find.text(l10n.videoEditorMakeVerticalLabel), findsOneWidget);
        expect(find.text(l10n.videoEditorMakeSquareLabel), findsNothing);
        expect(
          find.bySemanticsLabel(l10n.videoEditorMakeVerticalSemanticLabel),
          findsOneWidget,
        );
      });

      testWidgets('stays in place but inert while disabled', (tester) async {
        var switched = 0;
        await pumpSwitch(
          tester,
          onSwitchAspectRatio: () => switched++,
          isAspectRatioSwitchDisabled: true,
        );

        final button = tester.widget<TimelineActionButton>(
          find.widgetWithText(
            TimelineActionButton,
            l10n.videoEditorMakeSquareLabel,
          ),
        );
        expect(button.onPressed, isNull);
        await tester.tap(
          find.text(l10n.videoEditorMakeSquareLabel),
          warnIfMissed: false,
        );
        expect(switched, 0);
      });

      testWidgets('is left out without a handler', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoEditorTimelineControls(onDone: () {})),
          ),
        );

        expect(find.text(l10n.videoEditorMakeSquareLabel), findsNothing);
        expect(find.text(l10n.videoEditorMakeVerticalLabel), findsNothing);
      });
    });

    testWidgets('triggers button callbacks', (tester) async {
      var doneCount = 0;
      var deleteCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onDelete: () => deleteCount++,
              onDone: () => doneCount++,
            ),
          ),
        ),
      );

      final buttons = find.byType(TimelineActionButton);
      expect(buttons, findsNWidgets(2));

      await tester.tap(buttons.first);
      await tester.tap(buttons.last);
      await tester.pump();

      expect(deleteCount, equals(1));
      expect(doneCount, equals(1));
    });

    testWidgets('renders Styles only when onStyles is set and invokes it', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      var stylesCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(onDone: () {}),
          ),
        ),
      );
      expect(find.text(l10n.videoEditorTitleStylesLabel), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onStyles: () => stylesCount++,
              onDone: () {},
            ),
          ),
        ),
      );
      expect(find.text(l10n.videoEditorTitleStylesLabel), findsOneWidget);

      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorTitleStylesButtonSemanticLabel),
      );
      await tester.pump();

      expect(stylesCount, equals(1));
    });

    testWidgets('renders the transform button only when onTransform is set', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onTransform: () {},
              onDone: () {},
            ),
          ),
        ),
      );

      expect(find.text(l10n.videoEditorTransformLabel), findsOneWidget);
    });

    testWidgets('invokes onTransform when the transform button is tapped', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      var transformCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onTransform: () => transformCount++,
              onDone: () {},
            ),
          ),
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoEditorTransformSelectedClipSemanticLabel,
        ),
      );
      await tester.pump();

      expect(transformCount, equals(1));
    });

    testWidgets('keeps Split mounted but inert while isSplitting', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      var splitCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onSplit: () => splitCount++,
              isSplitting: true,
              onDone: () {},
            ),
          ),
        ),
      );

      // Still on screen (disabled, not removed)...
      expect(find.text(l10n.videoEditorSplitLabel), findsOneWidget);
      // ...but tapping it does nothing.
      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorSplitSelectedClipSemanticLabel),
      );
      await tester.pump();
      expect(splitCount, equals(0));
    });

    testWidgets('invokes onSplit when not splitting', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      var splitCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onSplit: () => splitCount++,
              onDone: () {},
            ),
          ),
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorSplitSelectedClipSemanticLabel),
      );
      await tester.pump();
      expect(splitCount, equals(1));
    });

    testWidgets('keeps Speed mounted but inert while isExtractingAudio', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      var speedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onSpeed: () => speedCount++,
              isExtractingAudio: true,
              onDone: () {},
            ),
          ),
        ),
      );

      expect(find.text(l10n.videoEditorSpeedLabel), findsOneWidget);
      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorSetClipSpeedSemanticLabel),
      );
      await tester.pump();
      expect(speedCount, equals(0));
    });

    testWidgets('invokes onSpeed when not extracting audio', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      var speedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onSpeed: () => speedCount++,
              onDone: () {},
            ),
          ),
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorSetClipSpeedSemanticLabel),
      );
      await tester.pump();
      expect(speedCount, equals(1));
    });

    testWidgets('hides Save when onSaveToLibrary is not provided', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: VideoEditorTimelineControls(onDone: () {})),
        ),
      );

      expect(find.text(l10n.videoEditorSaveClip), findsNothing);
    });

    testWidgets('invokes onSaveToLibrary when idle', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      var saveCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onSaveToLibrary: () => saveCount++,
              onDone: () {},
            ),
          ),
        ),
      );

      expect(find.text(l10n.videoEditorSaveClip), findsOneWidget);
      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorSaveSelectedClip),
      );
      await tester.pump();
      expect(saveCount, equals(1));
    });

    testWidgets('swaps Save for a spinner while saving to the library', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      var saveCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onSaveToLibrary: () => saveCount++,
              isSavingToLibrary: true,
              onDone: () {},
            ),
          ),
        ),
      );

      // The label stays put so the control set doesn't reshuffle mid-render,
      // but the button is replaced by the spinner and can't be tapped again.
      expect(find.text(l10n.videoEditorSaveClip), findsOneWidget);
      expect(
        find.bySemanticsLabel(l10n.videoEditorSaveSelectedClip),
        findsNothing,
      );
      expect(saveCount, equals(0));

      // The caption has to stop being excluded — otherwise the control
      // disappears from the traversal order for as long as the save runs. It
      // is announced together with the spinner, so the wait says what waits.
      expect(
        find.bySemanticsLabel(
          '${l10n.commonLoading}\n${l10n.videoEditorSaveClip}',
        ),
        findsOneWidget,
      );
    });

    testWidgets('does not announce the caption twice when idle', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorTimelineControls(
              onSaveToLibrary: () {},
              onDone: () {},
            ),
          ),
        ),
      );

      // The button already announces the action, so the caption below it is
      // excluded and only the button's own label reaches a screen reader.
      expect(find.text(l10n.videoEditorSaveClip), findsOneWidget);
      expect(find.bySemanticsLabel(l10n.videoEditorSaveClip), findsNothing);
      expect(
        find.bySemanticsLabel(l10n.videoEditorSaveSelectedClip),
        findsOneWidget,
      );
    });
  });
}
