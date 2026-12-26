import 'dart:async';
import 'dart:io';

import 'package:flash_detector/flash_detector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/services/video_publish/flash_check_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group(FlashCheckService, () {
    const width = 16;
    const height = 28;
    const fps = 30;
    final video = EditorVideo.file(File('/tmp/render.mp4'));

    ColorFrame frame(int index, int level) => ColorFrame(
      time: Duration(microseconds: index * 1000000 ~/ fps),
      width: width,
      height: height,
      bytes: Uint8List(width * height * 3)
        ..fillRange(0, width * height * 3, level),
      progress: index / (2 * fps),
    );

    /// Two seconds of the whole picture switching between black and white
    /// [hz] times a second.
    Stream<ColorFrame> strobe(int hz) => Stream.fromIterable([
      for (var i = 0; i < 2 * fps; i++)
        frame(i, (i * 2 * hz ~/ fps).isEven ? 255 : 0),
    ]);

    group('check', () {
      test('flags a full-frame strobe of 5 Hz', () async {
        final service = FlashCheckService(readFrames: (_) => strobe(5));

        expect(
          await service.check(video),
          const ClipFlashCheck(kind: FlashKind.general),
        );
      });

      test('passes a strobe of 2 Hz', () async {
        final service = FlashCheckService(readFrames: (_) => strobe(2));

        expect(await service.check(video), const ClipFlashCheck());
      });

      test('flags a short clip that flashes too often as it loops', () async {
        final service = FlashCheckService(
          readFrames: (_) => Stream.fromIterable([
            for (var i = 0; i < 6; i++) frame(i, i < 3 ? 255 : 0),
          ]),
        );

        expect(
          await service.check(video),
          const ClipFlashCheck(kind: FlashKind.general),
        );
      });

      test('marks a check whose classifier passed over a changing '
          'picture', () async {
        // A bright block that jumps to a new place every third frame, as
        // stop-motion does.
        Uint8List picture(int i) {
          final bytes = Uint8List(width * height * 3)
            ..fillRange(0, width * height * 3, 60);
          final top = (i ~/ 3) * 5 % (height - 10);
          for (var y = top; y < top + 10; y++) {
            for (var x = 2; x < 14; x++) {
              bytes.setAll((y * width + x) * 3, const [220, 200, 150]);
            }
          }
          return bytes;
        }

        final service = FlashCheckService(
          readFrames: (_) => Stream.fromIterable([
            for (var i = 0; i < 2 * fps; i++)
              ColorFrame(
                time: Duration(microseconds: i * 1000000 ~/ fps),
                width: width,
                height: height,
                bytes: picture(i),
                progress: i / (2 * fps),
              ),
          ]),
        );

        expect(
          await service.check(video),
          const ClipFlashCheck(passedOver: true),
        );
      });

      test('throws for a video without frames', () async {
        final service = FlashCheckService(
          readFrames: (_) => const Stream.empty(),
        );

        await expectLater(service.check(video), throwsStateError);
      });

      test('reads small frames of the video, one decoder at a time', () async {
        final configs = <ColorFrameConfigs>[];
        final service = FlashCheckService(
          readFrames: (value) {
            configs.add(value);
            return strobe(2);
          },
        );

        await service.check(video);

        expect(configs, hasLength(1));
        expect(configs.single.video, same(video));
        expect(configs.single.outputSize, FlashCheckService.analysisSize);
        expect(configs.single.maxParallelDecoders, 1);
      });

      test('returns null once cancelled', () async {
        final service = FlashCheckService(readFrames: (_) => strobe(5));

        expect(await service.check(video, isCancelled: () => true), isNull);
      });

      test('throws what the decoding throws', () async {
        final service = FlashCheckService(
          readFrames: (_) => Stream.error(PlatformException(code: 'DECODE')),
        );

        await expectLater(
          service.check(video),
          throwsA(isA<PlatformException>()),
        );
      });
    });

    test('throws once when the worker fails while frames still come', () async {
      final reading = Completer<void>();
      final service = FlashCheckService(
        readFrames: (_) async* {
          yield frame(1, 0);
          // Not after the frame before it, which the detector refuses.
          yield frame(0, 0);
          await reading.future;
        },
      );

      final check = service.check(video);
      // The worker reports while the video is still being read. An error
      // nobody listens for yet would fail this test on its own.
      await pumpEventQueue(times: 2000);
      reading.complete();

      await expectLater(check, throwsStateError);
    });

    group('measureDraft', () {
      DivineVideoDraft draft({ClipFlashCheck? check, bool withVideo = true}) {
        final render = withVideo
            ? DivineVideoClip(
                id: 'render',
                video: video,
                duration: const Duration(seconds: 2),
                recordedAt: DateTime(2026),
                targetAspectRatio: model.AspectRatio.vertical,
                originalAspectRatio: 9 / 16,
                flashCheck: check,
              )
            : DivineVideoClip(
                id: 'frames',
                stopMotionFrames: const [
                  StopMotionClipFrame(
                    path: '/tmp/frame.jpg',
                    duration: Duration(milliseconds: 83),
                  ),
                ],
                duration: const Duration(milliseconds: 83),
                recordedAt: DateTime(2026),
                targetAspectRatio: model.AspectRatio.vertical,
                originalAspectRatio: 9 / 16,
              );
        return DivineVideoDraft.create(
          clips: [render],
          title: '',
          description: '',
          hashtags: const {},
          selectedApproach: 'test',
          id: 'draft',
          finalRenderedClip: render,
        );
      }

      test('stores the check of the render on the draft', () async {
        final read = <EditorVideo>[];
        final service = FlashCheckService(
          readFrames: (value) {
            read.add(value.video);
            return strobe(5);
          },
        );

        final measured = await service.measureDraft(draft());

        expect(
          measured.finalRenderedClip?.flashCheck,
          const ClipFlashCheck(kind: FlashKind.general),
        );
        expect(read, [same(video)]);
      });

      test('measures again a render checked by an older version', () async {
        final service = FlashCheckService(readFrames: (_) => strobe(2));

        final measured = await service.measureDraft(
          draft(check: const ClipFlashCheck(kind: FlashKind.red, version: 0)),
        );

        expect(measured.finalRenderedClip?.flashCheck, const ClipFlashCheck());
      });

      test('reads nothing for a render with a current check, or without a '
          'video file', () async {
        var reads = 0;
        final service = FlashCheckService(
          readFrames: (_) {
            reads++;
            return strobe(5);
          },
        );
        final checked = draft(check: const ClipFlashCheck());
        final frames = draft(withVideo: false);

        expect(await service.measureDraft(checked), same(checked));
        expect(await service.measureDraft(frames), same(frames));
        expect(reads, 0);
      });

      test('returns the draft unchanged when no frame could be read', () async {
        final service = FlashCheckService(
          readFrames: (_) => const Stream.empty(),
        );
        final unmeasured = draft();

        expect(await service.measureDraft(unmeasured), same(unmeasured));
      });

      test('returns the draft unchanged when the check fails', () async {
        final service = FlashCheckService(
          readFrames: (_) => Stream.error(PlatformException(code: 'DECODE')),
        );
        final unmeasured = draft();

        expect(await service.measureDraft(unmeasured), same(unmeasured));
      });
    });

    group('checkPublishedVideo', () {
      test(
        'resolves URL, downloads via cache, and flags flashing video',
        () async {
          final tempDir = Directory.systemTemp.createTempSync('flash_check_');
          addTearDown(() => tempDir.deleteSync(recursive: true));
          final cachedFile = File('${tempDir.path}/video.mp4')
            ..writeAsBytesSync(const [1, 2, 3]);

          String? resolvedInput;
          String? downloadedUrl;
          String? downloadedKey;
          EditorVideo? decodedVideo;

          final service = FlashCheckService(
            resolveVideoUrl: (url) async {
              resolvedInput = url;
              return 'https://cdn.example.com/resolved.mp4';
            },
            downloadVideo: ({required url, required cacheKey}) async {
              downloadedUrl = url;
              downloadedKey = cacheKey;
              return cachedFile;
            },
            readFrames: (configs) {
              decodedVideo = configs.video;
              return strobe(5);
            },
          );

          final result = await service.checkPublishedVideo(
            videoUrl: 'https://cdn.example.com/video.m3u8',
            cacheKey: 'event-123',
          );

          expect(result, const ClipFlashCheck(kind: FlashKind.general));
          expect(resolvedInput, 'https://cdn.example.com/video.m3u8');
          expect(downloadedUrl, 'https://cdn.example.com/resolved.mp4');
          expect(downloadedKey, 'event-123');
          expect(decodedVideo?.file?.path, cachedFile.path);
        },
      );

      test('passes a non-flashing published video via network when no '
          'downloader is configured', () async {
        EditorVideo? decodedVideo;
        final service = FlashCheckService(
          readFrames: (configs) {
            decodedVideo = configs.video;
            return strobe(2);
          },
        );

        final result = await service.checkPublishedVideo(
          videoUrl: 'https://cdn.example.com/safe.mp4',
        );

        expect(result, const ClipFlashCheck());
        expect(decodedVideo?.networkUrl, 'https://cdn.example.com/safe.mp4');
      });

      test('throws for non-HTTP or unresolved HLS URLs', () async {
        final service = FlashCheckService(readFrames: (_) => strobe(2));

        await expectLater(
          service.checkPublishedVideo(videoUrl: '/local/path.mp4'),
          throwsStateError,
        );
        await expectLater(
          service.checkPublishedVideo(
            videoUrl: 'https://cdn.example.com/playlist.m3u8',
          ),
          throwsStateError,
        );
      });

      test('throws when downloader returns null', () async {
        final service = FlashCheckService(
          downloadVideo: ({required url, required cacheKey}) async => null,
          readFrames: (_) => strobe(2),
        );

        await expectLater(
          service.checkPublishedVideo(
            videoUrl: 'https://cdn.example.com/video.mp4',
            cacheKey: 'event-123',
          ),
          throwsStateError,
        );
      });

      test('returns null when cancelled before or during download', () async {
        var cancelled = false;
        final service = FlashCheckService(
          downloadVideo: ({required url, required cacheKey}) async {
            cancelled = true;
            return null;
          },
          readFrames: (_) => strobe(5),
        );

        expect(
          await service.checkPublishedVideo(
            videoUrl: 'https://cdn.example.com/video.mp4',
            cacheKey: 'event-123',
            isCancelled: () => cancelled,
          ),
          isNull,
        );
      });
    });
  });
}
