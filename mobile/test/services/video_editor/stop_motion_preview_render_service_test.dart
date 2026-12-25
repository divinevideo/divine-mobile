// ABOUTME: Tests for StopMotionPreviewRenderService — the videos the editor's
// ABOUTME: native player plays in place of frames-only stop-motion clips.

import 'dart:async';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/services/video_editor/stop_motion_preview_render_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show EditorVideo, RenderCanceledException;

DivineVideoClip _framesClip(
  String id, {
  List<StopMotionClipFrame> frames = const [
    StopMotionClipFrame(path: '/a.jpg', duration: Duration(milliseconds: 100)),
    StopMotionClipFrame(path: '/b.jpg', duration: Duration(milliseconds: 200)),
  ],
  model.AspectRatio aspectRatio = model.AspectRatio.vertical,
}) => DivineVideoClip(
  id: id,
  duration: frames.fold(Duration.zero, (sum, frame) => sum + frame.duration),
  recordedAt: DateTime(2024),
  targetAspectRatio: aspectRatio,
  originalAspectRatio: 4 / 3,
  stopMotionFrames: frames,
);

DivineVideoClip _videoClip(String id) => DivineVideoClip(
  id: id,
  video: EditorVideo.file(File('/tmp/$id.mp4')),
  duration: const Duration(seconds: 2),
  recordedAt: DateTime(2024),
  targetAspectRatio: model.AspectRatio.vertical,
  originalAspectRatio: 9 / 16,
);

/// One assembly the test settles by hand.
class _Assembly {
  _Assembly(this.frames, this.aspectRatio, this.taskId);

  final List<StopMotionClipFrame> frames;
  final model.AspectRatio aspectRatio;
  final String taskId;
  final result = Completer<String?>();
}

void main() {
  group(StopMotionPreviewRenderService, () {
    late Directory tempDir;
    late List<_Assembly> assemblies;
    late List<String> cancelledTasks;
    late List<bool> settled;
    late StopMotionPreviewRenderService service;

    /// A real file, so deletion is observable.
    String outputFile(String name) {
      final file = File('${tempDir.path}/$name.mp4')..writeAsStringSync('mp4');
      return file.path;
    }

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('stop_motion_preview_');
      assemblies = [];
      cancelledTasks = [];
      settled = [];
      service = StopMotionPreviewRenderService(
        onSettled: ({required rendered}) => settled.add(rendered),
        assemble: ({required frames, required aspectRatio, required taskId}) {
          final assembly = _Assembly(frames, aspectRatio, taskId);
          assemblies.add(assembly);
          return assembly.result.future;
        },
        cancelTask: (taskId) async => cancelledTasks.add(taskId),
      );
    });

    tearDown(() {
      service.dispose();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    group('keyOf', () {
      test('names the aspect ratio and every still with its hold', () {
        expect(
          StopMotionPreviewRenderService.keyOf(_framesClip('c')),
          'vertical|/a.jpg@100000|/b.jpg@200000',
        );
      });

      test('changes when a hold changes', () {
        final clip = _framesClip('c');
        final retimed = _framesClip(
          'c',
          frames: const [
            StopMotionClipFrame(
              path: '/a.jpg',
              duration: Duration(milliseconds: 100),
            ),
            StopMotionClipFrame(
              path: '/b.jpg',
              duration: Duration(milliseconds: 300),
            ),
          ],
        );

        expect(
          StopMotionPreviewRenderService.keyOf(retimed),
          isNot(StopMotionPreviewRenderService.keyOf(clip)),
        );
      });

      test('is null for a clip with a video', () {
        expect(StopMotionPreviewRenderService.keyOf(_videoClip('v')), isNull);
      });
    });

    group('ensureRendered', () {
      test(
        'encodes one preview at a time and skips replaced queued stills',
        () async {
          final first = _framesClip('first');
          final second = _framesClip('second');
          final edited = _framesClip(
            'second',
            aspectRatio: model.AspectRatio.square,
          );
          service
            ..ensureRendered([first, second])
            ..ensureRendered([first, edited]);
          expect(service.pendingRenders.value, 2);
          expect(assemblies, hasLength(1));
          expect(cancelledTasks, isEmpty);

          assemblies.single.result.complete(null);
          await pumpEventQueue();
          expect(assemblies, hasLength(2));
          expect(assemblies.last.aspectRatio, model.AspectRatio.square);
          expect(service.pendingRenders.value, 1);

          assemblies.last.result.complete(outputFile('second'));
          await pumpEventQueue();
          expect(service.pendingRenders.value, 0);
          expect(settled, [false, true]);
        },
      );

      test(
        'suspending drops queued previews before they reach native',
        () async {
          service
            ..ensureRendered([_framesClip('first'), _framesClip('second')])
            ..suspendRenders();
          expect(assemblies, hasLength(1));
          expect(cancelledTasks, [assemblies.single.taskId]);
          assemblies.single.result.complete(null);
          await pumpEventQueue();
          expect(assemblies, hasLength(1));
          expect(service.pendingRenders.value, 0);
          expect(settled, isEmpty);
        },
      );

      test(
        'drops queued and running work for clips no longer on the timeline',
        () async {
          final first = _framesClip('first');
          service
            ..ensureRendered([first, _framesClip('second')])
            ..ensureRendered([first]);
          expect(service.pendingRenders.value, 1);
          expect(cancelledTasks, isEmpty);

          service.ensureRendered([_videoClip('v')]);
          expect(cancelledTasks, [assemblies.single.taskId]);
          expect(service.pendingRenders.value, 0);

          final orphan = outputFile('first');
          assemblies.single.result.complete(orphan);
          await pumpEventQueue();
          expect(assemblies, hasLength(1));
          expect(File(orphan).existsSync(), isFalse);
          expect(settled, isEmpty);
        },
      );

      test('assembles the stills of each frames clip once', () {
        final clip = _framesClip('c');

        service
          ..ensureRendered([clip, _videoClip('v')])
          ..ensureRendered([clip]);

        expect(assemblies, hasLength(1));
        expect(assemblies.single.frames, clip.stopMotionFrames);
        expect(assemblies.single.aspectRatio, model.AspectRatio.vertical);
        expect(service.pendingRenders.value, 1);
      });

      test('plays the assembled video in place of the clip', () async {
        final clip = _framesClip('c');
        service.ensureRendered([clip]);
        expect(service.standInFor(clip), isNull);
        expect(service.hasStandIns([clip]), isFalse);

        final path = outputFile('stand_in');
        assemblies.single.result.complete(path);
        await pumpEventQueue();

        final standIn = service.standInFor(clip)!;
        expect(standIn.id, clip.id);
        expect(standIn.video?.file?.path, path);
        expect(standIn.isStopMotion, isFalse);
        expect(standIn.stopMotionFrames, isNull);
        expect(standIn.duration, clip.duration);
        expect(standIn.videoAspectRatio, model.AspectRatio.vertical.value);
        expect(service.hasStandIns([clip, _videoClip('v')]), isTrue);
        expect(service.pendingRenders.value, 0);
        expect(settled, [true]);
      });

      test('drops the stand-in once the stills change, and deletes it when '
          'the new one lands', () async {
        final clip = _framesClip('c');
        service.ensureRendered([clip]);
        final first = outputFile('first');
        assemblies.single.result.complete(first);
        await pumpEventQueue();

        final edited = _framesClip(
          'c',
          frames: const [
            StopMotionClipFrame(
              path: '/a.jpg',
              duration: Duration(milliseconds: 100),
            ),
          ],
        );
        expect(service.standInFor(edited), isNull);

        service.ensureRendered([edited]);
        expect(assemblies, hasLength(2));
        expect(File(first).existsSync(), isTrue);

        final second = outputFile('second');
        assemblies.last.result.complete(second);
        await pumpEventQueue();

        expect(service.standInFor(edited)?.video?.file?.path, second);
        expect(File(first).existsSync(), isFalse);
      });

      test('keeps the stand-in of stills the clip is back on, and cancels '
          'the assembly of the stills it left', () async {
        final clip = _framesClip('c');
        service.ensureRendered([clip]);
        final first = outputFile('first');
        assemblies.single.result.complete(first);
        await pumpEventQueue();

        final edited = _framesClip('c', aspectRatio: model.AspectRatio.square);
        service.ensureRendered([edited]);
        final left = assemblies.last;

        // Undo: the clip is back on the stills it has a video of.
        service.ensureRendered([clip]);

        expect(cancelledTasks, [left.taskId]);
        expect(service.pendingRenders.value, 0);

        left.result.complete(outputFile('left'));
        await pumpEventQueue();

        expect(service.standInFor(clip)?.video?.file?.path, first);
        expect(File(first).existsSync(), isTrue);
      });

      test('cancels a running assembly whose stills changed, and discards '
          'its file', () async {
        service.ensureRendered([_framesClip('c')]);
        final stale = assemblies.single;

        final edited = _framesClip('c', aspectRatio: model.AspectRatio.square);
        service.ensureRendered([edited]);

        expect(cancelledTasks, [stale.taskId]);
        expect(assemblies, hasLength(1));

        final staleFile = outputFile('stale');
        stale.result.complete(staleFile);
        await pumpEventQueue();

        expect(assemblies, hasLength(2));
        expect(File(staleFile).existsSync(), isFalse);
        expect(service.standInFor(edited), isNull);
        expect(settled, isEmpty);
      });

      test('reports a failure and does not retry the same stills', () async {
        final clip = _framesClip('c');
        service.ensureRendered([clip]);
        assemblies.single.result.complete(null);
        await pumpEventQueue();

        service.ensureRendered([clip]);

        expect(settled, [false]);
        expect(assemblies, hasLength(1));
        expect(service.pendingRenders.value, 0);
      });

      test('reports an assembly cancelled elsewhere, and assembles the same '
          'stills again on the next request', () async {
        final clip = _framesClip('c');
        service.ensureRendered([clip]);
        assemblies.single.result.completeError(const RenderCanceledException());
        await pumpEventQueue();

        expect(settled, [false]);
        expect(service.standInFor(clip), isNull);

        service.ensureRendered([clip]);
        expect(assemblies, hasLength(2));
      });

      test(
        'starts no queued assembly after one is cancelled elsewhere',
        () async {
          service.ensureRendered([_framesClip('first'), _framesClip('second')]);
          assemblies.single.result.completeError(
            const RenderCanceledException(),
          );
          await pumpEventQueue();

          expect(assemblies, hasLength(1));
          expect(service.pendingRenders.value, 0);
          expect(settled, [false]);
        },
      );

      test('starts the replacement under the same native task, once the '
          'cancel has gone through', () async {
        final cancelReturned = Completer<void>();
        final service = StopMotionPreviewRenderService(
          onSettled: ({required rendered}) => settled.add(rendered),
          assemble: ({required frames, required aspectRatio, required taskId}) {
            final assembly = _Assembly(frames, aspectRatio, taskId);
            assemblies.add(assembly);
            return assembly.result.future;
          },
          cancelTask: (_) => cancelReturned.future,
        );
        addTearDown(service.dispose);
        service
          ..ensureRendered([_framesClip('c')])
          ..ensureRendered([
            _framesClip('c', aspectRatio: model.AspectRatio.square),
          ]);
        assemblies.single.result.completeError(const RenderCanceledException());
        await pumpEventQueue();
        expect(assemblies, hasLength(1));

        cancelReturned.complete();
        await pumpEventQueue();
        expect(assemblies, hasLength(2));
        expect(assemblies.last.taskId, assemblies.first.taskId);
        expect(settled, isEmpty);
      });
    });

    group('cancelOutdated', () {
      test('drops the assemblies of stills the clips left, and starts '
          'none', () async {
        final first = _framesClip('first');
        final second = _framesClip('second');
        service
          ..ensureRendered([first, second])
          ..cancelOutdated([
            first,
            _framesClip('second', aspectRatio: model.AspectRatio.square),
          ]);

        expect(cancelledTasks, isEmpty);
        expect(service.pendingRenders.value, 1);

        service.cancelOutdated([second]);
        expect(cancelledTasks, [assemblies.single.taskId]);
        expect(service.pendingRenders.value, 0);

        assemblies.single.result.completeError(const RenderCanceledException());
        await pumpEventQueue();
        expect(assemblies, hasLength(1));
      });
    });

    group('suspendRenders', () {
      test(
        'cancels running assemblies and starts none until resumed',
        () async {
          final clip = _framesClip('c');
          service.ensureRendered([clip]);
          final running = assemblies.single;

          service
            ..suspendRenders()
            ..ensureRendered([clip]);

          expect(cancelledTasks, [running.taskId]);
          expect(assemblies, hasLength(1));
          expect(service.pendingRenders.value, 0);

          service
            ..resumeRenders()
            ..ensureRendered([clip]);
          expect(assemblies, hasLength(1));
          running.result.completeError(const RenderCanceledException());
          await pumpEventQueue();
          expect(assemblies, hasLength(2));
        },
      );
    });

    group('setDetached', () {
      test(
        'ends every assembly and starts none until the app is back',
        () async {
          final clip = _framesClip('c', aspectRatio: model.AspectRatio.square);
          service
            ..ensureRendered([_framesClip('c')])
            ..ensureRendered([clip])
            ..setDetached(detached: true)
            // Beats that arrive late ask for the videos again.
            ..ensureRendered([clip])
            // So does an export that ends.
            ..resumeRenders()
            ..ensureRendered([clip]);
          assemblies.single.result.completeError(
            const RenderCanceledException(),
          );
          await pumpEventQueue();
          expect(assemblies, hasLength(1));
          expect(service.pendingRenders.value, 0);

          service
            ..setDetached(detached: false)
            ..ensureRendered([clip]);
          expect(assemblies, hasLength(2));
        },
      );
    });

    group('timeout', () {
      test('tries again under another native task when the encoder before it '
          'was cancelled, and gives up after that', () {
        fakeAsync((fake) {
          final edited = _framesClip(
            'c',
            aspectRatio: model.AspectRatio.square,
          );
          service
            ..ensureRendered([_framesClip('c')])
            ..ensureRendered([edited]);
          assemblies.single.result.completeError(
            const RenderCanceledException(),
          );
          fake.flushMicrotasks();
          expect(assemblies, hasLength(2));
          expect(assemblies.last.taskId, assemblies.first.taskId);

          fake
            ..elapse(VideoEditorConstants.previewRenderWatchdogTimeout)
            ..flushMicrotasks();
          expect(assemblies, hasLength(3));
          expect(assemblies.last.taskId, isNot(assemblies.first.taskId));
          expect(service.hasFailed([edited]), isFalse);
          expect(settled, isEmpty);

          fake
            ..elapse(VideoEditorConstants.previewRenderWatchdogTimeout)
            ..flushMicrotasks();
          expect(assemblies, hasLength(3));
          expect(service.hasFailed([edited]), isTrue);
          expect(settled, [false]);
        });
      });

      test('starts the next assembly under another native task', () {
        fakeAsync((fake) {
          service.ensureRendered([_framesClip('a'), _framesClip('b')]);
          fake
            ..elapse(VideoEditorConstants.previewRenderWatchdogTimeout)
            ..flushMicrotasks();

          expect(cancelledTasks, [assemblies.first.taskId]);
          expect(assemblies, hasLength(2));
          expect(assemblies.last.taskId, isNot(assemblies.first.taskId));

          assemblies.last.result.completeError(const RenderCanceledException());
          fake.flushMicrotasks();
        });
      });
    });

    group('dispose', () {
      test('cancels running assemblies and deletes every stand-in', () async {
        final kept = _framesClip('kept');
        service.ensureRendered([kept]);
        final keptFile = outputFile('kept');
        assemblies.single.result.complete(keptFile);
        await pumpEventQueue();

        service.ensureRendered([_framesClip('running')]);
        final running = assemblies.last;

        service.dispose();
        await pumpEventQueue();

        expect(cancelledTasks, [running.taskId]);
        expect(File(keptFile).existsSync(), isFalse);
      });
    });
  });
}
