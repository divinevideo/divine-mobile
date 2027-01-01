// ABOUTME: Tests for SeriesVideoSaveService: the order and length the episodes
// ABOUTME: are joined with, the watermark, failures and cancelling.

import 'dart:async';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/services/series_episode_files.dart';
import 'package:openvine/services/series_video_save_service.dart';
import 'package:openvine/services/video_file_fetcher.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../helpers/test_pubkeys.dart';
import '../mocks/mock_path_provider_platform.dart';

class _MockVideoFileFetcher extends Mock implements VideoFileFetcher {}

class _MockGallerySaveService extends Mock implements GallerySaveService {}

class _MockC2paSigningService extends Mock implements C2paSigningService {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

VideoMetadata _metadata({Duration? audio, Size size = const Size(720, 1280)}) =>
    VideoMetadata(
      duration: const Duration(seconds: 6),
      audioDuration: audio,
      extension: 'mp4',
      fileSize: 1024,
      resolution: size,
      rotation: 0,
      bitrate: 1_000_000,
    );

/// Renders by writing the output file, and keeps what it was asked for.
class _FakeProVideoEditor extends ProVideoEditor {
  final metadata = <String, VideoMetadata>{};
  final renders = <VideoRenderData>[];

  /// Holds the render until it completes, as a native one takes its time.
  Completer<void>? held;
  final started = Completer<void>();

  @override
  void initializeStream() {}

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async => metadata[p.basename(value.file!.path)] ?? _metadata();

  @override
  Future<String> renderVideoToFile(
    String filePath,
    VideoRenderData value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    renders.add(value);
    started.complete();
    progressCtrl
      ..add(ProgressModel(id: value.id, progress: 0.5))
      ..add(const ProgressModel(id: 'another-render', progress: 0.9));
    await held?.future;
    File(filePath).writeAsStringSync('joined');
    return filePath;
  }

  @override
  Future<void> cancel(String taskId) async {
    if (renders.any((render) => render.id == taskId)) {
      held?.completeError(const RenderCanceledException());
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(SeriesVideoSaveService, () {
    const taskId = 'series-task';

    late _MockVideoFileFetcher videoFiles;
    late _MockGallerySaveService gallerySaveService;
    late _MockC2paSigningService c2paSigningService;
    late _FakeProVideoEditor editor;
    late SeriesVideoSaveService service;
    late Directory tempDir;
    late ProVideoEditor originalEditor;
    late PathProviderPlatform originalPathProvider;

    final episodes = [
      for (var number = 1; number <= 5; number++)
        VideoEvent(
          id: '$number' * 64,
          pubkey: syntheticTestPubkey,
          createdAt: 1767225600,
          content: '',
          timestamp: DateTime(2026),
        ),
    ];

    File fileOf(VideoEvent episode) =>
        File('${tempDir.path}/episode-${episode.id[0]}.mp4');

    setUpAll(() {
      registerFallbackValue(_FakeVideoEvent());
      registerFallbackValue(EditorVideo.file('/tmp/fallback.mp4'));
    });

    setUp(() {
      videoFiles = _MockVideoFileFetcher();
      gallerySaveService = _MockGallerySaveService();
      c2paSigningService = _MockC2paSigningService();
      service = SeriesVideoSaveService(
        videoFiles: videoFiles,
        gallerySaveService: gallerySaveService,
        c2paSigningService: c2paSigningService,
      );
      tempDir = Directory.systemTemp.createTempSync('series_video_save_test_');
      originalPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setTemporaryPath(tempDir.path);
      originalEditor = ProVideoEditor.instance;
      ProVideoEditor.instance = editor = _FakeProVideoEditor();
      when(() => videoFiles.fetch(any())).thenAnswer(
        (invocation) async =>
            fileOf(invocation.positionalArguments.single as VideoEvent),
      );
      when(
        () => c2paSigningService.signEditInPlace(
          outputPath: any(named: 'outputPath'),
          sources: any(named: 'sources'),
        ),
      ).thenAnswer(
        (_) async =>
            const C2paSigningResult(signedFilePath: '', success: false),
      );
    });

    tearDown(() {
      ProVideoEditor.instance = originalEditor;
      PathProviderPlatform.instance = originalPathProvider;
      tempDir.deleteSync(recursive: true);
    });

    Future<String> join({
      String? watermarkText,
      void Function(int count)? onDownloaded,
      void Function(double progress)? onJoined,
      bool Function()? isCancelled,
    }) => service.join(
      episodes: episodes,
      taskId: taskId,
      watermarkText: watermarkText,
      onDownloaded: onDownloaded ?? (_) {},
      onJoined: onJoined ?? (_) {},
      isCancelled: isCancelled ?? () => false,
    );

    group('join', () {
      test('joins the episodes in the order of the series, whichever '
          'downloads first', () async {
        final first = Completer<File>();
        when(
          () => videoFiles.fetch(episodes.first),
        ).thenAnswer((_) => first.future);
        final downloaded = <int>[];

        final joined = join(
          onDownloaded: (count) {
            downloaded.add(count);
            // Every other episode is on disk by now.
            if (count == 4) first.complete(fileOf(episodes.first));
          },
        );
        final path = await joined;

        expect(File(path).readAsStringSync(), 'joined');
        expect(p.dirname(path), tempDir.path);
        expect(downloaded, [1, 2, 3, 4, 5]);
        expect(
          [
            for (final segment in editor.renders.single.videoSegments!)
              segment.video.file!.path,
          ],
          [for (final episode in episodes) fileOf(episode).path],
        );
      });

      test('ends an episode where its sound ends', () async {
        editor.metadata['episode-2.mp4'] = _metadata(
          audio: const Duration(milliseconds: 5900),
        );

        await join();

        expect(
          [
            for (final segment in editor.renders.single.videoSegments!)
              segment.endTime,
          ],
          [null, const Duration(milliseconds: 5900), null, null, null],
        );
      });

      test('puts an episode of another shape in the middle of a portrait '
          'frame, with the watermark over that frame', () async {
        // The square one is the widest, and still does not set the frame.
        editor.metadata['episode-1.mp4'] = _metadata(
          size: const Size(1080, 1080),
        );
        editor.metadata['episode-2.mp4'] = _metadata(
          size: const Size(404, 720),
        );

        await join(watermarkText: '@creator');

        final render = editor.renders.single;
        expect(render.videoSegments, isNull);
        expect(render.imageLayers, hasLength(1));
        final composition = render.composition!;
        expect(composition.canvasSize, const Size(720, 1280));
        final layer = composition.layers.single;
        expect(layer.transform?.size, const Size(720, 1280));
        expect(layer.transform?.fit, SegmentFit.contain);
        expect(
          [for (final segment in layer.clips) segment.video.file!.path],
          [for (final episode in episodes) fileOf(episode).path],
        );
      });

      for (final (platform, frameRate) in const [
        // iOS Photos plays a faster video as slow motion.
        (TargetPlatform.iOS, 60),
        // Android needs no cap.
        (TargetPlatform.android, null),
      ]) {
        test('caps the frame rate at $frameRate on ${platform.name}', () async {
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);

          await join();

          expect(editor.renders.single.maxFrameRate, frameRate);
        });
      }

      test('adds the watermark only when it is asked for', () async {
        await join();
        expect(editor.renders.single.imageLayers, isNull);

        ProVideoEditor.instance = editor = _FakeProVideoEditor();
        await join(watermarkText: '@creator');
        expect(editor.renders.single.imageLayers, hasLength(1));
      });

      test('reports how far its own render is', () async {
        editor.held = Completer<void>();
        final reported = Completer<double>();

        final joined = join(onJoined: reported.complete);

        expect(await reported.future, 0.5);
        editor.held!.complete();
        await joined;
      });

      test('names every episode as a source of the signed video', () async {
        final path = await join();

        final sources =
            verify(
                  () => c2paSigningService.signEditInPlace(
                    outputPath: path,
                    sources: captureAny(named: 'sources'),
                  ),
                ).captured.single
                as List<C2paEditSource>;
        expect(
          [for (final source in sources) source.path],
          [for (final episode in episodes) fileOf(episode).path],
        );
      });

      test('fails without rendering when an episode cannot be '
          'downloaded', () async {
        when(
          () => videoFiles.fetch(episodes[1]),
        ).thenAnswer((_) async => null);

        await expectLater(
          join(),
          throwsA(
            isA<SeriesEpisodeUnavailableException>().having(
              (error) => error.videoId,
              'videoId',
              episodes[1].id,
            ),
          ),
        );
        expect(editor.renders, isEmpty);
      });

      test('stops downloading once it is cancelled', () async {
        var cancelled = false;

        await expectLater(
          join(
            onDownloaded: (_) => cancelled = true,
            isCancelled: () => cancelled,
          ),
          throwsA(isA<SeriesVideoCancelledException>()),
        );
        verifyNever(() => videoFiles.fetch(episodes.last));
        expect(editor.renders, isEmpty);
      });
    });

    group('cancel', () {
      test('stops the render', () async {
        editor.held = Completer<void>();
        final joined = expectLater(
          join(),
          throwsA(isA<SeriesVideoCancelledException>()),
        );
        await editor.started.future;

        await service.cancel(taskId);

        await joined;
      });
    });

    group('saveToGallery', () {
      test('hands the joined video to the gallery', () async {
        when(
          () => gallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveSuccess());

        final result = await service.saveToGallery('/tmp/joined.mp4');

        expect(result, isA<GallerySaveSuccess>());
        final saved =
            verify(
                  () => gallerySaveService.saveVideoToGallery(captureAny()),
                ).captured.single
                as EditorVideo;
        expect(saved.file!.path, '/tmp/joined.mp4');
      });
    });
  });
}
