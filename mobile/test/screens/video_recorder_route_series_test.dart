import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/router/challenge_recording_gate.dart';
import 'package:openvine/screens/video_recorder_screen.dart';
import 'package:openvine/widgets/screen_frame_trace_scope.dart';

class _Editor extends VideoEditorNotifier {
  int keptSeries = 0;

  @override
  VideoEditorProviderState build() => VideoEditorProviderState();

  @override
  Future<void> keepSeriesBeforeSingleVideo() async => keptSeries++;
}

void main() {
  group('VideoRecorderRoute unfinished 60s recording', () {
    late _Editor editor;

    /// The gate [route] puts in front of the camera. Its `prepare` runs before
    /// the camera is built, so the camera itself never opens here.
    Future<ChallengeRecordingGate> gateOf(
      WidgetTester tester,
      VideoRecorderRoute route,
    ) async {
      editor = _Editor();
      final container = ProviderContainer(
        overrides: [
          videoEditorProvider.overrideWith(() => editor),
          challengeAppSessionProvider.overrideWith((ref) async => null),
        ],
      );
      addTearDown(container.dispose);
      late ScreenFrameTraceScope scope;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                scope = route.build(context, ref) as ScreenFrameTraceScope;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      return scope.child as ChallengeRecordingGate;
    }

    testWidgets('is kept before a reply opens the camera', (tester) async {
      final gate = await gateOf(
        tester,
        const VideoRecorderRoute(entryPoint: CreationEntryPoint.videoReply),
      );

      await gate.prepare();

      expect(editor.keptSeries, equals(1));
    });

    testWidgets('is kept before a challenge opens the camera', (tester) async {
      final gate = await gateOf(
        tester,
        const VideoRecorderRoute(challengeRecordingId: 'recording'),
      );

      // There is no challenge session here, so the camera stays closed after.
      await expectLater(gate.prepare(), throwsStateError);

      expect(editor.keptSeries, equals(1));
    });

    testWidgets('stays autosaved for a camera that can restore it', (
      tester,
    ) async {
      final gate = await gateOf(tester, const VideoRecorderRoute());

      await gate.prepare();

      expect(editor.keptSeries, isZero);
    });

    testWidgets("stays the editor's when a reply films more footage", (
      tester,
    ) async {
      final gate = await gateOf(
        tester,
        const VideoRecorderRoute(
          entryPoint: CreationEntryPoint.videoReply,
          fromEditor: true,
        ),
      );

      await gate.prepare();

      expect(editor.keptSeries, isZero);
    });
  });
}
