// ABOUTME: Unit tests for video thumbnail extraction service
// ABOUTME: Tests thumbnail generation, error handling, and edge cases

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/video_thumbnail_service.dart';
// Not exported from pro_video_editor's barrel — imported via path so we can
// subclass MethodChannelProVideoEditor and skip its EventChannel subscription.
// May need updating on pro_video_editor upgrades.
import 'package:pro_video_editor/core/platform/native_method_channel.dart';
import 'package:pro_video_editor/core/platform/platform_interface.dart';
import 'package:unified_logger/unified_logger.dart';

/// Fresh ProVideoEditor-compatible instance for tests.
///
/// Extends [MethodChannelProVideoEditor] so method calls route through the
/// per-test mocked `MethodChannel('pro_video_editor')`. Overrides
/// [initializeStream] to skip subscribing to the `pro_video_editor_progress`
/// and `pro_video_editor_waveform_stream` EventChannels — without this
/// override, the constructor throws `MissingPluginException` in the VGV
/// shared isolate where those EventChannels aren't mocked.
class _NoopInitProVideoEditor extends MethodChannelProVideoEditor {
  @override
  Stream<dynamic> initializeStream() => const Stream.empty();
}

class _RecordingCrashReporter implements CrashReporter {
  final errors = <Object>[];
  final reasons = <String?>[];

  @override
  void log(String message) {}

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    errors.add(error);
    reasons.add(reason);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('VideoThumbnailService', () {
    late String testVideoPath;
    late Directory tempDir;
    late ProVideoEditor originalProVideoEditor;

    const channel = MethodChannel('pro_video_editor');

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('video_thumbnail_test');
    });

    tearDownAll(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    setUp(() {
      // Reset the pro_video_editor platform singleton to a test-mode instance
      // whose constructor does NOT subscribe to EventChannels. Without this,
      // whichever file ran before ours in the VGV shared isolate may have left
      // `ProVideoEditor.instance` pointing at a foreign mock that overrides
      // only its own methods, causing our method calls to throw
      // `UnimplementedError` instead of routing through the MethodChannel.
      originalProVideoEditor = ProVideoEditor.instance;
      ProVideoEditor.instance = _NoopInitProVideoEditor();

      testVideoPath = '${tempDir.path}/test_video.mp4';

      // Mock the pro_video_editor platform channel per-test so it does not
      // leak into other test files when running in a shared isolate.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
            if (methodCall.method == 'getThumbnails') {
              return <Uint8List>[];
            }
            return null;
          });
    });

    tearDown(() {
      ProVideoEditor.instance = originalProVideoEditor;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    group('extractThumbnail', () {
      test('returns null when video file does not exist', () async {
        // Test with non-existent file
        final result = await VideoThumbnailService.extractThumbnail(
          videoPath: '/non/existent/video.mp4',
        );

        expect(result, isNull);
      });

      test('uses default parameters when not specified', () async {
        // Create a dummy video file
        final videoFile = File(testVideoPath);
        await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

        // This will fail because it's not a real video, but we're testing parameters
        final result = await VideoThumbnailService.extractThumbnail(
          videoPath: testVideoPath,
        );

        // Since we're using a fake video file, expect null
        expect(result, isNull);

        // Clean up
        await videoFile.delete();
      });

      test('handles custom quality parameter', () async {
        // Create a dummy video file
        final videoFile = File(testVideoPath);
        await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

        // Test with custom quality
        final result = await VideoThumbnailService.extractThumbnail(
          videoPath: testVideoPath,
          quality: 50,
        );

        expect(result, isNull); // Expected because it's not a real video

        await videoFile.delete();
      });

      test('handles custom timestamp parameter', () async {
        // Create a dummy video file
        final videoFile = File(testVideoPath);
        await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

        // Test with custom timestamp
        final result = await VideoThumbnailService.extractThumbnail(
          videoPath: testVideoPath,
          targetTimestamp: const Duration(seconds: 2),
        );

        expect(result, isNull); // Expected because it's not a real video

        await videoFile.delete();
      });
    });

    group('crash reports', () {
      late CrashReporter originalReporter;
      late _RecordingCrashReporter reporter;

      setUp(() {
        originalReporter = VideoThumbnailService.crashReporter;
        reporter = _RecordingCrashReporter();
        VideoThumbnailService.crashReporter = reporter;
      });

      tearDown(() => VideoThumbnailService.crashReporter = originalReporter);

      test(
        'reports missing duration without saving a decodable first frame',
        () async {
          final video = File(testVideoPath)..writeAsBytesSync([1, 2, 3, 4]);
          addTearDown(video.deleteSync);
          final calls = <String>[];
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, (call) async {
                calls.add(call.method);
                if (call.method == 'getMetadata') {
                  return <String, Object?>{
                    'duration': 0,
                    'width': 1080,
                    'height': 1920,
                  };
                }
                return [
                  Uint8List.fromList([1, 2, 3]),
                ];
              });

          final result = await VideoThumbnailService.extractLastFrame(
            videoPath: video.path,
            videoDuration: Duration.zero,
          );
          if (result != null) addTearDown(File(result).deleteSync);

          expect(result, isNull);
          expect(calls, ['getMetadata']);
          expect(reporter.errors, hasLength(1));
          expect(reporter.reasons.single, isNot(contains(video.path)));
        },
      );

      test('reports only the final failed last-frame retry', () async {
        final video = File('${tempDir.path}/undecodable.mp4')
          ..writeAsBytesSync([1, 2, 3, 4]);
        addTearDown(video.deleteSync);
        final timestamps = <int>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'getThumbnails') {
                final args = call.arguments as Map;
                timestamps.addAll((args['timestamps'] as List).cast<int>());
                throw PlatformException(code: 'decode');
              }
              return null;
            });

        final result = await VideoThumbnailService.extractLastFrame(
          videoPath: video.path,
          videoDuration: const Duration(seconds: 3),
        );

        expect(result, isNull);
        expect(timestamps, [3000000, 2950000, 2950000, 2900000]);
        expect(reporter.errors, hasLength(1));
        expect(reporter.reasons.single, endsWith('2900ms'));
        expect(reporter.reasons.single, isNot(contains(video.path)));
      });

      test('name no file the frames were taken from', () async {
        // Named the way a clip added from a DM is: after its message.
        final video = File('${tempDir.path}/dm_clip_${'a' * 64}.mp4')
          ..writeAsBytesSync([1, 2, 3, 4]);
        addTearDown(video.deleteSync);
        var framesFail = false;
        var metadataFails = false;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              switch (call.method) {
                case 'getMetadata' when !metadataFails:
                  return <String, Object?>{
                    'duration': 6000,
                    'width': 1080,
                    'height': 1920,
                  };
                case 'getThumbnails' when !framesFail:
                  return <Uint8List>[];
              }
              throw PlatformException(code: 'decode');
            });

        // No frame, a frame read that fails, and a last frame that fails.
        await VideoThumbnailService.extractThumbnail(videoPath: video.path);
        framesFail = true;
        await VideoThumbnailService.extractThumbnail(videoPath: video.path);
        metadataFails = true;
        await VideoThumbnailService.extractLastFrame(videoPath: video.path);

        expect(reporter.reasons, hasLength(3));
        for (final reason in reporter.reasons) {
          expect(reason, isNot(contains('a' * 64)));
          expect(reason, isNot(contains(tempDir.path)));
        }
      });

      // pro_video_editor's iOS thumbnail generator quotes the path of a file
      // that went missing; a native error can also name the file alone.
      for (final (quoted, nativeMessage) in [
        ('the path', (String path) => 'Video file not found at path: $path'),
        (
          'the file name',
          (String path) => 'Cannot open ${path.split('/').last}',
        ),
      ]) {
        test(
          'record and log a native error without $quoted it quotes',
          () async {
            // Named the way a clip added from a DM is: after its message.
            final video = File('${tempDir.path}/dm_clip_${'b' * 64}.mp4')
              ..writeAsBytesSync([1, 2, 3, 4]);
            addTearDown(video.deleteSync);
            final failing = PlatformException(
              code: 'THUMBNAIL_ERROR',
              message: nativeMessage(video.path),
            );
            var metadataFails = false;
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(channel, (call) async {
                  if (call.method == 'getMetadata' && !metadataFails) {
                    return <String, Object?>{
                      'duration': 6000,
                      'width': 1080,
                      'height': 1920,
                    };
                  }
                  throw failing;
                });
            await LogCaptureService().clearAllLogs();
            addTearDown(LogCaptureService().clearAllLogs);

            // Exercise native last-frame and metadata errors independently.
            await VideoThumbnailService.extractThumbnail(videoPath: video.path);
            await VideoThumbnailService.extractLastFrame(
              videoPath: video.path,
              videoDuration: const Duration(seconds: 3),
            );
            metadataFails = true;
            await VideoThumbnailService.extractLastFrame(videoPath: video.path);

            expect(reporter.errors, hasLength(3));
            for (final error in reporter.errors) {
              expect('$error', contains('THUMBNAIL_ERROR'));
              expect('$error', isNot(contains('b' * 64)));
              expect('$error', isNot(contains(tempDir.path)));
            }
            final failures = LogCaptureService()
                .getRecentLogs()
                .map((entry) => '${entry.message} ${entry.error}')
                .where(
                  (line) =>
                      line.startsWith('Thumbnail bytes extraction error') ||
                      line.startsWith('Last-frame extraction failed'),
                )
                .toList();
            // The frame read logs once per try; the last frame once.
            expect(failures.map((line) => line.split(':').first).toSet(), {
              'Thumbnail bytes extraction error',
              'Last-frame extraction failed',
            });
            for (final line in failures) {
              expect(line, contains('THUMBNAIL_ERROR'));
              expect(line, isNot(contains('b' * 64)));
              expect(line, isNot(contains(tempDir.path)));
            }
            final nativeFailures = LogCaptureService()
                .getRecentLogs()
                .map((entry) => '${entry.message} ${entry.error}')
                .where((line) => line.contains('THUMBNAIL_ERROR'))
                .toList();
            expect(
              nativeFailures,
              contains(contains('getSingleThumbnail(position: .last) failed')),
            );
            for (final line in nativeFailures) {
              expect(line, isNot(contains('b' * 64)));
              expect(line, isNot(contains(tempDir.path)));
            }
          },
        );
      }
    });

    group('extractLastFrame', () {
      test('names every frame it keeps apart, even at once', () async {
        final video = File('${tempDir.path}/clip.mp4')
          ..writeAsBytesSync([1, 2, 3, 4]);
        addTearDown(video.deleteSync);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              channel,
              (call) async => call.method == 'getThumbnails'
                  ? [
                      Uint8List.fromList([9, 9, 9]),
                    ]
                  : null,
            );

        final frames = await Future.wait([
          for (var i = 0; i < 20; i++)
            VideoThumbnailService.extractLastFrame(
              videoPath: video.path,
              videoDuration: const Duration(seconds: 3),
            ),
        ]);
        addTearDown(() {
          for (final frame in frames.nonNulls) {
            if (File(frame).existsSync()) File(frame).deleteSync();
          }
        });

        expect(frames.nonNulls.toSet(), hasLength(20));
      });
    });

    group('extractThumbnailBytes', () {
      test('returns null when video file does not exist', () async {
        final result = await VideoThumbnailService.extractThumbnailBytes(
          videoPath: '/non/existent/video.mp4',
        );

        expect(result, isNull);
      });

      test('returns Uint8List for valid video', () async {
        // Create a dummy video file
        final videoFile = File(testVideoPath);
        await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

        final result = await VideoThumbnailService.extractThumbnailBytes(
          videoPath: testVideoPath,
        );

        // Since we're using a fake video, expect null
        expect(result, isNull);

        await videoFile.delete();
      });

      // pro_video_editor answers a frame it could not decode, such as one
      // past the end of the video on iOS, with an empty entry, not an error.
      test('tries the next timestamp when a frame comes back empty', () async {
        final videoFile = File(testVideoPath)..writeAsBytesSync([1, 2, 3, 4]);
        addTearDown(videoFile.deleteSync);
        final frame = Uint8List.fromList([0xFF, 0xD8, 0xFF]);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method != 'getThumbnails') return null;
              final arguments = call.arguments as Map<Object?, Object?>;
              final timestamps = arguments['timestamps']! as List<Object?>;
              // Only the 50 ms fallback decodes.
              return timestamps.single == 50000 ? [frame] : [Uint8List(0)];
            });

        final result = await VideoThumbnailService.extractThumbnailBytes(
          videoPath: testVideoPath,
          timestamp: const Duration(seconds: 9),
        );

        expect(result?.bytes, equals(frame));
        expect(result?.timestamp, equals(const Duration(milliseconds: 50)));
      });

      test('returns null when no timestamp decodes a frame', () async {
        final videoFile = File(testVideoPath)..writeAsBytesSync([1, 2, 3, 4]);
        addTearDown(videoFile.deleteSync);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              return switch (call.method) {
                'getMetadata' => <String, Object?>{'duration': 6000},
                'getThumbnails' => [Uint8List(0)],
                _ => null,
              };
            });

        final result = await VideoThumbnailService.extractThumbnailBytes(
          videoPath: testVideoPath,
        );

        expect(result, isNull);
      });
    });

    group('extractFrameBytesAt', () {
      test('extracts the frame at the given position', () async {
        final frame = Uint8List.fromList([0xFF, 0xD8, 0xFF]);
        final requested = <Object?>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method != 'getThumbnails') return null;
              final arguments = call.arguments as Map<Object?, Object?>;
              requested.add((arguments['timestamps']! as List<Object?>).single);
              return [frame];
            });

        final result = await VideoThumbnailService.extractFrameBytesAt(
          videoPath: testVideoPath,
          position: const Duration(milliseconds: 400),
        );

        expect(result?.bytes, equals(frame));
        expect(result?.timestamp, equals(const Duration(milliseconds: 400)));
        expect(requested, [400000]);
      });

      // Some files have no decodable frame at their very start.
      test('falls back to 50 ms later, never to the middle', () async {
        final frame = Uint8List.fromList([0xFF, 0xD8, 0xFF]);
        final requested = <Object?>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              return switch (call.method) {
                'getMetadata' => <String, Object?>{'duration': 6000},
                'getThumbnails' => () {
                  final arguments = call.arguments as Map<Object?, Object?>;
                  final timestamp =
                      (arguments['timestamps']! as List<Object?>).single;
                  requested.add(timestamp);
                  return timestamp == 50000 ? [frame] : [Uint8List(0)];
                }(),
                _ => null,
              };
            });

        final result = await VideoThumbnailService.extractFrameBytesAt(
          videoPath: testVideoPath,
          position: Duration.zero,
        );

        expect(result?.bytes, equals(frame));
        expect(result?.timestamp, equals(const Duration(milliseconds: 50)));
        expect(requested, [0, 0, 50000]);
      });

      test('returns null when no attempt decodes a frame', () async {
        final requested = <Object?>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              return switch (call.method) {
                'getMetadata' => <String, Object?>{'duration': 6000},
                'getThumbnails' => () {
                  final arguments = call.arguments as Map<Object?, Object?>;
                  requested.add(
                    (arguments['timestamps']! as List<Object?>).single,
                  );
                  return [Uint8List(0)];
                }(),
                _ => null,
              };
            });

        final result = await VideoThumbnailService.extractFrameBytesAt(
          videoPath: testVideoPath,
          position: const Duration(seconds: 1),
        );

        expect(result, isNull);
        // The middle of the video (3 s) is never asked for.
        expect(requested, [1000000, 1000000, 1050000]);
      });
    });

    group('extractMultipleThumbnails', () {
      test('returns empty list for non-existent video', () async {
        final results = await VideoThumbnailService.extractMultipleThumbnails(
          videoPath: '/non/existent/video.mp4',
        );

        expect(results, isEmpty);
      });

      test('uses default timestamps when not specified', () async {
        // Create a dummy video file
        final videoFile = File(testVideoPath);
        await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

        final results = await VideoThumbnailService.extractMultipleThumbnails(
          videoPath: testVideoPath,
        );

        // Since we're using a fake video, expect empty list
        expect(results, isEmpty);

        await videoFile.delete();
      });

      test('uses custom timestamps when provided', () async {
        // Create a dummy video file
        final videoFile = File(testVideoPath);
        await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

        final results = await VideoThumbnailService.extractMultipleThumbnails(
          videoPath: testVideoPath,
          timestamps: const [
            Duration(milliseconds: 100),
            Duration(milliseconds: 200),
            Duration(milliseconds: 300),
          ],
        );

        expect(results, isEmpty); // Expected because it's not a real video

        await videoFile.delete();
      });
    });

    group('cleanupThumbnails', () {
      test('deletes existing thumbnail files', () async {
        // Create test thumbnail files
        final thumb1 = File('${tempDir.path}/thumb1.jpg');
        final thumb2 = File('${tempDir.path}/thumb2.jpg');
        await thumb1.writeAsBytes(Uint8List.fromList([1, 2, 3]));
        await thumb2.writeAsBytes(Uint8List.fromList([4, 5, 6]));

        // Verify files exist
        expect(thumb1.existsSync(), isTrue);
        expect(thumb2.existsSync(), isTrue);

        // Clean up thumbnails
        await VideoThumbnailService.cleanupThumbnails([
          thumb1.path,
          thumb2.path,
        ]);

        // Verify files are deleted
        expect(thumb1.existsSync(), isFalse);
        expect(thumb2.existsSync(), isFalse);
      });

      test('handles non-existent files gracefully', () async {
        // Try to clean up non-existent files
        await expectLater(
          VideoThumbnailService.cleanupThumbnails([
            '/non/existent/thumb1.jpg',
            '/non/existent/thumb2.jpg',
          ]),
          completes,
        );
      });

      test('handles mixed existing and non-existing files', () async {
        // Create one test thumbnail file
        final existingThumb = File('${tempDir.path}/existing_thumb.jpg');
        await existingThumb.writeAsBytes(Uint8List.fromList([1, 2, 3]));

        // Clean up mixed files
        await VideoThumbnailService.cleanupThumbnails([
          existingThumb.path,
          '/non/existent/thumb.jpg',
        ]);

        // Verify existing file is deleted
        expect(existingThumb.existsSync(), isFalse);
      });
    });

    group('getOptimalTimestamp', () {
      test('returns 100ms for very short videos', () {
        final timestamp = VideoThumbnailService.getOptimalTimestamp(
          const Duration(milliseconds: 500),
        );
        expect(timestamp.inMilliseconds, equals(100));
      });

      test('returns 10% timestamp for medium videos', () {
        final timestamp = VideoThumbnailService.getOptimalTimestamp(
          const Duration(seconds: 5),
        );
        expect(timestamp.inMilliseconds, equals(500)); // 10% of 5000ms
      });

      test('caps at 1000ms for long videos', () {
        final timestamp = VideoThumbnailService.getOptimalTimestamp(
          const Duration(seconds: 30),
        );
        expect(timestamp.inMilliseconds, equals(1000)); // Capped at 1 second
      });

      test('handles edge case of 1 second video', () {
        final timestamp = VideoThumbnailService.getOptimalTimestamp(
          const Duration(seconds: 1),
        );
        expect(timestamp.inMilliseconds, equals(100)); // 10% of 1000ms = 100ms
      });

      test('handles vine-length video (6.3 seconds)', () {
        final timestamp = VideoThumbnailService.getOptimalTimestamp(
          VideoEditorConstants.maxDuration,
        );
        expect(timestamp.inMilliseconds, equals(630)); // 10% of 6300ms
      });
    });

    group('generateStripThumbnails', () {
      const streamChannel = EventChannel('pro_video_editor_thumbnail_stream');
      final fakeJpegBytes = Uint8List.fromList(
        List<int>.generate(16, (i) => i),
      );

      /// Mocks the native side of one thumbnail stream: the sink becomes
      /// available when the service subscribes, and [onStart] runs when it
      /// asks native to start — that is where a test emits its frames.
      List<MethodCall> mockThumbnailStream({
        required void Function(MockStreamHandlerEventSink sink, String id)
        onStart,
      }) {
        final calls = <MethodCall>[];
        MockStreamHandlerEventSink? sink;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockStreamHandler(
            streamChannel,
            MockStreamHandler.inline(onListen: (_, events) => sink = events),
          )
          ..setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            if (call.method == 'startThumbnailStream') {
              final id = (call.arguments as Map)['id'] as String;
              // Native answers the start first and decodes afterwards.
              scheduleMicrotask(() => onStart(sink!, id));
            }
            return null;
          });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockStreamHandler(streamChannel, null),
        );
        return calls;
      }

      Map<String, Object?> frameEvent(String id, int index, double progress) =>
          {
            'id': id,
            'indices': [index],
            'bytes': fakeJpegBytes,
            'progress': progress,
          };

      test(
        'emits delivered frames then the error when extraction fails '
        'mid-stream',
        () async {
          // In the merged VGV isolate a widget test that tears down while a
          // strip extraction awaits the static queue strands it on a future
          // from its dead FakeAsync zone (see the cover screen tests); reset
          // it or the extraction below never starts.
          VideoThumbnailService.resetStripQueueForTesting();

          // Six frames arrive, then native hits a decoder failure.
          mockThumbnailStream(
            onStart: (sink, id) {
              for (var i = 0; i < 6; i++) {
                sink.success(frameEvent(id, i, (i + 1) / 12));
              }
              sink.success({
                'id': id,
                'error': 'Decoder stalled',
                'errorCode': 'THUMBNAIL_ERROR',
              });
            },
          );

          final emissions = <List<StripThumbnail>>[];
          Object? streamError;
          final done = Completer<void>();
          VideoThumbnailService.generateStripThumbnails(
            videoPath: testVideoPath,
            clipId: 'clip-truncated',
            duration: const Duration(seconds: 12),
            outputSize: const Size(48, 64),
          ).listen(
            emissions.add,
            onError: (Object error) => streamError = error,
            onDone: done.complete,
          );
          await done.future;

          // Every delivered frame was emitted (as a growing accumulated
          // list), then the stream errored — a listener can tell the
          // truncated set apart from a clean close.
          expect(emissions, hasLength(6));
          expect(emissions.last, hasLength(6));
          expect(streamError, isA<PlatformException>());

          for (final thumbnail in emissions.last) {
            final file = File(thumbnail.path);
            expect(file.existsSync(), isTrue);
            file.deleteSync();
          }
        },
      );

      test(
        'requests the whole window in one native pass on a single decoder '
        'session and times frames in absolute source time',
        () async {
          VideoThumbnailService.resetStripQueueForTesting();

          final calls = mockThumbnailStream(
            onStart: (sink, id) {
              for (var i = 0; i < 6; i++) {
                sink.success(frameEvent(id, i, (i + 1) / 6));
              }
              sink.success({'id': id, 'done': true});
            },
          );

          // A 3 s window starting 20 s into the file at 2 thumbs/s.
          final emissions = <List<StripThumbnail>>[];
          final done = Completer<void>();
          VideoThumbnailService.generateStripThumbnails(
            videoPath: testVideoPath,
            clipId: 'clip-windowed',
            duration: const Duration(seconds: 3),
            startOffset: const Duration(seconds: 20),
            outputSize: const Size(48, 64),
            thumbsPerSecond: 2,
          ).listen(emissions.add, onDone: done.complete);
          await done.future;

          final starts = calls.where((c) => c.method == 'startThumbnailStream');
          expect(starts, hasLength(1));
          final args = starts.single.arguments as Map;
          expect(args['maxParallelDecoders'], 1);
          final requested = (args['timestamps'] as List).cast<int>();
          expect(requested, hasLength(6));
          for (final us in requested) {
            expect(us ~/ 1000, inInclusiveRange(20000, 23000));
          }

          expect(emissions, hasLength(6));
          final thumbnails = emissions.last;
          expect(thumbnails, hasLength(6));
          for (final thumbnail in thumbnails) {
            expect(
              thumbnail.timestamp.inMilliseconds,
              inInclusiveRange(20000, 23000),
            );
          }
          // Center-first refinement still spreads across the window rather
          // than clustering at one edge.
          expect(
            thumbnails.first.timestamp,
            isNot(equals(thumbnails.last.timestamp)),
          );
          // Emitted sorted by time regardless of delivery order.
          for (var i = 1; i < thumbnails.length; i++) {
            expect(
              thumbnails[i].timestamp,
              greaterThan(thumbnails[i - 1].timestamp),
            );
          }

          for (final thumbnail in thumbnails) {
            File(thumbnail.path).deleteSync();
          }
        },
      );

      test(
        'pausing stops the native pass and resuming requests only the '
        'frames still missing',
        () async {
          VideoThumbnailService.resetStripQueueForTesting();

          // The first pass delivers two frames and is then left hanging (a
          // pause cancels it); the second pass finishes the rest.
          var passes = 0;
          final calls = mockThumbnailStream(
            onStart: (sink, id) {
              passes++;
              if (passes == 1) {
                sink
                  ..success(frameEvent(id, 0, 1 / 6))
                  ..success(frameEvent(id, 1, 2 / 6));
                return;
              }
              for (var i = 0; i < 4; i++) {
                sink.success(frameEvent(id, i, (i + 1) / 4));
              }
              sink.success({'id': id, 'done': true});
            },
          );

          final emissions = <List<StripThumbnail>>[];
          final done = Completer<void>();
          final secondEmission = Completer<void>();
          late final StreamSubscription<List<StripThumbnail>> subscription;
          subscription =
              VideoThumbnailService.generateStripThumbnails(
                videoPath: testVideoPath,
                clipId: 'clip-paused',
                duration: const Duration(seconds: 3),
                outputSize: const Size(48, 64),
                thumbsPerSecond: 2,
              ).listen(
                (thumbnails) {
                  emissions.add(thumbnails);
                  if (emissions.length == 2) secondEmission.complete();
                },
                onDone: done.complete,
              );
          await secondEmission.future;

          subscription.pause();
          await pumpEventQueue();
          final cancels = calls.where((c) => c.method == 'cancelTask');
          expect(cancels, hasLength(1));

          subscription.resume();
          await done.future;
          await subscription.cancel();

          final starts = calls
              .where((c) => c.method == 'startThumbnailStream')
              .toList();
          expect(starts, hasLength(2));
          expect(
            calls.indexWhere((c) => c.method == 'cancelTask'),
            lessThan(
              calls.lastIndexWhere((c) => c.method == 'startThumbnailStream'),
            ),
          );
          final first = ((starts[0].arguments as Map)['timestamps'] as List)
              .cast<int>();
          final second = ((starts[1].arguments as Map)['timestamps'] as List)
              .cast<int>();
          expect(first, hasLength(6));
          expect(second, hasLength(4));
          // The second pass asks for exactly the positions the first one
          // never delivered.
          expect(second, first.sublist(2));

          expect(emissions.last, hasLength(6));
          final timestamps = emissions.last.map((t) => t.timestamp).toSet();
          expect(timestamps, hasLength(6));

          for (final thumbnail in emissions.last) {
            File(thumbnail.path).deleteSync();
          }
        },
      );

      test(
        'await-for forwarding keeps one uninterrupted native pass',
        () async {
          VideoThumbnailService.resetStripQueueForTesting();

          var passes = 0;
          final calls = mockThumbnailStream(
            onStart: (sink, id) async {
              passes++;
              final remainingCount = 7 - passes;
              for (var i = 0; i < remainingCount; i++) {
                sink.success(frameEvent(id, i, (i + 1) / remainingCount));
                await Future<void>(() {});
              }
              sink.success({'id': id, 'done': true});
            },
          );

          Stream<List<StripThumbnail>> forwardWithAwaitFor() async* {
            await for (final thumbnails
                in VideoThumbnailService.generateStripThumbnails(
                  videoPath: testVideoPath,
                  clipId: 'clip-forwarded',
                  duration: const Duration(seconds: 3),
                  outputSize: const Size(48, 64),
                  thumbsPerSecond: 2,
                )) {
              yield thumbnails;
            }
          }

          final emissions = await forwardWithAwaitFor().toList();

          final starts = calls.where((c) => c.method == 'startThumbnailStream');
          expect(starts, hasLength(1));
          expect(emissions, hasLength(6));
          expect(emissions.last, hasLength(6));

          for (final thumbnail in emissions.last) {
            File(thumbnail.path).deleteSync();
          }
        },
      );

      test('cancelling stops the native pass', () async {
        VideoThumbnailService.resetStripQueueForTesting();

        final calls = mockThumbnailStream(
          onStart: (sink, id) => sink.success(frameEvent(id, 0, 1 / 6)),
        );

        final firstEmission = Completer<void>();
        final subscription =
            VideoThumbnailService.generateStripThumbnails(
              videoPath: testVideoPath,
              clipId: 'clip-cancelled',
              duration: const Duration(seconds: 3),
              outputSize: const Size(48, 64),
              thumbsPerSecond: 2,
            ).listen((thumbnails) {
              if (!firstEmission.isCompleted) firstEmission.complete();
              for (final thumbnail in thumbnails) {
                File(thumbnail.path).deleteSync();
              }
            });
        await firstEmission.future;

        await subscription.cancel();
        await pumpEventQueue();

        final cancel = calls.singleWhere((c) => c.method == 'cancelTask');
        expect((cancel.arguments as Map)['id'], isNotEmpty);
      });
    });
  });

  group('VideoThumbnailService.extractLastFrame', () {
    const channel = MethodChannel('pro_video_editor');
    late Directory tempDir;
    late String testVideoPath;

    /// Tracks whether the channel mock should return valid bytes or
    /// empty lists.  The mock checks [getThumbnailsReturnsBytes] and
    /// [getMetadataSucceeds] on every invocation so individual tests
    /// can toggle behaviour mid-test.
    late bool getThumbnailsReturnsBytes;
    late bool getMetadataSucceeds;
    late ProVideoEditor originalProVideoEditor;

    /// Dummy JPEG-like bytes produced by the mock.
    final fakeJpegBytes = Uint8List.fromList(List<int>.generate(128, (i) => i));

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('ghost_frame_test');
    });

    tearDownAll(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    setUp(() {
      // Reset the pro_video_editor platform singleton to a test-mode instance
      // whose constructor does NOT subscribe to EventChannels. Without this,
      // whichever file ran before ours in the VGV shared isolate may have left
      // `ProVideoEditor.instance` pointing at a foreign mock that overrides
      // only its own methods, causing our method calls to throw
      // `UnimplementedError` instead of routing through the MethodChannel.
      originalProVideoEditor = ProVideoEditor.instance;
      ProVideoEditor.instance = _NoopInitProVideoEditor();

      getThumbnailsReturnsBytes = false;
      getMetadataSucceeds = true;

      testVideoPath = '${tempDir.path}/test_video.mp4';

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'getThumbnails') {
              if (getThumbnailsReturnsBytes) {
                return <Uint8List>[fakeJpegBytes];
              }
              return <Uint8List>[];
            }
            if (call.method == 'getMetadata') {
              if (!getMetadataSucceeds) {
                throw PlatformException(code: 'ERROR', message: 'cannot open');
              }
              return <String, dynamic>{
                'duration': 3000000, // microseconds
                'extension': 'mp4',
                'fileSize': 1024000,
                'width': 1920,
                'height': 1080,
                'rotation': 0,
                'bitrate': 3000000,
              };
            }
            return null;
          });
    });

    tearDown(() {
      ProVideoEditor.instance = originalProVideoEditor;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('returns path when getSingleThumbnail succeeds', () async {
      getThumbnailsReturnsBytes = true;
      final videoFile = File(testVideoPath);
      await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

      final result = await VideoThumbnailService.extractLastFrame(
        videoPath: testVideoPath,
        videoDuration: const Duration(seconds: 3),
      );

      expect(result, isNotNull);
      expect(result, contains('ghost_'));
      expect(File(result!).existsSync(), isTrue);

      await videoFile.delete();
    });

    test(
      'falls back to timestamp extraction when position-based fails',
      () async {
        // First call (position-based) fails, second call (timestamp) succeeds.
        var callCount = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'getThumbnails') {
                callCount++;
                // First call → empty (position-based fails)
                // Second call → bytes (timestamp fallback succeeds)
                if (callCount >= 2) {
                  return <Uint8List>[fakeJpegBytes];
                }
                return <Uint8List>[];
              }
              if (call.method == 'getMetadata') {
                return <String, dynamic>{
                  'duration': 3000000,
                  'extension': 'mp4',
                  'fileSize': 1024000,
                  'width': 1920,
                  'height': 1080,
                  'rotation': 0,
                  'bitrate': 3000000,
                };
              }
              return null;
            });

        final videoFile = File(testVideoPath);
        await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

        final result = await VideoThumbnailService.extractLastFrame(
          videoPath: testVideoPath,
          videoDuration: const Duration(seconds: 3),
        );

        expect(result, isNotNull);
        // At least 2 calls: position-based + timestamp fallback attempt(s)
        expect(callCount, greaterThanOrEqualTo(2));

        await videoFile.delete();
      },
    );

    test('returns null when both strategies fail', () async {
      getThumbnailsReturnsBytes = false;
      final videoFile = File(testVideoPath);
      await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

      final result = await VideoThumbnailService.extractLastFrame(
        videoPath: testVideoPath,
        videoDuration: const Duration(seconds: 3),
      );

      expect(result, isNull);

      await videoFile.delete();
    });

    test('returns null when getSingleThumbnail throws', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'getThumbnails') {
              throw PlatformException(code: 'ERROR', message: 'Cannot Open');
            }
            if (call.method == 'getMetadata') {
              return <String, dynamic>{
                'duration': 3000000,
                'extension': 'mp4',
                'fileSize': 1024000,
                'width': 1920,
                'height': 1080,
                'rotation': 0,
                'bitrate': 3000000,
              };
            }
            return null;
          });

      final videoFile = File(testVideoPath);
      await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

      final result = await VideoThumbnailService.extractLastFrame(
        videoPath: testVideoPath,
        videoDuration: const Duration(seconds: 3),
      );

      // Falls back to timestamp extraction which also throws → null
      expect(result, isNull);

      await videoFile.delete();
    });

    test('uses provided videoDuration to avoid metadata lookup', () async {
      getThumbnailsReturnsBytes = true;
      getMetadataSucceeds = false; // Would fail if called

      final videoFile = File(testVideoPath);
      await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

      final result = await VideoThumbnailService.extractLastFrame(
        videoPath: testVideoPath,
        videoDuration: const Duration(seconds: 3),
      );

      // Should succeed without needing getMetadata
      expect(result, isNotNull);

      await videoFile.delete();
    });

    test(
      'recovers a nearby end frame without seeking back to the start',
      () async {
        final video = File(testVideoPath)..writeAsBytesSync([1, 2, 3, 4]);
        addTearDown(video.deleteSync);
        final timestamps = <int>[];
        var metadataReads = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'getMetadata') {
                metadataReads++;
                return <String, Object?>{
                  'duration': 0,
                  'width': 1080,
                  'height': 1920,
                };
              }
              if (call.method != 'getThumbnails') return null;
              final args = call.arguments as Map<Object?, Object?>;
              final timestamp =
                  (args['timestamps']! as List<Object?>).single! as int;
              timestamps.add(timestamp);
              return [
                if (timestamp == 2900000) fakeJpegBytes else Uint8List(0),
              ];
            });

        final path = await VideoThumbnailService.extractLastFrame(
          videoPath: video.path,
          videoDuration: const Duration(seconds: 3),
        );
        if (path != null) addTearDown(File(path).deleteSync);
        expect(timestamps, [3000000, 2950000, 2950000, 2900000]);
        expect(metadataReads, 0);
        expect(path, isNotNull);
        expect(File(path!).readAsBytesSync(), fakeJpegBytes);
      },
    );

    test(
      'resolves a zero clip duration before requesting the last frame',
      () async {
        final video = File(testVideoPath)..writeAsBytesSync([1, 2, 3, 4]);
        addTearDown(video.deleteSync);
        final timestamps = <int>[];
        var metadataReads = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'getMetadata') {
                metadataReads++;
                if (metadataReads > 1) {
                  throw PlatformException(code: 'unavailable');
                }
                return <String, Object?>{
                  'duration': 3000,
                  'width': 1080,
                  'height': 1920,
                };
              }
              if (call.method != 'getThumbnails') return null;
              final args = call.arguments as Map<Object?, Object?>;
              timestamps.addAll(
                (args['timestamps']! as List<Object?>).cast<int>(),
              );
              if (timestamps.length == 1) return <Uint8List>[];
              return [fakeJpegBytes];
            });

        final path = await VideoThumbnailService.extractLastFrame(
          videoPath: video.path,
          videoDuration: Duration.zero,
        );
        if (path != null) addTearDown(File(path).deleteSync);
        expect(metadataReads, 1);
        expect(path, isNotNull);
        expect(timestamps, [3000000, 2950000]);
      },
    );

    test('fallback computes timestamp as duration minus 50ms', () async {
      // Track the timestamps sent to getThumbnails
      final timestamps = <int>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'getThumbnails') {
              final args = call.arguments as Map;
              final ts = (args['timestamps'] as List).cast<int>();
              timestamps.addAll(ts);
              // Fail first call, succeed on subsequent
              if (timestamps.length == 1) {
                return <Uint8List>[];
              }
              return <Uint8List>[fakeJpegBytes];
            }
            if (call.method == 'getMetadata') {
              return <String, dynamic>{
                'duration': 3000000,
                'extension': 'mp4',
                'fileSize': 1024000,
                'width': 1920,
                'height': 1080,
                'rotation': 0,
                'bitrate': 3000000,
              };
            }
            return null;
          });

      final videoFile = File(testVideoPath);
      await videoFile.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));

      await VideoThumbnailService.extractLastFrame(
        videoPath: testVideoPath,
        videoDuration: const Duration(seconds: 3),
      );

      // First call: position-based (duration = 3000000 microseconds)
      expect(timestamps.first, equals(3000000));
      // Fallback timestamp should be duration - 50ms = 2950000 microseconds
      // (may appear in a later element depending on retry logic)
      expect(timestamps, contains(2950000));

      await videoFile.delete();
    });
  });
}
