import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_camera/divine_camera.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model show AspectRatio, AudioEvent;
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_recorder/camera_grid_style.dart';
import 'package:openvine/models/video_recorder/camera_initialization_error.dart';
import 'package:openvine/models/video_recorder/ghost_frame_mode.dart';
import 'package:openvine/models/video_recorder/video_recorder_flash_mode.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/models/video_recorder/video_recorder_state.dart';
import 'package:openvine/models/video_recorder/video_recorder_timer_duration.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/services/front_camera_mirror_preference_service.dart';
import 'package:openvine/services/music_mode_preference_service.dart';
import 'package:openvine/services/performance_monitoring_service.dart';
import 'package:openvine/services/video_recorder/camera/camera_base_service.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sound_service/sound_service.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

import '../../helpers/test_helpers.dart' show TestHelpers;
import '../../mocks/mock_path_provider_platform.dart';
import 'helpers/start_observing_recorder.dart';

class _MockCameraService extends Mock
    implements CameraService, LowLightBoostControl, AudioInputSelection {}

/// An operation-scoped trace handle that records its attributes and stop count.
class _RecordingTrace implements PerformanceTrace {
  final Map<String, String> attributes = {};
  final Map<String, int> metrics = {};
  int stopCount = 0;

  @override
  void putAttribute(String attribute, String value) =>
      attributes[attribute] = value;

  @override
  void setMetric(String metric, int value) => metrics[metric] = value;

  @override
  Future<void> stop() async => stopCount++;
}

/// Hands out a [_RecordingTrace] per operation so the `camera_startup` outcome
/// mapping can be asserted; the bloc's default [NoOpPerformanceTraceMonitor]
/// would swallow it.
class _RecordingTraceMonitor implements PerformanceTraceMonitor {
  final List<_RecordingTrace> traces = [];

  @override
  PerformanceTrace startOperationTrace(String traceName) {
    final trace = _RecordingTrace();
    traces.add(trace);
    return trace;
  }
}

class _MockClipManager extends Mock implements ClipManagerNotifier {
  int generation = 0;

  @override
  int get sessionGeneration => generation;

  @override
  bool isSessionCurrent(int expected) => generation == expected;
}

/// Uses the real recording timer and addClip; library I/O is outside this test.
class _RecordingClipManager extends ClipManagerNotifier {
  final List<DivineVideoClip> savedClips = [];
  Completer<void>? enrichedSave;
  Completer<void>? releaseEnrichedSave;

  @override
  Future<bool> saveClipToLibrary(DivineVideoClip clip) async {
    savedClips.add(clip);
    if (clip.ghostFramePath != null && releaseEnrichedSave != null) {
      enrichedSave!.complete();
      await releaseEnrichedSave!.future;
    }
    return true;
  }
}

class _RecordingVideoEditor extends VideoEditorNotifier {
  @override
  VideoEditorProviderState build() => VideoEditorProviderState();

  @override
  void invalidateFinalRenderedClip() {}

  @override
  void triggerAutosave() {}
}

class _MockVideoEditor extends Mock implements VideoEditorNotifier {}

class _MockSharedPreferences extends Mock implements SharedPreferences {}

class _MockEditorVideo extends Mock implements EditorVideo {}

class _MockFile extends Mock implements File {}

/// A fake wakelock platform —
/// production code calls `WakelockPlus.enable/disable` around every
/// recording session, which hits a platform channel that isn't bound
/// in unit tests. Override the platform instance with a fake so the
/// channel call is a no-op.
class _FakeWakelockPlatform extends WakelockPlusPlatformInterface {
  @override
  Future<void> toggle({required bool enable}) async {}

  @override
  Future<bool> get enabled async => false;
}

/// Throws when the wakelock is disabled (`WakelockPlus.disable()` →
/// `toggle(enable: false)`) so the best-effort teardown path can be
/// exercised. Enabling stays a no-op so a recording can still start.
class _ThrowingWakelockDisablePlatform extends WakelockPlusPlatformInterface {
  int disableCalls = 0;

  @override
  Future<void> toggle({required bool enable}) async {
    if (!enable) {
      disableCalls++;
      throw Exception('wakelock disable failed');
    }
  }

  @override
  Future<bool> get enabled async => false;
}

/// Blocks `WakelockPlus.enable()` until [enableGate] completes, so a test can
/// land an event in the window where the start handler awaits the wakelock
/// after the native session has already started.
class _GatedWakelockPlatform extends WakelockPlusPlatformInterface {
  final Completer<void> enableGate = Completer<void>();
  final Completer<void> enableRequested = Completer<void>();
  bool isEnabled = false;
  int completedEnables = 0;

  @override
  Future<void> toggle({required bool enable}) async {
    if (enable) {
      if (!enableRequested.isCompleted) enableRequested.complete();
      await enableGate.future;
      completedEnables++;
    }
    isEnabled = enable;
  }

  @override
  Future<bool> get enabled async => isEnabled;
}

class _MockProVideoEditor extends Mock
    with MockPlatformInterfaceMixin
    implements ProVideoEditor {}

class _MockAudioPlaybackService extends Mock implements AudioPlaybackService {}

class _MockCountdownSoundService extends Mock
    implements CountdownSoundService {}

Future<void> _atRecorderState(
  VideoRecorderBloc bloc,
  bool Function(VideoRecorderBlocState) matches,
  void Function() trigger,
) async {
  final reached = bloc.stream.firstWhere(matches);
  trigger();
  await reached;
}

void main() {
  late _MockCameraService cameraService;
  late _MockClipManager clipManager;
  late _MockVideoEditor videoEditor;
  late _MockSharedPreferences prefs;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    wakelockPlusPlatformInstance = _FakeWakelockPlatform();
    registerFallbackValue(DivineFlashMode.off);
    registerFallbackValue(DivineCameraLens.back);
    registerFallbackValue(DivineVideoStabilizationMode.off);
    registerFallbackValue(DivineVideoQuality.fhd);
    registerFallbackValue(AppLifecycleState.resumed);
    registerFallbackValue(Offset.zero);
    registerFallbackValue(const CameraPictureSettings());
    registerFallbackValue(EditorVideo.file('/fallback.mp4'));
    registerFallbackValue(model.AspectRatio.vertical);
    registerFallbackValue(
      ThumbnailConfigs(
        video: EditorVideo.file('/fallback.mp4'),
        outputSize: const Size(1, 1),
        timestamps: const [Duration.zero],
      ),
    );
    registerFallbackValue(
      SingleThumbnailConfigs(
        video: EditorVideo.file('/fallback.mp4'),
        outputSize: const Size(1, 1),
        position: ThumbnailPosition.last,
      ),
    );
    registerFallbackValue(
      DivineVideoClip(
        id: 'fallback',
        video: EditorVideo.file('/fallback.mp4'),
        duration: Duration.zero,
        recordedAt: DateTime(2024),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 1,
      ),
    );
    registerFallbackValue(<StopMotionClipFrame>[]);
    registerFallbackValue(<DivineVideoClip>[]);
    registerFallbackValue(Duration.zero);
  });

  setUp(() {
    cameraService = _MockCameraService();
    clipManager = _MockClipManager();
    videoEditor = _MockVideoEditor();
    prefs = _MockSharedPreferences();
  });

  void stubRecorderDefaults() {
    // Sensible defaults that keep the bloc's core handlers from
    // throwing on noSuchMethod when not explicitly stubbed by a test.
    when(() => cameraService.canRecord).thenReturn(true);
    when(() => cameraService.isInitialized).thenReturn(true);
    when(() => cameraService.canSwitchCamera).thenReturn(true);
    when(() => cameraService.hasFlash).thenReturn(true);
    when(() => cameraService.cameraAspectRatio).thenReturn(9 / 16);
    when(() => cameraService.minZoomLevel).thenReturn(0.5);
    when(() => cameraService.maxZoomLevel).thenReturn(5);
    when(() => cameraService.isSwitchingCamera).thenReturn(false);
    when(() => cameraService.currentLens).thenReturn(DivineCameraLens.back);
    when(
      () => cameraService.availableLenses,
    ).thenReturn(const [DivineCameraLens.back, DivineCameraLens.front]);
    when(() => cameraService.currentLensMetadata).thenReturn(null);
    when(
      () => cameraService.videoStabilizationMode,
    ).thenReturn(DivineVideoStabilizationMode.off);
    when(
      () => cameraService.availableVideoStabilizationModes,
    ).thenReturn(const [DivineVideoStabilizationMode.off]);
    when(() => cameraService.isVideoStabilizationSupported).thenReturn(false);
    when(
      () => cameraService.pictureSettings,
    ).thenReturn(const CameraPictureSettings());
    when(
      () => cameraService.pictureCapabilities,
    ).thenReturn(const CameraPictureCapabilities());
    when(() => cameraService.initializationError).thenReturn(null);
    when(() => cameraService.dispose()).thenAnswer((_) async {});
    when(
      () => cameraService.handleAppLifecycleState(any()),
    ).thenAnswer((_) async {});

    when(() => clipManager.clips).thenReturn(const []);
    when(
      () => clipManager.remainingDuration,
    ).thenReturn(const Duration(seconds: 6));
    when(() => clipManager.totalDuration).thenReturn(Duration.zero);
    when(
      () => clipManager.clearAll(
        keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
      ),
    ).thenAnswer((_) async {});

    when(() => clipManager.postsAsSeries).thenReturn(false);
    when(() => videoEditor.state).thenReturn(VideoEditorProviderState());
    when(
      () => videoEditor.resetForRecorderMode(
        keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
      ),
    ).thenAnswer((_) async {});

    when(() => prefs.getString(any())).thenReturn(null);
    when(() => prefs.setString(any(), any())).thenAnswer((_) async => true);
    when(() => prefs.getBool(any())).thenReturn(null);
    when(() => prefs.setBool(any(), any())).thenAnswer((_) async => true);
  }

  /// Builds a bloc with all dependencies wired to the mocks.
  VideoRecorderBloc buildBloc({
    ReactionRecordingOwner? reactionRecordingOwner,
    ReadClipManager? readClipManager,
    RecordingStartedCallback? onRecordingStarted,
    RemoteRecorderStatePublisher? publishRemoteRecorderState,
    CameraServiceFactory? cameraServiceFactory,
    bool liveChromaKeySupported = false,
    ReadVideoEditorState readVideoEditorState = VideoEditorProviderState.new,
    Future<void> Function(String path)? recordPhotoProof,
  }) {
    return VideoRecorderBloc(
      readClipManager: readClipManager ?? () => clipManager,
      reactionRecordingOwner: reactionRecordingOwner,
      readVideoEditor: () => videoEditor,
      readVideoEditorState: readVideoEditorState,
      readSharedPreferences: () => prefs,
      cameraService: cameraServiceFactory == null ? cameraService : null,
      cameraServiceFactory: cameraServiceFactory ?? CameraService.create,
      onRecordingStarted: onRecordingStarted,
      publishRemoteRecorderState: publishRemoteRecorderState,
      liveChromaKeySupported: liveChromaKeySupported,
      recordPhotoProof: recordPhotoProof ?? (_) async {},
    );
  }

  /// The recorder [buildBloc] builds, reporting when a start handler ends.
  StartObservingRecorder buildStartObservingBloc() => StartObservingRecorder(
    readClipManager: () => clipManager,
    readVideoEditor: () => videoEditor,
    readVideoEditorState: VideoEditorProviderState.new,
    readSharedPreferences: () => prefs,
    cameraService: cameraService,
  );

  group(VideoRecorderBloc, () {
    test('initial state has all defaults zeroed', () {
      stubRecorderDefaults();
      final bloc = buildBloc();
      addTearDown(bloc.close);

      expect(bloc.state, const VideoRecorderBlocState());
      expect(bloc.state.recordingState, VideoRecorderState.idle);
      expect(bloc.state.isStartingRecording, isFalse);
      expect(bloc.state.isStoppingRecording, isFalse);
      expect(bloc.state.zoomLevel, 1.0);
      // The same as every camera sync sets, so the flash control does not
      // animate a change nobody made when the recorder opens.
      expect(bloc.state.flashMode, DivineFlashMode.off);
      expect(bloc.state.baseZoomLevel, 1.0);
      expect(bloc.state.snappedTo1x, isFalse);
    });

    test('exposes camera-service delegating getters', () {
      stubRecorderDefaults();
      final bloc = buildBloc();
      addTearDown(bloc.close);

      expect(bloc.currentLens, DivineCameraLens.back);
      expect(bloc.availableLenses, hasLength(2));
      expect(bloc.currentLensMetadata, isNull);
    });

    group('showZoomIndicator', () {
      setUp(stubRecorderDefaults);
      test('shows the zoom ruler when a two-pointer pinch starts', () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);

        bloc.add(VideoRecorderScaleStarted(ScaleStartDetails(pointerCount: 2)));
        await pumpEventQueue();

        expect(bloc.state.showZoomIndicator, isTrue);
      });

      test('does not summon the zoom ruler on a one-pointer pan', () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);

        bloc.add(VideoRecorderScaleStarted(ScaleStartDetails(pointerCount: 1)));
        bloc.add(
          VideoRecorderScaleUpdated(ScaleUpdateDetails(pointerCount: 1)),
        );
        await pumpEventQueue();

        expect(bloc.state.showZoomIndicator, isFalse);
      });

      test(
        'summons the zoom ruler when a second finger lands mid-pan',
        () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);

          // Pan→pinch escalation: the just-landed second finger reports an
          // unchanged scale (1.0) but a pointerCount of 2, so the update must
          // proceed past the one-pointer pan guard and summon the ruler.
          bloc.add(
            VideoRecorderScaleStarted(ScaleStartDetails(pointerCount: 1)),
          );
          await pumpEventQueue();
          bloc.add(
            VideoRecorderScaleUpdated(ScaleUpdateDetails(pointerCount: 2)),
          );
          await pumpEventQueue();

          expect(bloc.state.showZoomIndicator, isTrue);
        },
      );

      test('shows the zoom ruler when the zoom level is set', () async {
        when(
          () => cameraService.setZoomLevel(any()),
        ).thenAnswer((inv) async => inv.positionalArguments.first as double);
        final bloc = buildBloc();
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderZoomLevelSet(2));
        await pumpEventQueue();

        expect(bloc.state.showZoomIndicator, isTrue);
      });

      test('auto-hides the zoom ruler after the pinch settles', () {
        // Drive the 1000ms auto-hide timer with fakeAsync instead of racing
        // wall-clock, which flakes under the merged-isolate CI run.
        fakeAsync((async) {
          final bloc = buildBloc();

          bloc.add(
            VideoRecorderScaleStarted(ScaleStartDetails(pointerCount: 2)),
          );
          async.flushMicrotasks();
          expect(bloc.state.showZoomIndicator, isTrue);

          async.elapse(const Duration(milliseconds: 1000));
          async.flushMicrotasks();

          expect(bloc.state.showZoomIndicator, isFalse);

          // Close inside the fake zone: a real-zone teardown would await
          // microtasks this (now dead) zone can no longer drain and hang.
          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });
    });

    group('isPinchActive', () {
      setUp(stubRecorderDefaults);
      test('is set while a preview scale gesture is in progress', () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);

        bloc.add(VideoRecorderScaleStarted(ScaleStartDetails(pointerCount: 1)));
        await pumpEventQueue();
        expect(bloc.state.isPinchActive, isTrue);

        bloc.add(const VideoRecorderScaleEnded());
        await pumpEventQueue();
        expect(bloc.state.isPinchActive, isFalse);
      });

      test('is cleared by the indicator auto-hide timer as a safety net '
          'when the scale-end callback is lost', () {
        fakeAsync((async) {
          final bloc = buildBloc();

          bloc.add(
            VideoRecorderScaleStarted(ScaleStartDetails(pointerCount: 2)),
          );
          async.flushMicrotasks();
          // No VideoRecorderScaleEnded — the 1000ms auto-hide timer must
          // release the guard so the ruler doesn't stay non-interactive.
          async.elapse(const Duration(milliseconds: 1000));
          async.flushMicrotasks();

          expect(bloc.state.isPinchActive, isFalse);

          // Close inside the fake zone: a real-zone teardown would await
          // microtasks this (now dead) zone can no longer drain and hang.
          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });

      test('is re-asserted when a stationary pinch resumes after the timer '
          'fired mid-gesture', () {
        fakeAsync((async) {
          final bloc = buildBloc();

          bloc.add(
            VideoRecorderScaleStarted(ScaleStartDetails(pointerCount: 2)),
          );
          async.flushMicrotasks();
          // Held stationary >1s: no updates, so the auto-hide timer fires
          // while the two fingers are still down and clears the guard.
          async.elapse(const Duration(milliseconds: 1000));
          async.flushMicrotasks();
          expect(bloc.state.isPinchActive, isFalse);

          // The pinch resumes (second finger still down, unchanged scale):
          // the flag must come back so the ruler can't turn interactive and
          // swallow the lower pinch finger.
          bloc.add(
            VideoRecorderScaleUpdated(ScaleUpdateDetails(pointerCount: 2)),
          );
          async.flushMicrotasks();

          expect(bloc.state.isPinchActive, isTrue);
          expect(bloc.state.showZoomIndicator, isTrue);

          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });
    });

    group('pinch-to-zoom snap', () {
      setUp(stubRecorderDefaults);
      test('pinching down across the 1× detent snaps zoom to 1.0', () async {
        when(
          () => cameraService.setZoomLevel(any()),
        ).thenAnswer((inv) async => inv.positionalArguments.first as double);
        final bloc = buildBloc();
        addTearDown(bloc.close);

        // Start zoomed in past the detent (base = 1.5), then pinch down so
        // the multiplicative zoom (base × scale) crosses 1.0 — the gravity
        // well + detent should lock it to 1×.
        bloc.emit(const VideoRecorderBlocState(zoomLevel: 1.5));
        bloc.add(VideoRecorderScaleStarted(ScaleStartDetails()));
        await pumpEventQueue();
        // 1.5 × 0.9 = 1.35 (still above the detent).
        bloc.add(VideoRecorderScaleUpdated(ScaleUpdateDetails(scale: 0.9)));
        await pumpEventQueue();
        // 1.5 × 0.66 = 0.99 (within the snap tolerance of 1.0).
        bloc.add(VideoRecorderScaleUpdated(ScaleUpdateDetails(scale: 0.66)));
        await pumpEventQueue();

        expect(bloc.state.snappedTo1x, isTrue);
        expect(bloc.state.zoomLevel, closeTo(1.0, 0.02));
      });

      test(
        'snaps to 1.0 when one pinch update jumps across the detent',
        () async {
          when(
            () => cameraService.setZoomLevel(any()),
          ).thenAnswer((inv) async => inv.positionalArguments.first as double);
          final bloc = buildBloc();
          addTearDown(bloc.close);

          bloc.emit(const VideoRecorderBlocState(zoomLevel: 1.5));
          bloc.add(VideoRecorderScaleStarted(ScaleStartDetails()));
          await pumpEventQueue();
          // 1.5 × 0.9 = 1.35, above the detent.
          bloc.add(VideoRecorderScaleUpdated(ScaleUpdateDetails(scale: 0.9)));
          await pumpEventQueue();
          // 1.5 × 0.62 = 0.93: a fast pinch steps over the whole capture
          // window in one pointer update and never lands inside it.
          bloc.add(VideoRecorderScaleUpdated(ScaleUpdateDetails(scale: 0.62)));
          await pumpEventQueue();

          expect(bloc.state.snappedTo1x, isTrue);
          expect(bloc.state.zoomLevel, equals(1.0));
        },
      );

      test('keeps 1× locked while a slow pinch stays inside the detent '
          'and releases it once the pinch leaves', () {
        when(
          () => cameraService.setZoomLevel(any()),
        ).thenAnswer((inv) async => inv.positionalArguments.first as double);
        fakeAsync((async) {
          final bloc = buildBloc();

          void pinchTo(double scale) {
            bloc.add(
              VideoRecorderScaleUpdated(ScaleUpdateDetails(scale: scale)),
            );
            async.flushMicrotasks();
          }

          bloc.emit(const VideoRecorderBlocState(zoomLevel: 1.5));
          bloc.add(VideoRecorderScaleStarted(ScaleStartDetails()));
          async.flushMicrotasks();
          pinchTo(0.72); // 1.08×
          pinchTo(0.70); // 1.05×: engages the detent.
          expect(bloc.state.zoomLevel, equals(1.0));

          // The fingers creep on past the hold time but stay in the detent.
          async.elapse(const Duration(milliseconds: 400));
          pinchTo(0.69); // 1.035×
          // Released, the well would sit at about 1.008×, under the 0.01×
          // the recorder sends, so zoomLevel alone cannot show the lock.
          expect(bloc.state.snappedTo1x, isTrue);
          expect(bloc.state.zoomLevel, equals(1.0));

          pinchTo(0.6); // 0.9×: out of the detent.
          expect(bloc.state.snappedTo1x, isFalse);
          expect(bloc.state.zoomLevel, lessThan(0.98));

          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });

      test('sends 1× on engaging the detent while an older zoom request is '
          'still in flight', () async {
        final pending = <double, Completer<double?>>{};
        when(() => cameraService.setZoomLevel(any())).thenAnswer((inv) {
          final value = inv.positionalArguments.first as double;
          return (pending[value] = Completer<double?>()).future;
        });
        final bloc = buildBloc();
        addTearDown(bloc.close);

        // Applied zoom stays at the default 1× while 1.35× is pending.
        bloc.add(VideoRecorderScaleStarted(ScaleStartDetails()));
        await pumpEventQueue();
        bloc.add(VideoRecorderScaleUpdated(ScaleUpdateDetails(scale: 1.35)));
        await pumpEventQueue();
        bloc.add(VideoRecorderScaleUpdated(ScaleUpdateDetails(scale: 0.93)));
        await pumpEventQueue();

        expect(bloc.state.snappedTo1x, isTrue);
        expect(pending.keys, containsAll(<double>[1.35, 1.0]));

        pending[1.35]!.complete(1.35);
        pending[1.0]!.complete(1.0);
        await pumpEventQueue();

        expect(bloc.state.zoomLevel, equals(1.0));
      });

      test('does not snap a pinch that starts at 1× and leaves it', () async {
        when(
          () => cameraService.setZoomLevel(any()),
        ).thenAnswer((inv) async => inv.positionalArguments.first as double);
        final bloc = buildBloc();
        addTearDown(bloc.close);

        bloc.add(VideoRecorderScaleStarted(ScaleStartDetails()));
        await pumpEventQueue();
        bloc.add(VideoRecorderScaleUpdated(ScaleUpdateDetails(scale: 0.7)));
        await pumpEventQueue();

        expect(bloc.state.snappedTo1x, isFalse);
        expect(bloc.state.zoomLevel, closeTo(0.7, 0.01));
      });

      test('maps zoom multiplicatively as base × pinch scale', () async {
        when(
          () => cameraService.setZoomLevel(any()),
        ).thenAnswer((inv) async => inv.positionalArguments.first as double);
        final bloc = buildBloc();
        addTearDown(bloc.close);

        // From 2×, a 1.5× spread reaches 3× (2 × 1.5) regardless of where in
        // the range the gesture starts — uniform sensitivity.
        bloc.emit(const VideoRecorderBlocState(zoomLevel: 2));
        bloc.add(VideoRecorderScaleStarted(ScaleStartDetails()));
        await pumpEventQueue();
        bloc.add(VideoRecorderScaleUpdated(ScaleUpdateDetails(scale: 1.5)));
        await pumpEventQueue();

        expect(bloc.state.zoomLevel, closeTo(3.0, 0.01));
      });
    });

    group('VideoRecorderZoomedByLongPress', () {
      setUp(stubRecorderDefaults);
      // minZoomLevel = 0.5, maxZoomLevel = 5, base = 1.0 (default),
      // maxDragDistance = 240. Up is negative dy.
      setUp(() {
        when(
          () => cameraService.setZoomLevel(any()),
        ).thenAnswer((inv) async => inv.positionalArguments.first as double);
      });

      test('a full upward drag reaches the camera max zoom', () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderZoomedByLongPress(Offset(0, -240)));
        await pumpEventQueue();

        expect(bloc.state.zoomLevel, closeTo(5.0, 0.01));
      });

      test('maps the upward drag exponentially, not linearly', () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);

        // Half the drag lands on the geometric midpoint sqrt(1 × 5) ≈ 2.236,
        // not the linear midpoint of 3.0. This keeps the most-used low end
        // (1×→2×) gentle instead of jumpy.
        bloc.add(const VideoRecorderZoomedByLongPress(Offset(0, -120)));
        await pumpEventQueue();

        expect(bloc.state.zoomLevel, closeTo(2.2360, 0.01));
        expect(bloc.state.zoomLevel, lessThan(3.0));
      });

      test(
        'a downward drag zooms out below 1× toward the camera min',
        () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);

          // A full downward drag (positive dy) reaches the ultra-wide min 0.5×.
          bloc.add(const VideoRecorderZoomedByLongPress(Offset(0, 240)));
          await pumpEventQueue();

          expect(bloc.state.zoomLevel, closeTo(0.5, 0.01));
          verify(() => cameraService.setZoomLevel(0.5)).called(1);
        },
      );

      test('the downward drag is also mapped exponentially', () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);

        // Half the downward drag lands on sqrt(1 × 0.5) ≈ 0.707.
        bloc.add(const VideoRecorderZoomedByLongPress(Offset(0, 120)));
        await pumpEventQueue();

        expect(bloc.state.zoomLevel, closeTo(0.7071, 0.01));
      });

      test(
        'equal upward drag steps multiply zoom by a constant factor',
        () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);

          // Uniform perceived sensitivity: the zoom at the midpoint squared
          // equals base × the zoom at the endpoint (2.236² ≈ 1 × 5).
          bloc.add(const VideoRecorderZoomedByLongPress(Offset(0, -120)));
          await pumpEventQueue();
          final midZoom = bloc.state.zoomLevel;

          bloc.add(const VideoRecorderZoomedByLongPress(Offset(0, -240)));
          await pumpEventQueue();
          final endZoom = bloc.state.zoomLevel;

          expect(midZoom * midZoom, closeTo(1.0 * endZoom, 0.05));
        },
      );
    });

    group('VideoRecorderLongPressZoomStarted', () {
      setUp(stubRecorderDefaults);
      setUp(() {
        when(
          () => cameraService.setZoomLevel(any()),
        ).thenAnswer((inv) async => inv.positionalArguments.first as double);
      });

      test('captures the current zoom as the drag base', () async {
        // baseZoomLevel defaults to 1×; the gesture must re-anchor it to the
        // live 3× zoom.
        final bloc = buildBloc()
          ..emit(const VideoRecorderBlocState(zoomLevel: 3));
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderLongPressZoomStarted());
        await pumpEventQueue();

        expect(bloc.state.baseZoomLevel, 3.0);
      });

      test(
        'anchors a following drag so it does not snap back to a stale base',
        () async {
          // Path-B regression: recording started elsewhere and a pinch moved
          // zoom to 3× while baseZoomLevel is still the pinch-start 1×. Without
          // the start capture the first drag would jump toward 1×.
          final bloc = buildBloc()
            ..emit(const VideoRecorderBlocState(zoomLevel: 3));
          addTearDown(bloc.close);

          bloc.add(const VideoRecorderLongPressZoomStarted());
          await pumpEventQueue();
          // A small upward drag (10% of the range) nudges zoom up from 3×,
          // not down toward the stale 1× base (which would land near 1.17×).
          bloc.add(const VideoRecorderZoomedByLongPress(Offset(0, -24)));
          await pumpEventQueue();

          expect(bloc.state.zoomLevel, greaterThan(3.0));
          expect(bloc.state.zoomLevel, closeTo(3.155, 0.05));
        },
      );
    });

    group('VideoRecorderFlashToggled', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'cycles off → torch → auto → off and persists each new mode',
        setUp: () {
          when(
            () => cameraService.setFlashMode(any()),
          ).thenAnswer((_) async => true);
        },
        // Starts on off, the default.
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderFlashToggled());
          await pumpEventQueue();
          bloc.add(const VideoRecorderFlashToggled());
          await pumpEventQueue();
          bloc.add(const VideoRecorderFlashToggled());
        },
        expect: () => [
          const VideoRecorderBlocState(flashMode: DivineFlashMode.torch),
          const VideoRecorderBlocState(flashMode: DivineFlashMode.auto),
          // Back to off, the default.
          const VideoRecorderBlocState(),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'does not emit when camera service refuses the change',
        setUp: () {
          when(
            () => cameraService.setFlashMode(any()),
          ).thenAnswer((_) async => false);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderFlashToggled()),
        expect: () => const <VideoRecorderBlocState>[],
      );
    });

    group('VideoRecorderCameraSwitched', () {
      setUp(stubRecorderDefaults);
      late Completer<bool> switchGate;

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'remembers a successful Mac camera switch under the Mac lens key',
        setUp: () {
          debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
          when(() => cameraService.switchCamera())
              .thenAnswer((_) async => true);
          when(() => cameraService.currentLens)
              .thenReturn(DivineCameraLens.back);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderCameraSwitched()),
        verify: (_) {
          verify(() => prefs.setString('camera_macos_last_used_lens', 'back'))
              .called(1);
          verifyNever(() => prefs.setString('camera_last_used_lens', any()));
        },
        tearDown: () => debugDefaultTargetPlatformOverride = null,
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'raises then clears isSwitchingCamera and isFlippingCamera and '
        'propagates the new previewTextureId on a successful switch',
        setUp: () {
          when(
            () => cameraService.switchCamera(),
          ).thenAnswer((_) async => true);
          when(() => cameraService.textureId).thenReturn(42);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderCameraSwitched()),
        expect: () => [
          isA<VideoRecorderBlocState>()
              .having((s) => s.isSwitchingCamera, 'isSwitchingCamera', isTrue)
              .having((s) => s.isFlippingCamera, 'isFlippingCamera', isTrue),
          isA<VideoRecorderBlocState>()
              .having((s) => s.isSwitchingCamera, 'isSwitchingCamera', isFalse)
              .having((s) => s.isFlippingCamera, 'isFlippingCamera', isFalse)
              .having((s) => s.previewTextureId, 'previewTextureId', 42),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'still clears isSwitchingCamera and isFlippingCamera via the finally '
        'when the switch fails',
        setUp: () {
          when(
            () => cameraService.switchCamera(),
          ).thenAnswer((_) async => false);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderCameraSwitched()),
        expect: () => [
          isA<VideoRecorderBlocState>()
              .having((s) => s.isSwitchingCamera, 'isSwitchingCamera', isTrue)
              .having((s) => s.isFlippingCamera, 'isFlippingCamera', isTrue),
          isA<VideoRecorderBlocState>()
              .having((s) => s.isSwitchingCamera, 'isSwitchingCamera', isFalse)
              .having((s) => s.isFlippingCamera, 'isFlippingCamera', isFalse),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'clears isSwitchingCamera and surfaces the error when the switch '
        'throws',
        // Production CameraService catches internally and returns false; the
        // finally exists for an implementation that violates that contract.
        // Without it the blur would stick and block every later switch.
        setUp: () {
          when(
            () => cameraService.switchCamera(),
          ).thenThrow(PlatformException(code: 'SWITCH_FAILED'));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderCameraSwitched()),
        expect: () => [
          isA<VideoRecorderBlocState>().having(
            (s) => s.isSwitchingCamera,
            'isSwitchingCamera',
            isTrue,
          ),
          isA<VideoRecorderBlocState>().having(
            (s) => s.isSwitchingCamera,
            'isSwitchingCamera',
            isFalse,
          ),
        ],
        errors: () => [isA<PlatformException>()],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'drops a second switch tap that lands mid-switch (droppable)',
        setUp: () {
          switchGate = Completer<bool>();
          when(
            () => cameraService.switchCamera(),
          ).thenAnswer((_) => switchGate.future);
          when(() => cameraService.textureId).thenReturn(42);
        },
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoRecorderCameraSwitched())
            ..add(const VideoRecorderCameraSwitched());
          await pumpEventQueue();
          switchGate.complete(true);
          await pumpEventQueue();
        },
        // Only the first tap's emit pair — a rapid double-tap must not queue
        // a second rebind that would just toggle straight back.
        expect: () => [
          isA<VideoRecorderBlocState>().having(
            (s) => s.isSwitchingCamera,
            'isSwitchingCamera',
            isTrue,
          ),
          isA<VideoRecorderBlocState>()
              .having((s) => s.isSwitchingCamera, 'isSwitchingCamera', isFalse)
              .having((s) => s.previewTextureId, 'previewTextureId', 42),
        ],
        verify: (_) {
          verify(() => cameraService.switchCamera()).called(1);
        },
      );
    });

    group('with a take in flight', () {
      setUp(() {
        stubRecorderDefaults();
        when(() => cameraService.switchCamera()).thenAnswer((_) async => true);
        when(() => cameraService.setLens(any())).thenAnswer((_) async => true);
        when(
          () => cameraService.setVideoStabilizationMode(any()),
        ).thenAnswer((_) async => true);
      });

      // A rebind mid-take ends it without a clip on Android, and leaves iOS
      // writing a recording the recorder can no longer stop.
      final takesInFlight = <String, VideoRecorderBlocState>{
        'starting': const VideoRecorderBlocState(isStartingRecording: true),
        'running': const VideoRecorderBlocState(
          recordingState: VideoRecorderState.recording,
        ),
        'stopping': const VideoRecorderBlocState(
          recordingState: VideoRecorderState.recording,
          isStoppingRecording: true,
        ),
        // An auto-stop still saves its clip when the recorder already reads
        // idle, so only isStoppingRecording marks the take as in flight.
        'finalizing an auto-stopped clip': const VideoRecorderBlocState(
          isStoppingRecording: true,
        ),
      };

      for (final MapEntry(key: phase, value: seed) in takesInFlight.entries) {
        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'ignores a camera switch while the take is $phase',
          build: buildBloc,
          seed: () => seed,
          act: (bloc) => bloc.add(const VideoRecorderCameraSwitched()),
          expect: () => const <VideoRecorderBlocState>[],
          verify: (_) => verifyNever(() => cameraService.switchCamera()),
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'ignores a lens change while the take is $phase',
          build: buildBloc,
          seed: () => seed,
          act: (bloc) =>
              bloc.add(const VideoRecorderLensSet(DivineCameraLens.front)),
          expect: () => const <VideoRecorderBlocState>[],
          verify: (_) => verifyNever(() => cameraService.setLens(any())),
        );

        // On Android a stabilization change rebinds the camera too.
        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'ignores a stabilization change while the take is $phase',
          build: buildBloc,
          seed: () => seed,
          act: (bloc) => bloc.add(
            const VideoRecorderStabilizationModeSet(
              DivineVideoStabilizationMode.cinematic,
            ),
          ),
          expect: () => const <VideoRecorderBlocState>[],
          verify: (_) => verifyNever(
            () => cameraService.setVideoStabilizationMode(any()),
          ),
        );
      }

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'applies a lens change once no take is in flight',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoRecorderLensSet(DivineCameraLens.front)),
        verify: (_) => verify(
          () => cameraService.setLens(DivineCameraLens.front),
        ).called(1),
      );
    });

    group('VideoRecorderStabilizationModeSet', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'persists the new mode when the camera accepts it',
        setUp: () {
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => true);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoRecorderStabilizationModeSet(
            DivineVideoStabilizationMode.cinematic,
          ),
        ),
        expect: () => const [
          VideoRecorderBlocState(
            videoStabilizationMode: DivineVideoStabilizationMode.cinematic,
          ),
        ],
        verify: (_) {
          verify(
            () => cameraService.setVideoStabilizationMode(
              DivineVideoStabilizationMode.cinematic,
            ),
          ).called(1);
          verify(
            () =>
                prefs.setString('camera_last_used_stabilization', 'cinematic'),
          ).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'does not emit when camera service refuses the change',
        setUp: () {
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => false);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoRecorderStabilizationModeSet(
            DivineVideoStabilizationMode.standard,
          ),
        ),
        expect: () => const <VideoRecorderBlocState>[],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'ignores a no-op set to the already-active mode',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoRecorderStabilizationModeSet(
            DivineVideoStabilizationMode.off,
          ),
        ),
        expect: () => const <VideoRecorderBlocState>[],
        verify: (_) {
          verifyNever(() => cameraService.setVideoStabilizationMode(any()));
        },
      );

      test(
        'puts the camera back on off when Classic is selected mid-change',
        () async {
          final applying = Completer<void>();
          var current = DivineVideoStabilizationMode.off;
          when(
            () => cameraService.videoStabilizationMode,
          ).thenAnswer((_) => current);
          when(() => cameraService.availableVideoStabilizationModes).thenReturn(
            const [
              DivineVideoStabilizationMode.off,
              DivineVideoStabilizationMode.cinematic,
            ],
          );
          when(() => cameraService.setVideoStabilizationMode(any())).thenAnswer(
            (invocation) async {
              final mode =
                  invocation.positionalArguments.first
                      as DivineVideoStabilizationMode;
              if (mode == DivineVideoStabilizationMode.cinematic) {
                await applying.future;
              }
              current = mode;
              return true;
            },
          );
          final bloc = buildBloc();
          addTearDown(bloc.close);

          bloc.add(
            const VideoRecorderStabilizationModeSet(
              DivineVideoStabilizationMode.cinematic,
            ),
          );
          await pumpEventQueue();
          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.classic),
          );
          await pumpEventQueue();
          applying.complete();
          await pumpEventQueue();

          // Clear the retained request on the mode switch, then clear the
          // cinematic request again when its in-flight application completes.
          verify(
            () => cameraService.setVideoStabilizationMode(
              DivineVideoStabilizationMode.off,
            ),
          ).called(2);
          verify(
            () =>
                prefs.setString('camera_last_used_stabilization', 'cinematic'),
          ).called(1);
          expect(
            bloc.state.videoStabilizationMode,
            isNot(DivineVideoStabilizationMode.cinematic),
          );
        },
      );

      test(
        're-pauses Upload when a stabilization change finishes after the switch',
        () async {
          final applying = Completer<void>();
          when(() => cameraService.setVideoStabilizationMode(any())).thenAnswer(
            (invocation) async {
              final mode =
                  invocation.positionalArguments.first
                      as DivineVideoStabilizationMode;
              if (mode == DivineVideoStabilizationMode.cinematic) {
                await applying.future;
              }
              return true;
            },
          );
          final bloc = buildBloc();
          addTearDown(bloc.close);

          bloc.add(
            const VideoRecorderStabilizationModeSet(
              DivineVideoStabilizationMode.cinematic,
            ),
          );
          await pumpEventQueue();
          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.upload),
          );
          await pumpEventQueue();
          applying.complete();
          await pumpEventQueue();

          verify(
            () =>
                cameraService.handleAppLifecycleState(AppLifecycleState.paused),
          ).called(1);
          verify(
            () =>
                prefs.setString('camera_last_used_stabilization', 'cinematic'),
          ).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'ignores mode changes while recording',
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) => bloc.add(
          const VideoRecorderStabilizationModeSet(
            DivineVideoStabilizationMode.standard,
          ),
        ),
        expect: () => const <VideoRecorderBlocState>[],
        verify: (_) {
          verifyNever(() => cameraService.setVideoStabilizationMode(any()));
          verifyNever(
            () => prefs.setString('camera_last_used_stabilization', any()),
          );
        },
      );
    });

    group('VideoRecorderAspectRatioToggled', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'flips vertical → square → vertical',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderAspectRatioToggled());
          await pumpEventQueue();
          bloc.add(const VideoRecorderAspectRatioToggled());
        },
        expect: () => [
          const VideoRecorderBlocState(aspectRatio: model.AspectRatio.square),
          const VideoRecorderBlocState(),
        ],
      );
    });

    group('VideoRecorderTimerCycled', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'cycles off → three → ten → off',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderTimerCycled());
          await pumpEventQueue();
          bloc.add(const VideoRecorderTimerCycled());
          await pumpEventQueue();
          bloc.add(const VideoRecorderTimerCycled());
        },
        expect: () => [
          const VideoRecorderBlocState(timerDuration: TimerDuration.three),
          const VideoRecorderBlocState(timerDuration: TimerDuration.ten),
          const VideoRecorderBlocState(),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'cycles stop-motion through off → three → five → ten → off',
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recorderMode: VideoRecorderMode.stopMotion,
            ),
          ),
        act: (bloc) async {
          for (var i = 0; i < 4; i++) {
            bloc.add(const VideoRecorderTimerCycled());
            await pumpEventQueue();
          }
        },
        expect: () => [
          for (final timer in const [
            TimerDuration.three,
            TimerDuration.five,
            TimerDuration.ten,
            TimerDuration.off,
          ])
            isA<VideoRecorderBlocState>().having(
              (s) => s.timerDuration,
              'timerDuration',
              timer,
            ),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'does not enable the timer outside capture mode',
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recorderMode: VideoRecorderMode.classic,
              aspectRatio: model.AspectRatio.square,
              showGridLines: true,
            ),
          ),
        act: (bloc) => bloc.add(const VideoRecorderTimerCycled()),
        expect: () => const <VideoRecorderBlocState>[],
      );
    });

    group('VideoRecorderGridLinesToggled', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'toggles showGridLines',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderGridLinesToggled());
          await pumpEventQueue();
          bloc.add(const VideoRecorderGridLinesToggled());
        },
        expect: () => [
          const VideoRecorderBlocState(showGridLines: true),
          const VideoRecorderBlocState(),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'persists each choice',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderGridLinesToggled());
          await pumpEventQueue();
          bloc.add(const VideoRecorderGridLinesToggled());
        },
        verify: (_) {
          verify(
            () => prefs.setBool('camera_grid_lines_enabled', true),
          ).called(1);
          verify(
            () => prefs.setBool('camera_grid_lines_enabled', false),
          ).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a persisted off choice keeps the grid hidden on mode switch',
        setUp: () {
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => true);
          when(
            () => prefs.getBool('camera_grid_lines_enabled'),
          ).thenReturn(false);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoRecorderRecorderModeSet(VideoRecorderMode.classic),
        ),
        verify: (bloc) {
          expect(bloc.state.recorderMode, VideoRecorderMode.classic);
          expect(bloc.state.showGridLines, isFalse);
        },
      );
    });

    group('VideoRecorderActionRailToggled', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'unfolds the capture rail and folds it again',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderActionRailToggled());
          await pumpEventQueue();
          bloc.add(const VideoRecorderActionRailToggled());
        },
        expect: () => const [
          VideoRecorderBlocState(isActionRailExpanded: true),
          VideoRecorderBlocState(),
        ],
      );

      test('a starting take folds the rail', () async {
        when(
          () => cameraService.startRecording(
            maxDuration: any(named: 'maxDuration'),
          ),
        ).thenAnswer((_) async => true);
        final bloc = buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              isCameraInitialized: true,
              canRecord: true,
              isActionRailExpanded: true,
            ),
          );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderRecordingStartRequested());
        final starting = await bloc.stream.firstWhere(
          (state) => state.isStartingRecording,
        );

        expect(starting.isActionRailExpanded, isFalse);
      });

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a late options tap cannot reopen the rail while a take starts',
        build: buildBloc,
        seed: () => const VideoRecorderBlocState(isStartingRecording: true),
        act: (bloc) => bloc.add(const VideoRecorderActionRailToggled()),
        expect: () => <VideoRecorderBlocState>[],
      );
    });

    group('VideoRecorderGhostFrameModeSet', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'sets the ghost frame mode',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoRecorderGhostFrameModeSet(GhostFrameMode.loopStart),
        ),
        expect: () => const [
          VideoRecorderBlocState(ghostFrameMode: GhostFrameMode.loopStart),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'turns the ghost off',
        build: buildBloc,
        seed: () => const VideoRecorderBlocState(
          ghostFrameMode: GhostFrameMode.lastTake,
        ),
        act: (bloc) =>
            bloc.add(const VideoRecorderGhostFrameModeSet(GhostFrameMode.off)),
        expect: () => const [VideoRecorderBlocState()],
      );
    });

    group('VideoRecorderZoomLevelSet', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'emits new zoom level when in bounds and camera accepts',
        setUp: () {
          when(
            () => cameraService.setZoomLevel(any()),
          ).thenAnswer((inv) async => inv.positionalArguments.first as double);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderZoomLevelSet(2)),
        expect: () => const [
          VideoRecorderBlocState(
            zoomLevel: 2,
            minZoomLevel: 0.5,
            maxZoomLevel: 5,
            showZoomIndicator: true,
          ),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'drops a stale zoom whose platform reply lands after a newer one',
        setUp: () {
          final slowFirst = Completer<double?>();
          when(() => cameraService.setZoomLevel(any())).thenAnswer((inv) {
            final requested = inv.positionalArguments.first as double;
            if (requested == 2) return slowFirst.future;
            // The newer request finishes first; release the older reply
            // afterwards so it arrives late, as a busy platform thread does.
            scheduleMicrotask(() => slowFirst.complete(2));
            return Future.value(requested);
          });
        },
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoRecorderZoomLevelSet(2))
            ..add(const VideoRecorderZoomLevelSet(3));
          await pumpEventQueue();
        },
        expect: () => const [
          VideoRecorderBlocState(
            zoomLevel: 3,
            minZoomLevel: 0.5,
            maxZoomLevel: 5,
            showZoomIndicator: true,
          ),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'emits the zoom the camera actually applied — not the request — '
        'when the OS silently clamps it, and mirrors the shrunk range',
        setUp: () {
          // Runtime-restricted camera: requests above 2.5 are applied as
          // 2.5 (iOS clamps them silently, without an error). The service
          // getters still report the stale configure-time range (5.0)
          // until the first set refreshes them to the live range (2.5) —
          // mirroring how the real service learns of the restriction.
          var restricted = false;
          when(() => cameraService.setZoomLevel(any())).thenAnswer((inv) async {
            final requested = inv.positionalArguments.first as double;
            if (requested <= 2.5) return requested;
            restricted = true;
            return 2.5;
          });
          when(
            () => cameraService.maxZoomLevel,
          ).thenAnswer((_) => restricted ? 2.5 : 5.0);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderZoomLevelSet(4)),
        expect: () => const [
          VideoRecorderBlocState(
            zoomLevel: 2.5,
            minZoomLevel: 0.5,
            maxZoomLevel: 2.5,
            showZoomIndicator: true,
          ),
        ],
      );

      test('heals a stale shrunk ceiling on pinch-out even when the clamp '
          'pins the zoom to the current level', () async {
        // The live max was restricted to 2.5 and the user is pinned there.
        // The restriction has since lifted (live max back to 5.0) but the
        // service still advertises the stale 2.5 until the next set's
        // read-back refreshes it. A pinch-out clamps back to 2.5 (== the
        // current zoom), so the applied zoom doesn't move — the dispatch
        // must still fire so the ceiling heals on this gesture rather than
        // staying capped until the user first pinches back in.
        var healed = false;
        when(() => cameraService.setZoomLevel(any())).thenAnswer((inv) async {
          healed = true;
          return inv.positionalArguments.first as double;
        });
        when(
          () => cameraService.maxZoomLevel,
        ).thenAnswer((_) => healed ? 5.0 : 2.5);

        final bloc = buildBloc()
          ..emit(
            const VideoRecorderBlocState(zoomLevel: 2.5, maxZoomLevel: 2.5),
          );
        addTearDown(bloc.close);

        bloc.add(VideoRecorderScaleStarted(ScaleStartDetails(pointerCount: 2)));
        await pumpEventQueue();
        // 2.5 × 1.6 = 4.0 > stale max 2.5, so clampedZoom pins back to 2.5.
        bloc.add(VideoRecorderScaleUpdated(ScaleUpdateDetails(scale: 1.6)));
        await pumpEventQueue();

        verify(() => cameraService.setZoomLevel(2.5)).called(1);
        expect(bloc.state.maxZoomLevel, 5.0);
      });

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'no-op when zoom value out of bounds',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderZoomLevelSet(99)),
        expect: () => const <VideoRecorderBlocState>[],
        verify: (_) {
          verifyNever(() => cameraService.setZoomLevel(any()));
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'no-op when camera service refuses',
        setUp: () {
          when(
            () => cameraService.setZoomLevel(any()),
          ).thenAnswer((_) async => null);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderZoomLevelSet(2)),
        expect: () => const <VideoRecorderBlocState>[],
      );
    });

    group('VideoRecorderFocusPointSet', () {
      setUp(stubRecorderDefaults);
      test(
        'emits focusPoint then resets to zero after the auto-hide timer',
        () {
          fakeAsync((async) {
            when(
              () => cameraService.setFocusPoint(any()),
            ).thenAnswer((_) async => true);

            final bloc = buildBloc();
            bloc.add(const VideoRecorderFocusPointSet(Offset(0.5, 0.5)));
            async.flushMicrotasks();
            expect(bloc.state.focusPoint, const Offset(0.5, 0.5));

            async.elapse(const Duration(milliseconds: 800));
            async.flushMicrotasks();
            expect(bloc.state.focusPoint, Offset.zero);

            unawaited(bloc.close());
            async.flushMicrotasks();
          });
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'shows no focus ring when the camera refuses the point',
        setUp: () {
          when(
            () => cameraService.setFocusPoint(any()),
          ).thenAnswer((_) async => false);
        },
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoRecorderFocusPointSet(Offset(0.5, 0.5))),
        expect: () => const <VideoRecorderBlocState>[],
        verify: (_) => verify(
          () => cameraService.setFocusPoint(const Offset(0.5, 0.5)),
        ).called(1),
      );
    });

    group('VideoRecorderRecordingToggleRequested', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'when idle, dispatches RecordingStartRequested',
        setUp: () {
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) async => true);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderRecordingToggleRequested()),
        // start emits: isStartingRecording=true → recording → isStartingRecording=false
        verify: (bloc) {
          expect(bloc.state.isStartingRecording, isFalse);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'when camera is mid-switch, the toggle is ignored',
        setUp: () {
          when(() => cameraService.isSwitchingCamera).thenReturn(true);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderRecordingToggleRequested()),
        expect: () => const <VideoRecorderBlocState>[],
        verify: (_) {
          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );
        },
      );
    });

    group('recording sound preparation', () {
      setUp(stubRecorderDefaults);
      late _MockAudioPlaybackService audioService;
      final remoteSound = model.AudioEvent(
        id: 'remote',
        pubkey: 'abc',
        createdAt: 0,
        url: 'https://example.com/audio.mp3',
      );

      setUp(() {
        audioService = _MockAudioPlaybackService();
        when(audioService.configureForRecording).thenAnswer((_) async {});
        when(
          () => audioService.loadAudio(any()),
        ).thenAnswer((_) async => const Duration(seconds: 5));
        when(
          () => audioService.loadAudioFromFile(any()),
        ).thenAnswer((_) async => const Duration(seconds: 5));
        when(audioService.play).thenAnswer((_) async {});
        when(audioService.dispose).thenAnswer((_) async {});
        when(
          () => cameraService.startRecording(
            maxDuration: any(named: 'maxDuration'),
          ),
        ).thenAnswer((_) async => true);
      });

      StartObservingRecorder buildBlocWithSound(model.AudioEvent sound) {
        return StartObservingRecorder(
          readClipManager: () => clipManager,
          readVideoEditor: () => videoEditor,
          readVideoEditorState: () =>
              VideoEditorProviderState(selectedSound: sound),
          readSharedPreferences: () => prefs,
          cameraService: cameraService,
          audioPlaybackServiceFactory: () => audioService,
        );
      }

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'loads imported audio from file instead of parsing it as a URL',
        build: () => buildBlocWithSound(
          model.AudioEvent.fromLocalImport(
            id: '${model.AudioEvent.localImportMarker}_1',
            filePath: '/var/mobile/draft_audio/import.mp3',
            createdAt: 0,
            title: 'Imported',
            mimeType: 'audio/mpeg',
          ),
        ),
        act: (bloc) => bloc.add(const VideoRecorderRecordingStartRequested()),
        verify: (_) {
          verify(
            () => audioService.loadAudioFromFile(
              '/var/mobile/draft_audio/import.mp3',
            ),
          ).called(1);
          verifyNever(() => audioService.loadAudio(any()));
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'loads remote audio via loadAudio',
        build: () => buildBlocWithSound(remoteSound),
        act: (bloc) => bloc.add(const VideoRecorderRecordingStartRequested()),
        verify: (_) {
          verify(
            () => audioService.loadAudio('https://example.com/audio.mp3'),
          ).called(1);
          verifyNever(() => audioService.loadAudioFromFile(any()));
        },
      );

      test(
        'keeps the take canceled after returning during sound prep',
        () async {
          final loadStarted = Completer<void>();
          final loadResult = Completer<Duration>();
          when(() => audioService.loadAudio(any())).thenAnswer((_) {
            loadStarted.complete();
            return loadResult.future;
          });
          when(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).thenAnswer((_) async {});
          when(
            () => cameraService.setRemoteRecordControlEnabled(
              enabled: any(named: 'enabled'),
            ),
          ).thenAnswer((_) async => false);
          when(cameraService.stopRecording).thenAnswer((_) async => null);
          final bloc = buildBlocWithSound(remoteSound);
          addTearDown(bloc.close);
          addTearDown(() {
            if (!loadResult.isCompleted) loadResult.complete(Duration.zero);
          });

          bloc.add(const VideoRecorderRecordingStartRequested());
          await loadStarted.future;
          expect(bloc.state.isStartingRecording, isTrue);

          final paused = Completer<void>();
          bloc
            ..add(const VideoRecorderRecordingLockedForNavigation())
            ..add(VideoRecorderCameraPausedForNavigation(completion: paused));
          await paused.future;
          expect(bloc.state.recordingLockedForNavigation, isTrue);
          await _atRecorderState(
            bloc,
            (state) =>
                state.isCameraInitialized &&
                !state.recordingLockedForNavigation,
            () => bloc.add(const VideoRecorderInitializeRequested()),
          );

          loadResult.complete(const Duration(seconds: 5));
          await bloc.startDone.future;

          expect(bloc.state.recordingState, VideoRecorderState.idle);
          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );
          verifyNever(audioService.play);
        },
      );
    });

    group('RecordingStartRequested → flags-in-state migration', () {
      setUp(stubRecorderDefaults);
      test('reports analytics only after native recording succeeds', () async {
        final reportedModes = <VideoRecorderMode>[];
        when(
          () => cameraService.startRecording(
            maxDuration: any(named: 'maxDuration'),
          ),
        ).thenAnswer((_) async => true);
        final bloc = buildBloc(onRecordingStarted: reportedModes.add);
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderRecordingStartRequested());
        await bloc.stream.firstWhere(
          (state) =>
              state.recordingState == VideoRecorderState.recording &&
              !state.isStartingRecording,
        );

        expect(reportedModes, [VideoRecorderMode.capture]);
      });

      test('does not report analytics when native recording fails', () async {
        final reportedModes = <VideoRecorderMode>[];
        when(
          () => cameraService.startRecording(
            maxDuration: any(named: 'maxDuration'),
          ),
        ).thenAnswer((_) async => false);
        final bloc = buildBloc(onRecordingStarted: reportedModes.add);
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderRecordingStartRequested());
        await bloc.stream.firstWhere(
          (state) =>
              state.recordingState == VideoRecorderState.idle &&
              !state.isStartingRecording,
        );

        expect(reportedModes, isEmpty);
      });

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'sets isStartingRecording true before the camera call and false '
        'after, with recordingState transitioning to recording',
        setUp: () {
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) async => true);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderRecordingStartRequested()),
        // Expected sequence:
        //   1. isStartingRecording=true, baseZoomLevel=1.0
        //   2. recordingState=recording (no countdown path)
        //   3. isStartingRecording=false (success)
        verify: (bloc) {
          expect(bloc.state.recordingState, VideoRecorderState.recording);
          expect(bloc.state.isStartingRecording, isFalse);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'on camera-rejected start, recordingState returns to idle and '
        'isStartingRecording resets to false',
        setUp: () {
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) async => false);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderRecordingStartRequested()),
        verify: (bloc) {
          expect(bloc.state.recordingState, VideoRecorderState.idle);
          expect(bloc.state.isStartingRecording, isFalse);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'guards against re-entry when isStartingRecording is already true',
        build: () =>
            buildBloc()
              ..emit(const VideoRecorderBlocState(isStartingRecording: true)),
        act: (bloc) => bloc.add(const VideoRecorderRecordingStartRequested()),
        expect: () => const <VideoRecorderBlocState>[],
        verify: (_) {
          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'guards against start when isStoppingRecording is true',
        build: () =>
            buildBloc()
              ..emit(const VideoRecorderBlocState(isStoppingRecording: true)),
        act: (bloc) => bloc.add(const VideoRecorderRecordingStartRequested()),
        expect: () => const <VideoRecorderBlocState>[],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'starts classic recording immediately when capture timer was set',
        setUp: () {
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) async => true);
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recorderMode: VideoRecorderMode.classic,
              aspectRatio: model.AspectRatio.square,
              showGridLines: true,
              timerDuration: TimerDuration.three,
            ),
          ),
        act: (bloc) => bloc.add(const VideoRecorderRecordingStartRequested()),
        expect: () => const [
          VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            aspectRatio: model.AspectRatio.square,
            showGridLines: true,
            timerDuration: TimerDuration.three,
            isStartingRecording: true,
          ),
          VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            recordingState: VideoRecorderState.recording,
            aspectRatio: model.AspectRatio.square,
            showGridLines: true,
            timerDuration: TimerDuration.three,
            isStartingRecording: true,
          ),
          VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            recordingState: VideoRecorderState.recording,
            aspectRatio: model.AspectRatio.square,
            showGridLines: true,
            timerDuration: TimerDuration.three,
          ),
        ],
        verify: (_) {
          verifyNever(
            () => cameraService.setVolumeKeysEnabled(
              enabled: any(named: 'enabled'),
            ),
          );
          verify(
            () => cameraService.startRecording(
              maxDuration: const Duration(seconds: 6),
            ),
          ).called(1);
        },
      );
    });

    group('RecordingStartRequested → countdown mic release (#4539)', () {
      setUp(stubRecorderDefaults);
      late _MockCountdownSoundService countdownSounds;

      setUp(() {
        countdownSounds = _MockCountdownSoundService();
        when(countdownSounds.preload).thenAnswer((_) async {});
        when(countdownSounds.playShortBeep).thenAnswer((_) async {});
        when(countdownSounds.playLongBeepAndWait).thenAnswer((_) async {});
        when(countdownSounds.dispose).thenAnswer((_) async {});
        when(
          () => cameraService.setVolumeKeysEnabled(
            enabled: any(named: 'enabled'),
          ),
        ).thenAnswer((_) async => true);
        when(cameraService.suspendAudioCapture).thenAnswer((_) async {});
        when(cameraService.resumeAudioCapture).thenAnswer((_) async {});
        when(
          () => cameraService.startRecording(
            maxDuration: any(named: 'maxDuration'),
          ),
        ).thenAnswer((_) async => true);
      });

      VideoRecorderBloc buildCountdownBloc({bool libraryReaction = false}) =>
          VideoRecorderBloc(
            readClipManager: () => clipManager,
            readVideoEditor: () => videoEditor,
            readVideoEditorState: VideoEditorProviderState.new,
            readSharedPreferences: () => prefs,
            cameraService: cameraService,
            countdownSoundServiceFactory: () => countdownSounds,
            reactionRecordingOwner: libraryReaction
                ? (
                    clipManager: clipManager,
                    isCurrent: () => true,
                    retain: (_) async {},
                  )
                : null,
          )..emit(
            const VideoRecorderBlocState(timerDuration: TimerDuration.three),
          );

      test(
        'closes the mic before the first beep and reopens it after the last, '
        'ahead of the record call',
        () {
          fakeAsync((async) {
            final bloc = buildCountdownBloc();
            bloc.add(const VideoRecorderRecordingStartRequested());
            async.flushMicrotasks();

            // The mic is closed before any beep reaches the speaker, and it
            // stays closed for the whole countdown.
            verifyInOrder([
              cameraService.suspendAudioCapture,
              countdownSounds.playShortBeep,
            ]);
            verifyNever(cameraService.resumeAudioCapture);
            verifyNever(
              () => cameraService.startRecording(
                maxDuration: any(named: 'maxDuration'),
              ),
            );

            async.elapse(const Duration(seconds: 3));
            async.flushMicrotasks();

            // Reopened only once the "go" beep has finished, and before the
            // record call so the reopen never delays the recording itself.
            verifyInOrder([
              countdownSounds.playLongBeepAndWait,
              cameraService.resumeAudioCapture,
              () => cameraService.startRecording(
                maxDuration: any(named: 'maxDuration'),
              ),
            ]);
            expect(bloc.state.recordingState, VideoRecorderState.recording);
            expect(bloc.state.isStartingRecording, isFalse);

            unawaited(bloc.close());
            async.flushMicrotasks();
          });
        },
      );

      test('reports footage as captured only once the countdown is over', () {
        fakeAsync((async) {
          final bloc = buildCountdownBloc();
          bloc.add(const VideoRecorderRecordingStartRequested());
          async.flushMicrotasks();

          // Recording already for the countdown, but nothing is written yet —
          // a chroma-key video backdrop must not start playing here.
          expect(bloc.state.isRecording, isTrue);
          expect(bloc.state.isCapturingFootage, isFalse);

          async.elapse(const Duration(seconds: 3));
          async.flushMicrotasks();

          expect(bloc.state.isCapturingFootage, isTrue);

          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });

      test('cancels a Library countdown before opening the mic', () {
        fakeAsync((async) {
          final bloc = buildCountdownBloc(libraryReaction: true);
          bloc.add(const VideoRecorderRecordingStartRequested());
          async.flushMicrotasks();
          expect(bloc.state.countdownValue, 3);
          verify(cameraService.suspendAudioCapture).called(1);

          // The screen sends Stop when system Back interrupts a pending take.
          bloc.add(const VideoRecorderRecordingStopRequested());
          async.flushMicrotasks();
          expect(bloc.state.hasRecordingInFlight, isFalse);
          expect(bloc.state.countdownValue, 0);
          expect(bloc.state.pendingStopAfterStart, isFalse);
          async.elapse(const Duration(seconds: 3));
          verifyNever(cameraService.resumeAudioCapture);
          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );
          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });

      test('leaves the mic alone when the timer is off', () {
        fakeAsync((async) {
          // Same wiring, but the default state has no timer set.
          final bloc = buildCountdownBloc()
            ..emit(const VideoRecorderBlocState());
          bloc.add(const VideoRecorderRecordingStartRequested());
          async.flushMicrotasks();

          verifyNever(cameraService.suspendAudioCapture);
          verifyNever(cameraService.resumeAudioCapture);
          verify(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).called(1);

          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });
    });

    group('RecordingStopRequested → start-cancel fast path', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'when called during startRecording, sets pendingStopAfterStart '
        'without touching the camera service',
        build: () =>
            buildBloc()
              ..emit(const VideoRecorderBlocState(isStartingRecording: true)),
        act: (bloc) => bloc.add(const VideoRecorderRecordingStopRequested()),
        expect: () => const [
          VideoRecorderBlocState(
            isStartingRecording: true,
            pendingStopAfterStart: true,
          ),
        ],
        verify: (_) {
          // No native stop is fired — the start handler will dispatch a
          // proper stop after startRecording() completes.
          verifyNever(() => cameraService.stopRecording());
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'when isStoppingRecording is already true, is fully ignored',
        build: () =>
            buildBloc()
              ..emit(const VideoRecorderBlocState(isStoppingRecording: true)),
        act: (bloc) => bloc.add(const VideoRecorderRecordingStopRequested()),
        expect: () => const <VideoRecorderBlocState>[],
        verify: (_) {
          verifyNever(() => cameraService.stopRecording());
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'when idle with no video result, the stop event is a no-op',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderRecordingStopRequested()),
        expect: () => const <VideoRecorderBlocState>[],
        verify: (_) {
          verifyNever(() => cameraService.stopRecording());
        },
      );
    });

    group('RecordingStopRequested → failure recovery', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'resets to idle when the native stop throws, so isStoppingRecording '
        'is never latched true and future stops are not permanently blocked',
        setUp: () {
          when(
            () => cameraService.stopRecording(),
          ).thenThrow(Exception('native stop failed'));
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) => bloc.add(const VideoRecorderRecordingStopRequested()),
        errors: () => [isA<Exception>()],
        expect: () => [
          isA<VideoRecorderBlocState>()
              .having(
                (s) => s.isStoppingRecording,
                'isStoppingRecording',
                isTrue,
              )
              .having(
                (s) => s.recordingState,
                'recordingState',
                VideoRecorderState.recording,
              ),
          isA<VideoRecorderBlocState>()
              .having(
                (s) => s.isStoppingRecording,
                'isStoppingRecording',
                isFalse,
              )
              .having(
                (s) => s.recordingState,
                'recordingState',
                VideoRecorderState.idle,
              ),
        ],
        verify: (bloc) {
          expect(bloc.state.isStoppingRecording, isFalse);
          expect(bloc.state.recordingState, VideoRecorderState.idle);
          // The duration timer is stopped on the recovery path too —
          // resetRecording() alone leaves it running.
          verify(() => clipManager.stopRecording()).called(1);
          verify(() => clipManager.resetRecording()).called(1);
        },
      );

      late _MockEditorVideo wakelockRecorded;
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a wakelock disable failure is swallowed (best-effort) — the stop '
        'still completes, no error is surfaced, and the recorder is not '
        'driven into the recovery path',
        setUp: () {
          wakelockPlusPlatformInstance = _ThrowingWakelockDisablePlatform();
          // A real clip, so the only thing that could surface an error here
          // is the wakelock failure itself (a null result would report
          // RecordingProducedNoVideoException regardless of the wakelock).
          final recorded = wakelockRecorded = _MockEditorVideo();
          when(
            recorded.safeFilePath,
          ).thenAnswer((_) => Completer<String>().future);
          when(
            () => cameraService.stopRecording(),
          ).thenAnswer((_) async => recorded);
          when(
            () => clipManager.addClip(
              video: recorded,
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              lensMetadata: any(named: 'lensMetadata'),
              limitClipDuration: any(named: 'limitClipDuration'),
              captureChromaKey: any(named: 'captureChromaKey'),
            ),
          ).thenReturn(
            DivineVideoClip(
              id: 'wakelock-clip',
              video: recorded,
              duration: const Duration(seconds: 2),
              recordedAt: DateTime(2024),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            ),
          );
          when(
            () => clipManager.saveClipToLibrary(any()),
          ).thenAnswer((_) async => true);
        },
        tearDown: () {
          wakelockPlusPlatformInstance = _FakeWakelockPlatform();
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) => bloc.add(const VideoRecorderRecordingStopRequested()),
        // No error reaches addError: the wakelock failure is logged and
        // swallowed by _disableWakelockSafely, never the recovery catch.
        errors: () => const <Object>[],
        verify: (bloc) {
          expect(bloc.state.isStoppingRecording, isFalse);
          expect(bloc.state.recordingState, VideoRecorderState.idle);
          // The duration timer is still cancelled even though wakelock threw,
          // and the clip is kept rather than reset by the recovery path.
          verify(() => clipManager.stopRecording()).called(1);
          verifyNever(() => clipManager.resetRecording());
          verify(
            () => clipManager.addClip(
              video: wakelockRecorded,
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              lensMetadata: any(named: 'lensMetadata'),
              limitClipDuration: any(named: 'limitClipDuration'),
              captureChromaKey: any(named: 'captureChromaKey'),
            ),
          ).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'when stopRecording() returns no video file, reports '
        'RecordingProducedNoVideoException via addError and still resets '
        'to idle so the recorder is not stuck (#9210)',
        setUp: () {
          when(
            () => cameraService.stopRecording(),
          ).thenAnswer((_) async => null);
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) => bloc.add(const VideoRecorderRecordingStopRequested()),
        errors: () => [isA<RecordingProducedNoVideoException>()],
        verify: (bloc) {
          expect(bloc.state.isStoppingRecording, isFalse);
          expect(bloc.state.recordingState, VideoRecorderState.idle);
          // stopRecording() must still run so the periodic duration timer
          // is cancelled; the in-progress segment is cleared too.
          verify(() => clipManager.stopRecording()).called(1);
          verify(() => clipManager.clearActiveRecordingDuration()).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a new stop is honored after a recovery — isStoppingRecording is '
        'cleared, not latched, so the recorder is not permanently blocked',
        setUp: () {
          var calls = 0;
          when(() => cameraService.stopRecording()).thenAnswer((_) async {
            calls++;
            if (calls == 1) throw Exception('native stop failed');
            return null;
          });
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingStopRequested());
          await pumpEventQueue();
          // Re-arm to recording; the second stop must reach the native call
          // rather than bail on a latched isStoppingRecording guard.
          bloc.emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          );
          bloc.add(const VideoRecorderRecordingStopRequested());
        },
        // First call throws (recovery path); second returns null, which
        // now also reports RecordingProducedNoVideoException.
        errors: () => [
          isA<Exception>(),
          isA<RecordingProducedNoVideoException>(),
        ],
        verify: (bloc) {
          // Both stops reached the native call — the first recovered without
          // latching isStoppingRecording=true (which would have bailed the
          // second at the top of the handler).
          verify(() => cameraService.stopRecording()).called(2);
          expect(bloc.state.isStoppingRecording, isFalse);
          expect(bloc.state.recordingState, VideoRecorderState.idle);
        },
      );
    });

    group('RecordingStopRequested → immediate stop feedback', () {
      setUp(stubRecorderDefaults);
      late Completer<EditorVideo?> nativeStop;

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'freezes the timer and the shutter while the native stop is still '
        'finalizing',
        setUp: () {
          // iOS with a look-ahead stabilization mode holds the native stop
          // ~1.6s while the camera hands over the last frames.
          nativeStop = Completer<EditorVideo?>();
          when(
            () => cameraService.stopRecording(),
          ).thenAnswer((_) => nativeStop.future);
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingStopRequested());
          await pumpEventQueue();

          try {
            verify(() => cameraService.stopRecording()).called(1);
            expect(nativeStop.isCompleted, isFalse);
            verify(() => clipManager.stopRecording()).called(1);
            expect(bloc.state.isRecording, isTrue);
            expect(bloc.state.showsActiveRecording, isFalse);
          } finally {
            // Release the stop even when an expectation fails, or the handler
            // stays suspended and the test hangs until its timeout.
            nativeStop.complete(null);
            await pumpEventQueue();
          }
        },
        errors: () => [isA<RecordingProducedNoVideoException>()],
        verify: (bloc) {
          expect(bloc.state.isRecording, isFalse);
          // The freeze at the tap is the only stop; the timer is not stopped
          // a second time when the native call returns.
          verifyNever(() => clipManager.stopRecording());
        },
      );
    });

    group('Library reaction recording ownership', () {
      setUp(stubRecorderDefaults);

      test(
        'recovers a stopped take if its first write fails after close',
        () async {
          final retained = <DivineVideoClip>[];
          final firstWrite = Completer<bool>();
          final nativeVideo = _MockEditorVideo();
          when(nativeVideo.safeFilePath).thenAnswer(
            (_) => Completer<String>().future,
          );
          when(() => clipManager.recordingElapsed).thenReturn(
            const Duration(seconds: 2),
          );
          final take = DivineVideoClip(
            id: 'stopped-take',
            video: nativeVideo,
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.utc(2026),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
          );
          when(cameraService.stopRecording)
              .thenAnswer((_) async => nativeVideo);
          when(
            () => clipManager.addClip(
              video: nativeVideo,
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              lensMetadata: any(named: 'lensMetadata'),
              limitClipDuration: any(named: 'limitClipDuration'),
              captureChromaKey: any(named: 'captureChromaKey'),
              secondaryRecording: any(named: 'secondaryRecording'),
              secondaryPipCenter: any(named: 'secondaryPipCenter'),
              secondaryPipScale: any(named: 'secondaryPipScale'),
              secondaryPipRotation: any(named: 'secondaryPipRotation'),
              secondaryPipAspectRatio: any(named: 'secondaryPipAspectRatio'),
            ),
          ).thenReturn(take);
          when(() => clipManager.saveClipToLibrary(take)).thenAnswer(
            (_) => firstWrite.future,
          );
          registerFallbackValue(Future<void>.value());
          when(() => clipManager.trackClipEnrichment(any(), any()))
              .thenReturn(null);

          var isCurrent = true;
          final bloc =
              buildBloc(
                reactionRecordingOwner: (
                  clipManager: clipManager,
                  isCurrent: () => isCurrent,
                  retain: (clip) async => retained.add(clip),
                ),
              )..emit(
                const VideoRecorderBlocState(recordingState: .recording),
              );
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderRecordingStopRequested());
          await pumpEventQueue();
          expect(bloc.state.isRecording, isFalse);
          verify(() => clipManager.saveClipToLibrary(take)).called(1);
          isCurrent = false;
          await bloc.close();

          firstWrite.complete(false);
          await pumpEventQueue();
          expect(retained, [take]);
        },
      );

      for (final stage in ['stopping', 'recording', 'starting']) {
        test(
          'retains the original account’s take when the recorder is $stage',
          () async {
            final nativeStop = Completer<EditorVideo?>();
            final stopRequested = Completer<void>();
            final nativeStart = Completer<bool>();
            final startRequested = Completer<void>();
            final retained = Completer<DivineVideoClip>();
            final releaseRetention = Completer<void>();
            final video = EditorVideo.file('/tmp/reaction_take.mp4');
            const duration = Duration(seconds: 2);
            final clip = DivineVideoClip(
              id: 'reaction_take',
              video: video,
              duration: duration,
              recordedAt: DateTime.utc(2026),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            );
            when(() => clipManager.recordingElapsed).thenReturn(duration);
            clipManager.generation = 1;
            when(
              () => cameraService.startRecording(
                maxDuration: any(named: 'maxDuration'),
              ),
            ).thenAnswer((_) {
              startRequested.complete();
              return nativeStart.future;
            });
            when(() => cameraService.stopRecording()).thenAnswer((_) {
              stopRequested.complete();
              return nativeStop.future;
            });
            when(
              () => clipManager.buildRecordedClip(
                video: video,
                duration: stage == 'starting'
                    ? any(named: 'duration')
                    : duration,
                originalAspectRatio: any(named: 'originalAspectRatio'),
                targetAspectRatio: any(named: 'targetAspectRatio'),
                lensMetadata: any(named: 'lensMetadata'),
                secondaryPipCenter: any(named: 'secondaryPipCenter'),
                secondaryPipScale: any(named: 'secondaryPipScale'),
                secondaryPipRotation: any(named: 'secondaryPipRotation'),
                secondaryPipAspectRatio: any(named: 'secondaryPipAspectRatio'),
              ),
            ).thenReturn(clip);

            var isCurrent = true;
            final bloc = buildBloc(
              readClipManager: () {
                if (!isCurrent) throw StateError('Account container disposed');
                return clipManager;
              },
              reactionRecordingOwner: (
                clipManager: clipManager,
                isCurrent: () => isCurrent,
                retain: (clip) async {
                  retained.complete(clip);
                  if (stage == 'stopping') await releaseRetention.future;
                },
              ),
            );
            if (stage == 'starting') {
              bloc.add(const VideoRecorderRecordingStartRequested());
              await startRequested.future;
            } else {
              bloc.emit(
                const VideoRecorderBlocState(
                  recordingState: VideoRecorderState.recording,
                ),
              );
            }
            if (stage == 'stopping') {
              addTearDown(bloc.close);
              bloc.add(const VideoRecorderRecordingStopRequested());
              await stopRequested.future;
              isCurrent = false;
              final closing = bloc.close();
              nativeStop.complete(video);
              await retained.future;
              try {
                verifyNever(() => cameraService.dispose());
              } finally {
                releaseRetention.complete();
              }
              await closing;
            } else {
              final closing = bloc.close();
              final firstCameraAction = Future.any([
                stopRequested.future.then((_) => 'stop'),
                closing.then((_) => 'close'),
              ]);
              if (stage == 'starting') {
                isCurrent = false;
                clipManager.generation++;
                nativeStart.complete(true);
              }
              final action = await firstCameraAction;
              nativeStop.complete(video);
              expect(action, 'stop');
              await closing;
              verify(() => cameraService.dispose()).called(1);
            }

            expect(await retained.future, same(clip));
            expect(bloc.state.isRecording, isFalse);
            verify(() => cameraService.stopRecording()).called(1);
            if (stage == 'starting') {
              verifyNever(
                () => clipManager.startRecording(
                  timeScale: any(named: 'timeScale'),
                ),
              );
              verifyNever(() => clipManager.resetRecording());
            }
            verifyNever(
              () => clipManager.addClip(
                video: video,
                originalAspectRatio: any(named: 'originalAspectRatio'),
                targetAspectRatio: any(named: 'targetAspectRatio'),
                lensMetadata: any(named: 'lensMetadata'),
                limitClipDuration: any(named: 'limitClipDuration'),
                secondaryPipCenter: any(named: 'secondaryPipCenter'),
                secondaryPipScale: any(named: 'secondaryPipScale'),
                secondaryPipRotation: any(named: 'secondaryPipRotation'),
                secondaryPipAspectRatio: any(named: 'secondaryPipAspectRatio'),
              ),
            );
            verifyNever(() => clipManager.saveClipToLibrary(any()));
          },
        );
      }
    });

    group('native auto-stop callback', () {
      setUp(stubRecorderDefaults);
      test(
        'retains a native auto-stop result delivered during reaction startup',
        () async {
          final wakelock = _GatedWakelockPlatform();
          final previousWakelock = wakelockPlusPlatformInstance;
          wakelockPlusPlatformInstance = wakelock;
          addTearDown(() => wakelockPlusPlatformInstance = previousWakelock);
          late void Function(EditorVideo? video) autoStop;
          final video = _MockEditorVideo();
          when(video.safeFilePath)
              .thenAnswer((_) => Completer<String>().future);
          when(() => clipManager.recordingElapsed).thenReturn(Duration.zero);
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) async => true);
          when(cameraService.stopRecording).thenAnswer((_) async => null);
          when(
            () => clipManager.addClip(
              video: video,
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              lensMetadata: any(named: 'lensMetadata'),
              limitClipDuration: any(named: 'limitClipDuration'),
              captureChromaKey: any(named: 'captureChromaKey'),
              secondaryRecording: any(named: 'secondaryRecording'),
              secondaryPipCenter: any(named: 'secondaryPipCenter'),
              secondaryPipScale: any(named: 'secondaryPipScale'),
              secondaryPipRotation: any(named: 'secondaryPipRotation'),
              secondaryPipAspectRatio: any(named: 'secondaryPipAspectRatio'),
            ),
          ).thenReturn(
            DivineVideoClip(
              id: 'salvaged',
              video: video,
              duration: const Duration(milliseconds: 400),
              recordedAt: DateTime.utc(2026),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            ),
          );
          when(() => clipManager.saveClipToLibrary(any()))
              .thenAnswer((_) async => true);
          final bloc = buildBloc(
            reactionRecordingOwner: (
              clipManager: clipManager,
              isCurrent: () => true,
              retain: (_) async {},
            ),
            cameraServiceFactory:
                ({
                  required onUpdateState,
                  required onAutoStopped,
                  onScreenFlashChanged,
                }) {
                  autoStop = onAutoStopped;
                  return cameraService;
                },
          );
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderRecordingStartRequested());
          await pumpEventQueue();
          verify(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).called(1);
          expect(bloc.state.isStartingRecording, isTrue);
          autoStop(video);
          await pumpEventQueue();
          wakelock.enableGate.complete();
          await pumpEventQueue();
          verify(() => clipManager.saveClipToLibrary(any())).called(1);
          verifyNever(cameraService.stopRecording);
        },
      );

      test(
        'processes a recovered clip outside recording-limit modes (#9210)',
        () async {
          late void Function(EditorVideo video) autoStopCallback;
          final recoveredVideo = _MockEditorVideo();
          when(
            recoveredVideo.safeFilePath,
          ).thenAnswer((_) => Completer<String>().future);
          when(
            () => clipManager.addClip(
              video: recoveredVideo,
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              lensMetadata: any(named: 'lensMetadata'),
              limitClipDuration: false,
              captureChromaKey: any(named: 'captureChromaKey'),
            ),
          ).thenReturn(
            DivineVideoClip(
              id: 'recovered-clip',
              video: recoveredVideo,
              duration: const Duration(seconds: 2),
              recordedAt: DateTime(2024),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            ),
          );
          when(
            () => clipManager.saveClipToLibrary(any()),
          ).thenAnswer((_) async => true);

          final bloc =
              buildBloc(
                cameraServiceFactory:
                    ({
                      required onUpdateState,
                      required onAutoStopped,
                      onScreenFlashChanged,
                    }) {
                      autoStopCallback = onAutoStopped;
                      return cameraService;
                    },
              )..emit(
                const VideoRecorderBlocState(
                  recordingState: VideoRecorderState.recording,
                ),
              );
          addTearDown(bloc.close);

          autoStopCallback(recoveredVideo);
          await pumpEventQueue();

          verify(
            () => clipManager.addClip(
              video: recoveredVideo,
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              lensMetadata: any(named: 'lensMetadata'),
              limitClipDuration: false,
              captureChromaKey: any(named: 'captureChromaKey'),
            ),
          ).called(1);
          verifyNever(() => cameraService.stopRecording());
        },
      );

      group('racing a Stop tap at the recording limit', () {
        late void Function(EditorVideo? video) autoStopCallback;

        VideoRecorderBloc buildRecordingBloc() =>
            buildBloc(
              cameraServiceFactory:
                  ({
                    required onUpdateState,
                    required onAutoStopped,
                    onScreenFlashChanged,
                  }) {
                    autoStopCallback = onAutoStopped;
                    return cameraService;
                  },
            )..emit(
              const VideoRecorderBlocState(
                recordingState: VideoRecorderState.recording,
              ),
            );

        /// A take as the camera service reports it. Each report is its own
        /// [EditorVideo], as in production; only the file is shared.
        EditorVideo reportedTake() {
          final video = _MockEditorVideo();
          when(
            () => video.file,
          ).thenReturn(EditorVideo.file('/takes/VID_1.mp4').file);
          // Parks the detached enrichment, which this group does not cover.
          when(video.safeFilePath)
              .thenAnswer((_) => Completer<String>().future);
          return video;
        }

        void stubAddClip() {
          when(
            () => clipManager.addClip(
              video: any(named: 'video'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              lensMetadata: any(named: 'lensMetadata'),
              limitClipDuration: any(named: 'limitClipDuration'),
              captureChromaKey: any(named: 'captureChromaKey'),
            ),
          ).thenAnswer(
            (invocation) => DivineVideoClip(
              id: 'take',
              video: invocation.namedArguments[#video] as EditorVideo,
              duration: const Duration(milliseconds: 6300),
              recordedAt: DateTime(2024),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            ),
          );
          when(
            () => clipManager.saveClipToLibrary(any()),
          ).thenAnswer((_) async => true);
        }

        List<EditorVideo> addedTakes() => verify(
          () => clipManager.addClip(
            video: captureAny(named: 'video'),
            originalAspectRatio: any(named: 'originalAspectRatio'),
            targetAspectRatio: any(named: 'targetAspectRatio'),
            lensMetadata: any(named: 'lensMetadata'),
            limitClipDuration: any(named: 'limitClipDuration'),
            captureChromaKey: any(named: 'captureChromaKey'),
          ),
        ).captured.cast<EditorVideo>();

        test('a limit-wins take retains its real recorded duration', () {
          fakeAsync((async) {
            final container = ProviderContainer(
              overrides: [
                clipManagerProvider.overrideWith(_RecordingClipManager.new),
                videoEditorProvider.overrideWith(_RecordingVideoEditor.new),
              ],
            );
            final realClipManager = container.read(
              clipManagerProvider.notifier,
            );
            when(
              () => cameraService.stopRecording(),
            ).thenAnswer((_) async => null);
            final bloc =
                VideoRecorderBloc(
                  readClipManager: () => realClipManager,
                  readVideoEditor: () => videoEditor,
                  readVideoEditorState: VideoEditorProviderState.new,
                  readSharedPreferences: () => prefs,
                  cameraServiceFactory:
                      ({
                        required onUpdateState,
                        required onAutoStopped,
                        onScreenFlashChanged,
                      }) {
                        autoStopCallback = onAutoStopped;
                        return cameraService;
                      },
                )..emit(
                  const VideoRecorderBlocState(
                    recordingState: VideoRecorderState.recording,
                  ),
                );
            realClipManager.startRecording();
            async.elapse(const Duration(seconds: 6));
            expect(
              container.read(clipManagerProvider).activeRecordingDuration,
              const Duration(seconds: 6),
            );

            bloc.add(const VideoRecorderRecordingStopRequested());
            async.flushMicrotasks();
            expect(bloc.state.isRecording, isFalse);
            expect(
              container.read(clipManagerProvider).activeRecordingDuration,
              Duration.zero,
            );
            autoStopCallback(reportedTake());
            async.flushMicrotasks();

            expect(realClipManager.clips, hasLength(1));
            expect(
              realClipManager.clips.single.duration,
              const Duration(seconds: 6),
            );
            unawaited(bloc.close());
            async.flushMicrotasks();
            container.dispose();
          });
        });

        test(
          'adds the take once when the limit reports it again (#10194)',
          () async {
            stubAddClip();
            final stoppedTake = reportedTake();
            when(
              () => cameraService.stopRecording(),
            ).thenAnswer((_) async => stoppedTake);
            final bloc = buildRecordingBloc();
            addTearDown(bloc.close);

            bloc.add(const VideoRecorderRecordingStopRequested());
            autoStopCallback(reportedTake());
            await pumpEventQueue();

            expect(addedTakes(), [stoppedTake]);
            expect(bloc.state.isRecording, isFalse);
          },
        );

        test(
          'keeps the take the limit reports when the Stop tap got nothing',
          () async {
            stubAddClip();
            // The limit began stopping first, so the camera refused the tap.
            when(
              () => cameraService.stopRecording(),
            ).thenAnswer((_) async => null);
            final bloc = buildRecordingBloc();
            addTearDown(bloc.close);

            bloc.add(const VideoRecorderRecordingStopRequested());
            final limitTake = reportedTake();
            autoStopCallback(limitTake);
            await pumpEventQueue();

            expect(addedTakes(), [limitTake]);
            expect(bloc.state.isRecording, isFalse);
            // The clip manager measures the take with its recording clock, so
            // the empty Stop result must not zero it before the take arrives.
            verifyNever(() => clipManager.resetRecording());
          },
        );
      });

      group('when nothing was captured', () {
        setUp(stubRecorderDefaults);
        late void Function(EditorVideo? video) autoStopCallback;

        VideoRecorderBloc buildBlocCapturingAutoStop() => buildBloc(
          cameraServiceFactory:
              ({
                required onUpdateState,
                required onAutoStopped,
                onScreenFlashChanged,
              }) {
                autoStopCallback = onAutoStopped;
                return cameraService;
              },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'leaves the recording state and reports the empty recording '
          '(#9261)',
          setUp: () {
            when(
              () => cameraService.stopRecording(),
            ).thenAnswer((_) async => null);
          },
          build: () => buildBlocCapturingAutoStop()
            ..emit(
              const VideoRecorderBlocState(
                recordingState: VideoRecorderState.recording,
              ),
            ),
          act: (_) async {
            autoStopCallback(null);
            await pumpEventQueue();
          },
          errors: () => [isA<RecordingProducedNoVideoException>()],
          verify: (bloc) {
            expect(bloc.state.recordingState, VideoRecorderState.idle);
            expect(bloc.state.isStoppingRecording, isFalse);
            // Stops the recording clock and drops the in-progress segment.
            verify(() => clipManager.stopRecording()).called(1);
            verify(() => clipManager.clearActiveRecordingDuration()).called(1);
            verifyNever(
              () => clipManager.addClip(
                video: any(named: 'video'),
                originalAspectRatio: any(named: 'originalAspectRatio'),
                targetAspectRatio: any(named: 'targetAspectRatio'),
                lensMetadata: any(named: 'lensMetadata'),
                limitClipDuration: any(named: 'limitClipDuration'),
                captureChromaKey: any(named: 'captureChromaKey'),
              ),
            );
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'is ignored when the recorder has already left the recording '
          'state',
          build: buildBlocCapturingAutoStop,
          act: (_) async {
            autoStopCallback(null);
            await pumpEventQueue();
          },
          expect: () => const <VideoRecorderBlocState>[],
          errors: () => const <Object>[],
          verify: (_) {
            verifyNever(() => cameraService.stopRecording());
            verifyNever(() => clipManager.stopRecording());
          },
        );
      });
    });

    group('native screen flash callback', () {
      setUp(stubRecorderDefaults);
      late ValueChanged<bool> screenFlashCallback;
      late void Function({bool? forceCameraRebuild}) updateStateCallback;

      VideoRecorderBloc buildBlocCapturingCallbacks() => buildBloc(
        cameraServiceFactory:
            ({
              required onUpdateState,
              required onAutoStopped,
              onScreenFlashChanged,
            }) {
              updateStateCallback = onUpdateState;
              screenFlashCallback = onScreenFlashChanged!;
              return cameraService;
            },
      );

      test('follows the screen flash turning on and off', () async {
        final bloc = buildBlocCapturingCallbacks();
        addTearDown(bloc.close);

        screenFlashCallback(true);
        await pumpEventQueue();
        expect(bloc.state.isScreenFlashActive, isTrue);

        screenFlashCallback(false);
        await pumpEventQueue();
        expect(bloc.state.isScreenFlashActive, isFalse);
      });

      test('keeps the screen flash across a camera re-sync', () async {
        final bloc = buildBlocCapturingCallbacks();
        addTearDown(bloc.close);
        screenFlashCallback(true);
        await pumpEventQueue();

        updateStateCallback();
        await pumpEventQueue();

        expect(bloc.state.isScreenFlashActive, isTrue);
      });

      test('clears the screen flash once the camera is disposed', () async {
        final bloc = buildBlocCapturingCallbacks();
        addTearDown(bloc.close);
        screenFlashCallback(true);
        await pumpEventQueue();
        expect(bloc.state.isScreenFlashActive, isTrue);

        when(() => cameraService.isInitialized).thenReturn(false);
        updateStateCallback();
        await pumpEventQueue();

        expect(bloc.state.isScreenFlashActive, isFalse);
      });
    });

    group('native camera re-sync', () {
      setUp(stubRecorderDefaults);
      late void Function({bool? forceCameraRebuild}) updateStateCallback;

      VideoRecorderBloc buildBlocCapturingUpdateState() => buildBloc(
        cameraServiceFactory:
            ({
              required onUpdateState,
              required onAutoStopped,
              onScreenFlashChanged,
            }) {
              updateStateCallback = onUpdateState;
              return cameraService;
            },
      );

      // Reading idle while the native take runs hides the stop button and
      // lets the shutter start a second take on top of it.
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps a starting take, its countdown and a pending stop',
        build: buildBlocCapturingUpdateState,
        seed: () => const VideoRecorderBlocState(
          recordingState: VideoRecorderState.recording,
          isStartingRecording: true,
          pendingStopAfterStart: true,
          countdownValue: 2,
        ),
        act: (_) => updateStateCallback(forceCameraRebuild: true),
        expect: () => [
          isA<VideoRecorderBlocState>()
              .having((s) => s.cameraRebuildCount, 'cameraRebuildCount', 1)
              .having(
                (s) => s.recordingState,
                'recordingState',
                VideoRecorderState.recording,
              )
              .having(
                (s) => s.isStartingRecording,
                'isStartingRecording',
                isTrue,
              )
              .having(
                (s) => s.pendingStopAfterStart,
                'pendingStopAfterStart',
                isTrue,
              )
              .having((s) => s.countdownValue, 'countdownValue', 2),
        ],
      );

      // A lens flip re-syncs, and the rail it was tapped on stays open.
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps the capture rail unfolded',
        build: buildBlocCapturingUpdateState,
        seed: () => const VideoRecorderBlocState(isActionRailExpanded: true),
        act: (_) => updateStateCallback(forceCameraRebuild: true),
        expect: () => [
          isA<VideoRecorderBlocState>()
              .having((s) => s.cameraRebuildCount, 'cameraRebuildCount', 1)
              .having(
                (s) => s.isActionRailExpanded,
                'isActionRailExpanded',
                isTrue,
              ),
        ],
      );

      // A camera swap re-syncs, and the second camera's window keeps where,
      // how large, how turned and in which shape the creator left it.
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps the dual-camera window placement',
        build: buildBlocCapturingUpdateState,
        seed: () => const VideoRecorderBlocState(
          dualCameraPipCenter: Offset(0.6, 0.4),
          dualCameraPipScale: 1.5,
          dualCameraPipRotation: 0.4,
          dualCameraPipAspectRatio: model.AspectRatio.square,
        ),
        act: (_) => updateStateCallback(forceCameraRebuild: true),
        expect: () => [
          isA<VideoRecorderBlocState>()
              .having(
                (s) => s.dualCameraPipCenter,
                'dualCameraPipCenter',
                const Offset(0.6, 0.4),
              )
              .having((s) => s.dualCameraPipScale, 'dualCameraPipScale', 1.5)
              .having(
                (s) => s.dualCameraPipRotation,
                'dualCameraPipRotation',
                0.4,
              )
              .having(
                (s) => s.dualCameraPipAspectRatio,
                'dualCameraPipAspectRatio',
                model.AspectRatio.square,
              ),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps the navigation lock until the next initialize',
        build: buildBlocCapturingUpdateState,
        seed: () =>
            const VideoRecorderBlocState(recordingLockedForNavigation: true),
        act: (_) => updateStateCallback(),
        expect: () => [
          isA<VideoRecorderBlocState>().having(
            (s) => s.recordingLockedForNavigation,
            'recordingLockedForNavigation',
            isTrue,
          ),
        ],
      );

      // The camera is released while the editor is open, and that dispose
      // reports through here: the editor navigation only ends when its route
      // returns.
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps an editor navigation in progress',
        build: buildBlocCapturingUpdateState,
        seed: () =>
            const VideoRecorderBlocState(editorNavigationInProgress: true),
        act: (_) => updateStateCallback(),
        expect: () => [
          isA<VideoRecorderBlocState>().having(
            (s) => s.editorNavigationInProgress,
            'editorNavigationInProgress',
            isTrue,
          ),
        ],
      );

      // A re-sync runs on every camera report; a revision that fell back to 0
      // there would read as a library change.
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps the library revision',
        build: buildBlocCapturingUpdateState,
        seed: () => const VideoRecorderBlocState(libraryRevision: 2),
        act: (_) => updateStateCallback(),
        expect: () => [
          isA<VideoRecorderBlocState>().having(
            (s) => s.libraryRevision,
            'libraryRevision',
            2,
          ),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps a take that is being finalized',
        build: buildBlocCapturingUpdateState,
        seed: () => const VideoRecorderBlocState(
          recordingState: VideoRecorderState.recording,
          isStoppingRecording: true,
        ),
        act: (_) => updateStateCallback(forceCameraRebuild: true),
        expect: () => [
          isA<VideoRecorderBlocState>()
              .having((s) => s.cameraRebuildCount, 'cameraRebuildCount', 1)
              .having(
                (s) => s.recordingState,
                'recordingState',
                VideoRecorderState.recording,
              )
              .having(
                (s) => s.isStoppingRecording,
                'isStoppingRecording',
                isTrue,
              ),
        ],
      );
    });

    group('sequential() transformer contract', () {
      setUp(stubRecorderDefaults);
      late Completer<bool> nativeStart;
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'queued RecordingStartRequested events process FIFO, not '
        'concurrently — the second start is rejected by the in-flight '
        'guard (isStartingRecording=true) instead of racing it',
        setUp: () {
          nativeStart = Completer<bool>();
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) => nativeStart.future);
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingStartRequested());
          await untilCalled(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );
          bloc.add(const VideoRecorderRecordingStartRequested());
          await pumpEventQueue();
          await _atRecorderState(
            bloc,
            (state) => state.recordingState == VideoRecorderState.recording,
            () => nativeStart.complete(true),
          );
          await pumpEventQueue();
        },
        verify: (_) {
          // Sequential: both events ran in order. The second one saw
          // recordingState=recording and short-circuited (no camera
          // start was issued). Net camera-start calls: 1.
          verify(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a hung clip post-processing does not strand the next stop — the '
        'detached enrichment must not hold the sequential() stop bucket',
        setUp: () {
          // The first stop yields a clip whose post-processing hangs forever
          // at its first await (safeFilePath). Before the fix that await ran
          // *inside* the sequential() stop handler, so the handler never
          // completed and the next stop could never be processed — the field
          // symptom was a volume-button stop that did nothing for ~1 minute.
          final hangingVideo = _MockEditorVideo();
          when(
            hangingVideo.safeFilePath,
          ).thenAnswer((_) => Completer<String>().future);
          when(
            () => cameraService.stopRecording(),
          ).thenAnswer((_) async => hangingVideo);
          when(
            () => clipManager.addClip(
              video: any(named: 'video'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              lensMetadata: any(named: 'lensMetadata'),
              limitClipDuration: any(named: 'limitClipDuration'),
              captureChromaKey: any(named: 'captureChromaKey'),
            ),
          ).thenReturn(
            DivineVideoClip(
              id: 'hung-clip',
              video: hangingVideo,
              duration: const Duration(seconds: 2),
              recordedAt: DateTime(2024),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            ),
          );
          when(
            () => clipManager.saveClipToLibrary(any()),
          ).thenAnswer((_) async => true);
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingStopRequested());
          await pumpEventQueue();
          // The first stop's enrichment is now hanging in the background.
          // Re-arm to recording and request a second stop: it must still be
          // honored rather than queued behind the hung post-processing.
          bloc.emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          );
          bloc.add(const VideoRecorderRecordingStopRequested());
          await pumpEventQueue();
        },
        verify: (_) {
          // Both stops reached the native stop — the second was not stranded
          // behind the first stop's hung post-processing in the sequential()
          // bucket.
          verify(() => cameraService.stopRecording()).called(2);
        },
      );
    });

    group('detached enrichment', () {
      setUp(stubRecorderDefaults);
      late Directory docsDir;
      late File recordingFile;
      late ProVideoEditor originalProVideoEditor;
      late PathProviderPlatform originalPathProvider;
      late bool workCopyRead;

      /// Waits until enrichment has read the recording's work copy and then
      /// deleted it, the last thing it does. Its file IO finishes off the
      /// event loop, so a fixed number of queue turns can run out first.
      Future<void> enrichmentSettled() => TestHelpers.waitForCondition(
        () =>
            workCopyRead &&
            !File('${recordingFile.path}.work.mp4').existsSync(),
        checkInterval: const Duration(milliseconds: 10),
        description: 'detached enrichment to delete its work copy',
      );

      test(
        'confirming a layout take waits for metadata and the enriched save',
        () async {
          docsDir = Directory.systemTemp.createTempSync(
            'layout_take_enrichment',
          );
          originalPathProvider = PathProviderPlatform.instance;
          PathProviderPlatform.instance = MockPathProviderPlatform()
            ..setApplicationDocumentsPath(docsDir.path)
            ..setTemporaryPath(docsDir.path);
          originalProVideoEditor = ProVideoEditor.instance;
          final editor = _MockProVideoEditor();
          ProVideoEditor.instance = editor;
          final metadataRequested = Completer<void>();
          final metadata = Completer<VideoMetadata>();
          when(() => editor.getMetadata(any())).thenAnswer((_) {
            if (!metadataRequested.isCompleted) metadataRequested.complete();
            return metadata.future;
          });
          when(() => editor.getThumbnails(any())).thenAnswer(
            (_) async => [
              Uint8List.fromList(const [1, 2, 3]),
            ],
          );
          when(() => editor.getSingleThumbnail(any())).thenAnswer(
            (_) async => Uint8List.fromList(const [4, 5, 6]),
          );
          recordingFile = File('${docsDir.path}/recording.mp4')
            ..writeAsStringSync('recorded clip');
          when(() => cameraService.stopRecording()).thenAnswer(
            (_) async => EditorVideo.file(recordingFile),
          );
          final manager = _RecordingClipManager()
            ..enrichedSave = Completer<void>()
            ..releaseEnrichedSave = Completer<void>();
          final container = ProviderContainer(
            overrides: [
              clipManagerProvider.overrideWith(() => manager),
              videoEditorProvider.overrideWith(_RecordingVideoEditor.new),
            ],
          );
          container.read(clipManagerProvider);
          final existing = manager.addClip(
            video: EditorVideo.file('/documents/existing.mp4'),
            duration: const Duration(seconds: 1),
            originalAspectRatio: 3 / 4,
            targetAspectRatio: model.AspectRatio.vertical,
            limitClipDuration: false,
          );
          final bloc =
              VideoRecorderBloc(
                readClipManager: () => manager,
                readVideoEditor: () => videoEditor,
                readVideoEditorState: VideoEditorProviderState.new,
                readSharedPreferences: () => prefs,
                cameraService: cameraService,
              )..emit(
                const VideoRecorderBlocState(
                  recordingState: VideoRecorderState.recording,
                ),
              );
          List<DivineVideoClip>? picked;
          Future<void>? confirmation;
          try {
            bloc.add(const VideoRecorderRecordingStopRequested());
            await metadataRequested.future;
            final take = manager.clips.last;
            expect(take.processingCompleter, isNull);
            expect(bloc.state.isRecording, isFalse);
            // Confirmation happens while native metadata extraction is parked.
            confirmation = manager.extractClips({take.id}).then((clips) {
              picked = clips;
            });
            await pumpEventQueue();
            expect(picked, isNull);
            expect(manager.getClipById(take.id), isNotNull);

            metadata.complete(
              VideoMetadata(
                duration: const Duration(milliseconds: 2400),
                audioDuration: const Duration(milliseconds: 2300),
                extension: 'mp4',
                fileSize: 1024,
                resolution: const Size(720, 1280),
                rotation: 0,
                bitrate: 2000000,
              ),
            );
            await manager.enrichedSave!.future;
            expect(picked, isNull);
            expect(manager.getClipById(take.id), isNotNull);
            manager.releaseEnrichedSave!.complete();
            await confirmation;

            final selected = picked!.single;
            expect(selected.duration, const Duration(milliseconds: 2300));
            expect(selected.thumbnailPath, isNotNull);
            expect(selected.ghostFramePath, isNotNull);
            expect(File(selected.thumbnailPath!).readAsBytesSync(), [1, 2, 3]);
            expect(File(selected.ghostFramePath!).readAsBytesSync(), [4, 5, 6]);
            expect(manager.savedClips.last.toJson(), selected.toJson());
            expect(manager.clips.map((clip) => clip.id), [existing.id]);
          } finally {
            if (!metadata.isCompleted) {
              metadata.completeError(StateError('test released metadata'));
            }
            if (!manager.releaseEnrichedSave!.isCompleted) {
              manager.releaseEnrichedSave!.complete();
            }
            await confirmation;
            await bloc.close();
            await TestHelpers.waitForCondition(
              () => !File('${recordingFile.path}.work.mp4').existsSync(),
              checkInterval: const Duration(milliseconds: 10),
              description: 'layout take enrichment cleanup',
            );
            container.dispose();
            ProVideoEditor.instance = originalProVideoEditor;
            PathProviderPlatform.instance = originalPathProvider;
            docsDir.deleteSync(recursive: true);
          }
        },
      );

      for (final leftSession in [false, true]) {
        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          leftSession
              ? 'departed enrichment never updates or saves into a newer session'
              : 'saves the common track end after detached enrichment settles',
          setUp: () {
            docsDir = Directory.systemTemp.createTempSync('rec_enrich_docs');
            originalPathProvider = PathProviderPlatform.instance;
            PathProviderPlatform.instance = MockPathProviderPlatform()
              ..setApplicationDocumentsPath(docsDir.path)
              ..setTemporaryPath(docsDir.path);

            workCopyRead = false;
            final editor = _MockProVideoEditor();
            when(() => editor.getMetadata(any())).thenAnswer((_) async {
              workCopyRead = true;
              if (leftSession) clipManager.generation++;
              return VideoMetadata(
                duration: const Duration(milliseconds: 6033),
                audioDuration: const Duration(milliseconds: 5998),
                extension: 'mp4',
                fileSize: 1024,
                resolution: const Size(720, 1280),
                rotation: 0,
                bitrate: 2000000,
              );
            });
            when(() => editor.getThumbnails(any())).thenAnswer(
              (_) async => [
                Uint8List.fromList(const [1, 2, 3]),
              ],
            );
            when(
              () => editor.getSingleThumbnail(any()),
            ).thenAnswer((_) async => Uint8List.fromList(const [1, 2, 3]));
            originalProVideoEditor = ProVideoEditor.instance;
            ProVideoEditor.instance = editor;

            recordingFile = File('${docsDir.path}/recording.mp4')
              ..writeAsStringSync('recorded clip');
            final recorded = _MockEditorVideo();
            when(
              recorded.safeFilePath,
            ).thenAnswer((_) async => recordingFile.path);
            when(
              () => cameraService.stopRecording(),
            ).thenAnswer((_) async => recorded);

            var currentClip = DivineVideoClip(
              id: 'aligned-clip',
              video: recorded,
              duration: const Duration(milliseconds: 6033),
              recordedAt: DateTime(2024),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            );
            when(
              () => clipManager.addClip(
                video: any(named: 'video'),
                originalAspectRatio: any(named: 'originalAspectRatio'),
                targetAspectRatio: any(named: 'targetAspectRatio'),
                lensMetadata: any(named: 'lensMetadata'),
                limitClipDuration: any(named: 'limitClipDuration'),
                captureChromaKey: any(named: 'captureChromaKey'),
              ),
            ).thenReturn(currentClip);
            when(() => clipManager.updateClipDuration(any(), any()))
                .thenAnswer((
                  invocation,
                ) {
                  currentClip = currentClip.copyWith(
                    duration: invocation.positionalArguments[1] as Duration,
                  );
                });
            when(
              () => clipManager.updateThumbnail(
                clipId: any(named: 'clipId'),
                thumbnailPath: any(named: 'thumbnailPath'),
                thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              ),
            ).thenAnswer((_) {});
            when(
              () => clipManager.updateGhostFrame(
                clipId: any(named: 'clipId'),
                ghostFramePath: any(named: 'ghostFramePath'),
              ),
            ).thenAnswer((_) {});
            var clipsReadCount = 0;
            when(() => clipManager.clips).thenAnswer((_) {
              clipsReadCount += 1;
              // Skip preloading in this unit test; the final enrichment lookup
              // still sees the clip after the duration update.
              return clipsReadCount == 1 ? const [] : [currentClip];
            });
            when(
              () => clipManager.saveClipToLibrary(any()),
            ).thenAnswer((_) async => true);
          },
          tearDown: () {
            ProVideoEditor.instance = originalProVideoEditor;
            PathProviderPlatform.instance = originalPathProvider;
            if (docsDir.existsSync()) docsDir.deleteSync(recursive: true);
          },
          build: () => buildBloc()
            ..emit(
              const VideoRecorderBlocState(
                recordingState: VideoRecorderState.recording,
              ),
            ),
          act: (bloc) async {
            bloc.add(const VideoRecorderRecordingStopRequested());
            await enrichmentSettled();
          },
          verify: (_) {
            if (leftSession) {
              verifyNever(() => clipManager.updateClipDuration(any(), any()));
              verify(() => clipManager.saveClipToLibrary(any())).called(1);
              expect(
                File('${recordingFile.path}.work.mp4').existsSync(),
                isFalse,
              );
              return;
            }
            verify(
              () => clipManager.updateClipDuration(
                'aligned-clip',
                const Duration(milliseconds: 5998),
              ),
            ).called(1);
            final savedClips = verify(
              () => clipManager.saveClipToLibrary(captureAny()),
            ).captured.cast<DivineVideoClip>();
            expect(savedClips, hasLength(2));
            expect(
              savedClips.last.duration,
              equals(const Duration(milliseconds: 5998)),
            );
            expect(
              File('${recordingFile.path}.work.mp4').existsSync(),
              isFalse,
            );
          },
        );
      }

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps the poster of a take the editor keyed before enrichment',
        setUp: () {
          docsDir = Directory.systemTemp.createTempSync('rec_enrich_docs');
          originalPathProvider = PathProviderPlatform.instance;
          PathProviderPlatform.instance = MockPathProviderPlatform()
            ..setApplicationDocumentsPath(docsDir.path)
            ..setTemporaryPath(docsDir.path);

          workCopyRead = false;
          final editor = _MockProVideoEditor();
          when(() => editor.getMetadata(any())).thenAnswer((_) async {
            workCopyRead = true;
            return VideoMetadata.fromMap(const {'duration': 2000}, 'mp4');
          });
          when(() => editor.getThumbnails(any())).thenAnswer(
            (_) async => [
              Uint8List.fromList(const [1, 2, 3]),
            ],
          );
          when(
            () => editor.getSingleThumbnail(any()),
          ).thenAnswer((_) async => Uint8List.fromList(const [1, 2, 3]));
          originalProVideoEditor = ProVideoEditor.instance;
          ProVideoEditor.instance = editor;

          recordingFile = File('${docsDir.path}/recording.mp4')
            ..writeAsStringSync('recorded clip');
          final recorded = _MockEditorVideo();
          when(
            recorded.safeFilePath,
          ).thenAnswer((_) async => recordingFile.path);
          when(
            () => cameraService.stopRecording(),
          ).thenAnswer((_) async => recorded);

          final take = DivineVideoClip(
            id: 'keyed-take',
            video: recorded,
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2024),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
          );
          when(
            () => clipManager.addClip(
              video: any(named: 'video'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              lensMetadata: any(named: 'lensMetadata'),
              limitClipDuration: any(named: 'limitClipDuration'),
              captureChromaKey: any(named: 'captureChromaKey'),
            ),
          ).thenReturn(take);
          // The editor opened on the take first and already keyed it, with a
          // poster of the composite.
          when(() => clipManager.getClipById('keyed-take')).thenReturn(
            take.copyWith(
              chromaKey: const ClipChromaKey(key: ChromaKey.greenScreen()),
            ),
          );
          when(
            () => clipManager.updateClipDuration(any(), any()),
          ).thenAnswer((_) {});
          when(
            () => clipManager.updateThumbnail(
              clipId: any(named: 'clipId'),
              thumbnailPath: any(named: 'thumbnailPath'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            ),
          ).thenAnswer((_) {});
          when(
            () => clipManager.updateGhostFrame(
              clipId: any(named: 'clipId'),
              ghostFramePath: any(named: 'ghostFramePath'),
            ),
          ).thenAnswer((_) {});
          when(() => clipManager.clips).thenReturn(const []);
          when(
            () => clipManager.saveClipToLibrary(any()),
          ).thenAnswer((_) async => true);
        },
        tearDown: () {
          ProVideoEditor.instance = originalProVideoEditor;
          PathProviderPlatform.instance = originalPathProvider;
          if (docsDir.existsSync()) docsDir.deleteSync(recursive: true);
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingStopRequested());
          await enrichmentSettled();
        },
        verify: (_) {
          // Enrichment reached the poster step, and left the keyed one alone.
          verify(
            () => clipManager.updateGhostFrame(
              clipId: 'keyed-take',
              ghostFramePath: any(named: 'ghostFramePath'),
            ),
          ).called(1);
          verifyNever(
            () => clipManager.updateThumbnail(
              clipId: any(named: 'clipId'),
              thumbnailPath: any(named: 'thumbnailPath'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'skips the enriched save and still deletes the work copy when the clip '
        'is gone before the metadata save — the work copy must not leak',
        setUp: () {
          // Stub path provider + ProVideoEditor so the detached enrichment runs
          // to completion (thumbnail + ghost frame succeed on the first try, no
          // retries) and reaches the clip lookup.
          docsDir = Directory.systemTemp.createTempSync('rec_enrich_docs');
          originalPathProvider = PathProviderPlatform.instance;
          PathProviderPlatform.instance = MockPathProviderPlatform()
            ..setApplicationDocumentsPath(docsDir.path)
            ..setTemporaryPath(docsDir.path);

          workCopyRead = false;
          final editor = _MockProVideoEditor();
          when(() => editor.getMetadata(any())).thenAnswer((_) async {
            workCopyRead = true;
            return VideoMetadata.fromMap(const {'duration': 2000}, 'mp4');
          });
          when(() => editor.getThumbnails(any())).thenAnswer(
            (_) async => [
              Uint8List.fromList(const [1, 2, 3]),
            ],
          );
          when(
            () => editor.getSingleThumbnail(any()),
          ).thenAnswer((_) async => Uint8List.fromList(const [1, 2, 3]));
          originalProVideoEditor = ProVideoEditor.instance;
          ProVideoEditor.instance = editor;

          recordingFile = File('${docsDir.path}/recording.mp4')
            ..writeAsStringSync('recorded clip');
          final recorded = _MockEditorVideo();
          when(
            recorded.safeFilePath,
          ).thenAnswer((_) async => recordingFile.path);
          when(
            () => cameraService.stopRecording(),
          ).thenAnswer((_) async => recorded);
          when(
            () => clipManager.addClip(
              video: any(named: 'video'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              lensMetadata: any(named: 'lensMetadata'),
              limitClipDuration: any(named: 'limitClipDuration'),
              captureChromaKey: any(named: 'captureChromaKey'),
            ),
          ).thenReturn(
            DivineVideoClip(
              id: 'removed-clip',
              video: recorded,
              duration: const Duration(seconds: 2),
              recordedAt: DateTime(2024),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            ),
          );
          // clips stays empty (the shared setUp default), modelling a clip that
          // was removed before the detached enrichment looks it up
          // (delete-last-clip undo, capture↔classic switch).
          when(
            () => clipManager.saveClipToLibrary(any()),
          ).thenAnswer((_) async => true);
        },
        tearDown: () {
          ProVideoEditor.instance = originalProVideoEditor;
          PathProviderPlatform.instance = originalPathProvider;
          if (docsDir.existsSync()) docsDir.deleteSync(recursive: true);
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingStopRequested());
          await enrichmentSettled();
        },
        verify: (_) {
          // Only the bare clip save ran; the enriched save was skipped because
          // the clip was gone (firstWhereOrNull → null, not a thrown
          // StateError swallowed by catchError).
          verify(() => clipManager.saveClipToLibrary(any())).called(1);
          // The work copy is always cleaned up in the finally — before the fix
          // the firstWhere StateError jumped past the delete and leaked it.
          expect(File('${recordingFile.path}.work.mp4').existsSync(), isFalse);
        },
      );
    });

    group('VideoRecorderCameraPausedForNavigation → recording lock', () {
      setUp(stubRecorderDefaults);
      late Completer<bool> startGate;

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'resets an active recording to idle when the camera is released for '
        'navigation, so it cannot survive as an unstoppable session',
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) => bloc.add(const VideoRecorderCameraPausedForNavigation()),
        verify: (bloc) {
          expect(bloc.state.recordingState, VideoRecorderState.idle);
          expect(bloc.state.isStartingRecording, isFalse);
          verify(() => clipManager.stopRecording()).called(1);
          verify(() => clipManager.resetRecording()).called(1);
          // Disposed by the pause handler (the bloc also disposes on close()).
          verify(() => cameraService.dispose());
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'rejects a record start while locked for navigation — a volume / BLE '
        'trigger that races the push must not start a recording',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderCameraPausedForNavigation());
          await pumpEventQueue();
          bloc.add(const VideoRecorderRecordingStartRequested());
          await pumpEventQueue();
        },
        verify: (_) {
          // canRecord is still true on the mock, so only the navigation lock
          // can stop the start from reaching the camera.
          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'aborts an in-flight start when the camera is released mid-start, '
        'returning to idle instead of latching an unstoppable recording',
        setUp: () {
          // The native start hangs until [startGate] completes, modelling a
          // slow start that is still in flight when navigation releases the
          // camera.
          startGate = Completer<bool>();
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) => startGate.future);
          when(
            () => cameraService.stopRecording(),
          ).thenAnswer((_) async => null);
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingStartRequested());
          await pumpEventQueue();
          // Camera released for navigation while the native start is pending.
          bloc.add(const VideoRecorderCameraPausedForNavigation());
          await pumpEventQueue();
          // Native start finally reports success — the handler must see the
          // lock and abort rather than latch a recording.
          startGate.complete(true);
          await pumpEventQueue();
        },
        verify: (bloc) {
          expect(bloc.state.recordingState, VideoRecorderState.idle);
          expect(bloc.state.isStartingRecording, isFalse);
          // Best-effort stop of the just-started native session.
          verify(() => cameraService.stopRecording()).called(1);
          // Disposed by the pause handler (the bloc also disposes on close()).
          verify(() => cameraService.dispose());
        },
      );

      // The real camera service reports its own dispose through
      // onUpdateState. That re-sync must not clear the lock the pause just
      // set, or the in-flight start below arms a take on a disposed camera.
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps the lock through the re-sync the camera dispose triggers',
        setUp: () {
          startGate = Completer<bool>();
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) => startGate.future);
          when(
            () => cameraService.stopRecording(),
          ).thenAnswer((_) async => null);
        },
        build: () {
          late void Function({bool? forceCameraRebuild}) reportUpdate;
          when(() => cameraService.dispose()).thenAnswer((_) async {
            reportUpdate();
          });
          return buildBloc(
            cameraServiceFactory:
                ({
                  required onUpdateState,
                  required onAutoStopped,
                  onScreenFlashChanged,
                }) {
                  reportUpdate = onUpdateState;
                  return cameraService;
                },
          );
        },
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingStartRequested());
          await pumpEventQueue();
          bloc.add(const VideoRecorderCameraPausedForNavigation());
          await pumpEventQueue();
          expect(bloc.state.recordingLockedForNavigation, isTrue);
          startGate.complete(true);
          await pumpEventQueue();
        },
        verify: (bloc) {
          expect(bloc.state.recordingLockedForNavigation, isTrue);
          expect(bloc.state.recordingState, VideoRecorderState.idle);
          verify(() => cameraService.stopRecording()).called(1);
          verifyNever(
            () => clipManager.startRecording(
              timeScale: any(named: 'timeScale'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'completes the navigation completer after the camera is disposed — the '
        'audio-session handoff must run strictly after dispose',
        build: buildBloc,
        act: (bloc) {
          // act awaits the returned future, so a completer that never resolves
          // fails the test by timing out.
          final completion = Completer<void>();
          bloc.add(
            VideoRecorderCameraPausedForNavigation(completion: completion),
          );
          return completion.future;
        },
        verify: (_) {
          // Disposed by the pause handler (the bloc also disposes on close()).
          verify(() => cameraService.dispose());
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'still completes the navigation completer when camera dispose throws — '
        'the finally must unblock the caller even on failure',
        setUp: () {
          when(
            () => cameraService.dispose(),
          ).thenThrow(Exception('dispose failed'));
        },
        build: buildBloc,
        act: (bloc) {
          final completion = Completer<void>();
          bloc.add(
            VideoRecorderCameraPausedForNavigation(completion: completion),
          );
          return completion.future;
        },
        errors: () => [isA<Exception>()],
      );
    });

    group('VideoRecorderRecordingLockedForNavigation → recording lock', () {
      setUp(stubRecorderDefaults);
      late Completer<bool> startGate;
      late File orphanFile;
      late _GatedWakelockPlatform gatedWakelock;

      for (final event in const <VideoRecorderEvent>[
        VideoRecorderRecordingLockedForNavigation(),
        VideoRecorderCameraPausedForNavigation(),
      ]) {
        test(
          'releases the active take wakelock on $event before close',
          () async {
            final platform = _GatedWakelockPlatform()..enableGate.complete();
            final previousPlatform = wakelockPlusPlatformInstance;
            wakelockPlusPlatformInstance = platform;
            addTearDown(() => wakelockPlusPlatformInstance = previousPlatform);
            when(
              () => cameraService.startRecording(
                maxDuration: any(named: 'maxDuration'),
              ),
            ).thenAnswer((_) async => true);
            final bloc = buildStartObservingBloc();
            addTearDown(bloc.close);

            bloc.add(const VideoRecorderRecordingStartRequested());
            await bloc.startDone.future;
            expect(bloc.state.isRecording, isTrue);
            expect(platform.isEnabled, isTrue);

            await _atRecorderState(
              bloc,
              (state) => state.recordingLockedForNavigation,
              () => bloc.add(event),
            );

            expect(bloc.state.recordingState, VideoRecorderState.idle);
            expect(platform.isEnabled, isFalse);
          },
        );
      }

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'resets an active recording to idle without disposing the camera — the '
        'camera is released later by CameraPausedForNavigation',
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
            ),
          ),
        act: (bloc) =>
            bloc.add(const VideoRecorderRecordingLockedForNavigation()),
        verify: (bloc) {
          expect(bloc.state.recordingState, VideoRecorderState.idle);
          expect(bloc.state.isStartingRecording, isFalse);
          verify(() => clipManager.stopRecording()).called(1);
          verify(() => clipManager.resetRecording()).called(1);
          // The lock itself does NOT dispose — the single dispose is the
          // bloc's own close() teardown.
          verify(() => cameraService.dispose()).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'rejects a record start while locked — a volume / BLE trigger that '
        'races the push must not start a recording',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingLockedForNavigation());
          await pumpEventQueue();
          bloc.add(const VideoRecorderRecordingStartRequested());
          await pumpEventQueue();
        },
        verify: (_) {
          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'aborts an in-flight start when navigation locks, on the still-live '
        'camera — the start resolves and returns to idle, no dispose race',
        setUp: () {
          startGate = Completer<bool>();
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) => startGate.future);
          when(
            () => cameraService.stopRecording(),
          ).thenAnswer((_) async => null);
        },
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingStartRequested());
          await pumpEventQueue();
          // Navigation locks while the native start is still pending — the
          // camera is NOT disposed here (that is deferred), so the start can
          // resolve and abort cleanly.
          bloc.add(const VideoRecorderRecordingLockedForNavigation());
          await pumpEventQueue();
          startGate.complete(true);
          await pumpEventQueue();
        },
        verify: (bloc) {
          expect(bloc.state.recordingState, VideoRecorderState.idle);
          expect(bloc.state.isStartingRecording, isFalse);
          // Best-effort stop of the just-started native session.
          verify(() => cameraService.stopRecording()).called(1);
          // No dispose during the abort — the single dispose is close().
          verify(() => cameraService.dispose()).called(1);
        },
      );

      blocTest<StartObservingRecorder, VideoRecorderBlocState>(
        'discards the orphaned file of an aborted in-flight start — the '
        'recording is never surfaced, so its file must not leak on disk',
        setUp: () {
          startGate = Completer<bool>();
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) => startGate.future);
          // The aborted native session yields a real file that, without the
          // discard, would be orphaned (never added to the library).
          orphanFile = File(
            '${Directory.systemTemp.createTempSync('rec_abort').path}/clip.mp4',
          )..writeAsStringSync('aborted recording');
          final aborted = _MockEditorVideo();
          when(aborted.safeFilePath).thenAnswer((_) async => orphanFile.path);
          when(
            () => cameraService.stopRecording(),
          ).thenAnswer((_) async => aborted);
        },
        build: buildStartObservingBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingStartRequested());
          await pumpEventQueue();
          bloc.add(const VideoRecorderRecordingLockedForNavigation());
          await pumpEventQueue();
          // Native start finally reports success after the lock landed — the
          // handler stops it and must delete the orphaned file.
          startGate.complete(true);
          await bloc.startDone.future;
        },
        verify: (_) {
          verify(() => cameraService.stopRecording()).called(1);
          expect(orphanFile.existsSync(), isFalse);
          orphanFile.parent.deleteSync(recursive: true);
        },
      );

      for (final returnsBeforeEnable in [false, true]) {
        blocTest<StartObservingRecorder, VideoRecorderBlocState>(
          'aborts a started recording when navigation locks during the '
          'wakelock-enable await (returns before enable: $returnsBeforeEnable)',
          setUp: () {
            gatedWakelock = _GatedWakelockPlatform();
            wakelockPlusPlatformInstance = gatedWakelock;
            when(
              () => cameraService.startRecording(
                maxDuration: any(named: 'maxDuration'),
              ),
            ).thenAnswer((_) async => true);
            orphanFile = File(
              '${Directory.systemTemp.createTempSync('rec_wakelock').path}'
              '/clip.mp4',
            )..writeAsStringSync('aborted recording');
            final aborted = _MockEditorVideo();
            when(aborted.safeFilePath).thenAnswer((_) async => orphanFile.path);
            when(
              () => cameraService.stopRecording(),
            ).thenAnswer((_) async => aborted);
          },
          tearDown: () {
            wakelockPlusPlatformInstance = _FakeWakelockPlatform();
            orphanFile.parent.deleteSync(recursive: true);
          },
          build: buildStartObservingBloc,
          act: (bloc) async {
            bloc.add(const VideoRecorderRecordingStartRequested());
            await pumpEventQueue();
            // The native start has returned true; the handler is now parked on
            // the gated WakelockPlus.enable() await. The lock lands in that
            // window, before clipManager.startRecording() runs.
            await gatedWakelock.enableRequested.future;
            bloc.add(const VideoRecorderRecordingLockedForNavigation());
            await pumpEventQueue();
            if (returnsBeforeEnable) {
              when(() => cameraService.isInitialized).thenReturn(false);
              when(
                () => cameraService.initialize(
                  videoQuality: any(named: 'videoQuality'),
                  initialLens: any(named: 'initialLens'),
                  enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
                  preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
                  videoStabilizationMode: any(named: 'videoStabilizationMode'),
                  mirrorFrontCameraOutput: any(
                    named: 'mirrorFrontCameraOutput',
                  ),
                ),
              ).thenAnswer((_) async {});
              await _atRecorderState(
                bloc,
                (state) => !state.recordingLockedForNavigation,
                () => bloc.add(const VideoRecorderInitializeRequested()),
              );
            }
            gatedWakelock.enableGate.complete();
            await bloc.startDone.future;
            // blocTest closes the recorder before verify, which would otherwise
            // release the leaked lock and hide the navigation regression.
            expect(gatedWakelock.completedEnables, 1);
            expect(gatedWakelock.isEnabled, isFalse);
          },
          verify: (bloc) {
            expect(bloc.state.recordingState, VideoRecorderState.idle);
            // The re-arm after the await never happened — without the post-await
            // re-check this would start a 60fps timer that nothing cancels.
            verifyNever(
              () => clipManager.startRecording(
                timeScale: any(named: 'timeScale'),
              ),
            );
            // The just-started native session was stopped and its file discarded.
            verify(() => cameraService.stopRecording()).called(1);
            expect(orphanFile.existsSync(), isFalse);
          },
        );
      }
    });

    group('VideoRecorderAppLifecycleChanged', () {
      for (final mode in [
        VideoRecorderMode.upload,
        VideoRecorderMode.together,
      ]) {
        test(
          'does not resume the camera when foregrounded on ${mode.name}',
          () async {
            final bloc = buildBloc()
              ..emit(
                VideoRecorderBlocState(recorderMode: mode),
              );
            addTearDown(bloc.close);

            bloc.add(
              const VideoRecorderAppLifecycleChanged(AppLifecycleState.resumed),
            );
            await pumpEventQueue();

            verifyNever(
              () => cameraService.handleAppLifecycleState(
                AppLifecycleState.resumed,
              ),
            );
          },
        );
      }

      setUp(stubRecorderDefaults);
      const initialized = VideoRecorderBlocState(
        isCameraInitialized: true,
        canRecord: true,
      );

      test(
        'keeps the camera paused on foregrounding until tips close',
        () async {
          final bloc = buildBloc()..emit(initialized);
          addTearDown(bloc.close);

          bloc.add(
            const VideoRecorderAppLifecycleChanged.tipsSheet(isOpen: true),
          );
          await pumpEventQueue();
          verify(
            () =>
                cameraService.handleAppLifecycleState(AppLifecycleState.paused),
          ).called(1);

          bloc
            ..add(
              const VideoRecorderAppLifecycleChanged(AppLifecycleState.paused),
            )
            ..add(
              const VideoRecorderAppLifecycleChanged(AppLifecycleState.resumed),
            );
          await pumpEventQueue();
          verifyNever(
            () => cameraService.handleAppLifecycleState(
              AppLifecycleState.resumed,
            ),
          );

          bloc.add(
            const VideoRecorderAppLifecycleChanged.tipsSheet(isOpen: false),
          );
          await pumpEventQueue();
          verify(
            () => cameraService.handleAppLifecycleState(
              AppLifecycleState.resumed,
            ),
          ).called(1);
        },
      );

      test(
        'keeps the Watch shutter unavailable until the preview resumes '
        'after foregrounding on Upload',
        () async {
          final publications = <RemoteRecorderState?>[];
          final previewResumed = Completer<void>();
          when(() => clipManager.durationLimit).thenReturn(
            const Duration(milliseconds: 6300),
          );
          when(() => clipManager.activeRecordingDuration).thenReturn(
            Duration.zero,
          );
          when(
            () => cameraService.handleAppLifecycleState(
              AppLifecycleState.resumed,
            ),
          ).thenAnswer((_) => previewResumed.future);
          final bloc = buildBloc(
            publishRemoteRecorderState: (state) async =>
                publications.add(state),
          )..emit(initialized);
          addTearDown(bloc.close);
          addTearDown(() {
            if (!previewResumed.isCompleted) previewResumed.complete();
          });

          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.upload),
          );
          await pumpEventQueue();
          bloc
            ..add(
              const VideoRecorderAppLifecycleChanged(
                AppLifecycleState.paused,
                isTabTransition: true,
              ),
            )
            ..add(
              const VideoRecorderAppLifecycleChanged(AppLifecycleState.paused),
            )
            ..add(
              const VideoRecorderAppLifecycleChanged(AppLifecycleState.resumed),
            );
          await pumpEventQueue();
          expect(publications, [isNotNull, isNull]);

          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
          );
          await pumpEventQueue();
          bloc.add(
            const VideoRecorderAppLifecycleChanged(
              AppLifecycleState.resumed,
              isTabTransition: true,
            ),
          );
          await pumpEventQueue();
          expect(publications, [isNotNull, isNull]);

          previewResumed.complete();
          await pumpEventQueue();
          expect(publications, [isNotNull, isNull, isNotNull]);
        },
      );

      test(
        'shows the initialization error when the camera fails to resume',
        () async {
          when(
            () => cameraService.handleAppLifecycleState(
              AppLifecycleState.resumed,
            ),
          ).thenThrow(PlatformException(code: 'RESUME_ERROR'));
          final bloc = buildBloc()..emit(initialized);
          addTearDown(bloc.close);

          bloc.add(
            const VideoRecorderAppLifecycleChanged(AppLifecycleState.resumed),
          );
          await pumpEventQueue();

          expect(bloc.state.isCameraInitialized, isFalse);
          expect(bloc.state.canRecord, isFalse);
          expect(
            bloc.state.initializationError,
            CameraInitializationError.failed,
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps the camera state when a pause fails',
        setUp: () {
          when(
            () => cameraService.handleAppLifecycleState(
              AppLifecycleState.paused,
            ),
          ).thenThrow(PlatformException(code: 'PAUSE_ERROR'));
        },
        build: buildBloc,
        seed: () => initialized,
        act: (bloc) => bloc.add(
          const VideoRecorderAppLifecycleChanged(AppLifecycleState.paused),
        ),
        expect: () => const <VideoRecorderBlocState>[],
        errors: () => [isA<PlatformException>()],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'applies the mode switched to while the camera was paused',
        setUp: () {
          when(
            () => prefs.getString('camera_last_used_stabilization'),
          ).thenReturn(DivineVideoStabilizationMode.cinematic.toNativeString());
          when(() => cameraService.availableVideoStabilizationModes).thenReturn(
            const [
              DivineVideoStabilizationMode.off,
              DivineVideoStabilizationMode.cinematic,
            ],
          );
          when(
            () => cameraService.videoStabilizationMode,
          ).thenReturn(DivineVideoStabilizationMode.cinematic);
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => true);
        },
        build: buildBloc,
        // Upload -> Classic: the screen resumes the camera after the switch.
        seed: () => initialized.copyWith(
          recorderMode: VideoRecorderMode.classic,
        ),
        act: (bloc) => bloc.add(
          const VideoRecorderAppLifecycleChanged(AppLifecycleState.resumed),
        ),
        verify: (_) => verifyInOrder([
          () => cameraService.handleAppLifecycleState(
            AppLifecycleState.resumed,
          ),
          () => cameraService.setVideoStabilizationMode(
            DivineVideoStabilizationMode.off,
          ),
        ]),
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'emits nothing when the camera resumes',
        build: buildBloc,
        seed: () => initialized,
        act: (bloc) => bloc.add(
          const VideoRecorderAppLifecycleChanged(AppLifecycleState.resumed),
        ),
        expect: () => const <VideoRecorderBlocState>[],
        verify: (_) => verify(
          () => cameraService.handleAppLifecycleState(
            AppLifecycleState.resumed,
          ),
        ).called(1),
      );
    });

    group('VideoRecorderEditorNavigationStarted', () {
      setUp(stubRecorderDefaults);

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'marks the editor navigation in progress until '
        '$VideoRecorderEditorNavigationEnded',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoRecorderEditorNavigationStarted());
          await pumpEventQueue();
          bloc.add(const VideoRecorderEditorNavigationEnded());
        },
        expect: () => const [
          VideoRecorderBlocState(editorNavigationInProgress: true),
          VideoRecorderBlocState(),
        ],
      );
    });

    group('VideoRecorderResetRequested', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'restores the default state object',
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              recordingState: VideoRecorderState.recording,
              zoomLevel: 3,
              isStartingRecording: true,
            ),
          ),
        act: (bloc) => bloc.add(const VideoRecorderResetRequested()),
        expect: () => const [VideoRecorderBlocState()],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps the pause of a sheet that is still open',
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              zoomLevel: 3,
              remoteRecordPauseCount: 1,
            ),
          ),
        act: (bloc) => bloc.add(const VideoRecorderResetRequested()),
        expect: () => const [VideoRecorderBlocState(remoteRecordPauseCount: 1)],
      );

      // A revision that fell back to 0 would read as a library change.
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps the library revision',
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(zoomLevel: 3, libraryRevision: 2),
          ),
        act: (bloc) => bloc.add(const VideoRecorderResetRequested()),
        expect: () => const [VideoRecorderBlocState(libraryRevision: 2)],
      );
    });

    group('VideoRecorderLibraryChanged', () {
      setUp(stubRecorderDefaults);
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'moves the library revision on every change',
        build: buildBloc,
        act: (bloc) => bloc
          ..add(const VideoRecorderLibraryChanged())
          ..add(const VideoRecorderLibraryChanged()),
        expect: () => const [
          VideoRecorderBlocState(libraryRevision: 1),
          VideoRecorderBlocState(libraryRevision: 2),
        ],
      );
    });

    group('VideoRecorderRecorderModeSet', () {
      setUp(stubRecorderDefaults);
      group('60s', () {
        setUp(() {
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => true);
        });

        test('gives the session a minute to record and render', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);

          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.sixtySeconds),
          );
          await pumpEventQueue();

          expect(bloc.state.recorderMode, VideoRecorderMode.sixtySeconds);
          verify(
            () => clipManager.setMaxOutputDuration(
              VideoEditorConstants.seriesMaxDuration,
            ),
          ).called(1);
        });

        test('goes back to a single post in capture', () async {
          final bloc = buildBloc()
            ..emit(
              const VideoRecorderBlocState(
                recorderMode: VideoRecorderMode.sixtySeconds,
              ),
            );
          addTearDown(bloc.close);

          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
          );
          await pumpEventQueue();

          verify(
            () => clipManager.setMaxOutputDuration(
              VideoEditorConstants.maxDuration,
            ),
          ).called(1);
          verify(
            () => clipManager.clearAll(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          ).called(1);
        });

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'a restored 60s session shows its tab and keeps its clips',
          build: buildBloc,
          act: (bloc) => bloc.add(
            const VideoRecorderSessionModeRestored(
              VideoRecorderMode.sixtySeconds,
            ),
          ),
          expect: () => [
            isA<VideoRecorderBlocState>().having(
              (state) => state.recorderMode,
              'recorderMode',
              VideoRecorderMode.sixtySeconds,
            ),
          ],
          verify: (_) {
            verify(
              () => prefs.setString(
                VideoRecorderMode.persistenceKey,
                VideoRecorderMode.sixtySeconds.name,
              ),
            ).called(1);
            verifyNever(
              () => clipManager.clearAll(
                keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
              ),
            );
          },
        );
      });

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'capture → classic flips defaults and clears clips + editor',
        setUp: () {
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => true);
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(
              timerDuration: TimerDuration.three,
              countdownValue: 2,
            ),
          ),
        act: (bloc) => bloc.add(
          const VideoRecorderRecorderModeSet(VideoRecorderMode.classic),
        ),
        expect: () => const [
          VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            aspectRatio: model.AspectRatio.square,
            showGridLines: true,
          ),
          VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            aspectRatio: model.AspectRatio.square,
            showGridLines: true,
            libraryRevision: 1,
          ),
        ],
        verify: (_) {
          verify(
            () => prefs.setString(
              VideoRecorderMode.persistenceKey,
              VideoRecorderMode.classic.name,
            ),
          ).called(1);
          // `keepAutosavedDraft` defaults to false in the event; the
          // bloc forwards that default to both helpers.
          verify(
            () => clipManager.clearAll(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          ).called(1);
          verify(
            () => videoEditor.resetForRecorderMode(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          ).called(1);
        },
      );

      // The library lists the autosaved session's clips, and dropping the
      // session deletes the ones only it held.
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'moves the library revision when a recording-mode switch drops the '
        'autosaved session',
        setUp: () {
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => true);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoRecorderRecorderModeSet(VideoRecorderMode.classic),
        ),
        verify: (bloc) => expect(bloc.state.libraryRevision, equals(1)),
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps the library revision when the switch keeps the autosaved '
        'session',
        setUp: () {
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => true);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoRecorderRecorderModeSet(
            VideoRecorderMode.classic,
            keepAutosavedDraft: true,
          ),
        ),
        verify: (bloc) => expect(bloc.state.libraryRevision, equals(0)),
      );

      // A delayed start carried into stop-motion would turn the next shutter
      // tap into a hands-free loop.
      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'capture → stop-motion turns a delayed-start timer off',
        setUp: () {
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => true);
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(timerDuration: TimerDuration.three),
          ),
        act: (bloc) => bloc.add(
          const VideoRecorderRecorderModeSet(VideoRecorderMode.stopMotion),
        ),
        verify: (bloc) {
          expect(bloc.state.recorderMode, VideoRecorderMode.stopMotion);
          expect(bloc.state.timerDuration, TimerDuration.off);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'entering upload preserves clips and editor',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoRecorderRecorderModeSet(VideoRecorderMode.upload),
        ),
        verify: (_) {
          verifyNever(
            () => clipManager.clearAll(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          );
          verifyNever(
            () => videoEditor.resetForRecorderMode(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'upload → the mode it was entered from preserves clips and editor',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.upload),
          );
          await pumpEventQueue();
          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
          );
        },
        verify: (bloc) {
          expect(bloc.state.recorderMode, VideoRecorderMode.capture);
          verifyNever(
            () => clipManager.clearAll(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          );
          verifyNever(
            () => videoEditor.resetForRecorderMode(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a peek at together and back preserves clips and editor',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.together),
          );
          await pumpEventQueue();
          expect(bloc.state.modeBeforeUpload, VideoRecorderMode.capture);
          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
          );
        },
        verify: (bloc) {
          expect(bloc.state.recorderMode, VideoRecorderMode.capture);
          verifyNever(
            () => clipManager.clearAll(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'upload → another recording mode clears clips and editor',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.upload),
          );
          await pumpEventQueue();
          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.classic),
          );
        },
        verify: (bloc) {
          expect(bloc.state.recorderMode, VideoRecorderMode.classic);
          verify(
            () => clipManager.clearAll(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          ).called(1);
          verify(
            () => videoEditor.resetForRecorderMode(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          ).called(1);
        },
      );

      test('finishes resetting the editor but leaves the camera alone when '
          'the recorder closes mid-switch', () async {
        when(
          () => cameraService.setVideoStabilizationMode(any()),
        ).thenAnswer((_) async => true);
        final clipsCleared = Completer<void>();
        when(
          () => clipManager.clearAll(
            keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
          ),
        ).thenAnswer((_) => clipsCleared.future);
        final bloc = buildBloc();

        bloc.add(const VideoRecorderRecorderModeSet(VideoRecorderMode.classic));
        await pumpEventQueue();
        final closing = bloc.close();
        clipsCleared.complete();
        await closing;
        await pumpEventQueue();

        verify(
          () => videoEditor.resetForRecorderMode(
            keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
          ),
        ).called(1);
        verifyNever(() => cameraService.setVideoStabilizationMode(any()));
      });

      group('stabilization', () {
        setUp(stubRecorderDefaults);
        setUp(() {
          when(
            () => prefs.getString('camera_last_used_stabilization'),
          ).thenReturn(DivineVideoStabilizationMode.cinematic.toNativeString());
          when(() => cameraService.availableVideoStabilizationModes).thenReturn(
            const [
              DivineVideoStabilizationMode.off,
              DivineVideoStabilizationMode.cinematic,
            ],
          );
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => true);
        });

        void cameraRuns(DivineVideoStabilizationMode mode) => when(
          () => cameraService.videoStabilizationMode,
        ).thenReturn(mode);

        // Classic hides the control; Stop Motion captures stills, which the
        // stabilization never reaches, so only the preview would be cropped.
        for (final mode in [
          VideoRecorderMode.classic,
          VideoRecorderMode.stopMotion,
        ]) {
          blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
            'turns stabilization off in ${mode.name}, keeping the saved choice',
            setUp: () => cameraRuns(DivineVideoStabilizationMode.cinematic),
            build: buildBloc,
            act: (bloc) => bloc.add(VideoRecorderRecorderModeSet(mode)),
            verify: (_) {
              verify(
                () => cameraService.setVideoStabilizationMode(
                  DivineVideoStabilizationMode.off,
                ),
              ).called(1);
              verifyNever(
                () => prefs.setString('camera_last_used_stabilization', any()),
              );
            },
          );
        }

        // The color mask composites its backdrop live against the preview,
        // which look-ahead stabilization delays behind the file.
        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'turns stabilization off under the color mask, keeping the saved '
          'choice',
          setUp: () => cameraRuns(DivineVideoStabilizationMode.cinematic),
          build: () => buildBloc(liveChromaKeySupported: true),
          act: (bloc) => bloc.add(
            const VideoRecorderChromaKeyEnabledSet(enabled: true),
          ),
          verify: (_) {
            verify(
              () => cameraService.setVideoStabilizationMode(
                DivineVideoStabilizationMode.off,
              ),
            ).called(1);
            verifyNever(
              () => prefs.setString('camera_last_used_stabilization', any()),
            );
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'restores the saved stabilization when the color mask turns off',
          setUp: () => cameraRuns(DivineVideoStabilizationMode.off),
          build: () => buildBloc(liveChromaKeySupported: true),
          seed: () => const VideoRecorderBlocState(
            isLiveChromaKeySupported: true,
            isChromaKeyEnabled: true,
          ),
          act: (bloc) => bloc.add(
            const VideoRecorderChromaKeyEnabledSet(enabled: false),
          ),
          verify: (_) => verify(
            () => cameraService.setVideoStabilizationMode(
              DivineVideoStabilizationMode.cinematic,
            ),
          ).called(1),
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'clears the retained stabilization request when classic starts on '
          'an unsupported lens',
          setUp: () {
            // Native reports off on this lens but retains the saved request
            // for a later lens switch. Classic must clear that request too.
            cameraRuns(DivineVideoStabilizationMode.off);
            when(
              () => cameraService.availableVideoStabilizationModes,
            ).thenReturn(const [DivineVideoStabilizationMode.off]);
          },
          build: buildBloc,
          act: (bloc) => bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.classic),
          ),
          verify: (_) {
            verify(
              () => cameraService.setVideoStabilizationMode(
                DivineVideoStabilizationMode.off,
              ),
            ).called(1);
            verifyNever(
              () => prefs.setString('camera_last_used_stabilization', any()),
            );
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'clears the retained request after upload resumes into classic '
          'on an unsupported lens',
          setUp: () {
            cameraRuns(DivineVideoStabilizationMode.off);
            when(
              () => cameraService.availableVideoStabilizationModes,
            ).thenReturn(const [DivineVideoStabilizationMode.off]);
          },
          build: buildBloc,
          seed: () => const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.upload,
          ),
          act: (bloc) async {
            final classic = bloc.stream.firstWhere(
              (state) => state.recorderMode == VideoRecorderMode.classic,
            );
            bloc.add(
              const VideoRecorderRecorderModeSet(VideoRecorderMode.classic),
            );
            await classic;
            bloc.add(
              const VideoRecorderAppLifecycleChanged(AppLifecycleState.resumed),
            );
          },
          verify: (_) {
            verify(
              () => cameraService.setVideoStabilizationMode(
                DivineVideoStabilizationMode.off,
              ),
            ).called(1);
            verifyNever(
              () => prefs.setString('camera_last_used_stabilization', any()),
            );
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'restores the saved choice when switching back to capture',
          setUp: () => cameraRuns(DivineVideoStabilizationMode.off),
          build: buildBloc,
          seed: () => const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
          ),
          act: (bloc) => bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
          ),
          verify: (_) => verify(
            () => cameraService.setVideoStabilizationMode(
              DivineVideoStabilizationMode.cinematic,
            ),
          ).called(1),
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'does not request a saved choice the current lens cannot take',
          setUp: () {
            cameraRuns(DivineVideoStabilizationMode.off);
            when(
              () => cameraService.availableVideoStabilizationModes,
            ).thenReturn(const [DivineVideoStabilizationMode.off]);
          },
          build: buildBloc,
          seed: () => const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
          ),
          act: (bloc) => bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
          ),
          verify: (_) {
            verifyNever(() => cameraService.setVideoStabilizationMode(any()));
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'leaves the camera alone when switching into upload',
          setUp: () => cameraRuns(DivineVideoStabilizationMode.cinematic),
          build: buildBloc,
          act: (bloc) => bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.upload),
          ),
          verify: (_) {
            verifyNever(() => cameraService.setVideoStabilizationMode(any()));
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'leaves the paused camera to the resume when leaving upload',
          setUp: () => cameraRuns(DivineVideoStabilizationMode.cinematic),
          build: buildBloc,
          seed: () => const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.upload,
          ),
          act: (bloc) => bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.classic),
          ),
          verify: (_) {
            verifyNever(() => cameraService.setVideoStabilizationMode(any()));
          },
        );
      });
    });

    group('VideoRecorderInitializeRequested', () {
      setUp(stubRecorderDefaults);
      setUp(() {
        when(
          () => cameraService.initialize(
            videoQuality: any(named: 'videoQuality'),
            initialLens: any(named: 'initialLens'),
            enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
            preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
            videoStabilizationMode: any(named: 'videoStabilizationMode'),
            mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => cameraService.setRemoteRecordControlEnabled(
            enabled: any(named: 'enabled'),
          ),
        ).thenAnswer((_) async => true);
      });

      group('grid', () {
        // Capture is the mode a new recorder starts in, so opening on it
        // switches no mode; the grid choice still has to apply.
        test('shows the remembered grid when opening on capture', () async {
          when(
            () => prefs.getBool('camera_grid_lines_enabled'),
          ).thenReturn(true);
          final bloc = buildBloc();
          addTearDown(bloc.close);
          expect(bloc.state.recorderMode, VideoRecorderMode.capture);
          expect(bloc.state.showGridLines, isFalse);

          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          expect(bloc.state.showGridLines, isTrue);
        });

        test('keeps the grid off when the user turned it off', () async {
          when(
            () => prefs.getBool('camera_grid_lines_enabled'),
          ).thenReturn(false);
          final bloc = buildBloc()
            ..emit(const VideoRecorderBlocState(showGridLines: true));
          addTearDown(bloc.close);

          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          expect(bloc.state.showGridLines, isFalse);
        });

        test('draws the remembered lines', () async {
          when(
            () => prefs.getString(VideoRecorderBloc.gridStylePrefsKey),
          ).thenReturn('halves');
          final bloc = buildBloc();
          addTearDown(bloc.close);

          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          expect(bloc.state.activeGridStyle, CameraGridStyle.halves);
        });
      });

      group('length', () {
        // The clip manager can still hold the minute of an earlier session.
        test('opens capture on the length of a single post', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          expect(bloc.state.recorderMode, VideoRecorderMode.capture);

          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          verify(
            () => clipManager.setMaxOutputDuration(
              VideoEditorConstants.maxDuration,
            ),
          ).called(1);
        });
      });

      group('level', () {
        test('shows the level the user turned on before', () async {
          when(
            () => prefs.getBool(VideoRecorderBloc.levelEnabledPrefsKey),
          ).thenReturn(true);
          final bloc = buildBloc();
          addTearDown(bloc.close);
          expect(bloc.state.showLevel, isFalse);

          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          expect(bloc.state.showLevel, isTrue);
        });
      });

      group('filters', () {
        test('shows the filters the user turned on before', () async {
          when(
            () => prefs.getBool(VideoRecorderBloc.filtersEnabledPrefsKey),
          ).thenReturn(true);
          final bloc = buildBloc();
          addTearDown(bloc.close);
          expect(bloc.state.showFilters, isFalse);

          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          expect(bloc.state.showFilters, isTrue);
        });
      });

      group('microphone', () {
        test('hands the chosen microphone to the new camera', () async {
          when(
            () => cameraService.setAudioInput('usb'),
          ).thenAnswer((_) async => true);
          final bloc = buildBloc()
            ..emit(const VideoRecorderBlocState(selectedAudioInputId: 'usb'));
          addTearDown(bloc.close);

          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          verify(() => cameraService.setAudioInput('usb')).called(1);
        });
      });

      group('low-light boost', () {
        test('hands the boost the user turned on to the new camera', () async {
          when(
            () => prefs.getBool(VideoRecorderBloc.lowLightBoostPrefsKey),
          ).thenReturn(true);
          when(
            () => cameraService.setLowLightBoostEnabled(enabled: true),
          ).thenAnswer((_) async => true);
          final bloc = buildBloc();
          addTearDown(bloc.close);

          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          expect(bloc.state.isLowLightBoostEnabled, isTrue);
          verify(
            () => cameraService.setLowLightBoostEnabled(enabled: true),
          ).called(1);
        });
      });

      group('picture settings', () {
        const held = CameraPictureSettings(
          exposureOffset: 1,
          isExposureLocked: true,
          whiteBalanceMode: DivineWhiteBalanceMode.daylight,
        );
        late CameraPictureSettings applied;

        setUp(() {
          applied = const CameraPictureSettings();
          when(() => cameraService.pictureSettings).thenAnswer((_) => applied);
          when(() => cameraService.setPictureSettings(any())).thenAnswer((
            invocation,
          ) async {
            applied =
                invocation.positionalArguments.first as CameraPictureSettings;
            return true;
          });
        });

        test('applies the values held before the editor round trip', () async {
          final bloc = buildBloc()
            ..emit(const VideoRecorderBlocState(pictureSettings: held));
          addTearDown(bloc.close);

          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          verify(() => cameraService.setPictureSettings(held)).called(1);
          expect(bloc.state.pictureSettings, held);
        });

        test('leaves a camera without held values on auto', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);

          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          verifyNever(() => cameraService.setPictureSettings(any()));
          expect(bloc.state.pictureSettings, const CameraPictureSettings());
        });
      });

      group('remote record trigger', () {
        setUp(stubRecorderDefaults);
        void Function(RemoteRecordTrigger)? trigger;

        setUp(() {
          trigger = null;
          when(() => cameraService.setOnRemoteRecordTrigger(any())).thenAnswer(
            (invocation) => trigger =
                invocation.positionalArguments.first
                    as void Function(RemoteRecordTrigger)?,
          );
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) async => true);
        });

        test('starts a recording on a capture tab', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          trigger!(RemoteRecordTrigger.volumeUp);
          await pumpEventQueue();

          verify(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).called(1);
        });

        test('is ignored while a sheet covers the preview', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();
          // The press lands before the pause has turned remote control off.
          bloc.add(const VideoRecorderRemoteRecordPaused());
          trigger!(RemoteRecordTrigger.volumeUp);
          await pumpEventQueue();

          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );
        });

        test('stays paused until both overlapping sheets close', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();
          verify(
            () => cameraService.setRemoteRecordControlEnabled(enabled: true),
          ).called(1);

          bloc
            ..add(const VideoRecorderRemoteRecordPaused())
            ..add(const VideoRecorderRemoteRecordPaused())
            ..add(const VideoRecorderRemoteRecordResumed());
          await pumpEventQueue();
          trigger!(RemoteRecordTrigger.volumeUp);
          await pumpEventQueue();

          expect(bloc.state.isRemoteRecordPaused, isTrue);
          verifyNever(
            () => cameraService.setRemoteRecordControlEnabled(enabled: true),
          );
          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );

          bloc.add(const VideoRecorderRemoteRecordResumed());
          await pumpEventQueue();
          expect(bloc.state.isRemoteRecordPaused, isFalse);
          trigger!(RemoteRecordTrigger.volumeUp);
          await pumpEventQueue();
          verify(
            () => cameraService.setRemoteRecordControlEnabled(enabled: true),
          ).called(1);
          verify(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).called(1);
        });

        test('stale Watch Stop never starts a take', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          trigger!(RemoteRecordTrigger.watchStop);
          trigger!(RemoteRecordTrigger.watchStop);
          await pumpEventQueue();
          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );

          trigger!(RemoteRecordTrigger.watchStart);
          await pumpEventQueue();
          verify(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).called(1);
        });

        test(
          'stale Watch Start leaves a running stop-motion interval alone',
          () async {
            final bloc = buildBloc();
            addTearDown(bloc.close);
            bloc.add(const VideoRecorderInitializeRequested());
            await pumpEventQueue();
            // The loop runs between stills: nothing is in flight and the
            // recording state is idle, so only the active shutter tells a
            // Start from a Watch that has not seen the loop yet.
            bloc.emit(
              bloc.state.copyWith(
                recorderMode: VideoRecorderMode.stopMotion,
                isIntervalCaptureRunning: true,
              ),
            );

            trigger!(RemoteRecordTrigger.watchStart);
            await pumpEventQueue();

            expect(bloc.state.isIntervalCaptureRunning, isTrue);
          },
        );

        test(
          'reenables remote triggers after reinitializing a failed preview',
          () async {
            final bloc = buildBloc();
            addTearDown(bloc.close);
            bloc.add(const VideoRecorderInitializeRequested());
            await pumpEventQueue();
            when(
              () => cameraService.handleAppLifecycleState(
                AppLifecycleState.resumed,
              ),
            ).thenThrow(StateError('preview could not resume'));
            bloc.add(
              const VideoRecorderAppLifecycleChanged(AppLifecycleState.resumed),
            );
            await pumpEventQueue();
            expect(bloc.state.isCameraInitialized, isFalse);

            bloc.add(
              const VideoRecorderRecorderModeSet(VideoRecorderMode.upload),
            );
            await pumpEventQueue();
            bloc.add(
              const VideoRecorderAppLifecycleChanged(
                AppLifecycleState.paused,
                isTabTransition: true,
              ),
            );
            await pumpEventQueue();
            bloc.add(
              const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
            );
            await pumpEventQueue();
            bloc.add(const VideoRecorderInitializeRequested());
            await pumpEventQueue();
            expect(bloc.state.isCameraInitialized, isTrue);
            trigger!(RemoteRecordTrigger.volumeUp);
            await pumpEventQueue();
            verify(
              () => cameraService.startRecording(
                maxDuration: any(named: 'maxDuration'),
              ),
            ).called(1);
          },
        );

        test('is ignored while a sheet pauses remote recording', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          bloc.add(const VideoRecorderRemoteRecordPaused());
          await pumpEventQueue();
          trigger!(RemoteRecordTrigger.volumeUp);
          await pumpEventQueue();

          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );

          bloc.add(const VideoRecorderRemoteRecordResumed());
          await pumpEventQueue();
          trigger!(RemoteRecordTrigger.volumeUp);
          await pumpEventQueue();

          verify(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).called(1);
        });

        test(
          'waits for preview resume before accepting a remote tap',
          () async {
            final resumed = Completer<void>();
            when(
              () => cameraService.handleAppLifecycleState(
                AppLifecycleState.resumed,
              ),
            ).thenAnswer((_) => resumed.future);
            final bloc = buildBloc();
            addTearDown(bloc.close);
            bloc.add(const VideoRecorderInitializeRequested());
            await pumpEventQueue();

            bloc.add(
              const VideoRecorderAppLifecycleChanged(AppLifecycleState.paused),
            );
            await pumpEventQueue();
            trigger!(RemoteRecordTrigger.volumeUp);
            await pumpEventQueue();
            bloc.add(
              const VideoRecorderAppLifecycleChanged(AppLifecycleState.resumed),
            );
            await pumpEventQueue();
            trigger!(RemoteRecordTrigger.volumeUp);
            await pumpEventQueue();

            verifyNever(
              () => cameraService.startRecording(
                maxDuration: any(named: 'maxDuration'),
              ),
            );

            resumed.complete();
            await pumpEventQueue();
            trigger!(RemoteRecordTrigger.volumeUp);
            await pumpEventQueue();

            verify(
              () => cameraService.startRecording(
                maxDuration: any(named: 'maxDuration'),
              ),
            ).called(1);
          },
        );

        test('is ignored on the Upload tab, which shows no preview', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(
            const VideoRecorderInitializeRequested(
              recorderMode: VideoRecorderMode.upload,
            ),
          );
          await pumpEventQueue();

          trigger!(RemoteRecordTrigger.volumeUp);
          await pumpEventQueue();

          verifyNever(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          );
        });

        test(
          'leaves remote control on when opening into a capture tab',
          () async {
            final bloc = buildBloc();
            addTearDown(bloc.close);
            bloc.add(const VideoRecorderInitializeRequested());
            await pumpEventQueue();

            verify(
              () => cameraService.setRemoteRecordControlEnabled(enabled: true),
            ).called(1);
            verifyNever(
              () => cameraService.setRemoteRecordControlEnabled(enabled: false),
            );
          },
        );

        test('stays paused until a sheet opened while the camera starts '
            'closes, though its pause arrives before remote control is '
            'on', () async {
          final cameraStarted = Completer<void>();
          when(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).thenAnswer((_) => cameraStarted.future);
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          // The sound chip shows before the preview is live, so its sheet can
          // open while the camera is still starting.
          bloc.add(const VideoRecorderRemoteRecordPaused());
          await pumpEventQueue();
          cameraStarted.complete();
          await pumpEventQueue();
          bloc.add(const VideoRecorderRemoteRecordResumed());
          await pumpEventQueue();

          verifyInOrder([
            () => cameraService.setRemoteRecordControlEnabled(enabled: true),
            () => cameraService.setRemoteRecordControlEnabled(enabled: false),
            () => cameraService.setRemoteRecordControlEnabled(enabled: true),
          ]);
        });

        test('leaves remote control on for a sheet opened and closed while '
            'the camera starts', () async {
          final cameraStarted = Completer<void>();
          when(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).thenAnswer((_) => cameraStarted.future);
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();
          bloc.add(const VideoRecorderRemoteRecordPaused());
          await pumpEventQueue();
          bloc.add(const VideoRecorderRemoteRecordResumed());
          await pumpEventQueue();
          cameraStarted.complete();
          await pumpEventQueue();

          verify(
            () => cameraService.setRemoteRecordControlEnabled(enabled: true),
          ).called(1);
          verifyNever(
            () => cameraService.setRemoteRecordControlEnabled(enabled: false),
          );
        });

        test('leaves the camera alone when the recorder closes while remote '
            'control resumes', () async {
          when(
            () => cameraService.setVolumeKeysEnabled(
              enabled: any(named: 'enabled'),
            ),
          ).thenAnswer((_) async => true);
          final sound = model.AudioEvent(
            id: 'sound',
            pubkey: 'a' * 64,
            createdAt: 0,
            url: 'https://example.com/audio.mp3',
          );
          final bloc = buildBloc(
            readVideoEditorState: () =>
                VideoEditorProviderState(selectedSound: sound),
          );
          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();
          final resumed = Completer<bool>();
          when(
            () => cameraService.setRemoteRecordControlEnabled(enabled: true),
          ).thenAnswer((_) => resumed.future);
          clearInteractions(cameraService);

          // The sound picker or the color mask settings resume remote control
          // as they close, which can land in the frame that unmounts the
          // screen and closes the bloc.
          bloc.add(const VideoRecorderRemoteRecordResumed());
          await pumpEventQueue();
          final closing = bloc.close();
          resumed.complete(true);
          await closing;

          verifyNever(
            () => cameraService.setVolumeKeysEnabled(
              enabled: any(named: 'enabled'),
            ),
          );
        });
      });

      group('opening into the Upload tab', () {
        setUp(stubRecorderDefaults);
        test('pauses the camera once it has started', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(
            const VideoRecorderInitializeRequested(
              recorderMode: VideoRecorderMode.upload,
            ),
          );
          await pumpEventQueue();

          expect(bloc.state.isCameraInitialized, isTrue);
          verifyInOrder([
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
            () => cameraService.handleAppLifecycleState(
              AppLifecycleState.paused,
            ),
          ]);
        });

        test('leaves the camera running on a capture tab', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(
            const VideoRecorderInitializeRequested(
              recorderMode: VideoRecorderMode.capture,
            ),
          );
          await pumpEventQueue();

          expect(bloc.state.isCameraInitialized, isTrue);
          verifyNever(() => cameraService.handleAppLifecycleState(any()));
        });
      });

      group('filming a collaborative room part', () {
        setUp(stubRecorderDefaults);

        test('opens in capture with the post-length cap and leaves the '
            'last-used mode alone', () async {
          when(
            () => prefs.getString(VideoRecorderMode.persistenceKey),
          ).thenReturn(VideoRecorderMode.classic.name);
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderInitializeRequested(collabPart: true));
          await pumpEventQueue();

          expect(bloc.state.recorderMode, VideoRecorderMode.capture);
          expect(bloc.state.isCollabPart, isTrue);
          expect(bloc.state.hasRecordingLimit, isTrue);
          verifyNever(
            () => prefs.setString(VideoRecorderMode.persistenceKey, any()),
          );
        });

        test('stays a part when the editor hands the camera back', () async {
          when(
            () => prefs.getString(VideoRecorderMode.persistenceKey),
          ).thenReturn(VideoRecorderMode.together.name);
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderInitializeRequested(collabPart: true));
          await pumpEventQueue();
          bloc.add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          expect(bloc.state.recorderMode, VideoRecorderMode.capture);
          expect(bloc.state.isCollabPart, isTrue);
          verifyNever(
            () => clipManager.clearAll(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          );
        });
      });

      group('opening into the Together tab', () {
        setUp(stubRecorderDefaults);

        test('pauses the camera, as Upload does', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(
            const VideoRecorderInitializeRequested(
              recorderMode: VideoRecorderMode.together,
            ),
          );
          await pumpEventQueue();

          expect(bloc.state.recorderMode, VideoRecorderMode.together);
          expect(bloc.state.isCollabPart, isFalse);
          verify(
            () => cameraService.handleAppLifecycleState(
              AppLifecycleState.paused,
            ),
          ).called(1);
        });
      });

      group('camera_startup trace', () {
        setUp(stubRecorderDefaults);
        // Telemetry-only: a regression here mislabels a Firebase sample, not a
        // user-facing bug — a touch belt-and-suspenders, kept so the outcome
        // mapping can't silently rot.
        late _RecordingTraceMonitor monitor;

        setUp(() {
          monitor = _RecordingTraceMonitor();
        });

        VideoRecorderBloc buildTraced() => VideoRecorderBloc(
          readClipManager: () => clipManager,
          readVideoEditor: () => videoEditor,
          readVideoEditorState: VideoEditorProviderState.new,
          readSharedPreferences: () => prefs,
          cameraService: cameraService,
          performanceMonitor: monitor,
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'tags outcome=success and stops the trace when the camera '
          'initializes',
          build: buildTraced,
          act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
          verify: (_) {
            expect(monitor.traces.single.attributes['outcome'], 'success');
            expect(monitor.traces.single.stopCount, 1);
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'tags outcome=failed when initialize completes but the camera '
          'never becomes ready',
          setUp: () =>
              when(() => cameraService.isInitialized).thenReturn(false),
          build: buildTraced,
          act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
          verify: (_) {
            expect(monitor.traces.single.attributes['outcome'], 'failed');
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'tags outcome=error when initialize throws',
          setUp: () => when(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).thenThrow(Exception('camera boom')),
          build: buildTraced,
          act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
          verify: (_) {
            expect(monitor.traces.single.attributes['outcome'], 'error');
          },
          errors: () => [isA<Exception>()],
        );
      });

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'initializes the camera with auto lens switching enabled',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        verify: (_) {
          verify(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: true,
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'opens a Mac on its own camera after a legacy webcam selection',
        setUp: () {
          debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
          when(() => prefs.getString('camera_last_used_lens'))
              .thenReturn('back');
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        verify: (_) {
          verify(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(
                named: 'initialLens',
                that: equals(DivineCameraLens.front),
              ),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).called(1);
        },
        tearDown: () => debugDefaultTargetPlatformOverride = null,
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'opens a Mac on the iPhone when it was used last',
        setUp: () {
          debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
          when(
            () => prefs.getString('camera_macos_last_used_lens'),
          ).thenReturn('back');
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        verify: (_) {
          verify(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(
                named: 'initialLens',
                that: equals(DivineCameraLens.back),
              ),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).called(1);
        },
        tearDown: () => debugDefaultTargetPlatformOverride = null,
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'first opens a phone on its back camera',
        setUp: () {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        verify: (_) {
          verify(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(
                named: 'initialLens',
                that: equals(DivineCameraLens.back),
              ),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).called(1);
        },
        tearDown: () => debugDefaultTargetPlatformOverride = null,
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'says why the camera did not open when initialize throws',
        setUp: () {
          when(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).thenThrow(
            PlatformException(code: DivineCameraErrorCode.noAllowedCamera),
          );
          when(
            () => cameraService.initializationError,
          ).thenReturn(CameraInitializationError.noAllowedCamera);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        verify: (bloc) => expect(
          bloc.state.initializationError,
          CameraInitializationError.noAllowedCamera,
        ),
        errors: () => [isA<PlatformException>()],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'asks for unprocessed capture when Music mode is on',
        setUp: () {
          when(
            () => prefs.getBool(MusicModePreferenceService.prefsKey),
          ).thenReturn(true);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        verify: (_) {
          verify(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: true,
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'opens the camera unmirrored while Mirror front camera was never set',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        verify: (_) {
          verify(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              // Matched rather than passed: a literal `false` equals the
              // parameter default, which the analyzer flags as redundant.
              mirrorFrontCameraOutput: any(
                named: 'mirrorFrontCameraOutput',
                that: isFalse,
              ),
            ),
          ).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'opens the camera mirrored when Mirror front camera is on',
        setUp: () {
          when(
            () => prefs.getBool(FrontCameraMirrorPreferenceService.prefsKey),
          ).thenReturn(true);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        verify: (_) {
          verify(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: true,
            ),
          ).called(1);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'releases the navigation recording lock even when re-init fails — a '
        'failed camera return must not leave the recorder permanently locked',
        setUp: () {
          when(() => cameraService.isInitialized).thenReturn(false);
          when(
            () => cameraService.initializationError,
          ).thenReturn(CameraInitializationError.failed);
        },
        build: () => buildBloc()
          ..emit(
            const VideoRecorderBlocState(recordingLockedForNavigation: true),
          ),
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        verify: (bloc) {
          // Confirm we actually hit the init-failure return path…
          expect(bloc.state.initializationError, isNotNull);
          // …and the lock was still cleared up front.
          expect(bloc.state.recordingLockedForNavigation, isFalse);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'reports initialization failure when persisted-mode restoration fails',
        setUp: () {
          when(
            () => prefs.getString(VideoRecorderMode.persistenceKey),
          ).thenReturn(VideoRecorderMode.classic.name);
          when(
            () => prefs.setString(
              VideoRecorderMode.persistenceKey,
              VideoRecorderMode.classic.name,
            ),
          ).thenThrow(Exception('preference write failed'));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        expect: () => const [
          VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            aspectRatio: model.AspectRatio.square,
            showGridLines: true,
          ),
          VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            aspectRatio: model.AspectRatio.square,
            showGridLines: true,
            initializationError: CameraInitializationError.failed,
          ),
        ],
        verify: (_) {
          verifyNever(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          );
        },
        errors: () => [isA<Exception>()],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'does NOT restore persisted mode when opened from the editor '
        '(keeps editor state intact)',
        setUp: () {
          when(
            () => prefs.getString(VideoRecorderMode.persistenceKey),
          ).thenReturn(VideoRecorderMode.classic.name);
        },
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoRecorderInitializeRequested(fromEditor: true)),
        verify: (_) {
          verifyNever(
            () => clipManager.clearAll(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          );
          verifyNever(
            () => videoEditor.resetForRecorderMode(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'switches to stop-motion mode when opened from a stop-motion editor',
        setUp: () {
          when(() => clipManager.clips).thenReturn([
            DivineVideoClip(
              id: 'clip_sm_1',
              stopMotionFrames: const [
                StopMotionClipFrame(
                  path: '/f0.jpg',
                  duration: Duration(milliseconds: 42),
                ),
              ],
              duration: const Duration(milliseconds: 42),
              recordedAt: DateTime(2024),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            ),
          ]);
        },
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoRecorderInitializeRequested(fromEditor: true)),
        verify: (bloc) {
          expect(bloc.state.recorderMode, VideoRecorderMode.stopMotion);
          // The mode's grid default applies even on this direct switch.
          expect(bloc.state.showGridLines, isTrue);
          // Setting the mode directly must not clear the composition.
          verifyNever(
            () => clipManager.clearAll(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'restores persisted mode when NOT opened from the editor',
        setUp: () {
          when(
            () => prefs.getString(VideoRecorderMode.persistenceKey),
          ).thenReturn(VideoRecorderMode.classic.name);
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
        verify: (_) {
          verify(
            () => clipManager.clearAll(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          ).called(1);
          verify(
            () => videoEditor.resetForRecorderMode(
              keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
            ),
          ).called(1);
        },
      );

      group('stabilization mode', () {
        setUp(stubRecorderDefaults);
        DivineVideoStabilizationMode? initializedWith() =>
            verify(
                  () => cameraService.initialize(
                    videoQuality: any(named: 'videoQuality'),
                    initialLens: any(named: 'initialLens'),
                    enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
                    preferUnprocessedAudio: any(
                      named: 'preferUnprocessedAudio',
                    ),
                    videoStabilizationMode: captureAny(
                      named: 'videoStabilizationMode',
                    ),
                    mirrorFrontCameraOutput: any(
                      named: 'mirrorFrontCameraOutput',
                    ),
                  ),
                ).captured.single
                as DivineVideoStabilizationMode?;

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'opens the camera with the persisted mode',
          setUp: () {
            when(
              () => prefs.getString('camera_last_used_stabilization'),
            ).thenReturn(
              DivineVideoStabilizationMode.cinematic.toNativeString(),
            );
          },
          build: buildBloc,
          act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
          verify: (_) {
            expect(initializedWith(), DivineVideoStabilizationMode.cinematic);
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'opens the camera with standard stabilization when none is '
          'persisted',
          // prefs.getString returns null by default (see outer setUp).
          build: buildBloc,
          act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
          verify: (_) {
            expect(initializedWith(), DivineVideoStabilizationMode.standard);
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'does not reconfigure stabilization after the camera opened',
          // A post-init set rebinds the whole camera on Android — the mode
          // must ride the initialize call instead.
          setUp: () {
            when(
              () => prefs.getString('camera_last_used_stabilization'),
            ).thenReturn(
              DivineVideoStabilizationMode.cinematic.toNativeString(),
            );
          },
          build: buildBloc,
          act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
          verify: (_) {
            verifyNever(() => cameraService.setVideoStabilizationMode(any()));
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'opens classic with stabilization off, keeping the saved choice',
          setUp: () {
            when(
              () => prefs.getString('camera_last_used_stabilization'),
            ).thenReturn(
              DivineVideoStabilizationMode.cinematic.toNativeString(),
            );
            when(
              () => prefs.getString(VideoRecorderMode.persistenceKey),
            ).thenReturn(VideoRecorderMode.classic.name);
          },
          build: buildBloc,
          act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
          verify: (_) {
            expect(initializedWith(), DivineVideoStabilizationMode.off);
            verifyNever(
              () => prefs.setString('camera_last_used_stabilization', any()),
            );
          },
        );

        test(
          'applies a mode switched to while the camera was starting',
          () async {
            when(
              () => prefs.getString('camera_last_used_stabilization'),
            ).thenReturn(
              DivineVideoStabilizationMode.cinematic.toNativeString(),
            );
            when(() => cameraService.availableVideoStabilizationModes)
                .thenReturn(
                  const [
                    DivineVideoStabilizationMode.off,
                    DivineVideoStabilizationMode.cinematic,
                  ],
                );
            when(
              () => cameraService.videoStabilizationMode,
            ).thenReturn(DivineVideoStabilizationMode.cinematic);
            when(
              () => cameraService.setVideoStabilizationMode(any()),
            ).thenAnswer((_) async => true);
            var cameraOpen = false;
            when(() => cameraService.isInitialized)
                .thenAnswer((_) => cameraOpen);
            final opening = Completer<void>();
            when(
              () => cameraService.initialize(
                videoQuality: any(named: 'videoQuality'),
                initialLens: any(named: 'initialLens'),
                enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
                preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
                videoStabilizationMode: any(named: 'videoStabilizationMode'),
                mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
              ),
            ).thenAnswer((_) => opening.future.then((_) => cameraOpen = true));
            final bloc = buildBloc();
            addTearDown(bloc.close);

            bloc.add(const VideoRecorderInitializeRequested());
            await pumpEventQueue();
            bloc.add(
              const VideoRecorderRecorderModeSet(VideoRecorderMode.classic),
            );
            await pumpEventQueue();
            opening.complete();
            await pumpEventQueue();

            expect(initializedWith(), DivineVideoStabilizationMode.cinematic);
            verify(
              () => cameraService.setVideoStabilizationMode(
                DivineVideoStabilizationMode.off,
              ),
            ).called(1);
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'reports the mode the camera opened with',
          setUp: () {
            when(
              () => prefs.getString('camera_last_used_stabilization'),
            ).thenReturn(
              DivineVideoStabilizationMode.cinematic.toNativeString(),
            );
            // The platform fell back to off: the lens can't stabilize.
            when(
              () => cameraService.videoStabilizationMode,
            ).thenReturn(DivineVideoStabilizationMode.off);
          },
          build: buildBloc,
          act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
          verify: (bloc) {
            expect(initializedWith(), DivineVideoStabilizationMode.cinematic);
            expect(
              bloc.state.videoStabilizationMode,
              DivineVideoStabilizationMode.off,
            );
          },
        );
      });

      group('recorderMode', () {
        setUp(stubRecorderDefaults);
        // Stateful stand-in for the persisted last-used mode, so a re-init
        // reads back what an earlier init persisted.
        String? persistedMode;

        setUp(() {
          persistedMode = VideoRecorderMode.classic.name;
          when(
            () => prefs.getString(VideoRecorderMode.persistenceKey),
          ).thenAnswer((_) => persistedMode);
          when(
            () => prefs.setString(VideoRecorderMode.persistenceKey, any()),
          ).thenAnswer((invocation) async {
            persistedMode = invocation.positionalArguments[1] as String;
            return true;
          });
        });

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'opens in the requested mode instead of the persisted one',
          build: buildBloc,
          act: (bloc) => bloc.add(
            const VideoRecorderInitializeRequested(
              recorderMode: VideoRecorderMode.capture,
            ),
          ),
          verify: (bloc) {
            expect(bloc.state.recorderMode, VideoRecorderMode.capture);
            // The bloc already starts in capture mode, so there is no mode
            // switch to clear clips for.
            verifyNever(
              () => clipManager.clearAll(
                keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
              ),
            );
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'becomes the last-used mode, so a later plain re-init (returning '
          'from the editor) keeps it instead of restoring the previous '
          "session's mode and clearing the clips recorded since",
          build: buildBloc,
          act: (bloc) async {
            bloc.add(
              const VideoRecorderInitializeRequested(
                recorderMode: VideoRecorderMode.capture,
              ),
            );
            await bloc.stream.firstWhere((state) => state.isCameraInitialized);
            bloc.add(const VideoRecorderInitializeRequested());
          },
          verify: (bloc) {
            expect(persistedMode, VideoRecorderMode.capture.name);
            expect(bloc.state.recorderMode, VideoRecorderMode.capture);
            verifyNever(
              () => clipManager.clearAll(
                keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
              ),
            );
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'switches a bloc sitting in another mode to the requested one',
          build: () => buildBloc()
            ..emit(
              const VideoRecorderBlocState(
                recorderMode: VideoRecorderMode.classic,
              ),
            ),
          act: (bloc) => bloc.add(
            const VideoRecorderInitializeRequested(
              recorderMode: VideoRecorderMode.capture,
            ),
          ),
          verify: (bloc) {
            expect(bloc.state.recorderMode, VideoRecorderMode.capture);
            verify(
              () => clipManager.clearAll(keepAutosavedDraft: true),
            ).called(1);
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'is ignored when opened from the editor',
          build: () => buildBloc()
            ..emit(
              const VideoRecorderBlocState(
                recorderMode: VideoRecorderMode.classic,
              ),
            ),
          act: (bloc) => bloc.add(
            const VideoRecorderInitializeRequested(
              fromEditor: true,
              recorderMode: VideoRecorderMode.capture,
            ),
          ),
          verify: (bloc) {
            expect(bloc.state.recorderMode, VideoRecorderMode.classic);
            expect(persistedMode, VideoRecorderMode.classic.name);
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'reopens the 60s tab from the editor of a 60s recording',
          setUp: () => when(() => clipManager.postsAsSeries).thenReturn(true),
          build: buildBloc,
          act: (bloc) => bloc.add(
            const VideoRecorderInitializeRequested(fromEditor: true),
          ),
          verify: (bloc) {
            expect(bloc.state.recorderMode, VideoRecorderMode.sixtySeconds);
            verifyNever(
              () => clipManager.clearAll(
                keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
              ),
            );
          },
        );
      });

      group('autoStartRecording', () {
        setUp(stubRecorderDefaults);
        setUp(() {
          when(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).thenAnswer((_) async => true);
        });

        test('starts recording once the camera is initialized', () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);

          bloc.add(
            const VideoRecorderInitializeRequested(autoStartRecording: true),
          );
          await bloc.stream.firstWhere(
            (state) => state.isRecording && !state.isStartingRecording,
          );

          verify(
            () => cameraService.startRecording(
              maxDuration: any(named: 'maxDuration'),
            ),
          ).called(1);
        });

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'does not start recording by default',
          build: buildBloc,
          act: (bloc) => bloc.add(const VideoRecorderInitializeRequested()),
          verify: (bloc) {
            expect(bloc.state.isRecording, isFalse);
            verifyNever(
              () => cameraService.startRecording(
                maxDuration: any(named: 'maxDuration'),
              ),
            );
          },
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'does not start recording when the camera failed to initialize',
          setUp: () {
            when(() => cameraService.isInitialized).thenReturn(false);
            when(
              () => cameraService.initializationError,
            ).thenReturn(CameraInitializationError.failed);
          },
          build: buildBloc,
          act: (bloc) => bloc.add(
            const VideoRecorderInitializeRequested(autoStartRecording: true),
          ),
          verify: (bloc) {
            expect(bloc.state.initializationError, isNotNull);
            expect(bloc.state.isRecording, isFalse);
            verifyNever(
              () => cameraService.startRecording(
                maxDuration: any(named: 'maxDuration'),
              ),
            );
          },
        );
      });
    });

    group('close()', () {
      setUp(stubRecorderDefaults);
      test('disposes camera service exactly once', () async {
        final bloc = buildBloc();
        await bloc.close();
        verify(() => cameraService.dispose()).called(1);
      });

      test(
        'disables wakelock without letting a failure abort cleanup',
        () async {
          final platform = _ThrowingWakelockDisablePlatform();
          wakelockPlusPlatformInstance = platform;
          addTearDown(() {
            wakelockPlusPlatformInstance = _FakeWakelockPlatform();
          });
          final bloc = buildBloc();

          await expectLater(bloc.close(), completes);

          expect(platform.disableCalls, 1);
          verify(() => cameraService.dispose()).called(1);
        },
      );
    });

    group('stop-motion', () {
      setUp(stubRecorderDefaults);
      // Ingest and eager-persist filter unreadable stills via existsSync, so
      // the frame paths used here must be real, non-empty files.
      late Directory frameDir;
      late String framePath;
      late String frameAPath;
      late String frameBPath;
      // Releases a gated capturePhoto() in the tests that force a still to
      // land after a session-claiming event.
      late Completer<void> captureGate;

      DivineVideoClip fakeClip() => DivineVideoClip(
        id: 'clip_sm_1',
        video: EditorVideo.file('/out.mp4'),
        duration: const Duration(milliseconds: 250),
        recordedAt: DateTime(2024),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );

      void stubClipIngest() {
        when(
          () => clipManager.addStopMotionClip(
            id: any(named: 'id'),
            frames: any(named: 'frames'),
            originalAspectRatio: any(named: 'originalAspectRatio'),
            targetAspectRatio: any(named: 'targetAspectRatio'),
            duration: any(named: 'duration'),
            thumbnailPath: any(named: 'thumbnailPath'),
            lensMetadata: any(named: 'lensMetadata'),
          ),
        ).thenReturn(fakeClip());
        when(() => clipManager.clips).thenReturn([fakeClip()]);
        when(
          () => clipManager.saveClipToLibrary(any()),
        ).thenAnswer((_) async => true);
      }

      setUp(() {
        frameDir = Directory.systemTemp.createTempSync('sm_frames');
        framePath = '${frameDir.path}/frame.jpg';
        frameAPath = '${frameDir.path}/a.jpg';
        frameBPath = '${frameDir.path}/b.jpg';
        for (final path in [framePath, frameAPath, frameBPath]) {
          File(path).writeAsBytesSync(const [0]);
        }

        when(
          () => cameraService.capturePhoto(),
        ).thenAnswer((_) async => PhotoCaptureResult(filePath: framePath));
        // Capture and undo eagerly mirror the session into the library.
        when(
          () => clipManager.saveStopMotionSessionToLibrary(
            id: any(named: 'id'),
            frames: any(named: 'frames'),
            originalAspectRatio: any(named: 'originalAspectRatio'),
            targetAspectRatio: any(named: 'targetAspectRatio'),
            duration: any(named: 'duration'),
            thumbnailPath: any(named: 'thumbnailPath'),
            lensMetadata: any(named: 'lensMetadata'),
          ),
        ).thenAnswer((_) async => true);
        when(
          () => clipManager.removeStopMotionSessionFromLibrary(any()),
        ).thenAnswer((_) async {});
      });

      tearDown(() {
        if (frameDir.existsSync()) frameDir.deleteSync(recursive: true);
      });

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a camera re-sync keeps the captured frames (session not split)',
        setUp: () {
          when(
            () => cameraService.switchCamera(),
          ).thenAnswer((_) async => true);
        },
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath, frameBPath],
        ),
        act: (bloc) => bloc.add(const VideoRecorderCameraSwitched()),
        verify: (bloc) =>
            expect(bloc.state.stopMotionFrames, [frameAPath, frameBPath]),
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a still closes the camera settings page',
        build: buildBloc,
        seed: () => const VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          isCameraSettingsOpen: true,
        ),
        act: (bloc) async {
          bloc.add(const VideoRecorderStopMotionFrameCaptured());
          await pumpEventQueue();
        },
        verify: (bloc) {
          verify(() => cameraService.capturePhoto()).called(1);
          expect(bloc.state.isCameraSettingsOpen, isFalse);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a captured frame is appended without rendering a clip',
        build: buildBloc,
        seed: () => const VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
        ),
        act: (bloc) async {
          bloc.add(const VideoRecorderStopMotionFrameCaptured());
          await pumpEventQueue();
        },
        verify: (bloc) {
          verify(() => cameraService.capturePhoto()).called(1);
          expect(bloc.state.stopMotionFrames, [framePath]);
          verifyNever(
            () => clipManager.addClip(
              video: any(named: 'video'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              limitClipDuration: any(named: 'limitClipDuration'),
              captureChromaKey: any(named: 'captureChromaKey'),
              duration: any(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          );
        },
      );

      group('proof of the stills', () {
        late List<String> proven;

        setUp(() => proven = []);

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'proves each still as a photo the camera took',
          build: () => buildBloc(
            recordPhotoProof: (path) async {
              proven.add(path);
            },
          ),
          seed: () => const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.stopMotion,
          ),
          act: (bloc) async {
            bloc.add(const VideoRecorderStopMotionFrameCaptured());
            await pumpEventQueue();
          },
          verify: (_) => expect(proven, [framePath]),
        );

        blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
          'proves no still that lands after the session was assembled',
          setUp: () {
            stubClipIngest();
            captureGate = Completer<void>();
            when(() => cameraService.capturePhoto()).thenAnswer((_) async {
              await captureGate.future;
              return PhotoCaptureResult(filePath: framePath);
            });
          },
          build: () => buildBloc(
            recordPhotoProof: (path) async {
              proven.add(path);
            },
          ),
          seed: () => VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.stopMotion,
            stopMotionFrames: [frameAPath],
          ),
          act: (bloc) async {
            bloc.add(const VideoRecorderStopMotionFrameCaptured());
            await pumpEventQueue();
            bloc.add(const VideoRecorderStopMotionAssembleRequested());
            await pumpEventQueue();
            captureGate.complete();
            await pumpEventQueue();
          },
          // The still is deleted, so nothing may ever sign it.
          verify: (_) => expect(proven, isEmpty),
        );
      });

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a frame captured while ready (assemble done, navigation pending) '
        'skips the wasted native capture',
        build: buildBloc,
        seed: () => const VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionStatus: StopMotionStatus.ready,
        ),
        act: (bloc) async {
          bloc.add(const VideoRecorderStopMotionFrameCaptured());
          await pumpEventQueue();
        },
        verify: (bloc) {
          // The after-await guard deletes such a still anyway; the top guard
          // short-circuits the native capture in the ~1-frame ready window.
          verifyNever(() => cameraService.capturePhoto());
          expect(bloc.state.stopMotionStatus, StopMotionStatus.ready);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'clears a leftover ready on re-init so the shutter works after '
        'backing out of the editor',
        setUp: () {
          when(
            () => cameraService.initialize(
              videoQuality: any(named: 'videoQuality'),
              initialLens: any(named: 'initialLens'),
              enableAutoLensSwitch: any(named: 'enableAutoLensSwitch'),
              preferUnprocessedAudio: any(named: 'preferUnprocessedAudio'),
              videoStabilizationMode: any(named: 'videoStabilizationMode'),
              mirrorFrontCameraOutput: any(named: 'mirrorFrontCameraOutput'),
            ),
          ).thenAnswer((_) async {});
          when(
            () => cameraService.setRemoteRecordControlEnabled(
              enabled: any(named: 'enabled'),
            ),
          ).thenAnswer((_) async => true);
          // Same mode persisted, so init's mode branch is skipped and nothing
          // else would move a leftover `ready` back to `idle`.
          when(
            () => prefs.getString(VideoRecorderMode.persistenceKey),
          ).thenReturn(VideoRecorderMode.stopMotion.name);
        },
        build: buildBloc,
        seed: () => const VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionStatus: StopMotionStatus.ready,
        ),
        act: (bloc) async {
          await _atRecorderState(
            bloc,
            (state) => state.isCameraInitialized,
            () => bloc.add(const VideoRecorderInitializeRequested()),
          );
          await _atRecorderState(
            bloc,
            (state) => state.stopMotionFrames.isNotEmpty,
            () => bloc.add(const VideoRecorderStopMotionFrameCaptured()),
          );
        },
        verify: (bloc) {
          // Without the reset the top guard would swallow this tap (leftover
          // `ready`): no capture, empty frames. With it, a fresh session
          // starts.
          verify(() => cameraService.capturePhoto()).called(1);
          expect(bloc.state.stopMotionFrames, [framePath]);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a frame that lands after an assemble started is dropped, not '
        're-persisted as a new session',
        setUp: () {
          stubClipIngest();
          // "Next" stays tappable across the slow native capture, so the
          // assemble claims the session while this still is in flight. The
          // gate holds the capture open until the act has run the assemble,
          // so the interleave is forced rather than timed.
          captureGate = Completer<void>();
          when(() => cameraService.capturePhoto()).thenAnswer((_) async {
            await captureGate.future;
            return PhotoCaptureResult(filePath: framePath);
          });
        },
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath],
        ),
        act: (bloc) async {
          bloc.add(const VideoRecorderStopMotionFrameCaptured());
          // Let the handler reach the gated capturePhoto().
          await pumpEventQueue();
          // Tap "Next" while the capture is still in flight.
          bloc.add(const VideoRecorderStopMotionAssembleRequested());
          await pumpEventQueue();
          // Only now does the still land — strictly after the assemble.
          captureGate.complete();
          await pumpEventQueue();
        },
        verify: (bloc) {
          // A late still must not reopen the session the assemble just closed,
          // nor clobber the terminal status back to `idle` — that reopens the
          // mode wheel mid-save and re-writes a phantom one-frame library row.
          expect(bloc.state.stopMotionFrames, isEmpty);
          expect(bloc.state.stopMotionStatus, StopMotionStatus.ready);
          verifyNever(
            () => clipManager.saveStopMotionSessionToLibrary(
              id: any(named: 'id'),
              frames: any(named: 'frames'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              duration: any(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a frame that lands after a mode switch is dropped, not re-persisted '
        'on the new mode',
        setUp: () {
          stubClipIngest();
          // The mode wheel stays live during an idle capture, so a swipe can
          // land the switch while this still is in flight. The gate holds the
          // capture open until the act has run the switch, so the interleave
          // is forced rather than timed.
          captureGate = Completer<void>();
          when(() => cameraService.capturePhoto()).thenAnswer((_) async {
            await captureGate.future;
            return PhotoCaptureResult(filePath: framePath);
          });
        },
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath],
        ),
        act: (bloc) async {
          bloc.add(const VideoRecorderStopMotionFrameCaptured());
          // Let the handler reach the gated capturePhoto().
          await pumpEventQueue();
          // Swipe the wheel off stop-motion while the capture is in flight.
          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.upload),
          );
          await pumpEventQueue();
          // Only now does the still land — strictly after the switch.
          captureGate.complete();
          await pumpEventQueue();
          // The dropped still is deleted in the background with nothing to
          // await, and the real delete can outlast a few event-loop turns on a
          // loaded CI runner, so wait for the file itself.
          await TestHelpers.waitForCondition(
            () => !File(framePath).existsSync(),
            description: 'the dropped still is deleted',
          );
        },
        verify: (bloc) {
          // The switch ended the session and moved the recorder off
          // stop-motion; appending the resumed still would write a phantom
          // one-frame library row on the new mode, so it is dropped with its
          // file.
          expect(bloc.state.recorderMode, VideoRecorderMode.upload);
          expect(bloc.state.stopMotionFrames, isEmpty);
          expect(File(framePath).existsSync(), isFalse);
          verifyNever(
            () => clipManager.saveStopMotionSessionToLibrary(
              id: any(named: 'id'),
              frames: any(named: 'frames'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              duration: any(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'the shutter tick fires before the captured frame lands',
        setUp: () {
          captureGate = Completer<void>();
          when(() => cameraService.capturePhoto()).thenAnswer((_) async {
            await captureGate.future;
            return PhotoCaptureResult(filePath: framePath);
          });
        },
        build: buildBloc,
        seed: () => const VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
        ),
        act: (bloc) async {
          await _atRecorderState(
            bloc,
            (state) => state.stopMotionShutterTick == 1,
            () => bloc.add(const VideoRecorderStopMotionFrameCaptured()),
          );
          expect(bloc.state.stopMotionFrames, isEmpty);
          await _atRecorderState(
            bloc,
            (state) => state.stopMotionFrames.isNotEmpty,
            captureGate.complete,
          );
        },
        expect: () => [
          isA<VideoRecorderBlocState>()
              .having(
                (s) => s.stopMotionShutterTick,
                'stopMotionShutterTick',
                1,
              )
              .having((s) => s.stopMotionFrames, 'stopMotionFrames', isEmpty),
          isA<VideoRecorderBlocState>().having(
            (s) => s.stopMotionFrames,
            'stopMotionFrames',
            hasLength(1),
          ),
        ],
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'a captured frame is persisted to the library immediately',
        build: buildBloc,
        seed: () => const VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
        ),
        act: (bloc) async {
          bloc.add(const VideoRecorderStopMotionFrameCaptured());
          await pumpEventQueue();
        },
        verify: (bloc) {
          final captured = verify(
            () => clipManager.saveStopMotionSessionToLibrary(
              id: captureAny(named: 'id'),
              frames: captureAny(named: 'frames'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              duration: any(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          )..called(1);
          // Session id is derived from the first frame's filename so it stays
          // stable as the session grows.
          expect(captured.captured[0], 'clip_sm_frame');
          final frames = captured.captured[1] as List<StopMotionClipFrame>;
          expect(frames.map((f) => f.path), [framePath]);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'the shutter toggle captures a frame in stop-motion mode',
        build: buildBloc,
        seed: () => const VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
        ),
        act: (bloc) async {
          bloc.add(const VideoRecorderRecordingToggleRequested());
          await pumpEventQueue();
        },
        verify: (bloc) {
          verify(() => cameraService.capturePhoto()).called(1);
          expect(bloc.state.stopMotionFrames, hasLength(1));
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'no frame is appended when the camera returns no photo',
        setUp: () {
          when(
            () => cameraService.capturePhoto(),
          ).thenAnswer((_) async => null);
        },
        build: buildBloc,
        seed: () => const VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
        ),
        act: (bloc) => bloc.add(const VideoRecorderStopMotionFrameCaptured()),
        verify: (bloc) => expect(bloc.state.stopMotionFrames, isEmpty),
      );

      test(
        'waits for unreadable frame deletion before accepting another capture',
        () {
          fakeAsync((async) {
            const unreadablePath = '/unreadable.jpg';
            final unreadableFile = _MockFile();
            final deleteGate = Completer<File>();
            when(unreadableFile.existsSync).thenReturn(true);
            when(unreadableFile.lengthSync).thenReturn(0);
            when(unreadableFile.delete).thenAnswer((_) => deleteGate.future);
            when(() => cameraService.capturePhoto()).thenAnswer(
              (_) async => const PhotoCaptureResult(filePath: unreadablePath),
            );

            IOOverrides.runZoned(() {
              final bloc = buildBloc();
              bloc.emit(
                const VideoRecorderBlocState(
                  recorderMode: VideoRecorderMode.stopMotion,
                ),
              );

              bloc.add(const VideoRecorderStopMotionFrameCaptured());
              async.flushMicrotasks();
              verify(() => cameraService.capturePhoto()).called(1);

              // The droppable handler must still own the invalid capture
              // until its file is deleted, so a second shutter event cannot
              // start another native capture in the cleanup window.
              bloc.add(const VideoRecorderStopMotionFrameCaptured());
              async.flushMicrotasks();
              verifyNever(() => cameraService.capturePhoto());

              deleteGate.complete(unreadableFile);
              async.flushMicrotasks();
              unawaited(bloc.close());
              async.flushMicrotasks();

              verifyNever(
                () => clipManager.saveStopMotionSessionToLibrary(
                  id: any(named: 'id'),
                  frames: any(named: 'frames'),
                  originalAspectRatio: any(named: 'originalAspectRatio'),
                  targetAspectRatio: any(named: 'targetAspectRatio'),
                  duration: any(named: 'duration'),
                  thumbnailPath: any(named: 'thumbnailPath'),
                  lensMetadata: any(named: 'lensMetadata'),
                ),
              );
            }, createFile: (_) => unreadableFile);
          });
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'undo removes the last captured frame and re-syncs the library',
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath, frameBPath],
        ),
        act: (bloc) async {
          bloc.add(const VideoRecorderStopMotionFrameUndone());
          await pumpEventQueue();
        },
        verify: (bloc) {
          expect(bloc.state.stopMotionFrames, [frameAPath]);
          final captured = verify(
            () => clipManager.saveStopMotionSessionToLibrary(
              id: captureAny(named: 'id'),
              frames: captureAny(named: 'frames'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              duration: any(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          )..called(1);
          // Same session id — the first frame is unchanged.
          expect(captured.captured[0], 'clip_sm_a');
          final frames = captured.captured[1] as List<StopMotionClipFrame>;
          expect(frames.map((f) => f.path), [frameAPath]);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'undoing the final frame drops the session library row',
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath],
        ),
        act: (bloc) async {
          bloc.add(const VideoRecorderStopMotionFrameUndone());
          await pumpEventQueue();
        },
        verify: (bloc) {
          expect(bloc.state.stopMotionFrames, isEmpty);
          verify(
            () => clipManager.removeStopMotionSessionFromLibrary('clip_sm_a'),
          ).called(1);
          verifyNever(
            () => clipManager.saveStopMotionSessionToLibrary(
              id: any(named: 'id'),
              frames: any(named: 'frames'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              duration: any(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          );
        },
      );

      test('undo removal waits for the in-flight eager save', () async {
        when(
          () => cameraService.setVideoStabilizationMode(any()),
        ).thenAnswer((_) async => true);
        final calls = <String>[];
        final saving = Completer<void>();
        final releaseSave = Completer<void>();
        final removed = Completer<void>();
        when(
          () => clipManager.saveStopMotionSessionToLibrary(
            id: any(named: 'id'),
            frames: any(named: 'frames'),
            originalAspectRatio: any(named: 'originalAspectRatio'),
            targetAspectRatio: any(named: 'targetAspectRatio'),
            duration: any(named: 'duration'),
            thumbnailPath: any(named: 'thumbnailPath'),
            lensMetadata: any(named: 'lensMetadata'),
          ),
        ).thenAnswer((_) async {
          calls.add('save-start');
          saving.complete();
          await releaseSave.future;
          calls.add('save-end');
          return true;
        });
        when(
          () => clipManager.removeStopMotionSessionFromLibrary(any()),
        ).thenAnswer((_) async {
          calls.add('remove');
          removed.complete();
        });

        final bloc = buildBloc();
        final stopMotionMode = bloc.stream.firstWhere(
          (state) => state.recorderMode == VideoRecorderMode.stopMotion,
        );
        bloc.add(
          const VideoRecorderRecorderModeSet(VideoRecorderMode.stopMotion),
        );
        await stopMotionMode;

        final captured = bloc.stream.firstWhere(
          (state) => state.stopMotionFrames.isNotEmpty,
        );
        bloc.add(const VideoRecorderStopMotionFrameCaptured());
        await captured;
        await saving.future;
        expect(calls, ['save-start']);

        await _atRecorderState(
          bloc,
          (state) => state.stopMotionFrames.isEmpty,
          () => bloc.add(const VideoRecorderStopMotionFrameUndone()),
        );

        expect(calls, ['save-start']);

        releaseSave.complete();
        await removed.future;
        await bloc.close();

        expect(calls, ['save-start', 'save-end', 'remove']);
      });

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'switching modes keeps the unfinished session in the library',
        setUp: () {
          when(
            () => cameraService.setVideoStabilizationMode(any()),
          ).thenAnswer((_) async => true);
        },
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath, frameBPath],
        ),
        act: (bloc) async {
          await _atRecorderState(
            bloc,
            (state) => state.recorderMode == VideoRecorderMode.capture,
            () => bloc.add(
              const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
            ),
          );
          // Lets any cleanup the switch started detached run to completion.
          await pumpEventQueue();
        },
        verify: (bloc) {
          // The recorder starts over...
          expect(bloc.state.stopMotionFrames, isEmpty);
          // ...but the stills and the row saved while shooting stay, so the
          // session can be picked up from the library.
          expect(File(frameAPath).existsSync(), isTrue);
          expect(File(frameBPath).existsSync(), isTrue);
          verifyNever(
            () => clipManager.removeStopMotionSessionFromLibrary(any()),
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'ingest saves the captured frames as a clip and signals ready',
        setUp: stubClipIngest,
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath, frameBPath],
        ),
        act: (bloc) =>
            bloc.add(const VideoRecorderStopMotionAssembleRequested()),
        verify: (bloc) {
          final captured = verify(
            () => clipManager.addStopMotionClip(
              id: captureAny(named: 'id'),
              frames: captureAny(named: 'frames'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              duration: any(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          )..called(1);
          // Captured values follow the method's parameter declaration order:
          // frames is declared before id.
          final frames = captured.captured[0] as List<StopMotionClipFrame>;
          expect(frames.map((f) => f.path), [frameAPath, frameBPath]);
          // Assemble reuses the capture session's library id so the row
          // written during capture is updated, not duplicated.
          expect(captured.captured[1], 'clip_sm_a');
          verify(() => clipManager.saveClipToLibrary(any())).called(1);
          expect(bloc.state.stopMotionStatus, StopMotionStatus.ready);
          expect(bloc.state.stopMotionFrames, isEmpty);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'ingest stretches a session too short to fill the minimum duration',
        setUp: stubClipIngest,
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath],
        ),
        act: (bloc) =>
            bloc.add(const VideoRecorderStopMotionAssembleRequested()),
        verify: (bloc) {
          final captured = verify(
            () => clipManager.addStopMotionClip(
              id: any(named: 'id'),
              frames: captureAny(named: 'frames'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              duration: captureAny(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          )..called(1);
          // Captured values follow the method's parameter declaration order:
          // frames is declared before duration.
          final frames = captured.captured[0] as List<StopMotionClipFrame>;
          expect(
            frames.single.duration,
            StopMotionFrameOps.minimumInitialDuration,
          );
          expect(
            captured.captured[1],
            StopMotionFrameOps.minimumInitialDuration,
          );
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'appends to the composition the recorder was asked to continue',
        setUp: () {
          stubClipIngest();
          when(() => clipManager.clips).thenReturn([
            DivineVideoClip(
              id: 'clip_sm_old',
              duration: StopMotionFrameOps.framesPerImageToDuration(3),
              recordedAt: DateTime(2024),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
              stopMotionFrames: [
                StopMotionClipFrame(
                  path: framePath,
                  duration: StopMotionFrameOps.framesPerImageToDuration(3),
                ),
              ],
            ),
          ]);
        },
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath, frameBPath],
        ),
        act: (bloc) => bloc.add(
          const VideoRecorderStopMotionAssembleRequested(
            appendToComposition: true,
          ),
        ),
        verify: (bloc) {
          final replaced =
              verify(
                    () => clipManager.replaceClips(captureAny()),
                  ).captured.single
                  as List<DivineVideoClip>;
          expect(
            replaced.single.stopMotionFrames!.map((f) => f.path),
            [framePath, frameAPath, frameBPath],
          );
          verifyNever(
            () => clipManager.addStopMotionClip(
              id: any(named: 'id'),
              frames: any(named: 'frames'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              duration: any(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          );
          expect(bloc.state.stopMotionStatus, StopMotionStatus.ready);
          expect(bloc.state.stopMotionFrames, isEmpty);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'emits failure when ingest throws',
        setUp: () {
          when(
            () => clipManager.addStopMotionClip(
              id: any(named: 'id'),
              frames: any(named: 'frames'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              duration: any(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          ).thenThrow(Exception('ingest failed'));
        },
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath],
        ),
        act: (bloc) =>
            bloc.add(const VideoRecorderStopMotionAssembleRequested()),
        errors: () => [isA<Exception>()],
        verify: (bloc) {
          expect(bloc.state.stopMotionStatus, StopMotionStatus.failure);
          verifyNever(() => clipManager.saveClipToLibrary(any()));
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'retrying a failing assemble re-emits failure',
        setUp: () {
          when(
            () => clipManager.addStopMotionClip(
              id: any(named: 'id'),
              frames: any(named: 'frames'),
              originalAspectRatio: any(named: 'originalAspectRatio'),
              targetAspectRatio: any(named: 'targetAspectRatio'),
              duration: any(named: 'duration'),
              thumbnailPath: any(named: 'thumbnailPath'),
              lensMetadata: any(named: 'lensMetadata'),
            ),
          ).thenThrow(Exception('ingest failed'));
        },
        build: buildBloc,
        seed: () => VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.stopMotion,
          stopMotionFrames: [frameAPath],
        ),
        act: (bloc) async {
          bloc.add(const VideoRecorderStopMotionAssembleRequested());
          await pumpEventQueue();
          bloc.add(const VideoRecorderStopMotionAssembleRequested());
        },
        errors: () => [isA<Exception>(), isA<Exception>()],
        // The snackbar fires on the status *transition*, and `emit` drops a
        // state equal to the current one — so the transient `assembling` in
        // between is what lets a second identical failure reach the UI.
        expect: () => [
          isA<VideoRecorderBlocState>().having(
            (s) => s.stopMotionStatus,
            'status',
            StopMotionStatus.assembling,
          ),
          isA<VideoRecorderBlocState>().having(
            (s) => s.stopMotionStatus,
            'status',
            StopMotionStatus.failure,
          ),
          isA<VideoRecorderBlocState>().having(
            (s) => s.stopMotionStatus,
            'status',
            StopMotionStatus.assembling,
          ),
          isA<VideoRecorderBlocState>().having(
            (s) => s.stopMotionStatus,
            'status',
            StopMotionStatus.failure,
          ),
        ],
      );
    });
  });
}
