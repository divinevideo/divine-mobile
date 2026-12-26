import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:c2pa_flutter/c2pa.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart'
    show VideoStickerAudience, VideoStickerKind, VideoStickerRegion;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/services/c2pa_creator_binding_factory.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:openvine/services/video_editor/video_render_watchdog.dart';
import 'package:openvine/services/video_publish/series_part_cutter.dart';
import 'package:path/path.dart' as path;
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../helpers/test_pubkeys.dart';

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

/// Leaves a part's proof as it is, for tests about the cut itself.
Future<String?> _keepProof({
  required String filePath,
  required String? proofManifestJson,
}) async => proofManifestJson;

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
      test('never proves a late render with the incoming account', () async {
        final owner = 'a' * 64;
        var current = owner;
        final series = _seriesDraft().copyWith(
          seriesSelection: ExistingVideoSeries('30005:$owner:series'),
        );
        final cutter = SeriesPartCutter(
          attachCreatorIdentity: _keepProof,
          signing: (
            currentPubkey: () => current,
            factory: C2paCreatorBindingFactory(
              bindingService: () => fail('requested the incoming signer'),
              nip05: () => null,
            ),
          ),
          render: (outputPath, task) async {
            File(outputPath).writeAsStringSync('cut');
            current = testPubkeyFromSeed(2);
          },
          prove: ({
            required clip,
            required clips,
            required editorStateHistory,
          }) async => fail('proved the edit for the incoming account'),
          outputDirectory: () async => outputDirectory,
        );

        await expectLater(
          cutter.cut(series, _window, 'part'),
          throwsA(isA<CreatorBindingAccountChangedException>()),
        );
        expect(outputDirectory.listSync(), isEmpty);
      });

      test(
        'renders the window of the render into a video of its own',
        () async {
          final rendered = <(String, VideoRenderData)>[];
          final proven = <(DivineVideoClip, List<DivineVideoClip>, Object)>[];
          final cutter = SeriesPartCutter(
            attachCreatorIdentity: _keepProof,
            render: (outputPath, task) async {
              File(outputPath).writeAsStringSync('cut');
              rendered.add((outputPath, task));
            },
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
          expect(
            part.clip.video?.file?.path,
            path.join(
              outputDirectory.path,
              'publish_1_part2_render_6300-12600.mp4',
            ),
          );
          expect(part.clip.duration, _window.duration);
          expect(part.proofManifestJson, '{"videoHash":"part"}');
          final (provenClip, sources, history) = proven.single;
          expect(provenClip, same(part.clip));
          expect(sources, [same(series.finalRenderedClip)]);
          expect(history, series.editorStateHistory);
        },
      );

      for (final proven in ['{"videoHash":"part"}', null]) {
        test(
          "adds the poster's identity to a part's proof "
          '${proven == null ? 'its render left unproven' : 'once it is proven'}',
          () async {
            final steps = <String>[];
            final attached = <(String, String?)>[];
            final cutter = SeriesPartCutter(
              render: (outputPath, _) async =>
                  File(outputPath).writeAsStringSync('cut'),
              prove:
                  ({
                    required clip,
                    required clips,
                    required editorStateHistory,
                  }) async {
                    steps.add('prove');
                    return proven;
                  },
              attachCreatorIdentity:
                  ({required filePath, required proofManifestJson}) async {
                    steps.add('attach');
                    attached.add((filePath, proofManifestJson));
                    return '{"videoHash":"part","creator":"poster"}';
                  },
              outputDirectory: () async => outputDirectory,
            );

            final part = await cutter.cut(
              _seriesDraft(),
              _window,
              'publish_1_part2',
            );

            // The binding hashes the file, which signing the edit rewrites.
            expect(steps, ['prove', 'attach']);
            final (filePath, proof) = attached.single;
            expect(filePath, part.clip.video?.file?.path);
            expect(proof, proven);
            expect(
              part.proofManifestJson,
              '{"videoHash":"part","creator":"poster"}',
            );
          },
        );
      }

      test(
        'clips and rebases timed hit regions with their geometry and audience',
        () async {
          VideoStickerRegion region(String target, {int? start, int? end}) =>
              VideoStickerRegion(
                kind: VideoStickerKind.prompt,
                target: target,
                centerX: .2,
                centerY: .3,
                width: .4,
                height: .1,
                rotation: .5,
                style: 'dark',
                label: 'Join us',
                audience: VideoStickerAudience.following,
                start: start == null ? null : Duration(seconds: start),
                end: end == null ? null : Duration(seconds: end),
              );
          final untimed = region('untimed');
          final original = _seriesDraft().finalRenderedClip!.copyWith(
            stickerRegions: [
              region('early', start: 1, end: 6),
              region('late', start: 12, end: 14),
              region('inside', start: 7, end: 8),
              region('crossing', start: 5, end: 13),
              region('from-start', end: 8),
              region('until-end', start: 9),
              untimed,
            ],
          );
          final cutter = SeriesPartCutter(
            attachCreatorIdentity: _keepProof,
            outputDirectory: () async => outputDirectory,
            render: (outputPath, _) async =>
                File(outputPath).writeAsStringSync('cut'),
            prove: ({
              required clip,
              required clips,
              required editorStateHistory,
            }) async => null,
          );
          final part = await cutter.cut(
            _seriesDraft().copyWith(finalRenderedClip: original),
            const VideoSeriesPartWindow(
              start: Duration(seconds: 6),
              end: Duration(seconds: 12),
            ),
            'part',
          );
          final regions = part.clip.stickerRegions;
          expect(regions.map((r) => (r.target, r.start, r.end)), [
            ('inside', const Duration(seconds: 1), const Duration(seconds: 2)),
            ('crossing', Duration.zero, const Duration(seconds: 6)),
            ('from-start', null, const Duration(seconds: 2)),
            ('until-end', const Duration(seconds: 3), null),
            ('untimed', null, null),
          ]);
          for (final actual in regions) {
            expect(
              (
                actual.kind,
                actual.centerX,
                actual.centerY,
                actual.width,
                actual.height,
                actual.rotation,
                actual.style,
                actual.label,
                actual.audience,
              ),
              (
                untimed.kind,
                untimed.centerX,
                untimed.centerY,
                untimed.width,
                untimed.height,
                untimed.rotation,
                untimed.style,
                untimed.label,
                untimed.audience,
              ),
            );
          }
          expect(original.stickerRegions[2].start, const Duration(seconds: 7));
        },
      );

      test('reports a failed render as a render failure', () async {
        final cutter = SeriesPartCutter(
          attachCreatorIdentity: _keepProof,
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

      for (final existing in [false, true]) {
        test('a failed proof preserves pre-existing cuts only (existing: '
            '$existing)', () async {
          final cut = File(
            path.join(
              outputDirectory.path,
              'publish_1_part2_render_6300-12600.mp4',
            ),
          );
          if (existing) cut.writeAsStringSync('cached cut');
          final cutter = SeriesPartCutter(
            attachCreatorIdentity: _keepProof,
            render: (outputPath, _) async {
              if (existing) fail('rendered a cached cut');
              File(outputPath).writeAsStringSync('new cut');
            },
            prove: ({
              required clip,
              required clips,
              required editorStateHistory,
            }) async => throw StateError('proof unavailable'),
            outputDirectory: () async => outputDirectory,
          );

          await expectLater(
            cutter.cut(_seriesDraft(), _window, 'publish_1_part2'),
            throwsStateError,
          );
          expect(cut.existsSync(), existing);
          if (existing) expect(cut.readAsStringSync(), 'cached cut');
        });
      }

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
            attachCreatorIdentity: _keepProof,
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
          attachCreatorIdentity: _keepProof,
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
          attachCreatorIdentity: _keepProof,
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
        final cut = File(part.clip.video!.file!.path);
        expect(cut.readAsStringSync(), 'rendered');
        expect(path.dirname(cut.path), outputDirectory.path);
        expect(output.existsSync(), isFalse);
      });

      test('posts the cut of an earlier attempt again', () async {
        Future<String> cutOnce(RenderSeriesPart render) async {
          final part = await SeriesPartCutter(
            attachCreatorIdentity: _keepProof,
            render: render,
            prove: ({
              required clip,
              required clips,
              required editorStateHistory,
            }) async => null,
            outputDirectory: () async => outputDirectory,
          ).cut(_seriesDraft(), _window, 'part');
          return part.clip.video!.file!.path;
        }

        final first = await cutOnce(
          (outputPath, _) async => File(outputPath).writeAsStringSync('first'),
        );
        final again = await cutOnce(
          (_, _) async => fail('cut the same part of the same render twice'),
        );

        expect(again, first);
        expect(File(again).readAsStringSync(), 'first');
      });

      test('removes the cut when its proof throws', () async {
        late File output;
        final cutter = SeriesPartCutter(
          attachCreatorIdentity: _keepProof,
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
        expect(outputDirectory.listSync(), isEmpty);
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
                attachCreatorIdentity: _keepProof,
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
          attachCreatorIdentity: _keepProof,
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
    PendingCreatorBinding? creatorBinding,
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
