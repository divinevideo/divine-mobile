// ABOUTME: Widget tests for the captions editor over the video editor.
// ABOUTME: Covers generation states, cue editing, playback and the keyboard.
// ABOUTME: The style tab is not opened: its tiles draw real Google Fonts,
// ABOUTME: which are not available in unit tests.

import 'dart:async';
import 'dart:ui' show SemanticsFlag, Tristate;

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/captions_editor/captions_editor_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/services/video_editor/caption_generation_service.dart';
import 'package:openvine/widgets/video_editor/captions_editor/caption_cue_editor.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_playback_bar.dart';
import 'package:openvine/widgets/video_editor/captions_editor/video_editor_captions_editor.dart';

class _MockCaptionGenerationService extends Mock
    implements CaptionGenerationService {}

class _MockVideoEditorMainBloc
    extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  const hello = CaptionCue(
    id: 'cue-0',
    text: 'Hello there world.',
    start: Duration.zero,
    end: Duration(seconds: 2),
  );
  const goodbye = CaptionCue(
    id: 'cue-1',
    text: 'Goodbye.',
    start: Duration(seconds: 3),
    end: Duration(seconds: 4),
  );

  group('openCaptionsEditor', () {
    late _MockCaptionGenerationService service;
    late _MockVideoEditorMainBloc mainBloc;
    late ValueNotifier<Duration> playTime;
    late List<CaptionsEditorState> changes;
    CaptionsEditorResult? result;

    setUpAll(
      () => registerFallbackValue(const VideoEditorPlaybackToggleRequested()),
    );

    setUp(() {
      service = _MockCaptionGenerationService();
      mainBloc = _MockVideoEditorMainBloc();
      playTime = ValueNotifier(Duration.zero);
      changes = [];
      result = null;
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
    });

    tearDown(() => playTime.dispose());

    void stubTranscription(Future<CaptionGenerationOutcome> outcome) {
      when(
        () => service.generateForClips(
          clips: any(named: 'clips'),
          localeIdentifier: any(named: 'localeIdentifier'),
        ),
      ).thenAnswer((_) => outcome);
    }

    /// An iPhone-sized screen: the default 800x600 test surface is shorter
    /// than a raised keyboard plus the panel above it.
    void usePhoneScreen(WidgetTester tester) {
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    Future<void> open(
      WidgetTester tester, {
      List<CaptionCue>? initialCues,
      bool canDeleteTrack = false,
      ThemeData? theme,
      bool settles = true,
    }) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await openCaptionsEditor(
                context,
                mainBloc: mainBloc,
                playTime: playTime,
                totalDuration: const Duration(seconds: 6),
                canDeleteTrack: canDeleteTrack,
                onChanged: changes.add,
                createCubit: () => CaptionsEditorCubit(
                  clips: const [],
                  totalDuration: const Duration(seconds: 6),
                  presetId: 'classic',
                  languageTag: 'en-US',
                  initialCues: initialCues,
                  generationService: service,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      if (settles) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
    }

    Future<CaptionTrack> confirm(WidgetTester tester) async {
      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorCaptionsDoneSemanticLabel),
      );
      await tester.pumpAndSettle();
      return (result! as CaptionsConfirmed).track;
    }

    List<Duration> seeks() => [
      for (final event in verify(() => mainBloc.add(captureAny())).captured)
        if (event is VideoEditorSeekRequested) event.position,
    ];

    group('transcription', () {
      testWidgets('shows what it heard', (tester) async {
        stubTranscription(Future.value(const CaptionsGenerated([hello])));

        await open(tester);

        expect(find.text(hello.text), findsOneWidget);
        expect(changes.last.cues, const [hello]);
      });

      testWidgets('says it is listening until it finishes', (tester) async {
        final transcription = Completer<CaptionGenerationOutcome>();
        stubTranscription(transcription.future);

        await open(tester, settles: false);

        final listening = find.text(l10n.videoEditorCaptionsGeneratingTitle);
        expect(listening, findsOneWidget);
        expect(tester.hasRunningAnimations, isTrue);

        transcription.complete(const CaptionsEmpty());
        await tester.pumpAndSettle();

        expect(listening, findsNothing);
        expect(
          find.text(l10n.videoEditorCaptionsNoSpeechTitle),
          findsOneWidget,
        );
      });

      for (final (outcome, announcement) in [
        (
          const CaptionsGenerated([hello]),
          l10n.videoEditorCaptionsReadyAnnouncement,
        ),
        (const CaptionsEmpty(), l10n.videoEditorCaptionsNoSpeechTitle),
        (
          const CaptionsFailed(CaptionGenerationFailure.failed),
          l10n.videoEditorCaptionsFailedTitle,
        ),
      ]) {
        testWidgets('tells a screen reader "$announcement"', (tester) async {
          final announcements = <String>[];
          final messenger = tester.binding.defaultBinaryMessenger
            ..setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              (message) async {
                if (message case {
                  'type': 'announce',
                  'data': {'message': final String text},
                }) {
                  announcements.add(text);
                }
                return null;
              },
            );
          addTearDown(
            () => messenger.setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
          );
          final transcription = Completer<CaptionGenerationOutcome>();
          stubTranscription(transcription.future);
          await open(tester, settles: false);
          expect(announcements, isEmpty);

          transcription.complete(outcome);
          await tester.pumpAndSettle();

          expect(announcements, [announcement]);
        });
      }

      testWidgets('stands still while listening with reduced motion', (
        tester,
      ) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        stubTranscription(Completer<CaptionGenerationOutcome>().future);

        await open(tester, settles: false);

        expect(
          find.text(l10n.videoEditorCaptionsGeneratingTitle),
          findsOneWidget,
        );
        expect(tester.hasRunningAnimations, isFalse);
      });

      for (final (outcome, title) in [
        (const CaptionsEmpty(), l10n.videoEditorCaptionsNoSpeechTitle),
        (
          const CaptionsFailed(CaptionGenerationFailure.recognizerUnavailable),
          l10n.videoEditorCaptionsUnavailableTitle,
        ),
        (
          const CaptionsFailed(CaptionGenerationFailure.notAuthorized),
          l10n.videoEditorCaptionsNotAuthorizedTitle,
        ),
        (
          const CaptionsFailed(CaptionGenerationFailure.unsupportedAudio),
          l10n.videoEditorCaptionsFailedTitle,
        ),
      ]) {
        testWidgets('offers writing captions by hand after "$title"', (
          tester,
        ) async {
          stubTranscription(Future.value(outcome));
          await open(tester);
          expect(find.text(title), findsOneWidget);

          await tester.tap(find.text(l10n.videoEditorCaptionsStartEmptyButton));
          await tester.pumpAndSettle();

          // The first caption is open and ready to type into.
          expect(tester.testTextInput.isVisible, isTrue);
          await tester.enterText(find.byType(TextField), 'By hand');
          expect((await confirm(tester)).cues.single.text, 'By hand');
        });
      }

      testWidgets('scrolls the fallback message above the button with large '
          'text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        stubTranscription(
          Future.value(
            const CaptionsFailed(CaptionGenerationFailure.notAuthorized),
          ),
        );

        await open(tester);

        final subtitle = find.text(
          l10n.videoEditorCaptionsNotAuthorizedSubtitle,
        );
        final button = find.text(l10n.videoEditorCaptionsStartEmptyButton);
        expect(button.hitTestable(), findsOneWidget);

        await tester.timedDrag(
          find.byType(DivineSticker),
          const Offset(0, -1500),
          const Duration(milliseconds: 500),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getBottomLeft(subtitle).dy,
          lessThan(tester.getTopLeft(button).dy),
        );
      });
    });

    group('text', () {
      testWidgets('starts with the captions of an existing track', (
        tester,
      ) async {
        await open(tester, initialCues: const [hello]);

        expect(find.text(hello.text), findsOneWidget);
        verifyNever(
          () => service.generateForClips(
            clips: any(named: 'clips'),
            localeIdentifier: any(named: 'localeIdentifier'),
          ),
        );
      });

      testWidgets('tapping a caption shows it in the video and opens it', (
        tester,
      ) async {
        await open(tester, initialCues: const [hello, goodbye]);
        expect(find.byType(CaptionCueEditor), findsNothing);

        await tester.tap(find.text(goodbye.text));
        await tester.pumpAndSettle();

        expect(find.byType(CaptionCueEditor), findsOneWidget);
        expect(goodbye.isShownAt(seeks().single), isTrue);
      });

      testWidgets('tapping a caption pauses a playing video', (tester) async {
        when(
          () => mainBloc.state,
        ).thenReturn(const VideoEditorMainState(isPlaying: true));
        await open(tester, initialCues: const [hello]);

        await tester.tap(find.text(hello.text));
        await tester.pumpAndSettle();

        verify(
          () => mainBloc.add(
            const VideoEditorExternalPauseRequested(isPaused: true),
          ),
        ).called(1);
        verifyNever(
          () => mainBloc.add(const VideoEditorPlaybackToggleRequested()),
        );
      });

      testWidgets('confirms edited captions and drops cleared ones', (
        tester,
      ) async {
        await open(tester, initialCues: const [hello, goodbye]);
        await tester.tap(find.text(goodbye.text));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '   ');

        final track = await confirm(tester);

        expect(track.cues, const [hello]);
        expect(track.burnIn, isFalse);
      });

      testWidgets('the buttons move the edges by a tenth of a second and '
          'show the change', (tester) async {
        await open(tester, initialCues: const [goodbye]);
        await tester.tap(find.text(goodbye.text));
        await tester.pumpAndSettle();
        clearInteractions(mainBloc);

        Finder button(String edge, DivineIconName icon) => find.descendant(
          of: find.bySemanticsLabel(edge),
          matching: find.byWidgetPredicate(
            (widget) => widget is DivineIcon && widget.icon == icon,
          ),
        );
        await tester.tap(button(l10n.videoEditorCaptionsCueStart, .minus));
        await tester.pump();
        await tester.tap(button(l10n.videoEditorCaptionsCueEnd, .plus));
        await tester.pump();

        final [start, end] = seeks();
        expect(start, const Duration(milliseconds: 2900));
        expect(end, greaterThan(goodbye.end));
        final cue = (await confirm(tester)).cues.single;
        expect(cue.start, const Duration(milliseconds: 2900));
        expect(cue.end, const Duration(milliseconds: 4100));
        expect(cue.isShownAt(end), isTrue);
      });

      testWidgets('holding a button keeps moving the edge until it is let '
          'go', (tester) async {
        await open(tester, initialCues: const [goodbye]);
        await tester.tap(find.text(goodbye.text));
        await tester.pumpAndSettle();

        final plus = find.descendant(
          of: find.bySemanticsLabel(l10n.videoEditorCaptionsCueEnd),
          matching: find.byWidgetPredicate(
            (widget) => widget is DivineIcon && widget.icon == .plus,
          ),
        );
        final finger = await tester.startGesture(tester.getCenter(plus));
        await tester.pump(const Duration(seconds: 1));
        await finger.up();
        await tester.pump();
        final held = changes.last.cues.single.end;
        await tester.pump(const Duration(seconds: 1));

        expect(held, greaterThan(const Duration(milliseconds: 4300)));
        expect(changes.last.cues.single.end, held);
      });

      testWidgets('splits at the playhead and merges the halves again', (
        tester,
      ) async {
        await open(tester, initialCues: const [hello]);
        await tester.tap(find.text(hello.text));
        await tester.pumpAndSettle();
        final timeline = tester.getRect(
          find.bySemanticsLabel(l10n.videoEditorCaptionsTimelineSemanticLabel),
        );
        final lastWord = hello.wordTimings.last.start.inMilliseconds / 6000;
        await tester.tapAt(
          timeline.centerLeft + Offset(timeline.width * lastWord, 0),
        );
        await tester.pump();

        await tester.tap(find.text(l10n.videoEditorSplitLabel));
        await tester.pumpAndSettle();

        expect(find.widgetWithText(TextField, 'Hello there'), findsOneWidget);
        expect(find.text('world.'), findsOneWidget);

        await tester.tap(find.text(l10n.videoEditorMergeLabel));
        await tester.pumpAndSettle();

        expect(find.widgetWithText(TextField, hello.text), findsOneWidget);
        expect(find.text('world.'), findsNothing);
      });

      testWidgets('splits in the middle while the playhead is where opening '
          'the caption put it', (tester) async {
        const four = CaptionCue(
          id: 'four',
          text: 'one two three four',
          start: Duration.zero,
          end: Duration(seconds: 4),
        );
        await open(tester, initialCues: const [four]);
        await tester.tap(find.text(four.text));
        await tester.pumpAndSettle();
        playTime.value = seeks().single;

        await tester.tap(find.text(l10n.videoEditorSplitLabel));
        await tester.pumpAndSettle();

        expect(find.text('three four'), findsOneWidget);
      });

      testWidgets('splits at the text cursor when a mouse taps Split', (
        tester,
      ) async {
        const four = CaptionCue(
          id: 'four',
          text: 'one two three four',
          start: Duration.zero,
          end: Duration(seconds: 4),
        );
        await open(tester, initialCues: const [four]);
        await tester.tap(find.text(four.text));
        await tester.pumpAndSettle();
        await tester.showKeyboard(find.byType(TextField));
        tester.testTextInput.updateEditingValue(
          const TextEditingValue(
            text: 'one two three four',
            selection: TextSelection.collapsed(offset: 4),
          ),
        );
        await tester.pump();

        await tester.tap(
          find.text(l10n.videoEditorSplitLabel),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();

        expect(find.text('two three four'), findsOneWidget);
      });

      testWidgets('keeps the last caption clear of the system bar', (
        tester,
      ) async {
        const barHeight = 48.0;
        usePhoneScreen(tester);
        final bar = FakeViewPadding(
          bottom: barHeight * tester.view.devicePixelRatio,
        );
        tester.view
          ..padding = bar
          ..viewPadding = bar;
        final cues = [
          for (var i = 0; i < 10; i++)
            CaptionCue(
              id: 'cue-$i',
              text: 'Caption $i',
              start: Duration(milliseconds: 500 * i),
              end: Duration(milliseconds: 500 * i + 400),
            ),
        ];
        await open(tester, initialCues: cues);
        await tester.scrollUntilVisible(
          find.text('Caption 9'),
          100,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Caption 9'));
        await tester.pumpAndSettle();

        expect(
          tester.getBottomLeft(find.text(l10n.commonDelete)).dy,
          lessThanOrEqualTo(844 - barHeight),
        );
      });

      testWidgets('names the text field with and without a text', (
        tester,
      ) async {
        await open(tester, initialCues: const [hello]);
        await tester.tap(find.text(hello.text));
        await tester.pumpAndSettle();
        final field = find.semantics.byFlag(SemanticsFlag.isTextField);
        final name = l10n.videoEditorCaptionsCueTextHint;

        expect(field.evaluate().single.label, name);
        expect(field.evaluate().single.value, hello.text);

        await tester.enterText(find.byType(TextField), '');
        await tester.pumpAndSettle();

        expect(field.evaluate().single.label, name);
      });

      testWidgets('offers another caption only while the video has room '
          'for it', (tester) async {
        const whole = CaptionCue(
          id: 'whole',
          text: 'From start to end.',
          start: Duration.zero,
          end: Duration(seconds: 6),
        );
        await open(tester, initialCues: const [whole]);
        VoidCallback? onAdd() => tester
            .widget<DivineButton>(
              find.widgetWithText(DivineButton, l10n.videoEditorCaptionsAddCue),
            )
            .onPressed;
        expect(onAdd(), isNull);

        await tester.tap(find.text(whole.text));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.commonDelete));
        await tester.pumpAndSettle();

        expect(onAdd(), isNotNull);
      });

      testWidgets('deletes the open caption', (tester) async {
        await open(tester, initialCues: const [hello, goodbye]);
        await tester.tap(find.text(hello.text));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.commonDelete));
        await tester.pumpAndSettle();

        expect(find.text(hello.text), findsNothing);
        expect(find.text(goodbye.text), findsOneWidget);
      });

      testWidgets('marks the caption on screen as the video plays', (
        tester,
      ) async {
        await open(tester, initialCues: const [hello, goodbye]);
        final semantics = tester.ensureSemantics();
        bool isMarked(CaptionCue cue) =>
            tester
                .getSemantics(find.text(cue.text))
                .flagsCollection
                .isSelected ==
            Tristate.isTrue;
        expect(isMarked(hello), isTrue);

        playTime.value = const Duration(milliseconds: 3500);
        await tester.pumpAndSettle();

        expect(isMarked(hello), isFalse);
        expect(isMarked(goodbye), isTrue);
        semantics.dispose();
      });

      testWidgets('only the open caption is green while another one is on '
          'screen', (tester) async {
        final states = StreamController<VideoEditorMainState>.broadcast();
        addTearDown(states.close);
        whenListen(
          mainBloc,
          states.stream,
          initialState: const VideoEditorMainState(),
        );
        await open(tester, initialCues: const [hello, goodbye]);
        await tester.tap(find.text(hello.text));
        await tester.pumpAndSettle();

        states.add(const VideoEditorMainState(isPlaying: true));
        await tester.pump();
        playTime.value = const Duration(milliseconds: 3500);
        await tester.pumpAndSettle();

        final green = VineTheme.darkColors.accentPositive;
        Color? colorOf(String time) =>
            tester.widget<Text>(find.text(time)).style?.color;
        expect(
          tester
              .widget<CaptionCueTime>(
                find.descendant(
                  of: find.byType(CaptionCueEditor),
                  matching: find.byType(CaptionCueTime),
                ),
              )
              .emphasis,
          CaptionCueEmphasis.open,
        );
        expect(colorOf('3.0 s'), VineTheme.darkColors.primaryText);
        expect(colorOf('3.0 s'), isNot(green));
      });

      testWidgets('chrome follows the light palette', (tester) async {
        await open(
          tester,
          initialCues: const [goodbye],
          theme: VineTheme.lightTheme,
        );

        expect(
          tester.widget<Text>(find.text('3.0 s')).style?.color,
          VineTheme.lightColors.onSurfaceMuted,
        );
      });
    });

    group('video', () {
      testWidgets('a tap on the timeline moves the playhead there', (
        tester,
      ) async {
        await open(tester, initialCues: const [hello]);

        await tester.tapAt(
          tester.getCenter(
            find.bySemanticsLabel(
              l10n.videoEditorCaptionsTimelineSemanticLabel,
            ),
          ),
        );

        expect(seeks().single, const Duration(seconds: 3));
      });

      testWidgets('the playhead stays under the finger while the video '
          'catches up', (tester) async {
        await open(tester, initialCues: const [hello]);
        final timeline = tester.getRect(
          find.bySemanticsLabel(l10n.videoEditorCaptionsTimelineSemanticLabel),
        );
        Finder time(String seconds) => find.descendant(
          of: find.byType(CaptionsPlaybackBar),
          matching: find.text('$seconds s'),
        );
        expect(time('0.0'), findsOneWidget);

        final finger = await tester.startGesture(timeline.center);
        await tester.pump();
        expect(time('3.0'), findsOneWidget);

        await finger.moveTo(
          timeline.centerLeft + Offset(timeline.width / 3, 0),
        );
        await tester.pump();
        expect(time('2.0'), findsOneWidget);
        expect(seeks().last, const Duration(seconds: 2));

        // The first seek lands only now, with the finger already elsewhere.
        playTime.value = const Duration(seconds: 3);
        await tester.pump();
        expect(time('2.0'), findsOneWidget);

        await finger.up();
        playTime.value = const Duration(milliseconds: 1967);
        await tester.pumpAndSettle();
        expect(time('2.0'), findsOneWidget);
      });

      testWidgets('dragging on the timeline pauses a playing video', (
        tester,
      ) async {
        when(
          () => mainBloc.state,
        ).thenReturn(const VideoEditorMainState(isPlaying: true));
        await open(tester, initialCues: const [hello]);

        await tester.drag(
          find.bySemanticsLabel(l10n.videoEditorCaptionsTimelineSemanticLabel),
          const Offset(40, 0),
        );

        verify(
          () => mainBloc.add(
            const VideoEditorExternalPauseRequested(isPaused: true),
          ),
        );
      });

      testWidgets('the playhead follows the video again once it plays', (
        tester,
      ) async {
        final states = StreamController<VideoEditorMainState>.broadcast();
        addTearDown(states.close);
        whenListen(
          mainBloc,
          states.stream,
          initialState: const VideoEditorMainState(),
        );
        await open(tester, initialCues: const [hello]);
        await tester.tapAt(
          tester.getCenter(
            find.bySemanticsLabel(
              l10n.videoEditorCaptionsTimelineSemanticLabel,
            ),
          ),
        );
        await tester.pump();
        expect(find.text('3.0 s'), findsOneWidget);

        states.add(const VideoEditorMainState(isPlaying: true));
        await tester.pump();
        playTime.value = const Duration(milliseconds: 3400);
        await tester.pump();

        expect(find.text('3.4 s'), findsOneWidget);
      });

      testWidgets('a tap on the video plays it', (tester) async {
        await open(tester, initialCues: const [hello]);

        await tester.tapAt(const Offset(195, 200));

        verify(
          () => mainBloc.add(const VideoEditorPlaybackToggleRequested()),
        ).called(1);
      });

      testWidgets('while typing a tap on the video closes the keyboard '
          'instead', (tester) async {
        await open(tester, initialCues: const [hello]);
        await tester.tap(find.text(hello.text));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(TextField));
        tester.view.viewInsets = const FakeViewPadding(bottom: 900);
        await tester.pumpAndSettle();
        clearInteractions(mainBloc);
        expect(tester.testTextInput.isVisible, isTrue);

        await tester.tapAt(const Offset(195, 200));
        await tester.pump();

        expect(tester.testTextInput.isVisible, isFalse);
        verifyNever(() => mainBloc.add(any()));
      });
    });

    group('keyboard', () {
      const keyboardHeight = 300.0;

      Future<void> raiseKeyboard(WidgetTester tester) async {
        tester.view.viewInsets = FakeViewPadding(
          bottom: keyboardHeight * tester.view.devicePixelRatio,
        );
        await tester.pumpAndSettle();
      }

      testWidgets('keeps the caption and an add button above it', (
        tester,
      ) async {
        await open(tester, initialCues: const [goodbye]);
        final styleTab = find.text(l10n.videoEditorCaptionsStyleTab);
        await tester.tap(find.text(goodbye.text));
        await tester.pumpAndSettle();
        expect(styleTab, findsOneWidget);

        await tester.tap(find.byType(TextField));
        await raiseKeyboard(tester);

        const keyboardTop = 844 - keyboardHeight;
        final field = find.byType(TextField);
        expect(field.hitTestable(), findsOneWidget);
        expect(
          tester.getBottomLeft(field).dy,
          lessThanOrEqualTo(keyboardTop),
        );
        // The tabs make room for the caption being typed.
        expect(styleTab, findsNothing);

        final add = find.byWidgetPredicate(
          (widget) =>
              widget is DivineIconButton &&
              widget.semanticLabel == l10n.videoEditorCaptionsAddCue,
        );
        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(changes.last.cues, hasLength(2));
        expect(tester.testTextInput.isVisible, isTrue);

        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(styleTab, findsOneWidget);
      });

      testWidgets('leaves the tabs reachable for a screen reader', (
        tester,
      ) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(accessibleNavigation: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await open(tester, initialCues: const [hello]);

        await raiseKeyboard(tester);

        // A multiline field has no key that closes the keyboard, so hiding
        // them would leave them unreachable until another control is used.
        expect(find.text(l10n.videoEditorCaptionsStyleTab), findsOneWidget);
      });
    });

    group('closing', () {
      testWidgets('without confirming changes nothing', (tester) async {
        await open(tester, initialCues: const [hello]);

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorCaptionsCloseSemanticLabel),
        );
        await tester.pumpAndSettle();

        expect(find.text('open'), findsOneWidget);
        expect(result, isNull);
      });

      testWidgets('removes the track after asking', (tester) async {
        await open(tester, initialCues: const [hello], canDeleteTrack: true);

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorCaptionsDeleteTrack),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.commonDelete));
        await tester.pumpAndSettle();

        expect(result, isA<CaptionsDeleted>());
      });
    });
  });
}
