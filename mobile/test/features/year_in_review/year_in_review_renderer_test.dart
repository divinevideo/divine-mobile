// ABOUTME: Exercises recap composition, source audio, and temporary files.

import 'dart:async';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:media_cache/media_cache.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:path/path.dart' as p;
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(YearInReviewRenderer, () {
    late Directory temporary;
    late ProVideoEditor previousEditor;
    late _RecordingEditor editor;
    late bool previousUseBundledFonts;
    late YearInReviewRenderer renderer;

    YearInReviewRenderRequest request(List<YearInReviewRenderClip> clips) {
      return YearInReviewRenderRequest(
        title: 'Your 2026 in Loops',
        endTitle: 'Make yours',
        stats: const [
          YearInReviewRenderStat(value: '24', label: 'Divines posted'),
          YearInReviewRenderStat(value: '3,810', label: 'Unique viewers'),
          YearInReviewRenderStat(value: '286', label: 'Comments received'),
          YearInReviewRenderStat(value: '1,204', label: 'Likes received'),
        ],
        clips: clips,
      );
    }

    YearInReviewRenderClip clip(int rank, {bool includeAudio = false}) {
      return YearInReviewRenderClip(
        url: Uri.https('media.example.com', '/$rank.mp4'),
        title: 'No. $rank',
        includeAudio: includeAudio,
      );
    }

    setUp(() async {
      temporary = await Directory.systemTemp.createTemp('year_in_review_test_');
      previousUseBundledFonts = VineTheme.useBundledFonts;
      VineTheme.useBundledFonts = true;
      previousEditor = ProVideoEditor.instance;
      editor = _RecordingEditor();
      ProVideoEditor.instance = editor;
      renderer = YearInReviewRenderer(
        temporaryDirectory: () async => temporary,
        createDownloader: () => HttpCancellableDownloader(
          MockClient((request) async => http.Response(request.url.path, 200)),
        ),
      );
    });

    tearDown(() async {
      ProVideoEditor.instance = previousEditor;
      VineTheme.useBundledFonts = previousUseBundledFonts;
      await temporary.delete(recursive: true);
    });

    test(
      'exports the story and nine full clips in the supplied order',
      () async {
        final result = await renderer.render(
          request([
            for (var rank = 9; rank >= 1; rank--)
              clip(rank, includeAudio: rank == 1),
          ]),
        );

        expect(result.existsSync(), isTrue);
        expect(result.path, endsWith('.mp4'));
        expect(editor.cards, hasLength(2));
        expect(editor.cards.first.frames, hasLength(5));
        expect(
          editor.cards.first.frames.map((entry) => entry.duration),
          everyElement(const Duration(seconds: 3)),
        );
        expect(
          editor.cards.last.frames.single.duration,
          const Duration(seconds: 4),
        );
        final task = editor.tasks.single;
        final canvas = task.composition!;
        expect(canvas.canvasSize, const Size(720, 1280));
        final layer = canvas.layers.single;
        expect(layer.transform!.fit, SegmentFit.contain);
        expect(layer.clips, hasLength(11));
        final highlights = layer.clips.skip(1).take(9).toList();
        expect(highlights.first.timelineStart, const Duration(seconds: 15));
        expect(highlights.last.timelineStart, const Duration(seconds: 63));
        expect(
          highlights.map((v) => v.endTime),
          everyElement(const Duration(seconds: 6)),
        );
        expect(highlights.map((v) => v.volume), [...List.filled(8, 0.0), 1.0]);
        expect(editor.sourceContents, [
          for (var rank = 9; rank >= 1; rank--) '/$rank.mp4',
        ]);
        expect(task.endTime, const Duration(seconds: 73));
        expect(task.imageLayers, hasLength(9));
        expect(task.imageLayers!.last.startTime, const Duration(seconds: 63));
        expect(
          await temporary
              .list(recursive: true)
              .where((entry) => entry is File)
              .toList(),
          hasLength(1),
        );
      },
    );

    test('cancels the native export and removes partial files', () async {
      editor.holdRender = true;
      final rendering = renderer.render(request([clip(1)]));
      final failed = expectLater(
        rendering,
        throwsA(isA<RenderCanceledException>()),
      );
      await editor.started.future;

      await renderer.cancel();

      await failed;
      expect(await temporary.list().toList(), isEmpty);
    });

    test('removes its private files after a source download fails', () async {
      renderer = YearInReviewRenderer(
        temporaryDirectory: () async => temporary,
        createDownloader: () => HttpCancellableDownloader(
          MockClient((request) async => http.Response('missing', 404)),
        ),
      );

      await expectLater(
        renderer.render(request([clip(1)])),
        throwsA(isA<YearInReviewRenderException>()),
      );
      expect(await temporary.list().toList(), isEmpty);
      expect(editor.tasks, isEmpty);
    });
  });
}

class _RecordingEditor extends ProVideoEditor {
  final cards = <StopMotionRenderData>[];
  final tasks = <VideoRenderData>[];
  final sourceContents = <String>[];
  final started = Completer<void>();
  final cancelled = Completer<void>();
  bool holdRender = false;

  @override
  Stream<dynamic> initializeStream() => const Stream.empty();

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async {
    final name = p.basename(value.file!.path);
    return VideoMetadata(
      duration: switch (name) {
        'intro.mp4' => const Duration(seconds: 15),
        'outro.mp4' => const Duration(seconds: 4),
        _ => const Duration(seconds: 6),
      },
      extension: 'mp4',
      fileSize: 1,
      resolution: const Size(720, 1280),
      rotation: 0,
      bitrate: 1,
    );
  }

  @override
  Future<String> renderStopMotionToFile(
    String outputPath,
    StopMotionRenderData data, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    cards.add(data);
    await File(outputPath).writeAsString('cards');
    return outputPath;
  }

  @override
  Future<String> renderVideoToFile(
    String outputPath,
    VideoRenderData renderData, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    tasks.add(renderData);
    final segments = renderData.composition!.layers.single.clips;
    for (final segment in segments.skip(1).take(segments.length - 2)) {
      sourceContents.add(await File(segment.video.file!.path).readAsString());
    }
    await File(outputPath).writeAsString('result');
    started.complete();
    if (holdRender) {
      await cancelled.future;
      throw const RenderCanceledException();
    }
    return outputPath;
  }

  @override
  Future<void> cancel(String taskId) async {
    if (holdRender && taskId == tasks.last.id && !cancelled.isCompleted) {
      cancelled.complete();
    }
  }
}
