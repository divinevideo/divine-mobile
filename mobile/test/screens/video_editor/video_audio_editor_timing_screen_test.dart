// ABOUTME: Tests for VideoAudioEditorTimingScreen widget
// ABOUTME: Validates rendering, navigation results, top bar controls,
// ABOUTME: and the AudioTimingResult sealed class hierarchy.

import 'dart:async';
import 'dart:typed_data';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_editor/audio_timing/audio_timing_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/sound_rhythm.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sound_rhythm_provider.dart';
import 'package:openvine/screens/video_editor/video_audio_editor_timing_screen.dart';
import 'package:openvine/services/video_editor/sound_rhythm_service.dart';
import 'package:openvine/utils/beat_detection.dart';
import 'package:openvine/widgets/stereo_waveform_painter.dart';
import 'package:openvine/widgets/video_editor/audio_editor/video_editor_audio_chip.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sound_service/sound_service.dart';

class _MockAudioClipPlayer extends Mock implements AudioClipPlayer {}

/// Hands every analysed sound the same [rhythm], or fails with [error],
/// without reading it.
class _FakeSoundRhythmService implements SoundRhythmService {
  _FakeSoundRhythmService();

  SoundRhythm rhythm = SoundRhythm.none;
  Object? error;

  @override
  Stream<SoundRhythm> analyze(
    AudioEvent sound, {
    required Duration length,
    required Duration around,
  }) => switch (error) {
    final error? => Stream.error(error),
    null => Stream.value(rhythm),
  };
}

/// Mock ProVideoEditor to prevent calls to native platform.
class _MockProVideoEditor extends ProVideoEditor {
  @override
  void initializeStream() {
    // Intentional no-op: testing stub for ProVideoEditor.
  }

  @override
  Future<bool> hasAudioTrack(
    EditorVideo value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    return true;
  }

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async {
    return VideoMetadata(
      duration: const Duration(seconds: 10),
      extension: 'mp4',
      fileSize: 1024000,
      resolution: const Size(1920, 1080),
      rotation: 0,
      bitrate: 3000000,
    );
  }

  @override
  Future<WaveformData> getWaveform(
    WaveformConfigs value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    return WaveformData(
      leftChannel: Float32List(100),
      rightChannel: Float32List(100),
      sampleRate: 44100,
      duration: const Duration(seconds: 10),
      samplesPerSecond: 10,
    );
  }

  @override
  Future<String> extractAudioToFile(
    String filePath,
    AudioExtractConfigs value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    return filePath;
  }
}

/// Helper to create test AudioEvent instances.
AudioEvent _createTestAudioEvent({
  String id = 'test-sound-id',
  String pubkey = 'test-pubkey',
  int createdAt = 1704067200,
  String? url,
  String? title,
  String? source,
  double? duration,
}) {
  return AudioEvent(
    id: id,
    pubkey: pubkey,
    createdAt: createdAt,
    url: url ?? 'https://example.com/audio/$id.mp3',
    title: title,
    source: source,
    duration: duration ?? 10.0,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(const AudioSourceConfig.network(''));
  });

  group('AudioTimingResult', () {
    test('$AudioTimingConfirmed holds updated sound', () {
      final sound = _createTestAudioEvent(title: 'Test Sound');
      final result = AudioTimingConfirmed(sound);

      expect(result.sound, equals(sound));
      expect(result.sound.title, equals('Test Sound'));
    });

    test('$AudioTimingDeleted can be constructed', () {
      const result = AudioTimingDeleted();

      expect(result, isA<AudioTimingResult>());
    });

    test('$AudioTimingConfirmed is $AudioTimingResult', () {
      final sound = _createTestAudioEvent();
      final result = AudioTimingConfirmed(sound);

      expect(result, isA<AudioTimingResult>());
    });

    test('exhaustive switch works on $AudioTimingResult', () {
      final sound = _createTestAudioEvent();
      final AudioTimingResult result = AudioTimingConfirmed(sound);

      // Verify pattern matching compiles and resolves correctly
      final label = switch (result) {
        AudioTimingConfirmed(:final sound) => 'confirmed: ${sound.id}',
        AudioTimingDeleted() => 'deleted',
      };

      expect(label, contains('confirmed'));
      expect(label, contains('test-sound-id'));
    });

    test('exhaustive switch resolves $AudioTimingDeleted', () {
      const AudioTimingResult result = AudioTimingDeleted();

      final label = switch (result) {
        AudioTimingConfirmed(:final sound) => 'confirmed: ${sound.id}',
        AudioTimingDeleted() => 'deleted',
      };

      expect(label, equals('deleted'));
    });
  });

  group(VideoAudioEditorTimingScreen, () {
    late _MockProVideoEditor mockEditor;
    late _MockAudioClipPlayer mockClipPlayer;
    late ProVideoEditor originalProVideoEditor;
    late _FakeSoundRhythmService rhythmService;
    late SharedPreferences sharedPreferences;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      sharedPreferences = await SharedPreferences.getInstance();
      rhythmService = _FakeSoundRhythmService();
      originalProVideoEditor = ProVideoEditor.instance;
      mockEditor = _MockProVideoEditor();
      ProVideoEditor.instance = mockEditor;
      mockClipPlayer = _MockAudioClipPlayer();
      when(
        () => mockClipPlayer.completionStream,
      ).thenAnswer((_) => const Stream.empty());
      when(
        () => mockClipPlayer.bufferingStream,
      ).thenAnswer((_) => const Stream.empty());
      when(
        () => mockClipPlayer.failureStream,
      ).thenAnswer((_) => const Stream.empty());
      when(() => mockClipPlayer.setClip(any())).thenAnswer((_) async {});
      when(() => mockClipPlayer.play()).thenAnswer((_) async {});
      when(
        () => mockClipPlayer.setLooping(looping: any(named: 'looping')),
      ).thenAnswer((_) async {});
      when(() => mockClipPlayer.pause()).thenAnswer((_) async {});
      when(() => mockClipPlayer.stop()).thenAnswer((_) async {});
      when(() => mockClipPlayer.dispose()).thenAnswer((_) async {});
    });

    tearDown(() {
      ProVideoEditor.instance = originalProVideoEditor;
    });

    Widget buildWidget({
      AudioEvent? sound,
      Locale? locale,
      bool enableDeleteButton = true,
      bool enableLoopLength = true,
    }) {
      final testSound =
          sound ?? _createTestAudioEvent(title: 'Test Audio', duration: 10.0);

      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          soundRhythmServiceProvider.overrideWithValue(rhythmService),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: VideoAudioEditorTimingScreen(
            sound: testSound,
            clipPlayer: mockClipPlayer,
            enableDeleteButton: enableDeleteButton,
            enableLoopLength: enableLoopLength,
          ),
        ),
      );
    }

    testWidgets('renders $VideoAudioEditorTimingScreen', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pump();

      expect(find.byType(VideoAudioEditorTimingScreen), findsOneWidget);
    });

    testWidgets('renders instruction text', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pump();

      expect(
        find.text(
          lookupAppLocalizations(
            const Locale('en'),
          ).videoEditorAudioSegmentInstruction,
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders localized instruction text', (tester) async {
      await tester.pumpWidget(buildWidget(locale: const Locale('de')));
      await tester.pump();

      expect(
        find.text(
          lookupAppLocalizations(
            const Locale('de'),
          ).videoEditorAudioSegmentInstruction,
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          lookupAppLocalizations(
            const Locale('en'),
          ).videoEditorAudioSegmentInstruction,
        ),
        findsNothing,
      );
    });

    testWidgets('close button announces removing the audio when it deletes', (
      tester,
    ) async {
      await tester.pumpWidget(buildWidget());
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.bySemanticsLabel(l10n.videoEditorRemoveAudioSemanticLabel),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          l10n.videoEditorDiscardToolChangesSemanticLabel(
            l10n.videoEditorAudioLabel,
          ),
        ),
        findsNothing,
      );
    });

    testWidgets('close button announces discarding when it only dismisses', (
      tester,
    ) async {
      // The label and the action are chosen off the same flag, so this is the
      // one branch where they can silently drift apart: announcing "Remove
      // audio" on a button that merely pops would tell a screen-reader user
      // their audio was deleted when it was not.
      await tester.pumpWidget(buildWidget(enableDeleteButton: false));
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.bySemanticsLabel(
          l10n.videoEditorDiscardToolChangesSemanticLabel(
            l10n.videoEditorAudioLabel,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(l10n.videoEditorRemoveAudioSemanticLabel),
        findsNothing,
      );
    });

    testWidgets('renders $VideoEditorAudioChip in top bar', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pump();

      expect(find.byType(VideoEditorAudioChip), findsOneWidget);
    });

    testWidgets('renders with bundled sound', (tester) async {
      final bundledSound = AudioEvent(
        id: 'bundled__lofi-beat',
        pubkey: 'bundled_',
        createdAt: 0,
        url: 'asset://assets/sounds/lofi-beat.mp3',
        title: 'Lo-Fi Beat',
        duration: 5.0,
      );

      await tester.pumpWidget(buildWidget(sound: bundledSound));
      await tester.pump();

      expect(find.byType(VideoAudioEditorTimingScreen), findsOneWidget);
    });

    testWidgets('renders with short audio (< maxDuration)', (tester) async {
      final shortSound = _createTestAudioEvent(
        title: 'Short Clip',
        duration: 3.0,
      );

      await tester.pumpWidget(buildWidget(sound: shortSound));
      await tester.pump();

      expect(find.byType(VideoAudioEditorTimingScreen), findsOneWidget);
    });

    testWidgets('renders with long audio (> maxDuration)', (tester) async {
      final longSound = _createTestAudioEvent(
        title: 'Long Track',
        duration: 30.0,
      );

      await tester.pumpWidget(buildWidget(sound: longSound));
      await tester.pump();

      expect(find.byType(VideoAudioEditorTimingScreen), findsOneWidget);
    });

    testWidgets(
      'shrinks the selected segment to the remaining audio tail at max offset',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final sound = _createTestAudioEvent(
          title: 'Tail Track',
          duration: 10.0,
        );

        await tester.pumpWidget(buildWidget(sound: sound));
        await tester.pump();

        await tester.drag(
          find.byKey(VideoAudioEditorTimingScreen.videoDurationSegmentKey),
          const Offset(1000, 0),
        );
        await tester.pump();

        const screenWidth = 800.0 - 32.0;
        const expectedTailWidth = screenWidth * (0.5 / 10.0);

        expect(
          tester
              .getSize(
                find.byKey(
                  VideoAudioEditorTimingScreen.videoDurationSegmentKey,
                ),
              )
              .width,
          closeTo(expectedTailWidth, 0.1),
        );
        expect(
          tester
              .getSize(
                find.byKey(VideoAudioEditorTimingScreen.waveformSelectionKey),
              )
              .width,
          closeTo(expectedTailWidth, 0.1),
        );
      },
    );

    testWidgets('centres the selection inside a side safe area', (
      tester,
    ) async {
      // The status bar column of the iPhone Duo, opened in landscape.
      tester.view.physicalSize = const Size(951, 669);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(right: 84);
      tester.view.viewPadding = const FakeViewPadding(right: 84);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);

      await tester.pumpWidget(buildWidget());
      await tester.pump();

      final selection = tester.getRect(
        find.byKey(VideoAudioEditorTimingScreen.waveformSelectionKey),
      );
      expect(selection.center.dx, moreOrLessEquals((951 - 84) / 2));
      expect(selection.right, lessThanOrEqualTo(951 - 84 - 16));
    });

    testWidgets('resolves the in-point to at most one frame per pixel', (
      tester,
    ) async {
      // The waveform is the fine control, and the timeline ruler labels
      // sub-second positions in frames — so a pixel of drag may never move the
      // in-point by more than a frame. Deriving the waveform's zoom from the
      // overview bar's proportional width (as it once did) breaks exactly this:
      // a 120s track collapsed the selection to ~40px, ~6 frames per pixel.
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildWidget(
          sound: _createTestAudioEvent(title: 'Long Track', duration: 120),
        ),
      );
      await tester.pump();

      // The selection window always spans maxDuration worth of audio, so its
      // width in pixels is what sets the scrub resolution.
      final selectionWidth = tester
          .getSize(
            find.byKey(VideoAudioEditorTimingScreen.waveformSelectionKey),
          )
          .width;
      final msPerPixel =
          VideoEditorConstants.maxDuration.inMilliseconds / selectionWidth;
      const frameMs = 1000 / VideoEditorConstants.editorFps;

      // One pixel per frame is the design target, so this lands on equality —
      // allow a hair of float slack rather than asserting strict inequality.
      expect(msPerPixel, lessThan(frameMs + 0.01));
    });

    testWidgets('overview segment reflects its true share of the track', (
      tester,
    ) async {
      // The upper bar spans the whole track, so its marker must not be inflated
      // to keep it grabbable — that would claim the selection covers several
      // times more audio than it does. Visibility is a pixel floor instead.
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const audioDurationSecs = 120.0;
      await tester.pumpWidget(
        buildWidget(
          sound: _createTestAudioEvent(
            title: 'Long Track',
            duration: audioDurationSecs,
          ),
        ),
      );
      await tester.pump();

      const screenWidth = 800.0 - 32.0;
      final maxDurationSecs =
          VideoEditorConstants.maxDuration.inMilliseconds / 1000.0;
      final expectedWidth = screenWidth * (maxDurationSecs / audioDurationSecs);

      expect(
        tester
            .getSize(
              find.byKey(VideoAudioEditorTimingScreen.videoDurationSegmentKey),
            )
            .width,
        closeTo(expectedWidth, 0.1),
      );
    });

    testWidgets('draws the whole track across the waveform strip', (
      tester,
    ) async {
      // The strip is as wide as the track is long, but the painter was told it
      // only spanned one video duration — so it mapped the opening 6.3s across
      // the entire strip and the bars under the selection never corresponded
      // to the audio playing. Scrubbing to a visible transient landed
      // somewhere else entirely.
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const audioDurationSecs = 120.0;
      await tester.pumpWidget(
        buildWidget(
          sound: _createTestAudioEvent(
            title: 'Long Track',
            duration: audioDurationSecs,
          ),
        ),
      );
      await tester.pump();

      final waveform = find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is StereoWaveformPainter,
      );
      final painter =
          tester.widget<CustomPaint>(waveform).painter!
              as StereoWaveformPainter;

      // The selection is the scale reference: it is maxDuration wide by
      // construction. The strip must carry the painter's span at that same
      // scale, or the bars are stretched relative to the in-point.
      final maxDurationSecs =
          VideoEditorConstants.maxDuration.inMilliseconds / 1000.0;
      final pixelsPerSecond =
          tester
              .getSize(
                find.byKey(VideoAudioEditorTimingScreen.waveformSelectionKey),
              )
              .width /
          maxDurationSecs;

      expect(
        painter.maxDuration.inMilliseconds / 1000.0 * pixelsPerSecond,
        closeTo(tester.getSize(waveform).width, 0.5),
      );
      expect(painter.maxDuration, equals(painter.audioDuration));
    });

    testWidgets('scrolls a short track by its own length, not the window', (
      tester,
    ) async {
      // Audio shorter than the video still scrolls, up to
      // `duration - minRemainingAudio`. The scroll range was derived from the
      // selection window rather than the track's on-screen extent, so it ran
      // 6.3/duration times too far and the waveform left the window entirely
      // before the in-point reached its limit.
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const audioDurationSecs = 3.0;
      await tester.pumpWidget(
        buildWidget(
          sound: _createTestAudioEvent(
            title: 'Short Clip',
            duration: audioDurationSecs,
          ),
        ),
      );
      await tester.pump();

      const screenWidth = 800.0 - 32.0;
      final maxDurationSecs =
          VideoEditorConstants.maxDuration.inMilliseconds / 1000.0;
      const pixelsPerSecond = screenWidth / 6.3;
      final selection = find.byKey(
        VideoAudioEditorTimingScreen.waveformSelectionKey,
      );

      // The video outlasts the audio, so the box covers the track, not the
      // full window.
      expect(maxDurationSecs, equals(6.3));
      expect(
        tester.getSize(selection).width,
        closeTo(audioDurationSecs * pixelsPerSecond, 0.1),
      );

      // The pointer lands on the selection's border overlay rather than the
      // keyed box, but both sit inside the strip's single drag detector.
      await tester.drag(selection, const Offset(-1000, 0), warnIfMissed: false);
      await tester.pump();

      // At the far end only `minRemainingAudio` is still under the box.
      expect(
        tester.getSize(selection).width,
        closeTo(AudioTimingCubit.minRemainingAudioSecs * pixelsPerSecond, 0.1),
      );
    });

    testWidgets('survives a clip player that fails to pause on drag', (
      tester,
    ) async {
      // The drag handlers fire the player commands without awaiting them. A
      // player failure used to surface as an unhandled future rejection, which
      // the test zone reports as a test failure; routed through runDetached it
      // is logged and the screen stays interactive.
      when(() => mockClipPlayer.pause()).thenThrow(StateError('pause failed'));

      await tester.pumpWidget(buildWidget());
      await tester.pump();

      await tester.drag(
        find.byKey(VideoAudioEditorTimingScreen.videoDurationSegmentKey),
        const Offset(40, 0),
      );
      await tester.pump();

      verify(() => mockClipPlayer.pause()).called(1);
      expect(tester.takeException(), isNull);
      expect(find.byType(VideoAudioEditorTimingScreen), findsOneWidget);
    });

    testWidgets('survives a clip player that fails to stop on confirm', (
      tester,
    ) async {
      // Done stops playback before popping. The toolbar hands the async
      // handler to a VoidCallback, so a stop failure has no caller to reach;
      // it is owned the same way as the drag commands.
      when(() => mockClipPlayer.stop()).thenThrow(StateError('stop failed'));

      await tester.pumpWidget(buildWidget());
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoEditorApplyToolChangesSemanticLabel(
            l10n.videoEditorAudioLabel,
          ),
        ),
      );
      await tester.pump();

      verify(() => mockClipPlayer.stop()).called(1);
      expect(tester.takeException(), isNull);
      expect(find.byType(VideoAudioEditorTimingScreen), findsOneWidget);
    });

    group('loading the preview', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      testWidgets('shows a spinner until the song is downloaded', (
        tester,
      ) async {
        final download = Completer<void>();
        when(
          () => mockClipPlayer.setClip(any()),
        ).thenAnswer((_) => download.future);

        await tester.pumpWidget(buildWidget());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.bySemanticsLabel(l10n.commonLoading), findsOneWidget);

        download.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.bySemanticsLabel(l10n.commonLoading), findsNothing);
        expect(find.text(l10n.soundPreviewFailed), findsNothing);
      });

      testWidgets('says when the song cannot be played', (tester) async {
        when(
          () => mockClipPlayer.setClip(any()),
        ).thenThrow(Exception('Cannot Open'));

        await tester.pumpWidget(buildWidget());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text(l10n.soundPreviewFailed), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.commonLoading), findsNothing);
      });

      testWidgets('stays paused under the first drag', (tester) async {
        // just_audio's play returns only once the player is paused; the
        // screen used to answer that by starting the preview again.
        final paused = Completer<void>();
        when(() => mockClipPlayer.play()).thenAnswer((_) => paused.future);
        when(
          () => mockClipPlayer.pause(),
        ).thenAnswer((_) async => paused.complete());

        await tester.pumpWidget(buildWidget());
        await tester.pump();
        verify(() => mockClipPlayer.play()).called(1);

        final gesture = await tester.startGesture(
          tester.getCenter(
            find.byKey(VideoAudioEditorTimingScreen.waveformSelectionKey),
          ),
        );
        await gesture.moveBy(const Offset(-40, 0));
        await tester.pump();
        await tester.pump();

        verify(() => mockClipPlayer.pause()).called(1);
        verifyNever(() => mockClipPlayer.play());
        await gesture.up();
        await tester.pumpAndSettle();
      });

      testWidgets('shows a wait that returns while it still fades out', (
        tester,
      ) async {
        final buffering = StreamController<bool>();
        addTearDown(buffering.close);
        when(
          () => mockClipPlayer.bufferingStream,
        ).thenAnswer((_) => buffering.stream);
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        for (final isBuffering in [true, false, true, false, true]) {
          buffering.add(isBuffering);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pump(const Duration(milliseconds: 500));

        expect(tester.takeException(), isNull);
        expect(
          find.bySemanticsLabel(l10n.commonLoading),
          findsOneWidget,
        );
      });
    });

    group('loop length', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      const steadyRhythm = SoundRhythm(
        onsets: [],
        tempo: BeatTempo(
          beat: Duration(milliseconds: 500),
          confidence: 0.9,
        ),
        isComplete: true,
      );

      testWidgets('shows its handle only where the length can change', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(enableLoopLength: false));
        await tester.pump();

        expect(
          find.byKey(VideoAudioEditorTimingScreen.loopLengthHandleKey),
          findsNothing,
        );

        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(
          find.byKey(VideoAudioEditorTimingScreen.loopLengthHandleKey),
          findsOneWidget,
        );
      });

      testWidgets('shortens the loop by as far as its handle is dragged', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();
        final selection = find.byKey(
          VideoAudioEditorTimingScreen.waveformSelectionKey,
        );
        final before = tester.getSize(selection).width;

        await tester.drag(
          find.byKey(VideoAudioEditorTimingScreen.loopLengthHandleKey),
          const Offset(-120, 0),
        );
        await tester.pump();

        // tester.drag first moves past the drag slop, which the handle
        // does not count.
        expect(
          before - tester.getSize(selection).width,
          closeTo(120 - kDragSlopDefault, 1),
        );
      });

      testWidgets('shortens a loop the song ends early from where its handle '
          'is drawn', (tester) async {
        // 4 s of the song are left after the start, less than the window.
        await tester.pumpWidget(
          buildWidget(
            sound: _createTestAudioEvent(
              duration: 30,
            ).copyWith(startOffset: const Duration(seconds: 26)),
          ),
        );
        await tester.pump();
        final selection = find.byKey(
          VideoAudioEditorTimingScreen.waveformSelectionKey,
        );
        final before = tester.getSize(selection).width;

        await tester.drag(
          find.byKey(VideoAudioEditorTimingScreen.loopLengthHandleKey),
          const Offset(-60, 0),
        );
        await tester.pump();

        expect(
          before - tester.getSize(selection).width,
          closeTo(60 - kDragSlopDefault, 1),
        );
      });

      testWidgets('keeps the loop playing on a tap of its handle', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();
        clearInteractions(mockClipPlayer);

        await tester.tap(
          find.byKey(VideoAudioEditorTimingScreen.loopLengthHandleKey),
        );
        await tester.pump();

        verifyNever(() => mockClipPlayer.setClip(any()));
      });

      testWidgets('steps a beat at a time for a screen reader and counts the '
          'beats of a steady sound', (tester) async {
        final semantics = tester.ensureSemantics();
        await sharedPreferences.setBool(
          AudioTimingCubit.snapToBeatPrefsKey,
          true,
        );
        rhythmService.rhythm = steadyRhythm;
        await tester.pumpWidget(buildWidget());
        await tester.pump();
        final handle = find.semantics.byLabel(
          l10n.videoEditorAudioLoopLengthSemanticLabel,
        );

        tester.semantics.decrease(handle);
        await tester.pump();

        expect(
          find.text(l10n.videoEditorAudioLoopLengthBeats('6.0', 12)),
          findsOneWidget,
        );

        tester.semantics.decrease(handle);
        await tester.pump();

        expect(
          find.text(l10n.videoEditorAudioLoopLengthBeats('5.5', 11)),
          findsOneWidget,
        );
        semantics.dispose();
      });
    });

    group('snap to beat', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      testWidgets('is off until turned on, and remembers being turned on', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(
          tester.widget<DivineSwitchTile>(find.byType(DivineSwitchTile)).value,
          isFalse,
        );

        await tester.tap(find.text(l10n.videoEditorAudioSnapToBeat));
        await tester.pump();

        expect(
          sharedPreferences.getBool(AudioTimingCubit.snapToBeatPrefsKey),
          isTrue,
        );
      });

      testWidgets('says the beat is still being found', (tester) async {
        rhythmService.rhythm = SoundRhythm.none;
        await sharedPreferences.setBool(
          AudioTimingCubit.snapToBeatPrefsKey,
          true,
        );
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(
          find.text(l10n.videoEditorEffectsOnBeatFinding),
          findsOneWidget,
        );
      });

      testWidgets('says a sound has no beat to snap to', (tester) async {
        rhythmService.rhythm = const SoundRhythm(onsets: [], isComplete: true);
        await sharedPreferences.setBool(
          AudioTimingCubit.snapToBeatPrefsKey,
          true,
        );
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(find.text(l10n.videoEditorEffectsOnBeatNoBeat), findsOneWidget);
      });

      testWidgets('says a sound whose beat cannot be read has no beat to '
          'snap to', (tester) async {
        rhythmService.error = Exception('offline');
        await sharedPreferences.setBool(
          AudioTimingCubit.snapToBeatPrefsKey,
          true,
        );
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(find.text(l10n.videoEditorEffectsOnBeatNoBeat), findsOneWidget);
      });
    });
  });
}
