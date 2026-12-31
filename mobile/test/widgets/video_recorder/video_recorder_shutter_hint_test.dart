// ABOUTME: Widget tests for VideoRecorderShutterHint.
// ABOUTME: Verifies when the one-time shutter hint shows and is dismissed.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/models/video_recorder/video_recorder_state.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_shutter_hint.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

class _TestClipManagerNotifier extends ClipManagerNotifier {
  _TestClipManagerNotifier({required this.clips});

  @override
  final List<DivineVideoClip> clips;

  @override
  ClipManagerState build() => ClipManagerState(clips: clips);
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoRecorderShutterHint, () {
    late _MockVideoRecorderBloc recorderBloc;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      recorderBloc = _MockVideoRecorderBloc();
    });

    Widget buildShutterHint({
      VideoRecorderBlocState state = const VideoRecorderBlocState(
        isCameraInitialized: true,
        canRecord: true,
      ),
      bool fromEditor = false,
      List<DivineVideoClip> clips = const [],
    }) {
      when(() => recorderBloc.state).thenReturn(state);

      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clipManagerProvider.overrideWith(
            () => _TestClipManagerNotifier(clips: clips),
          ),
        ],
        child: BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: VideoRecorderShutterHint(fromEditor: fromEditor),
            ),
          ),
        ),
      );
    }

    /// The hint stays in the tree while hidden, so visibility is its opacity.
    double hintOpacity(WidgetTester tester, String text) => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.text(text),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    testWidgets('shows capture hint for first-time user with 0 clips', (
      tester,
    ) async {
      await tester.pumpWidget(buildShutterHint());
      await tester.pumpAndSettle();

      expect(
        hintOpacity(tester, l10n.videoRecorderShutterHintCapture),
        equals(1),
      );
    });

    testWidgets('stays invisible until the camera is ready', (tester) async {
      await tester.pumpWidget(
        buildShutterHint(
          state: const VideoRecorderBlocState(canRecord: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        hintOpacity(tester, l10n.videoRecorderShutterHintCapture),
        equals(0),
      );
      expect(prefs.getBool(kCameraShutterHintDismissedKey), isNull);
    });

    testWidgets('stays invisible while the zoom indicator shows', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildShutterHint(
          state: const VideoRecorderBlocState(
            isCameraInitialized: true,
            canRecord: true,
            showZoomIndicator: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        hintOpacity(tester, l10n.videoRecorderShutterHintCapture),
        equals(0),
      );
      expect(prefs.getBool(kCameraShutterHintDismissedKey), isNull);
    });

    testWidgets('shows stop-motion hint in stop-motion mode', (tester) async {
      await tester.pumpWidget(
        buildShutterHint(
          state: const VideoRecorderBlocState(
            isCameraInitialized: true,
            canRecord: true,
            recorderMode: VideoRecorderMode.stopMotion,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        hintOpacity(tester, l10n.videoRecorderShutterHintStopMotion),
        equals(1),
      );
    });

    testWidgets('shows the capture hint in 60s mode', (tester) async {
      await tester.pumpWidget(
        buildShutterHint(
          state: const VideoRecorderBlocState(
            isCameraInitialized: true,
            canRecord: true,
            recorderMode: VideoRecorderMode.sixtySeconds,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        hintOpacity(tester, l10n.videoRecorderShutterHintCapture),
        equals(1),
      );
    });

    testWidgets('dismisses and persists preference once recording starts', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildShutterHint(
          state: const VideoRecorderBlocState(
            isCameraInitialized: true,
            canRecord: true,
            recordingState: VideoRecorderState.recording,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(prefs.getBool(kCameraShutterHintDismissedKey), isTrue);
      expect(find.text(l10n.videoRecorderShutterHintCapture), findsNothing);
    });

    testWidgets('stays hidden when already dismissed in SharedPreferences', (
      tester,
    ) async {
      await prefs.setBool(kCameraShutterHintDismissedKey, true);

      await tester.pumpWidget(buildShutterHint());
      await tester.pumpAndSettle();

      expect(find.text(l10n.videoRecorderShutterHintCapture), findsNothing);
    });

    testWidgets('stays hidden when opened from editor', (tester) async {
      await tester.pumpWidget(buildShutterHint(fromEditor: true));
      await tester.pumpAndSettle();

      expect(find.text(l10n.videoRecorderShutterHintCapture), findsNothing);
    });
  });
}
