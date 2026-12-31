// ABOUTME: Tests for VideoRecorderCameraPreview widget
// ABOUTME: Validates camera preview rendering, aspect ratio, and grid overlay

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/video_recorder/camera_initialization_error.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/video_editor/chroma_key/chroma_keyed_video.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_camera_preview.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_mobile_preview.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_camera_placeholder.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('VideoRecorderCameraPreview Widget Tests', () {
    late _MockVideoRecorderBloc recorderBloc;

    setUp(() {
      recorderBloc = _MockVideoRecorderBloc();
      when(() => recorderBloc.state).thenReturn(const VideoRecorderBlocState());
    });

    Widget buildSubject() {
      return ProviderScope(
        overrides: [
          clipManagerProvider.overrideWith(_TestClipManagerNotifier.new),
        ],
        child: BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AdaptiveLayoutScope(
              child: Scaffold(body: VideoRecorderCameraPreview()),
            ),
          ),
        ),
      );
    }

    testWidgets('renders camera preview widget', (tester) async {
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(isCameraInitialized: true),
      );

      await tester.pumpWidget(buildSubject());

      expect(find.byType(VideoRecorderCameraPreview), findsOneWidget);
    });

    testWidgets('shows the recorded frame in a narrow landscape window', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(560, 450);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildSubject());

      final preview = find
          .descendant(
            of: find.byType(VideoRecorderCameraPreview),
            matching: find.byType(AspectRatio),
          )
          .first;
      expect(tester.getSize(preview).aspectRatio, closeTo(9 / 16, 0.001));
    });

    testWidgets('displays placeholder when camera not initialized', (
      tester,
    ) async {
      // Camera not initialized - should show placeholder.
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(),
      );

      await tester.pumpWidget(buildSubject());

      // Should show placeholder widget
      expect(find.byType(VideoRecorderCameraPlaceholder), findsOneWidget);
    });

    // Before #3591 this slot rendered
    // `'Camera initialization failed: $e'` — the raw PlatformException
    // toString(), untranslated, full-screen, and on Android carrying the
    // native stack trace that PlatformException interpolates from `details`.
    // These pin that the placeholder now shows localized copy chosen by the
    // reason code, and that the two reasons do not share a message.
    testWidgets('renders localized copy for a failed camera init', (
      tester,
    ) async {
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          initializationError: CameraInitializationError.failed,
        ),
      );

      await tester.pumpWidget(buildSubject());

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.cameraCouldNotStart), findsOneWidget);
      expect(find.textContaining('PlatformException'), findsNothing);
      expect(find.textContaining('initialization failed'), findsNothing);
    });

    testWidgets('says which cameras a Mac records with when it has none', (
      tester,
    ) async {
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          initializationError: CameraInitializationError.noAllowedCamera,
        ),
      );

      await tester.pumpWidget(buildSubject());

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.cameraNotAllowedOnMac), findsOneWidget);
      expect(find.text(l10n.cameraCouldNotStart), findsNothing);
    });

    testWidgets('renders different copy for an unsupported platform', (
      tester,
    ) async {
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          initializationError: CameraInitializationError.unsupportedPlatform,
        ),
      );

      await tester.pumpWidget(buildSubject());

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.cameraUnsupportedPlatform), findsOneWidget);
      expect(find.text(l10n.cameraCouldNotStart), findsNothing);
    });

    testWidgets('shows no message at all while init is merely pending', (
      tester,
    ) async {
      when(() => recorderBloc.state).thenReturn(const VideoRecorderBlocState());

      await tester.pumpWidget(buildSubject());

      final placeholder = tester.widget<VideoRecorderCameraPlaceholder>(
        find.byType(VideoRecorderCameraPlaceholder),
      );
      expect(placeholder.errorMessage, isNull);
    });

    group('while the camera starts', () {
      /// How much covers the preview, its guides included.
      double cover(WidgetTester tester) => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.byWidgetPredicate(
                    (widget) =>
                        widget is ColoredBox &&
                        widget.color == VideoRecorderCameraPlaceholder.color &&
                        widget.child == null,
                  ),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;

      Future<StreamController<VideoRecorderBlocState>> pumpStarting(
        WidgetTester tester,
      ) async {
        final states = StreamController<VideoRecorderBlocState>.broadcast();
        addTearDown(states.close);
        whenListen(
          recorderBloc,
          states.stream,
          initialState: const VideoRecorderBlocState(),
        );
        await tester.pumpWidget(buildSubject());
        return states;
      }

      testWidgets('fades its picture in', (tester) async {
        final states = await pumpStarting(tester);
        expect(cover(tester), equals(1));

        // An opening camera remounts the preview below the cover too.
        states.add(
          const VideoRecorderBlocState(
            isCameraInitialized: true,
            cameraRebuildCount: 1,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(cover(tester), equals(1));
        await tester.pump(const Duration(milliseconds: 100));
        expect(cover(tester), inExclusiveRange(0, 1));

        await tester.pumpAndSettle();
        expect(cover(tester), equals(0));
      });

      testWidgets('never covers the message of a failed one', (tester) async {
        final states = await pumpStarting(tester);

        states.add(
          const VideoRecorderBlocState(
            initializationError: CameraInitializationError.failed,
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();
        expect(cover(tester), equals(0));
      });
    });

    testWidgets('applies no blur filter when not switching cameras', (
      tester,
    ) async {
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(isCameraInitialized: true),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();

      expect(find.byType(ImageFiltered), findsNothing);
    });

    testWidgets('keys the chroma viewfinder onto black, not a checkerboard', (
      tester,
    ) async {
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          isCameraInitialized: true,
          isLiveChromaKeySupported: true,
          isChromaKeyEnabled: true,
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();

      // The test renderer has no shader image filter, so the keyed composite
      // never draws here, and what the viewfinder asks for is what can be
      // checked. The bake composites a key with no backdrop onto black, so
      // the viewfinder must show black there too.
      final keyed = tester.widget<ChromaKeyedVideo>(
        find.byType(ChromaKeyedVideo),
      );
      expect(keyed.chromaKey, isNotNull);
      expect(keyed.previewTransparency, isFalse);
      expect(
        find.ancestor(
          of: find.byType(ChromaKeyedVideo),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is ColoredBox &&
                widget.color == VineTheme.backgroundColor,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('previews the look over the picture', (tester) async {
      const look = CaptureLook(contrast: 0.2, saturation: -0.1);
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          isCameraInitialized: true,
          captureLook: look,
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();

      final filtered = tester.widget<ColorFiltered>(
        find.ancestor(
          of: find.byType(VideoRecorderMobilePreview),
          matching: find.byType(ColorFiltered),
        ),
      );
      expect(filtered.colorFilter, ColorFilter.matrix(look.previewMatrix!));
    });

    testWidgets('previews the filter over the picture', (tester) async {
      const look = CaptureLook(filter: 'Clarendon');
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          isCameraInitialized: true,
          captureLook: look,
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();

      final filtered = tester.widget<ColorFiltered>(
        find.ancestor(
          of: find.byType(VideoRecorderMobilePreview),
          matching: find.byType(ColorFiltered),
        ),
      );
      expect(filtered.colorFilter, ColorFilter.matrix(look.previewMatrix!));
    });

    testWidgets('shows the plain picture where no editor follows', (
      tester,
    ) async {
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          isCameraInitialized: true,
          recorderMode: VideoRecorderMode.classic,
          captureLook: CaptureLook(contrast: 0.2),
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();

      expect(find.byType(VideoRecorderMobilePreview), findsOneWidget);
      expect(find.byType(ColorFiltered), findsNothing);
    });

    testWidgets('blurs the frozen preview while switching cameras', (
      tester,
    ) async {
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          isCameraInitialized: true,
          isSwitchingCamera: true,
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.byType(ImageFiltered), findsOneWidget);
    });
  });
}

/// Test helper notifier with an empty clip list so the ghost-frame
/// overlay consumed by [VideoRecorderCameraPreview] has no clips to show.
class _TestClipManagerNotifier extends ClipManagerNotifier {
  @override
  ClipManagerState build() => ClipManagerState();
}
