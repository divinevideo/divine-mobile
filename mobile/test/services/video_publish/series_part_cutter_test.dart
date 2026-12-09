import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:c2pa_flutter/c2pa.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:openvine/services/video_editor/video_render_watchdog.dart';
import 'package:openvine/services/video_publish/series_part_cutter.dart';
import 'package:path/path.dart' as path;
import 'package:pro_video_editor/pro_video_editor.dart';

DivineVideoClip _clip(String id, String path, Duration duration) =>
    DivineVideoClip(
      id: id,
      video: EditorVideo.file(path),
      duration: duration,
      recordedAt: DateTime(2025),
      originalAspectRatio: 9 / 16,
      targetAspectRatio: .vertical,
    );

DivineVideoDraft _seriesDraft({bool rendered = true}) => DivineVideoDraft(
  id: 'publish_1',
  clips: [_clip('clip_1', '/tmp/clip_1.mp4', const Duration(seconds: 20))],
  title: 'Summit day',
  description: '',
  hashtags: const {},
  selectedApproach: 'camera',
  createdAt: DateTime(2025),
  lastModified: DateTime(2025),
  publishStatus: PublishStatus.publishing,
  publishAttempts: 1,
  editorStateHistory: const {'layers': <Object>[]},
  finalRenderedClip: rendered
      ? _clip('render', '/tmp/render.mp4', const Duration(seconds: 20))
      : null,
  maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
);

const _window = VideoSeriesPartWindow(
  start: Duration(milliseconds: 6300),
  end: Duration(milliseconds: 12600),
);

void main() {
  group(SeriesPartCutter, () {
    late Directory outputDirectory;

    setUp(() async {
      outputDirectory = await Directory.systemTemp.createTemp('series_cut');
    });

    tearDown(() => outputDirectory.delete(recursive: true));

    group('cut', () {
      test(
        'renders the window of the render into a video of its own',
        () async {
          final rendered = <(String, VideoRenderData)>[];
          final proven = <(DivineVideoClip, List<DivineVideoClip>, Object)>[];
          final cutter = SeriesPartCutter(
            render: (outputPath, task) async =>
                rendered.add((outputPath, task)),
            prove:
                ({
                  required clip,
                  required clips,
                  required editorStateHistory,
                }) async {
                  proven.add((clip, clips, editorStateHistory));
                  return '{"videoHash":"part"}';
                },
            outputDirectory: () async => outputDirectory,
          );
          final series = _seriesDraft();

          final part = await cutter.cut(series, _window, 'publish_1_part2');

          final (outputPath, task) = rendered.single;
          expect(path.dirname(outputPath), outputDirectory.path);
          expect(path.basename(outputPath), startsWith('publish_1_part2_'));
          expect(task.startTime, _window.start);
          expect(task.endTime, _window.end);
          expect(
            task.videoSegments?.single.video.file?.path,
            '/tmp/render.mp4',
          );
          expect(part.clip.id, 'publish_1_part2');
          expect(part.clip.video?.file?.path, outputPath);
          expect(part.clip.duration, _window.duration);
          expect(part.proofManifestJson, '{"videoHash":"part"}');
          final (provenClip, sources, history) = proven.single;
          expect(provenClip, same(part.clip));
          expect(sources, [same(series.finalRenderedClip)]);
          expect(history, series.editorStateHistory);
        },
      );

      test('reports a failed render as a render failure', () async {
        final cutter = SeriesPartCutter(
          render: (_, _) async => throw PlatformException(code: 'RENDER'),
          prove: ({
            required clip,
            required clips,
            required editorStateHistory,
          }) async => fail('proved a failed cut'),
          outputDirectory: () async => outputDirectory,
        );

        await expectLater(
          cutter.cut(_seriesDraft(), _window, 'publish_1_part2'),
          throwsA(
            isA<VideoRenderFailedException>().having(
              (error) => error.reason,
              'reason',
              VideoRenderFailureReason.nativeRender,
            ),
          ),
        );
      });

      for (final renderAttested in [false, true]) {
        test('keeps the composed render provenance when attested=$renderAttested', () async {
          const proofHash =
              'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
          final proofDir = Directory('${outputDirectory.path}/$proofHash')
            ..createSync();
          File('${proofDir.path}/$proofHash.asc')
              .writeAsStringSync('signature');
          const channel = MethodChannel('org.openvine/proofmode');
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(
                channel,
                (call) async => switch (call.method) {
                  'isAvailable' => true,
                  'generateProof' => proofHash,
                  'getProofDir' =>
                    (call.arguments as Map)['proofHash'] == proofHash
                        ? proofDir.path
                        : null,
                  _ => null,
                },
              );
          addTearDown(
            () => TestDefaultBinaryMessengerBinding
                .instance
                .defaultBinaryMessenger
                .setMockMethodCallHandler(channel, null),
          );
          final signer = _RenderManifestSigner(renderAttested: renderAttested);
          NativeProofModeService.c2paSigningServiceFactoryOverride = () =>
              signer;
          addTearDown(
            () =>
                NativeProofModeService.c2paSigningServiceFactoryOverride = null,
          );
          final cutter = SeriesPartCutter(
            render: (outputPath, _) async =>
                File(outputPath).writeAsBytesSync([1, 2, 3]),
            outputDirectory: () async => outputDirectory,
          );
          final part = await cutter.cut(
            _seriesDraft(),
            _window,
            'publish_1_part2',
          );
          expect(signer.sources.map((source) => source.path), [
            '/tmp/render.mp4',
          ]);
          // Camera clips are attested, but the composition includes an unproven
          // canvas ingredient. A cut must not bypass the render's refusal.
          final proof = jsonDecode(part.proofManifestJson!) as Map;
          expect(proof['unattestedSources'] ?? false, !renderAttested);
          expect(
            proof['c2paManifestId'],
            renderAttested ? 'urn:c2pa:camera' : null,
          );
        });
      }

      test('removes a partial output after a native failure', () async {
        late File output;
        final cutter = SeriesPartCutter(
          render: (outputPath, _) async {
            output = File(outputPath)..writeAsStringSync('partial');
            throw PlatformException(code: 'RENDER');
          },
          outputDirectory: () async => outputDirectory,
        );
        await expectLater(
          cutter.cut(_seriesDraft(), _window, 'part'),
          throwsA(isA<VideoRenderFailedException>()),
        );
        expect(output.existsSync(), isFalse);
      });

      test('keeps a successful output for its publish caller', () async {
        late File output;
        final cutter = SeriesPartCutter(
          render: (outputPath, _) async {
            output = File(outputPath)..writeAsStringSync('rendered');
          },
          prove: ({
            required clip,
            required clips,
            required editorStateHistory,
          }) async => null,
          outputDirectory: () async => outputDirectory,
        );
        final part = await cutter.cut(_seriesDraft(), _window, 'part');
        expect(part.clip.video?.file?.path, output.path);
        expect(output.existsSync(), isTrue);
      });

      test('removes the cut when its proof throws', () async {
        late File output;
        final cutter = SeriesPartCutter(
          render: (outputPath, _) async {
            output = File(outputPath)..writeAsStringSync('rendered');
          },
          prove: ({
            required clip,
            required clips,
            required editorStateHistory,
          }) async => throw StateError('proof failed'),
          outputDirectory: () async => outputDirectory,
        );
        await expectLater(
          cutter.cut(_seriesDraft(), _window, 'part'),
          throwsStateError,
        );
        expect(output.existsSync(), isFalse);
      });

      for (final nativeFails in [false, true]) {
        test(
          'removes a timed-out output after its late writer ${nativeFails ? 'fails' : 'succeeds'}',
          () {
            fakeAsync((async) {
              final native = Completer<void>();
              late File output;
              Object? failure;
              VideoRenderWatchdog.crashReporterOverride = (_, _) {};
              addTearDown(
                () => VideoRenderWatchdog.crashReporterOverride = null,
              );
              final cutter = SeriesPartCutter(
                render: (outputPath, _) {
                  output = File(outputPath)..writeAsStringSync('partial');
                  return native.future.then(
                    (_) => output.writeAsStringSync('late output'),
                  );
                },
                outputDirectory: () async => outputDirectory,
              );
              unawaited(
                cutter
                    .cut(_seriesDraft(), _window, 'part')
                    .then<void>(
                      (_) => fail('timed out cut succeeded'),
                      onError: (Object error, StackTrace stack) {
                        failure = error;
                      },
                    ),
              );
              async.flushMicrotasks();
              async.elapse(VideoEditorConstants.clipTrimWatchdogTimeout);
              async.flushMicrotasks();
              expect(
                failure,
                isA<VideoRenderFailedException>().having(
                  (error) => error.reason,
                  'reason',
                  VideoRenderFailureReason.timedOut,
                ),
              );
              // The writer still owns its file until it settles.
              expect(output.existsSync(), isTrue);
              if (nativeFails) {
                native.completeError(PlatformException(code: 'CANCELLED'));
              } else {
                native.complete();
              }
              async.flushMicrotasks();
              expect(output.existsSync(), isFalse);
            });
          },
        );
      }

      test('refuses a series draft that has no render', () async {
        final cutter = SeriesPartCutter(
          render: (_, _) async => fail('cut without a render'),
          outputDirectory: () async => outputDirectory,
        );

        await expectLater(
          cutter.cut(_seriesDraft(rendered: false), _window, 'publish_1_part2'),
          throwsStateError,
        );
      });
    });
  });
}

class _RenderManifestSigner extends C2paSigningService {
  _RenderManifestSigner({required this.renderAttested});

  final bool renderAttested;
  List<C2paEditSource> sources = [];

  @override
  Future<C2paSigningResult> signEditInPlace({
    required String outputPath,
    required List<C2paEditSource> sources,
    List<String> actions = const [C2paEditActions.edited],
    NostrCreatorBindingAssertion? creatorBindingAssertion,
  }) async {
    this.sources = sources;
    final hasUnattestedRender =
        !renderAttested &&
        sources.any(
          (source) => source.path == '/tmp/render.mp4',
        );
    return C2paSigningResult(
      signedFilePath: outputPath,
      success: !hasUnattestedRender,
      failureReason: hasUnattestedRender
          ? C2paSigningFailureReason.sourceUnattested
          : null,
      manifest: hasUnattestedRender
          ? null
          : const ManifestStoreInfo(activeManifest: 'urn:c2pa:camera'),
    );
  }
}
