// ABOUTME: Widget tests for VideoEditorVoiceEffectSheet: what it offers, that
// ABOUTME: it auditions picks, what it pops, and how it shows a failed take.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show AudioEvent, AudioSourceKind, VoiceEffect, VoiceFilter;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/voice_effect_providers.dart';
import 'package:openvine/services/video_editor/voice_effect_service.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_voice_effect_sheet.dart';
import 'package:sound_service/sound_service.dart';

import '../../../../helpers/scroll.dart';

class _MockVoiceEffectService extends Mock implements VoiceEffectService {}

class _MockAudioClipPlayer extends Mock implements AudioClipPlayer {}

const _take = '/docs/voice_over_recordings/voice_over_1.m4a';
const _processedTake = '/docs/voice_over_recordings/voice_over_1_p-5.wav';

final _recording = AudioEvent(
  id: 'local_import_voice_over_1',
  pubkey: 'local_import',
  createdAt: 1700000000,
  url: _take,
  mimeType: 'audio/mp4',
);

/// Opens the sheet from a base route and keeps what it pops.
class _Harness {
  _Harness(this.service, this.player);

  final VoiceEffectService service;
  final AudioClipPlayer player;
  AudioEvent? result;
  bool popped = false;

  Widget build(AudioEvent track) => ProviderScope(
    overrides: [
      voiceEffectServiceProvider.overrideWithValue(service),
      voiceEffectAuditionPlayerFactoryProvider.overrideWithValue(() => player),
    ],
    child: MaterialApp.router(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await VideoEditorVoiceEffectSheet.show(
                    context: context,
                    track: track,
                  );
                  popped = true;
                },
                child: const Text('open'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

void main() {
  group(VideoEditorVoiceEffectSheet, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockVoiceEffectService service;
    late _MockAudioClipPlayer player;
    late _Harness harness;

    setUpAll(() {
      registerFallbackValue(VoiceEffect.none);
      registerFallbackValue(const AudioSourceConfig.file(''));
      registerFallbackValue(Duration.zero);
      registerFallbackValue((kind: AudioSourceKind.file, path: ''));
    });

    setUp(() {
      service = _MockVoiceEffectService();
      player = _MockAudioClipPlayer();
      when(
        () => player.completionStream,
      ).thenAnswer((_) => const Stream<void>.empty());
      when(() => player.setClip(any())).thenAnswer((_) async {});
      when(() => player.setSpeed(any())).thenAnswer((_) async {});
      when(() => player.play()).thenAnswer((_) async {});
      when(() => player.stop()).thenAnswer((_) async {});
      when(() => player.dispose()).thenAnswer((_) async {});
      when(
        () => service.renderAudition(
          source: any(named: 'source'),
          effect: any(named: 'effect'),
          noiseReduction: any(named: 'noiseReduction'),
          start: any(named: 'start'),
          length: any(named: 'length'),
        ),
      ).thenAnswer((_) async => '/tmp/audition.wav');
      when(() => service.discardAudition(any())).thenAnswer((_) async {});
      when(() => service.clearAuditions()).thenAnswer((_) async {});
      harness = _Harness(service, player);
    });

    Future<void> open(WidgetTester tester, [AudioEvent? track]) async {
      await tester.pumpWidget(harness.build(track ?? _recording));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> tapDone(WidgetTester tester) => tester.tap(
      find.byWidgetPredicate(
        (w) =>
            w is DivineIconButton &&
            w.semanticLabel == l10n.videoEditorDoneLabel,
      ),
    );

    DivineSlider slider(WidgetTester tester, String label) => tester
        .widgetList<DivineSlider>(find.byType(DivineSlider))
        .singleWhere((slider) => slider.semanticLabel == label);

    /// Swipes to the effect [name], one after the other.
    Future<void> swipeTo(WidgetTester tester, String name) async {
      for (var swipes = 0; swipes < 10; swipes++) {
        if (find.text(name).evaluate().isNotEmpty) return;
        await tester.drag(find.byType(PageView), const Offset(-300, 0));
        await tester.pumpAndSettle();
      }
      fail('There is no effect called $name');
    }

    Future<void> openFineTune(WidgetTester tester) async {
      await tester.tap(find.text(l10n.videoEditorChromaKeyFineTune));
      await tester.pumpAndSettle();
    }

    void verifyRendered(VoiceEffect effect, {bool noiseReduction = false}) =>
        verify(
          () => service.renderAudition(
            source: (kind: AudioSourceKind.file, path: _take),
            effect: effect,
            noiseReduction: noiseReduction,
            start: any(named: 'start'),
            length: any(named: 'length'),
          ),
        ).called(1);

    void verifyNothingRendered() => verifyNever(
      () => service.renderAudition(
        source: any(named: 'source'),
        effect: any(named: 'effect'),
        noiseReduction: any(named: 'noiseReduction'),
        start: any(named: 'start'),
        length: any(named: 'length'),
      ),
    );

    group('renders', () {
      testWidgets('every effect to swipe through, with what it does', (
        tester,
      ) async {
        await open(tester);

        for (final (name, description) in [
          (
            l10n.videoEditorVoiceEffectOriginal,
            l10n.videoEditorVoiceEffectOriginalDescription,
          ),
          (
            l10n.videoEditorVoiceEffectHighPitch,
            l10n.videoEditorVoiceEffectHighPitchDescription,
          ),
          (
            l10n.videoEditorVoiceEffectLowPitch,
            l10n.videoEditorVoiceEffectLowPitchDescription,
          ),
          (
            l10n.videoEditorVoiceEffectRobot,
            l10n.videoEditorVoiceEffectRobotDescription,
          ),
          (
            l10n.videoEditorVoiceEffectEcho,
            l10n.videoEditorVoiceEffectEchoDescription,
          ),
          (
            l10n.videoEditorVoiceEffectReverb,
            l10n.videoEditorVoiceEffectReverbDescription,
          ),
          (
            l10n.videoEditorVoiceEffectTelephone,
            l10n.videoEditorVoiceEffectTelephoneDescription,
          ),
          (
            l10n.videoEditorVoiceEffectMegaphone,
            l10n.videoEditorVoiceEffectMegaphoneDescription,
          ),
          (
            l10n.videoEditorVoiceEffectUnderwater,
            l10n.videoEditorVoiceEffectUnderwaterDescription,
          ),
          (
            l10n.videoEditorVoiceEffectSlowedReverb,
            l10n.videoEditorVoiceEffectSlowedReverbDescription,
          ),
        ]) {
          expect(find.text(name), findsOneWidget);
          expect(find.text(description), findsOneWidget);
          await tester.drag(find.byType(PageView), const Offset(-300, 0));
          await tester.pumpAndSettle();
        }
      });

      testWidgets('the setting the track plays', (tester) async {
        await open(
          tester,
          _recording.copyWith(
            url: _processedTake,
            voiceEffect: const VoiceEffect(pitch: -6),
            originalUrl: _take,
          ),
        );

        expect(
          find.text(l10n.videoEditorVoiceEffectLowPitch),
          findsOneWidget,
        );
        expect(slider(tester, l10n.videoEditorTextStrength).value, .5);
        expect(find.text('50%'), findsOneWidget);

        await openFineTune(tester);

        expect(slider(tester, l10n.videoEditorVoiceEffectPitch).value, -6);
        expect(find.text('-6'), findsOneWidget);
      });

      testWidgets('no strength for an effect that is either on or off', (
        tester,
      ) async {
        await open(tester);

        expect(
          find.text(l10n.videoEditorTextStrength).hitTestable(),
          findsNothing,
        );

        await swipeTo(tester, l10n.videoEditorVoiceEffectHighPitch);

        expect(
          find.text(l10n.videoEditorTextStrength).hitTestable(),
          findsOneWidget,
        );
      });

      testWidgets('the strength where it was while it fades out', (
        tester,
      ) async {
        await open(tester);
        await swipeTo(tester, l10n.videoEditorVoiceEffectEcho);
        await swipeTo(tester, l10n.videoEditorVoiceEffectReverb);

        await tester.drag(find.byType(PageView), const Offset(-300, 0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.text(l10n.videoEditorVoiceEffectTelephone),
          findsOneWidget,
        );
        expect(find.text('50%'), findsOneWidget);
        expect(
          tester
              .widgetList<DivineSlider>(find.byType(DivineSlider))
              .map((slider) => slider.value),
          contains(.5),
        );
      });

      testWidgets('the noise button as a switch', (tester) async {
        await open(tester);
        final noise = find.bySemanticsLabel(
          l10n.videoEditorVoiceEffectLessNoise,
        );

        expect(
          tester.getSemantics(noise),
          isSemantics(
            isButton: true,
            isToggled: false,
            hint: l10n.videoEditorVoiceEffectNoiseReductionSubtitle,
          ),
        );

        await tester.tap(noise);
        await tester.pumpAndSettle();

        expect(tester.getSemantics(noise), isSemantics(isToggled: true));
      });
    });

    group('interactions', () {
      testWidgets('loops the take as soon as the sheet opens', (tester) async {
        await open(tester);

        final config =
            verify(() => player.setClip(captureAny())).captured.single
                as AudioSourceConfig;
        expect(config.uri, _take);
        verify(() => player.play()).called(1);
      });

      Future<TestGesture> swipeToHighPitch(WidgetTester tester) async {
        await open(tester);

        final swipe = await tester.startGesture(
          tester.getCenter(find.byType(PageView)),
        );
        await swipe.moveBy(const Offset(-30, 0));
        await swipe.moveBy(const Offset(-200, 0));
        await tester.pump();
        expect(
          find.text(l10n.videoEditorVoiceEffectHighPitch),
          findsOneWidget,
        );
        verifyNothingRendered();

        return swipe;
      }

      testWidgets('auditions an effect once the swipe comes to rest', (
        tester,
      ) async {
        final swipe = await swipeToHighPitch(tester);
        await swipe.up();
        await tester.pumpAndSettle();

        verifyRendered(const VoiceEffect(pitch: 8));
      });

      testWidgets('auditions the pick when Fine-tune interrupts a swipe', (
        tester,
      ) async {
        final swipe = await swipeToHighPitch(tester);
        await swipe.up();
        // Open the sliders before the page settles.
        await openFineTune(tester);

        expect(find.byType(PageView), findsNothing);
        verifyRendered(const VoiceEffect(pitch: 8));
        verify(() => player.play()).called(2);
      });

      testWidgets('opens Fine-tune without resizing animation under reduced '
          'motion', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await open(tester);
        await openFineTune(tester);

        expect(find.byType(PageView), findsNothing);
        expect(
          find.descendant(
            of: find.byType(VideoEditorVoiceEffectView),
            matching: find.byType(AnimatedSize),
          ),
          findsNothing,
        );
      });

      testWidgets('auditions the strength once the slider is let go', (
        tester,
      ) async {
        await open(tester);
        await swipeTo(tester, l10n.videoEditorVoiceEffectEcho);
        clearInteractions(service);

        slider(tester, l10n.videoEditorTextStrength).onChanged!(.4);
        await tester.pumpAndSettle();
        expect(find.text('40%'), findsOneWidget);
        verifyNothingRendered();

        slider(tester, l10n.videoEditorTextStrength).onChangeEnd!(.4);
        await tester.pumpAndSettle();

        verifyRendered(const VoiceEffect(echo: 40));
        expect(find.text(l10n.videoEditorVoiceEffectEcho), findsOneWidget);
      });

      testWidgets('keeps a picked filter shown while fine-tuning adds to it', (
        tester,
      ) async {
        await open(tester);
        await swipeTo(tester, l10n.videoEditorVoiceEffectTelephone);
        await openFineTune(tester);

        slider(tester, l10n.videoEditorVoiceEffectReverb).onChangeEnd!(30);
        await tester.pumpAndSettle();

        verifyRendered(
          const VoiceEffect(reverb: 30, filter: VoiceFilter.telephone),
        );

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is DivineIconButton && w.semanticLabel == l10n.commonBack,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorVoiceEffectTelephone), findsOneWidget);
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(l10n.videoEditorChromaKeyFineTune),
          ),
          isSemantics(isButton: true, isSelected: true),
        );
      });

      group('reset', () {
        Finder reset() => find.bySemanticsLabel(
          l10n.videoEditorTransformResetLabel,
        );

        testWidgets('takes back the fine-tuning and keeps the strength', (
          tester,
        ) async {
          await open(tester);
          await swipeTo(tester, l10n.videoEditorVoiceEffectEcho);
          slider(tester, l10n.videoEditorTextStrength).onChangeEnd!(.4);
          await tester.pumpAndSettle();
          await openFineTune(tester);
          expect(tester.getSemantics(reset()), isSemantics(isEnabled: false));

          slider(tester, l10n.videoEditorVoiceEffectReverb).onChangeEnd!(30);
          await tester.pumpAndSettle();
          clearInteractions(service);
          await tester.tap(reset());
          await tester.pumpAndSettle();

          verifyRendered(const VoiceEffect(echo: 40));
          expect(slider(tester, l10n.videoEditorVoiceEffectReverb).value, 0);
          expect(slider(tester, l10n.videoEditorVoiceEffectEcho).value, 40);
          expect(tester.getSemantics(reset()), isSemantics(isEnabled: false));
        });

        testWidgets('goes back to the effect the sliders replaced', (
          tester,
        ) async {
          await open(tester);
          await openFineTune(tester);
          slider(tester, l10n.videoEditorVoiceEffectEcho).onChangeEnd!(30);
          await tester.pumpAndSettle();
          await tester.tap(reset());
          await tester.pumpAndSettle();
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.videoEditorVoiceEffectOriginal),
            findsOneWidget,
          );
        });
      });

      testWidgets('goes back to the effects before it closes', (tester) async {
        await open(tester);
        await openFineTune(tester);
        expect(find.byType(PageView), findsNothing);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(harness.popped, isFalse);
        expect(find.byType(PageView), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(harness.popped, isTrue);
      });

      testWidgets('pops the processed track once the take is processed', (
        tester,
      ) async {
        final processing = Completer<ProcessedAudio>();
        when(
          () => service.process(
            source: (kind: AudioSourceKind.file, path: _take),
            effect: const VoiceEffect(pitch: -5),
            noiseReduction: true,
          ),
        ).thenAnswer((_) => processing.future);
        await open(tester);

        await swipeTo(tester, l10n.videoEditorVoiceEffectLowPitch);
        await tester.tap(find.text(l10n.videoEditorVoiceEffectLessNoise));
        await tester.pumpAndSettle();
        await tapDone(tester);
        await tester.pump();

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(harness.popped, isFalse);

        processing.complete((path: _processedTake, mimeType: 'audio/wav'));
        await tester.pumpAndSettle();

        expect(harness.popped, isTrue);
        expect(harness.result?.url, _processedTake);
        expect(harness.result?.voiceEffect, const VoiceEffect(pitch: -5));
        expect(harness.result?.noiseReduction, isTrue);
        expect(harness.result?.originalUrl, _take);
      });

      testWidgets('scrolls to the noise button at a large text size', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(360, 640)
          ..devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(() {
          tester.view.reset();
          tester.platformDispatcher.clearAllTestValues();
        });
        await open(tester);

        final noiseButton = find.text(l10n.videoEditorVoiceEffectLessNoise);
        await scrollUntilTappable(
          tester,
          noiseButton,
          100,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.tap(noiseButton);
        await tester.pumpAndSettle();

        verify(
          () => service.renderAudition(
            source: any(named: 'source'),
            effect: any(named: 'effect'),
            noiseReduction: true,
            start: any(named: 'start'),
            length: any(named: 'length'),
          ),
        ).called(1);
      });

      testWidgets('can cancel with the barrier before saving', (tester) async {
        await open(tester);

        // The fixed-height sheet leaves this corner inside the modal barrier.
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();

        expect(harness.popped, isTrue);
        expect(harness.result, isNull);
      });

      testWidgets('cannot cancel or change settings while saving', (
        tester,
      ) async {
        final processing = Completer<ProcessedAudio>();
        when(
          () => service.process(
            source: any(named: 'source'),
            effect: any(named: 'effect'),
            noiseReduction: any(named: 'noiseReduction'),
          ),
        ).thenAnswer((_) => processing.future);
        await open(tester);
        await swipeTo(tester, l10n.videoEditorVoiceEffectLowPitch);
        await tapDone(tester);
        await tester.pump();

        final cancel = tester.widget<DivineIconButton>(
          find.byWidgetPredicate(
            (w) =>
                w is DivineIconButton && w.semanticLabel == l10n.commonCancel,
          ),
        );
        expect(cancel.onPressed, isNull);
        for (final control in tester.widgetList<DivineSlider>(
          find.byType(DivineSlider),
        )) {
          expect(control.onChanged, isNull);
          expect(control.onChangeEnd, isNull);
        }
        await tester.drag(find.byType(PageView), const Offset(-300, 0));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(l10n.videoEditorVoiceEffectLowPitch), findsOneWidget);
        await tester.tap(find.text(l10n.videoEditorChromaKeyFineTune));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(PageView), findsOneWidget);
        // The fixed-height sheet leaves this corner inside the modal barrier.
        await tester.tapAt(const Offset(5, 5));
        await tester.pump(const Duration(milliseconds: 300));
        expect(harness.popped, isFalse);
        await tester.drag(find.byType(BottomSheet), const Offset(0, 500));
        await tester.pump(const Duration(milliseconds: 300));
        expect(harness.popped, isFalse);
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 300));
        expect(harness.popped, isFalse);

        processing.complete((path: _processedTake, mimeType: 'audio/wav'));
        await tester.pumpAndSettle();
        expect(harness.result?.url, _processedTake);
      });

      testWidgets('pops nothing when the pick is what the track plays', (
        tester,
      ) async {
        await open(tester);

        await tapDone(tester);
        await tester.pumpAndSettle();

        expect(harness.popped, isTrue);
        expect(harness.result, isNull);
      });

      testWidgets('stays open and says so when the take cannot be processed', (
        tester,
      ) async {
        when(
          () => service.process(
            source: any(named: 'source'),
            effect: any(named: 'effect'),
            noiseReduction: any(named: 'noiseReduction'),
          ),
        ).thenThrow(const VoiceEffectException('decode failed'));
        await open(tester);

        await swipeTo(tester, l10n.videoEditorVoiceEffectEcho);
        await tapDone(tester);
        await tester.pumpAndSettle();

        expect(harness.popped, isFalse);
        expect(find.text(l10n.videoEditorVoiceEffectFailed), findsOneWidget);
      });
    });
  });
}
