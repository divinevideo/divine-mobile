// ABOUTME: Tests for composite export progress in VideoEditorRenderService
// ABOUTME: Verifies render/proof sequencing and ProofMode budget allocation

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/video_generation_trace.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/video_editor/stop_motion_render_service.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_editor/video_render_watchdog.dart';
import 'package:openvine/utils/effect_catalog.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CompleteParameters,
        ExportedLayer,
        WidgetLayer,
        WidgetLayerExportConfigs;
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../helpers/fake_effect_catalog.dart';
import '../../mocks/mock_path_provider_platform.dart';

class _ProgressProVideoEditor extends ProVideoEditor {
  final _progressController = StreamController<ProgressModel>.broadcast();
  final renderStarts = StreamController<VideoRenderData>.broadcast();
  final _pendingRenders = <_PendingRender>[];
  final cancelCalls = <String>[];

  @override
  void initializeStream() {}

  void emitProgress(String taskId, double progress) {
    _progressController.add(ProgressModel(id: taskId, progress: progress));
  }

  @override
  Stream<ProgressModel> progressStreamById(String taskId) {
    return _progressController.stream.where(
      (progress) => progress.id == taskId,
    );
  }

  @override
  Future<String> renderVideoToFile(
    String filePath,
    VideoRenderData value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    final pending = _PendingRender(filePath: filePath, task: value);
    _pendingRenders.add(pending);
    renderStarts.add(value);
    await pending.completer.future;
    return filePath;
  }

  @override
  Future<void> cancel(String taskId) async {
    cancelCalls.add(taskId);
    final matchingRender = _pendingRenders.where(
      (pending) => pending.task.id == taskId && !pending.completer.isCompleted,
    );
    if (matchingRender.isNotEmpty) {
      matchingRender.first.completer.completeError(
        const RenderCanceledException(),
      );
    }
  }

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async {
    return VideoMetadata(
      duration: const Duration(seconds: 6),
      extension: 'mp4',
      fileSize: 1024,
      resolution: const Size(1080, 1920),
      rotation: 0,
      bitrate: 1_000_000,
    );
  }

  Future<void> dispose() async {
    await _progressController.close();
    await renderStarts.close();
  }

  void completeLatestRender() {
    if (_pendingRenders.isNotEmpty &&
        !_pendingRenders.last.completer.isCompleted) {
      _pendingRenders.last.completer.complete();
    }
  }
}

/// Blocks [sunset] as soon as `prepareLooksForRender` downloads its table,
/// simulating a late catalog landing between prepare and encode.
class _LateBlockingCatalog extends FakeEffectCatalog {
  _LateBlockingCatalog({
    required super.stored,
    required super.tables,
    required this.lateCatalog,
  });

  final EffectCatalog lateCatalog;

  @override
  Future<String> keepTable(String tableHash) async {
    final path = await super.keepTable(tableHash);
    stored = lateCatalog;
    return path;
  }
}

class _PendingRender {
  _PendingRender({required this.filePath, required this.task});

  final String filePath;
  final VideoRenderData task;
  final completer = Completer<void>();
}

/// Renders synchronously to a real on-disk file (or throws), so
/// [VideoEditorRenderService.limitClipDuration] can be exercised against the
/// actual file-replacement logic without a native renderer.
class _ImmediateRenderProVideoEditor extends ProVideoEditor {
  _ImmediateRenderProVideoEditor({this.throwOnRender = false});

  final bool throwOnRender;
  final cancelCalls = <String>[];

  @override
  void initializeStream() {}

  @override
  Future<String> renderVideoToFile(
    String filePath,
    VideoRenderData value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    if (throwOnRender) {
      throw Exception('native render failed');
    }
    File(filePath).writeAsStringSync('trimmed');
    return filePath;
  }

  @override
  Future<void> cancel(String taskId) async {
    cancelCalls.add(taskId);
  }
}

/// Starts renders that never settle, not even once cancelled — the setup-stage
/// stall in hm21/pro_video_editor#201.
class _StalledRenderProVideoEditor extends ProVideoEditor {
  final startedTaskIds = <String>[];
  final cancelCalls = <String>[];

  @override
  void initializeStream() {}

  @override
  Future<String> renderVideoToFile(
    String filePath,
    VideoRenderData value, {
    NativeLogLevel? nativeLogLevel,
  }) {
    startedTaskIds.add(value.id);
    return Completer<String>().future;
  }

  @override
  Future<void> cancel(String taskId) async {
    cancelCalls.add(taskId);
  }
}

/// Records every non-fatal so a test can assert what reached Crashlytics.
class _RecordingCrashReporter implements CrashReporter {
  final reports = <({Object error, String? reason})>[];

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  void log(String message) {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    reports.add((error: error, reason: reason));
  }
}

/// Records which steps a render timed, in order, and the output it reported.
class _RecordingGenerationRecorder implements VideoGenerationRecorder {
  final phases = <VideoGenerationPhase>[];
  final outputs = <({Duration duration, int width, int height, int? bytes})>[];

  @override
  Future<T> time<T>(VideoGenerationPhase phase, Future<T> Function() body) {
    phases.add(phase);
    return body();
  }

  @override
  void recordOutput({
    required Duration duration,
    required int width,
    required int height,
    int? bytes,
  }) => outputs.add(
    (duration: duration, width: width, height: height, bytes: bytes),
  );
}

Future<void> _flushStreamEvents() => pumpEventQueue();

DivineVideoClip _createClip(int index) {
  return DivineVideoClip(
    id: 'clip-$index',
    video: EditorVideo.file('${Directory.systemTemp.path}/clip-$index.mp4'),
    duration: const Duration(seconds: 2),
    recordedAt: DateTime(2026, 6, 5, 12, index),
    targetAspectRatio: model.AspectRatio.vertical,
    originalAspectRatio: 9 / 16,
    thumbnailPath: '${Directory.systemTemp.path}/clip-$index-thumb.jpg',
  );
}

void main() {
  group('VideoEditorRenderService proof progress allocation', () {
    test('reserves a minimum of 5 percent for proof finalization', () {
      expect(
        VideoEditorRenderService.proofModeProgressBudgetForClipCount(1),
        closeTo(0.05, 1e-9),
      );
      expect(
        VideoEditorRenderService.proofModeProgressBudgetForClipCount(3),
        closeTo(0.05, 1e-9),
      );
    });

    test('scales proof budget with clip count until the 10 percent cap', () {
      expect(
        VideoEditorRenderService.proofModeProgressBudgetForClipCount(5),
        closeTo(0.05, 1e-9),
      );
      expect(
        VideoEditorRenderService.proofModeProgressBudgetForClipCount(7),
        closeTo(0.07, 1e-9),
      );
      expect(
        VideoEditorRenderService.proofModeProgressBudgetForClipCount(10),
        closeTo(0.10, 1e-9),
      );
      expect(
        VideoEditorRenderService.proofModeProgressBudgetForClipCount(30),
        closeTo(0.10, 1e-9),
      );
    });
  });

  group('VideoEditorRenderService composite progress sequence', () {
    late ProVideoEditor originalProVideoEditor;
    late _ProgressProVideoEditor proVideoEditor;

    setUp(() {
      originalProVideoEditor = ProVideoEditor.instance;
      proVideoEditor = _ProgressProVideoEditor();
      ProVideoEditor.instance = proVideoEditor;
      // materialize probes the assembled mp4's real duration; the assembled
      // path here is a stub, so force the frame-hold estimate fallback for a
      // deterministic materialized duration.
      StopMotionRenderService.probeDurationOverride = (_) async => null;
      VideoEditorRenderService.resetActiveNativeTaskIdsForTesting();
    });

    tearDown(() async {
      VideoEditorRenderService.renderVideoOverride = null;
      NativeProofModeService.proofFileOverride = null;
      StopMotionRenderService.assembleOverride = null;
      StopMotionRenderService.probeDurationOverride = null;
      VideoEditorRenderService.resetActiveNativeTaskIdsForTesting();
      await proVideoEditor.dispose();
      ProVideoEditor.instance = originalProVideoEditor;
    });

    test('signs the export against the clips it shows', () async {
      List<C2paEditSource>? signedFrom;
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '${Directory.systemTemp.path}/rendered-cut.mp4';
      NativeProofModeService.proofFileOverride =
          (
            videoFile, {
            required enableAdvancedCawgEmbedding,
            creatorBindingAssertion,
            cawgIdentityAssertion,
            verifiedIdentityBundle,
            clips,
            editorStateHistory,
            derivedFrom,
          }) async {
            signedFrom = derivedFrom;
            return const model.NativeProofData(videoHash: 'rendered');
          };

      // The third clip starts at 8 s, after the export stops at 6.3 s.
      await VideoEditorRenderService.renderVideoToClip(
        clips: [
          for (var i = 0; i < 3; i++)
            _createClip(i).copyWith(duration: const Duration(seconds: 4)),
        ],
        editorStateHistory: const {},
        taskId: 'cut-export',
      );

      expect(signedFrom, [
        for (var i = 0; i < 2; i++)
          C2paEditSource(path: '${Directory.systemTemp.path}/clip-$i.mp4'),
      ]);
    });

    test('signs a 60s export against all of its clips', () async {
      List<C2paEditSource>? signedFrom;
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '${Directory.systemTemp.path}/rendered-cut.mp4';
      NativeProofModeService.proofFileOverride =
          (
            videoFile, {
            required enableAdvancedCawgEmbedding,
            creatorBindingAssertion,
            cawgIdentityAssertion,
            verifiedIdentityBundle,
            clips,
            editorStateHistory,
            derivedFrom,
          }) async {
            signedFrom = derivedFrom;
            return const model.NativeProofData(videoHash: 'rendered');
          };

      await VideoEditorRenderService.renderVideoToClip(
        clips: [
          for (var i = 0; i < 3; i++)
            _createClip(i).copyWith(duration: const Duration(seconds: 4)),
        ],
        editorStateHistory: const {},
        taskId: 'series-export',
        maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
      );

      expect(signedFrom, [
        for (var i = 0; i < 3; i++)
          C2paEditSource(path: '${Directory.systemTemp.path}/clip-$i.mp4'),
      ]);
    });

    test(
      'scales render progress, counts proof steps, and stays monotonic',
      () async {
        const taskId = 'composite-sequence-test';
        final progressValues = <double>[];
        final proofCallClipCounts = <int?>[];
        final proofCallSources = <List<C2paEditSource>?>[];
        final editorStateHistory = <String, dynamic>{
          'clips': ['clip-0', 'clip-1', 'clip-2'],
        };

        final progressSubscription =
            VideoEditorRenderService.compositeProgressStreamById(
              () => taskId,
            ).listen((progress) => progressValues.add(progress.progress));
        addTearDown(progressSubscription.cancel);

        VideoEditorRenderService.renderVideoOverride =
            ({
              required clips,
              required usePersistentStorage,
              aspectRatio,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              expect(usePersistentStorage, isTrue);
              expect(taskId, equals('composite-sequence-test'));

              proVideoEditor.emitProgress(taskId!, 0.25);
              await _flushStreamEvents();
              proVideoEditor.emitProgress(taskId, 0.75);
              await _flushStreamEvents();
              proVideoEditor.emitProgress(taskId, 0.40);
              await _flushStreamEvents();

              return '${Directory.systemTemp.path}/rendered-composite.mp4';
            };

        NativeProofModeService.proofFileOverride =
            (
              File videoFile, {
              required bool enableAdvancedCawgEmbedding,
              creatorBindingAssertion,
              cawgIdentityAssertion,
              verifiedIdentityBundle,
              clips,
              editorStateHistory,
              derivedFrom,
            }) async {
              proofCallClipCounts.add(clips?.length);
              proofCallSources.add(derivedFrom);

              if (proofCallClipCounts.length == 1) {
                proVideoEditor.emitProgress(taskId, 0.10);
                await _flushStreamEvents();
              }

              return model.NativeProofData(
                videoHash: 'proof-${proofCallClipCounts.length}',
              );
            };

        final result = await VideoEditorRenderService.renderVideoToClip(
          clips: [_createClip(0), _createClip(1), _createClip(2)],
          editorStateHistory: editorStateHistory,
          taskId: taskId,
        );
        await _flushStreamEvents();

        expect(result.$2, isNotNull);
        // Cover extraction cannot succeed here (the render output is never
        // written), so the clip must fall back to the first source clip's
        // thumbnail rather than being left without a preview.
        expect(
          result.$1.thumbnailPath,
          equals('${Directory.systemTemp.path}/clip-0-thumb.jpg'),
        );
        // Clips without a recording hash are never signed as captures, so
        // the only proof is the output's, signed as an edit of the clips.
        expect(proofCallClipCounts, equals([3]));
        expect(
          proofCallSources.single,
          equals([
            for (var i = 0; i < 3; i++)
              C2paEditSource(path: '${Directory.systemTemp.path}/clip-$i.mp4'),
          ]),
        );

        const renderBudget = 0.95;
        const proofBudget = 0.05;
        final expectedProgressValues = [
          0.0,
          0.25 * renderBudget,
          0.75 * renderBudget,
          renderBudget,
          renderBudget + proofBudget / 2,
          1.0,
        ];

        expect(progressValues, hasLength(expectedProgressValues.length));
        for (var i = 0; i < expectedProgressValues.length; i++) {
          expect(progressValues[i], closeTo(expectedProgressValues[i], 1e-9));
        }
        for (var i = 1; i < progressValues.length; i++) {
          expect(
            progressValues[i],
            greaterThanOrEqualTo(progressValues[i - 1]),
          );
        }
        expect(progressValues.last, equals(1.0));
      },
    );

    test(
      'gives the stop-motion assembly its own progress slice before the '
      'composite render',
      () async {
        const taskId = 'stop-motion-progress-test';
        final progressValues = <double>[];

        final progressSubscription =
            VideoEditorRenderService.compositeProgressStreamById(
              () => taskId,
            ).listen((progress) => progressValues.add(progress.progress));
        addTearDown(progressSubscription.cancel);

        StopMotionRenderService.assembleOverride =
            ({
              required frames,
              required aspectRatio,
              frameRate = StopMotionRenderService.defaultFrameRate,
              String? taskId,
            }) async {
              expect(taskId, equals('stop-motion-progress-test-stop-motion-0'));
              proVideoEditor.emitProgress(taskId!, 0.5);
              await _flushStreamEvents();
              return '${Directory.systemTemp.path}/assembled.mp4';
            };

        VideoEditorRenderService.renderVideoOverride =
            ({
              required clips,
              required usePersistentStorage,
              aspectRatio,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              // The composite render receives the materialized (video-backed)
              // clip, not the frames-only one.
              expect(clips.single.video, isNotNull);
              proVideoEditor.emitProgress(taskId!, 0.5);
              await _flushStreamEvents();
              return '${Directory.systemTemp.path}/rendered-sm.mp4';
            };

        NativeProofModeService.proofFileOverride = (
          File videoFile, {
          required bool enableAdvancedCawgEmbedding,
          creatorBindingAssertion,
          cawgIdentityAssertion,
          verifiedIdentityBundle,
          clips,
          editorStateHistory,
          derivedFrom,
        }) async => const model.NativeProofData(videoHash: 'proof');

        final stopMotionClip = DivineVideoClip(
          id: 'sm-clip',
          stopMotionFrames: const [
            StopMotionClipFrame(
              path: '/frames/f0.jpg',
              duration: Duration(milliseconds: 83),
            ),
          ],
          duration: const Duration(milliseconds: 83),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        );

        await VideoEditorRenderService.renderVideoToClip(
          clips: [stopMotionClip],
          editorStateHistory: const {},
          taskId: taskId,
        );
        await _flushStreamEvents();

        // One clip → 5% proof budget; the remaining 95% splits evenly
        // between the assembly pass and the composite render.
        const proofBudget = 0.05;
        const assemblyBudget = (1 - proofBudget) * 0.5;
        const renderBudget = 1 - proofBudget - assemblyBudget;
        final expectedProgressValues = [
          0.0,
          assemblyBudget * 0.5,
          assemblyBudget,
          assemblyBudget + renderBudget * 0.5,
          1 - proofBudget,
          1 - proofBudget + proofBudget / 2,
          1.0,
        ];

        expect(progressValues, hasLength(expectedProgressValues.length));
        for (var i = 0; i < expectedProgressValues.length; i++) {
          expect(progressValues[i], closeTo(expectedProgressValues[i], 1e-9));
        }
      },
    );

    test(
      'tracks native renders and clears them when teardown cancellation throws',
      () async {
        final renderStarted = proVideoEditor.renderStarts.stream.first;
        final renderFuture = VideoEditorRenderService.renderNativeVideoToFile(
          '${Directory.systemTemp.path}/render-cancelled.mp4',
          VideoRenderData(
            id: 'tracked-render',
            videoSegments: [
              VideoSegment(
                video: EditorVideo.file('${Directory.systemTemp.path}/a.mp4'),
              ),
            ],
          ),
          purpose: .export,
        );

        await renderStarted;
        expect(
          proVideoEditor.cancelCalls,
          isEmpty,
          reason: 'new renders do not cancel native work before registration',
        );
        expect(
          VideoEditorRenderService.activeNativeTaskIdsForTesting,
          contains('tracked-render'),
        );

        final renderCancellation = expectLater(
          renderFuture,
          throwsA(isA<RenderCanceledException>()),
        );
        await VideoEditorRenderService.cancelActiveNativeTasks();

        expect(
          proVideoEditor.cancelCalls,
          equals(['tracked-render']),
        );
        await renderCancellation;
        expect(VideoEditorRenderService.activeNativeTaskIdsForTesting, isEmpty);
      },
    );

    test('keeps a reused task id tracked for the latest render', () async {
      final firstRenderStarted = proVideoEditor.renderStarts.stream.first;
      final firstRender = VideoEditorRenderService.renderNativeVideoToFile(
        '${Directory.systemTemp.path}/first.mp4',
        VideoRenderData(
          id: 'reused-render-id',
          videoSegments: [
            VideoSegment(
              video: EditorVideo.file('${Directory.systemTemp.path}/first.mov'),
            ),
          ],
        ),
        purpose: .export,
      );
      await firstRenderStarted;

      final firstCancellation = expectLater(
        firstRender,
        throwsA(isA<RenderCanceledException>()),
      );
      final secondRenderStarted = proVideoEditor.renderStarts.stream.first;
      final secondRender = VideoEditorRenderService.renderNativeVideoToFile(
        '${Directory.systemTemp.path}/second.mp4',
        VideoRenderData(
          id: 'reused-render-id',
          videoSegments: [
            VideoSegment(
              video: EditorVideo.file(
                '${Directory.systemTemp.path}/second.mov',
              ),
            ),
          ],
        ),
        purpose: .export,
      );
      await secondRenderStarted;

      await firstCancellation;
      expect(
        VideoEditorRenderService.activeNativeTaskIdsForTesting,
        equals({'reused-render-id'}),
      );

      final secondCancellation = expectLater(
        secondRender,
        throwsA(isA<RenderCanceledException>()),
      );
      await VideoEditorRenderService.cancelActiveNativeTasks();

      await secondCancellation;
      expect(VideoEditorRenderService.activeNativeTaskIdsForTesting, isEmpty);
    });
  });

  group('VideoEditorRenderService video_generation recorder', () {
    late ProVideoEditor originalProVideoEditor;
    late _ProgressProVideoEditor proVideoEditor;
    late _RecordingGenerationRecorder recorder;

    setUp(() {
      originalProVideoEditor = ProVideoEditor.instance;
      proVideoEditor = _ProgressProVideoEditor();
      ProVideoEditor.instance = proVideoEditor;
      StopMotionRenderService.probeDurationOverride = (_) async => null;
      StopMotionRenderService.assembleOverride = ({
        required frames,
        required aspectRatio,
        frameRate = StopMotionRenderService.defaultFrameRate,
        String? taskId,
      }) async => '${Directory.systemTemp.path}/assembled-$taskId.mp4';
      NativeProofModeService.proofFileOverride = (
        File videoFile, {
        required bool enableAdvancedCawgEmbedding,
        creatorBindingAssertion,
        cawgIdentityAssertion,
        verifiedIdentityBundle,
        clips,
        editorStateHistory,
        derivedFrom,
      }) async => const model.NativeProofData(videoHash: 'proof');
      VideoEditorRenderService.resetActiveNativeTaskIdsForTesting();
      recorder = _RecordingGenerationRecorder();
    });

    tearDown(() async {
      VideoEditorRenderService.renderVideoOverride = null;
      NativeProofModeService.proofFileOverride = null;
      StopMotionRenderService.assembleOverride = null;
      StopMotionRenderService.probeDurationOverride = null;
      VideoEditorRenderService.resetActiveNativeTaskIdsForTesting();
      await proVideoEditor.dispose();
      ProVideoEditor.instance = originalProVideoEditor;
    });

    void renderTo(String? outputPath) {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => outputPath;
    }

    DivineVideoClip stopMotionClip(String id) => DivineVideoClip(
      id: id,
      stopMotionFrames: const [
        StopMotionClipFrame(
          path: '/frames/f0.jpg',
          duration: Duration(milliseconds: 83),
        ),
      ],
      duration: const Duration(milliseconds: 83),
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
    );

    test(
      'times each step of a render in order and records its output',
      () async {
        renderTo('${Directory.systemTemp.path}/recorded-render.mp4');

        await VideoEditorRenderService.renderVideoToClip(
          clips: [_createClip(0), _createClip(1)],
          editorStateHistory: const {},
          taskId: 'recorded-render',
          recorder: recorder,
        );

        expect(recorder.phases, [
          VideoGenerationPhase.render,
          VideoGenerationPhase.metadata,
          VideoGenerationPhase.proof,
          VideoGenerationPhase.cover,
        ]);
        // The metadata the fake editor reports for every output.
        expect(recorder.outputs, [
          (
            duration: const Duration(seconds: 6),
            width: 1080,
            height: 1920,
            // The render override never writes the file.
            bytes: null,
          ),
        ]);
      },
    );

    test('times the assembly of every stop-motion clip', () async {
      renderTo('${Directory.systemTemp.path}/recorded-stop-motion.mp4');

      await VideoEditorRenderService.renderVideoToClip(
        clips: [stopMotionClip('sm-0'), _createClip(1), stopMotionClip('sm-2')],
        editorStateHistory: const {},
        taskId: 'recorded-stop-motion',
        recorder: recorder,
      );

      expect(recorder.phases, [
        VideoGenerationPhase.assembly,
        VideoGenerationPhase.assembly,
        VideoGenerationPhase.render,
        VideoGenerationPhase.metadata,
        VideoGenerationPhase.proof,
        VideoGenerationPhase.cover,
      ]);
    });

    test('stops after the step that failed and records no output', () async {
      renderTo(null);

      await expectLater(
        VideoEditorRenderService.renderVideoToClip(
          clips: [_createClip(0)],
          editorStateHistory: const {},
          taskId: 'recorded-failure',
          recorder: recorder,
        ),
        throwsA(
          isA<VideoRenderFailedException>().having(
            (e) => e.reason,
            'reason',
            VideoRenderFailureReason.nativeRender,
          ),
        ),
      );

      expect(recorder.phases, [VideoGenerationPhase.render]);
      expect(recorder.outputs, isEmpty);
    });
  });

  group('VideoEditorRenderService renderVideoToClip result', () {
    late ProVideoEditor originalProVideoEditor;
    late _ProgressProVideoEditor proVideoEditor;

    setUp(() {
      originalProVideoEditor = ProVideoEditor.instance;
      proVideoEditor = _ProgressProVideoEditor();
      ProVideoEditor.instance = proVideoEditor;
      NativeProofModeService.proofFileOverride = (
        File videoFile, {
        required bool enableAdvancedCawgEmbedding,
        creatorBindingAssertion,
        cawgIdentityAssertion,
        verifiedIdentityBundle,
        clips,
        editorStateHistory,
        derivedFrom,
      }) async => const model.NativeProofData(videoHash: 'proof');
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '${Directory.systemTemp.path}/final-render.mp4';
      VideoEditorRenderService.resetActiveNativeTaskIdsForTesting();
    });

    tearDown(() async {
      VideoEditorRenderService.renderVideoOverride = null;
      NativeProofModeService.proofFileOverride = null;
      VideoEditorRenderService.resetActiveNativeTaskIdsForTesting();
      await proVideoEditor.dispose();
      ProVideoEditor.instance = originalProVideoEditor;
    });

    test(
      'marks the render when a clip has flashing effects baked in',
      () async {
        final (marked, _) = await VideoEditorRenderService.renderVideoToClip(
          clips: [
            _createClip(0),
            _createClip(1).copyWith(hasBakedFlashingEffects: true),
          ],
          editorStateHistory: const {},
          taskId: 'final-render-marked',
        );
        final (unmarked, _) = await VideoEditorRenderService.renderVideoToClip(
          clips: [_createClip(0), _createClip(1)],
          editorStateHistory: const {},
          taskId: 'final-render-unmarked',
        );

        expect(marked.hasBakedFlashingEffects, isTrue);
        expect(unmarked.hasBakedFlashingEffects, isFalse);
      },
    );

    test('names the effects it was made with that are not in the app, without '
        'a withdrawn one', () async {
      const sunset = 'divine.remoteLook.sunset';
      const dune = 'divine.remoteLook.dune';
      final honeycomb = shaderEffect();
      addTearDown(() {
        debugEffectCatalog = null;
        debugShaderCheck = null;
      });
      debugShaderCheck = FakeShaderCheck();
      debugEffectCatalog = FakeEffectCatalog(
        published: EffectCatalog(
          revision: 2,
          looks: [
            catalogLook(state: CatalogEntryState.blocked),
            catalogLook(id: dune, tableHash: 'b' * 64),
          ],
        ),
        tables: {'a' * 64: '/looks/a.png', 'b' * 64: '/looks/b.png'},
        files: {honeycomb.type.remoteShader!.textHash: '/looks/honeycomb'},
      );

      final (rendered, _) = await VideoEditorRenderService.renderVideoToClip(
        clips: [_createClip(0)],
        editorStateHistory: const {},
        parameters: CompleteParameters.fromMap(const {}).copyWith(
          meta: {
            VideoEditorConstants.effectsStateHistoryKey: [
              for (final (id, hash) in [(sunset, 'a' * 64), (dune, 'b' * 64)])
                EditorVideoEffect.of(
                  id: id,
                  type: EditorEffectType.custom(id),
                  intensity: 1,
                  remoteLook: RemoteLook(version: 1, tableHash: hash),
                ).toMap(),
              honeycomb.toMap(),
            ],
          },
        ),
        taskId: 'final-render-looks',
      );

      expect(rendered.bakedRemoteEffects, {dune, honeycombId});
    });

    test('keeps the prepare decision through encode when a catalog blocks an '
        'effect after prepareLooksForRender', () async {
      const sunset = 'divine.remoteLook.sunset';
      final tableHash = 'a' * 64;
      final catalog = _LateBlockingCatalog(
        stored: EffectCatalog(revision: 1, looks: [catalogLook()]),
        tables: {tableHash: '/looks/a.png'},
        lateCatalog: EffectCatalog(
          revision: 2,
          looks: [catalogLook(state: CatalogEntryState.blocked)],
        ),
      );
      addTearDown(() {
        debugEffectCatalog = null;
        debugShaderCheck = null;
      });
      debugShaderCheck = FakeShaderCheck();
      debugEffectCatalog = catalog;
      VideoEditorRenderService.renderVideoOverride = null;

      final originalPathProvider = PathProviderPlatform.instance;
      final tempDir = Directory.systemTemp.createTempSync('late_block_render_');
      addTearDown(() {
        PathProviderPlatform.instance = originalPathProvider;
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setTemporaryPath(tempDir.path)
        ..setApplicationDocumentsPath(tempDir.path);

      VideoRenderData? nativeTask;
      final sub = proVideoEditor.renderStarts.stream.listen((task) {
        nativeTask = task;
        proVideoEditor.completeLatestRender();
      });
      addTearDown(sub.cancel);

      final (rendered, _) = await VideoEditorRenderService.renderVideoToClip(
        clips: [_createClip(0)],
        editorStateHistory: const {},
        parameters: CompleteParameters.fromMap(const {}).copyWith(
          meta: {
            VideoEditorConstants.effectsStateHistoryKey: [
              EditorVideoEffect.of(
                id: sunset,
                type: const EditorEffectType.custom(sunset),
                intensity: 1,
                remoteLook: RemoteLook(version: 1, tableHash: tableHash),
              ).toMap(),
            ],
          },
        ),
        taskId: 'final-render-late-block',
      );

      expect(catalog.newestCatalog?.blockedLooks, {sunset});
      expect(rendered.bakedRemoteEffects, {sunset});
      expect(
        nativeTask?.customEffects.map((e) => e.params[lookTablePathParam]),
        contains('/looks/a.png'),
      );
    });

    test(
      'marks the render when it shows a flash transition',
      () async {
        DivineVideoClip into(ClipTransitionType type) =>
            _createClip(0).copyWith(
              transition: ClipTransition(
                type: type,
                duration: const Duration(milliseconds: 300),
              ),
            );
        final (flashed, _) = await VideoEditorRenderService.renderVideoToClip(
          clips: [into(ClipTransitionType.flash), _createClip(1)],
          editorStateHistory: const {},
          taskId: 'final-render-flash-transition',
        );
        final (dissolved, _) = await VideoEditorRenderService.renderVideoToClip(
          clips: [into(ClipTransitionType.dissolve), _createClip(1)],
          editorStateHistory: const {},
          taskId: 'final-render-dissolve-transition',
        );

        expect(flashed.hasBakedFlashingEffects, isTrue);
        expect(dissolved.hasBakedFlashingEffects, isFalse);
      },
    );
  });

  group('final render detached video warnings', () {
    late ProVideoEditor original;
    late _ProgressProVideoEditor editor;
    setUp(() {
      original = ProVideoEditor.instance;
      editor = _ProgressProVideoEditor();
      ProVideoEditor.instance = editor;
      NativeProofModeService.proofFileOverride = (
        videoFile, {
        required enableAdvancedCawgEmbedding,
        creatorBindingAssertion,
        cawgIdentityAssertion,
        verifiedIdentityBundle,
        clips,
        editorStateHistory,
        derivedFrom,
      }) async => const model.NativeProofData(videoHash: 'proof');
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '${Directory.systemTemp.path}/detached-render.mp4';
    });
    tearDown(() async {
      VideoEditorRenderService.renderVideoOverride = null;
      NativeProofModeService.proofFileOverride = null;
      await editor.dispose();
      ProVideoEditor.instance = original;
    });
    for (final marked in [true, false]) {
      test(
        'propagates detached video mark $marked to the final output',
        () async {
          final meta = DetachedClipLayerData(
            clip: _createClip(1).copyWith(hasBakedFlashingEffects: marked),
            layerId: 'detached-1',
          ).toMeta();
          final parameters = CompleteParameters.fromMap(const {}).copyWith(
            bodySize: const Size(100, 200),
            capturedLayers: [
              ExportedLayer(
                layer: WidgetLayer(
                  widget: const SizedBox.shrink(),
                  meta: meta,
                  exportConfigs: WidgetLayerExportConfigs(
                    id: 'detached-1',
                    meta: meta,
                  ),
                ),
                bytes: Uint8List(0),
                logicalSize: const Size(10, 10),
              ),
            ],
          );
          final (result, _) = await VideoEditorRenderService.renderVideoToClip(
            clips: [_createClip(0)],
            editorStateHistory: const {},
            parameters: parameters,
            taskId: 'detached-final-$marked',
          );
          expect(result.hasBakedFlashingEffects, marked);
        },
      );
    }
  });

  group('VideoEditorRenderService limitClipDuration', () {
    late ProVideoEditor originalProVideoEditor;
    late PathProviderPlatform originalPathProvider;
    late CrashReporter originalCrashReporter;
    late _RecordingCrashReporter crashReporter;
    late Directory tempDir;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      originalProVideoEditor = ProVideoEditor.instance;
      VideoEditorRenderService.resetActiveNativeTaskIdsForTesting();
      originalCrashReporter = VideoRenderWatchdog.crashReporter;
      crashReporter = _RecordingCrashReporter();
      VideoRenderWatchdog.crashReporter = crashReporter;

      tempDir = Directory.systemTemp.createTempSync('limit_clip_duration_test');
      originalPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setTemporaryPath(tempDir.path);
    });

    tearDown(() {
      VideoEditorRenderService.resetActiveNativeTaskIdsForTesting();
      ProVideoEditor.instance = originalProVideoEditor;
      VideoRenderWatchdog.crashReporter = originalCrashReporter;
      PathProviderPlatform.instance = originalPathProvider;
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    DivineVideoClip clipForPath(String inputPath) {
      return DivineVideoClip(
        id: 'limit-clip',
        video: EditorVideo.file(inputPath),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime(2026, 6, 5, 12),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );
    }

    test(
      'moves the trimmed output into place when the source file is gone',
      () async {
        ProVideoEditor.instance = _ImmediateRenderProVideoEditor();
        // Simulate the concurrent-cleanup race: the source vanished before the
        // trim output is moved into place. The file is intentionally not
        // created.
        final inputPath = '${tempDir.path}/VID_missing.mp4';

        bool? completed;
        await VideoEditorRenderService.limitClipDuration(
          clip: clipForPath(inputPath),
          duration: const Duration(seconds: 6),
          onComplete: (value) => completed = value,
        );

        expect(completed, isTrue);
        expect(
          File(inputPath).existsSync(),
          isTrue,
          reason: 'trimmed output should be renamed into the source path',
        );
        expect(File(inputPath).readAsStringSync(), equals('trimmed'));
      },
    );

    test('replaces an existing source file with the trimmed output', () async {
      ProVideoEditor.instance = _ImmediateRenderProVideoEditor();
      final inputPath = '${tempDir.path}/VID_present.mp4';
      File(inputPath).writeAsStringSync('original');

      bool? completed;
      await VideoEditorRenderService.limitClipDuration(
        clip: clipForPath(inputPath),
        duration: const Duration(seconds: 6),
        onComplete: (value) => completed = value,
      );

      expect(completed, isTrue);
      expect(File(inputPath).readAsStringSync(), equals('trimmed'));
    });

    test('reports failure when the render genuinely fails', () async {
      ProVideoEditor.instance = _ImmediateRenderProVideoEditor(
        throwOnRender: true,
      );
      final inputPath = '${tempDir.path}/VID_render_fail.mp4';
      File(inputPath).writeAsStringSync('original');

      bool? completed;
      await VideoEditorRenderService.limitClipDuration(
        clip: clipForPath(inputPath),
        duration: const Duration(seconds: 6),
        onComplete: (value) => completed = value,
      );

      expect(completed, isFalse);
      expect(
        File(inputPath).readAsStringSync(),
        equals('original'),
        reason: 'a failed render must leave the source untouched',
      );
      // The clip trim must keep its own Crashlytics reason so the dashboard
      // does not fold it into final-export failures.
      expect(crashReporter.reports, hasLength(1));
      expect(crashReporter.reports.single.reason, 'limitClipDuration failed');
      expect(crashReporter.reports.single.error, isA<Exception>());
    });

    test('completes as failed at the watchdog bound when the render never '
        'settles, and cancels its native task', () {
      fakeAsync((async) {
        final editor = _StalledRenderProVideoEditor();
        ProVideoEditor.instance = editor;
        final inputPath = '${tempDir.path}/VID_stalled.mp4';
        File(inputPath).writeAsStringSync('original');

        final completions = <bool>[];
        unawaited(
          VideoEditorRenderService.limitClipDuration(
            clip: clipForPath(inputPath),
            duration: const Duration(seconds: 6),
            onComplete: completions.add,
          ),
        );
        async.flushMicrotasks();
        expect(editor.startedTaskIds, hasLength(1));

        async.elapse(
          VideoEditorConstants.clipTrimWatchdogTimeout -
              const Duration(seconds: 1),
        );
        expect(completions, isEmpty);

        async.elapse(const Duration(seconds: 1));

        expect(completions, [false]);
        expect(editor.cancelCalls, editor.startedTaskIds);
        expect(File(inputPath).readAsStringSync(), equals('original'));
        // Reported once, by the watchdog, under the trim's own reason.
        expect(crashReporter.reports, hasLength(1));
        expect(
          crashReporter.reports.single.reason,
          'limitClipDuration timed out',
        );
      });
    });
  });
}
