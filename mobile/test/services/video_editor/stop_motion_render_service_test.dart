import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/services/video_editor/render_cancellation_registry.dart';
import 'package:openvine/services/video_editor/stop_motion_render_service.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

/// Looks up the temporary directory when the test says so.
class _BlockedPathProvider extends PathProviderPlatform {
  final temporaryPath = Completer<String?>();

  @override
  Future<String?> getTemporaryPath() => temporaryPath.future;
}

/// Records what reaches the encoder.
class _RecordingEncoder extends ProVideoEditor {
  final outputs = <String>[];

  @override
  Stream<dynamic> initializeStream() => const Stream.empty();

  @override
  Future<String> renderStopMotionToFile(
    String filePath,
    StopMotionRenderData value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    outputs.add(filePath);
    return filePath;
  }
}

void main() {
  List<StopMotionClipFrame> framesOf(
    List<String> paths, {
    Duration duration = const Duration(milliseconds: 83),
  }) => [
    for (final path in paths)
      StopMotionClipFrame(path: path, duration: duration),
  ];

  group(StopMotionRenderService, () {
    tearDown(() {
      StopMotionRenderService.assembleOverride = null;
      StopMotionRenderService.probeDurationOverride = null;
    });

    test(
      'sends ordered file paths and bounded output dimensions to the encoder',
      () async {
        final dir = Directory.systemTemp.createTempSync('stop_motion_render');
        addTearDown(() => dir.deleteSync(recursive: true));
        final frames = framesOf([
          for (var i = 0; i < 60; i++)
            (File('${dir.path}/frame-$i.jpg')..writeAsBytesSync([i])).path,
        ]);
        final data = StopMotionRenderService.buildRenderData(
          frames: frames,
          aspectRatio: model.AspectRatio.vertical,
          frameRate: StopMotionRenderService.defaultFrameRate,
        );
        final request = await data.toAsyncMap();
        expect(request['width'], 1080);
        expect(request['height'], 1920);
        expect(request['frames'], [
          for (final frame in frames)
            {
              'imagePath': frame.path,
              'durationUs': frame.duration.inMicroseconds,
            },
        ]);
      },
    );

    test('returns null for an empty frame list', () async {
      final result = await StopMotionRenderService.assemble(
        frames: const [],
        aspectRatio: model.AspectRatio.vertical,
      );

      expect(result, isNull);
    });

    test('delegates to assembleOverride with the given arguments', () async {
      List<StopMotionClipFrame>? capturedFrames;
      model.AspectRatio? capturedRatio;
      double? capturedFrameRate;
      String? capturedTaskId;

      StopMotionRenderService.assembleOverride =
          ({
            required frames,
            required aspectRatio,
            frameRate = StopMotionRenderService.defaultFrameRate,
            String? taskId,
          }) async {
            capturedFrames = frames;
            capturedRatio = aspectRatio;
            capturedFrameRate = frameRate;
            capturedTaskId = taskId;
            return '/tmp/out.mp4';
          };

      final frames = framesOf(const ['/a.jpg', '/b.jpg']);
      final result = await StopMotionRenderService.assemble(
        frames: frames,
        aspectRatio: model.AspectRatio.square,
        taskId: 'assembly-task',
      );

      expect(result, '/tmp/out.mp4');
      expect(capturedFrames, frames);
      expect(capturedRatio, model.AspectRatio.square);
      expect(capturedFrameRate, StopMotionRenderService.defaultFrameRate);
      expect(capturedTaskId, 'assembly-task');
    });

    group('assemblePreview', () {
      test('stops before the encoder when cancelled during setup', () async {
        final original = PathProviderPlatform.instance;
        addTearDown(() => PathProviderPlatform.instance = original);
        final paths = _BlockedPathProvider();
        PathProviderPlatform.instance = paths;

        final assembly = StopMotionRenderService.assemblePreview(
          frames: framesOf(const ['/a.jpg']),
          aspectRatio: model.AspectRatio.vertical,
          taskId: 'preview-task',
        );
        final cancelled = expectLater(
          assembly,
          throwsA(isA<RenderCanceledException>()),
        );
        RenderCancellationRegistry.cancel('preview-task');
        paths.temporaryPath.complete(Directory.systemTemp.path);

        await cancelled;
        expect(
          RenderCancellationRegistry.isCancellationRequested('preview-task'),
          isFalse,
        );
      });

      test('stays cancelled once the next assembly has its id', () async {
        final original = PathProviderPlatform.instance;
        addTearDown(() => PathProviderPlatform.instance = original);
        final paths = _BlockedPathProvider();
        PathProviderPlatform.instance = paths;
        final originalEncoder = ProVideoEditor.instance;
        addTearDown(() => ProVideoEditor.instance = originalEncoder);
        final encoder = _RecordingEncoder();
        ProVideoEditor.instance = encoder;
        Future<String?> assemble() => StopMotionRenderService.assemblePreview(
          frames: framesOf(const ['/a.jpg']),
          aspectRatio: model.AspectRatio.vertical,
          taskId: 'preview-task',
        );

        final cancelled = expectLater(
          assemble(),
          throwsA(isA<RenderCanceledException>()),
        );
        RenderCancellationRegistry.cancel('preview-task');
        final next = assemble();
        paths.temporaryPath.complete(Directory.systemTemp.path);

        await cancelled;
        final output = await next;
        expect(output, isNotNull);
        expect(encoder.outputs, [output]);
      });
    });

    group('framesForMinOutputDuration', () {
      const min = VideoEditorConstants.stopMotionMinOutputDuration;

      Duration total(List<StopMotionClipFrame> frames) =>
          frames.fold(Duration.zero, (sum, frame) => sum + frame.duration);

      test('returns an empty list unchanged', () {
        expect(
          StopMotionRenderService.framesForMinOutputDuration(const []),
          isEmpty,
        );
      });

      test('repeats a single still until it reaches the minimum', () {
        final frames = framesOf(const ['/a.jpg']);
        final result = StopMotionRenderService.framesForMinOutputDuration(
          frames,
        );

        expect(result.map((f) => f.path).toSet(), {'/a.jpg'});
        expect(total(result), greaterThanOrEqualTo(min));
        // Minimal: one fewer copy would fall short of the floor.
        expect(
          total(result.sublist(0, result.length - 1)),
          lessThan(min),
        );
      });

      test('loops a short sequence a whole number of times', () {
        final frames = framesOf(
          const ['/a.jpg', '/b.jpg', '/c.jpg'],
          duration: const Duration(milliseconds: 100),
        ); // 300ms < 1s
        final result = StopMotionRenderService.framesForMinOutputDuration(
          frames,
        );

        expect(result.length % frames.length, 0);
        expect(total(result), greaterThanOrEqualTo(min));
        expect(
          total(result.sublist(0, result.length - frames.length)),
          lessThan(min),
        );
        // Order preserved across the repeats (seamless loop).
        expect(result.sublist(0, frames.length), frames);
      });

      test('preserves per-frame holds when looping', () {
        final frames = [
          const StopMotionClipFrame(
            path: '/a.jpg',
            duration: Duration(milliseconds: 83),
          ),
          const StopMotionClipFrame(
            path: '/b.jpg',
            duration: Duration(milliseconds: 250),
          ),
        ];
        final result = StopMotionRenderService.framesForMinOutputDuration(
          frames,
        );

        for (var i = 0; i < result.length; i += 2) {
          expect(result[i].duration, const Duration(milliseconds: 83));
          expect(result[i + 1].duration, const Duration(milliseconds: 250));
        }
      });

      test('leaves a sequence already at the minimum unchanged', () {
        final frames = framesOf(
          const ['/a.jpg', '/b.jpg', '/c.jpg', '/d.jpg'],
          duration: const Duration(milliseconds: 250),
        ); // 1s
        final result = StopMotionRenderService.framesForMinOutputDuration(
          frames,
        );

        expect(result, frames);
      });
    });

    group('materialize', () {
      setUp(() {
        // Default: the assembled path is a stub with no probe-able mp4, so fall
        // back to the frame-hold estimate for a deterministic duration. Tests
        // that assert the probe path override this.
        StopMotionRenderService.probeDurationOverride = (_) async => null;
      });

      DivineVideoClip stopMotionClip() => DivineVideoClip(
        id: 'sm1',
        stopMotionFrames: const [
          StopMotionClipFrame(
            path: '/a.jpg',
            duration: Duration(milliseconds: 83),
          ),
          StopMotionClipFrame(
            path: '/b.jpg',
            duration: Duration(milliseconds: 250),
          ),
        ],
        duration: const Duration(milliseconds: 333),
        recordedAt: DateTime(2024),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );

      test('returns a non-stop-motion clip unchanged', () async {
        final clip = DivineVideoClip(
          id: 'v1',
          video: EditorVideo.file('/v.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2024),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        );

        final result = await StopMotionRenderService.materialize(clip);

        expect(identical(result, clip), isTrue);
      });

      test('renders the clip frames — per-frame holds included', () async {
        List<StopMotionClipFrame>? capturedFrames;
        String? capturedTaskId;
        StopMotionRenderService.assembleOverride =
            ({
              required frames,
              required aspectRatio,
              frameRate = StopMotionRenderService.defaultFrameRate,
              String? taskId,
            }) async {
              capturedFrames = frames;
              capturedTaskId = taskId;
              return '/rendered.mp4';
            };

        final clip = stopMotionClip();
        final result = await StopMotionRenderService.materialize(
          clip,
          taskId: 'render-task',
        );

        // The clip's own frames (with individual hold times) reach the render.
        expect(capturedFrames, clip.stopMotionFrames);
        // The progress task id is forwarded to the assembly.
        expect(capturedTaskId, 'render-task');
        expect(result?.video?.file?.path, '/rendered.mp4');
        // The materialized clip is now a plain video clip: its transient stills
        // are cleared and it no longer classifies as stop-motion.
        expect(result?.stopMotionFrames, isNull);
        expect(result?.isStopMotion, isFalse);
        // Duration matches the looped mp4: 333ms single pass loops x4 to clear
        // the 1s minimum output duration (ceil(1000/333) = 4 → 1332ms).
        expect(result?.duration, const Duration(milliseconds: 1332));
      });

      test(
        'keeps the single-pass duration when already >= min output',
        () async {
          StopMotionRenderService.assembleOverride = ({
            required frames,
            required aspectRatio,
            frameRate = StopMotionRenderService.defaultFrameRate,
            String? taskId,
          }) async => '/rendered.mp4';

          final clip = DivineVideoClip(
            id: 'sm-long',
            stopMotionFrames: const [
              StopMotionClipFrame(
                path: '/a.jpg',
                duration: Duration(milliseconds: 1200),
              ),
            ],
            duration: const Duration(milliseconds: 1200),
            recordedAt: DateTime(2024),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
          );

          final result = await StopMotionRenderService.materialize(clip);

          expect(result?.duration, const Duration(milliseconds: 1200));
          expect(result?.stopMotionFrames, isNull);
        },
      );

      test(
        'uses the probed encoded mp4 duration over the frame-hold estimate',
        () async {
          StopMotionRenderService.assembleOverride = ({
            required frames,
            required aspectRatio,
            frameRate = StopMotionRenderService.defaultFrameRate,
            String? taskId,
          }) async => '/rendered.mp4';
          // The real encoder lands a hair short of the 1332ms hold estimate;
          // the muxed-audio clamp keys off the clip duration, so the probed
          // length must win or audio outlives the video (the iOS freeze).
          StopMotionRenderService.probeDurationOverride = (_) async =>
              const Duration(milliseconds: 1300);

          final result = await StopMotionRenderService.materialize(
            stopMotionClip(),
          );

          expect(result?.duration, const Duration(milliseconds: 1300));
          expect(result?.stopMotionFrames, isNull);
        },
      );

      test('falls back to the estimate when the probe returns null', () async {
        StopMotionRenderService.assembleOverride = ({
          required frames,
          required aspectRatio,
          frameRate = StopMotionRenderService.defaultFrameRate,
          String? taskId,
        }) async => '/rendered.mp4';
        StopMotionRenderService.probeDurationOverride = (_) async => null;

        final result = await StopMotionRenderService.materialize(
          stopMotionClip(),
        );

        // 333ms single pass loops x4 to clear the 1s minimum (ceil(1000/333)).
        expect(result?.duration, const Duration(milliseconds: 1332));
      });

      test('returns null when the render fails', () async {
        StopMotionRenderService.assembleOverride = ({
          required frames,
          required aspectRatio,
          frameRate = StopMotionRenderService.defaultFrameRate,
          String? taskId,
        }) async => null;

        final result = await StopMotionRenderService.materialize(
          stopMotionClip(),
        );

        expect(result, isNull);
      });
    });

    group('cleanupMaterializedOutput', () {
      test('deletes the rendered mp4 for a frames-only source clip', () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'stop_motion_cleanup_test',
        );
        addTearDown(() async {
          if (tempDir.existsSync()) await tempDir.delete(recursive: true);
        });
        final output = File('${tempDir.path}/rendered.mp4')
          ..writeAsStringSync('rendered');

        final source = DivineVideoClip(
          id: 'sm-cleanup',
          stopMotionFrames: const [
            StopMotionClipFrame(
              path: '/a.jpg',
              duration: Duration(milliseconds: 83),
            ),
          ],
          duration: const Duration(milliseconds: 83),
          recordedAt: DateTime(2024),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        );
        final materialized = source.copyWith(
          video: EditorVideo.file(output.path),
          clearStopMotionFrames: true,
        );

        await StopMotionRenderService.cleanupMaterializedOutput(
          sourceClip: source,
          materializedClip: materialized,
        );

        expect(output.existsSync(), isFalse);
      });

      test('does not delete an already video-backed source clip', () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'stop_motion_cleanup_video_test',
        );
        addTearDown(() async {
          if (tempDir.existsSync()) await tempDir.delete(recursive: true);
        });
        final output = File('${tempDir.path}/source.mp4')
          ..writeAsStringSync('video');

        final source = DivineVideoClip(
          id: 'video-cleanup',
          video: EditorVideo.file(output.path),
          duration: const Duration(seconds: 1),
          recordedAt: DateTime(2024),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        );

        await StopMotionRenderService.cleanupMaterializedOutput(
          sourceClip: source,
          materializedClip: source,
        );

        expect(output.existsSync(), isTrue);
      });
    });
  });
}
