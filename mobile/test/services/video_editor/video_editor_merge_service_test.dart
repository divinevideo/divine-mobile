// ABOUTME: Tests for VideoEditorMergeService - flattening selected clips into
// ABOUTME: a single rendered clip via the concat render pipeline.

import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio, ClipSourceCredit;
import 'package:models/models.dart' show NativeProofData;
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/loop_repair_input.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/video_editor/video_editor_merge_service.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../helpers/video_editor/loop_repair.dart';

DivineVideoClip _createClip({
  required String id,
  Duration duration = const Duration(seconds: 2),
  double? playbackSpeed,
  ClipTransition? transition,
}) {
  return DivineVideoClip(
    id: id,
    video: EditorVideo.file('/path/$id.mp4'),
    duration: duration,
    recordedAt: DateTime(2025),
    targetAspectRatio: model.AspectRatio.vertical,
    originalAspectRatio: 9 / 16,
    playbackSpeed: playbackSpeed,
    transition: transition,
  );
}

class _MetadataProVideoEditor extends ProVideoEditor {
  _MetadataProVideoEditor(this.duration);

  /// What the encoded file reports, or `null` to fail the read.
  final Duration? duration;

  @override
  void initializeStream() {}

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async {
    final duration = this.duration;
    if (duration == null) throw StateError('unreadable');
    return VideoMetadata(
      duration: duration,
      extension: 'mp4',
      fileSize: 1024,
      resolution: const Size(1080, 1920),
      rotation: 0,
      bitrate: 1_000_000,
    );
  }
}

/// The length the fake reports for every merged file.
const _encodedLength = Duration(milliseconds: 4321);

void main() {
  group(VideoEditorMergeService, () {
    late ProVideoEditor originalEditor;

    setUp(() {
      originalEditor = ProVideoEditor.instance;
      ProVideoEditor.instance = _MetadataProVideoEditor(_encodedLength);
    });

    tearDown(() {
      VideoEditorRenderService.renderVideoOverride = null;
      ProVideoEditor.instance = originalEditor;
    });

    test('signs the merged clip as a composite of its clips', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/merged.mp4';
      List<C2paEditSource>? signedFrom;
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
            return const NativeProofData(
              videoHash: 'merged',
              c2paManifestId: 'urn:c2pa:merged',
            );
          };
      addTearDown(() => NativeProofModeService.proofFileOverride = null);

      final clips = [
        _createClip(id: 'a')
            .copyWith(retainedSourcePaths: const ['/path/excluded.mp4']),
        _createClip(id: 'b').copyWith(
          retainedSourcePaths: const [
            '/path/excluded.mp4',
            '/path/another.mp4',
          ],
        ),
      ];
      final repaired = LoopRepairInputMapper.applyResult(
        clips,
        repairedLoopResult(clips),
        operationId: 'before-merge',
      );
      final result = await VideoEditorMergeService.mergeClips(
        clips: repaired,
        renderId: 'merge-1',
      );

      expect(signedFrom, const [
        C2paEditSource(path: '/path/a.mp4'),
        C2paEditSource(path: '/path/b.mp4'),
      ]);
      expect(result?.proofManifestJson, contains('urn:c2pa:merged'));
      // Signed, the merged file vouches for itself.
      expect(result?.derivedFrom, isNull);
      expect(result?.retainedSourcePaths, hasLength(6));
      expect(
        result?.ownedFilePaths,
        containsAll([
          '/path/excluded.mp4',
          '/path/another.mp4',
          '/path/a.mp4',
          '/path/b.mp4',
          ...repaired.map((clip) => clip.video!.file!.path),
        ]),
      );
    });

    test('keeps the merged sources when it could not be signed', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/merged.mp4';
      NativeProofModeService.proofFileOverride = (
        videoFile, {
        required enableAdvancedCawgEmbedding,
        creatorBindingAssertion,
        cawgIdentityAssertion,
        verifiedIdentityBundle,
        clips,
        editorStateHistory,
        derivedFrom,
      }) async => null;
      addTearDown(() => NativeProofModeService.proofFileOverride = null);

      final result = await VideoEditorMergeService.mergeClips(
        clips: [
          _createClip(id: 'a'),
          _createClip(id: 'b'),
        ],
        renderId: 'merge-1',
      );

      // Merged offline, a later edit is still signed against the originals.
      expect(result?.derivedFrom, const [
        C2paEditSource(path: '/path/a.mp4'),
        C2paEditSource(path: '/path/b.mp4'),
      ]);
    });

    test('keeps no sources when a clip has no file to name', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/merged.mp4';
      NativeProofModeService.proofFileOverride = (
        videoFile, {
        required enableAdvancedCawgEmbedding,
        creatorBindingAssertion,
        cawgIdentityAssertion,
        verifiedIdentityBundle,
        clips,
        editorStateHistory,
        derivedFrom,
      }) async => null;
      addTearDown(() => NativeProofModeService.proofFileOverride = null);

      final result = await VideoEditorMergeService.mergeClips(
        clips: [
          _createClip(id: 'a'),
          DivineVideoClip(
            id: 'b',
            stopMotionFrames: const [
              StopMotionClipFrame(
                path: '/path/b_frame.jpg',
                duration: Duration(seconds: 2),
              ),
            ],
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2025),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
          ),
        ],
        renderId: 'merge-1',
      );

      expect(result, isNotNull);
      // Naming only the first clip would sign a later edit against part of its
      // history, so the merged file stands as its own unsigned source.
      expect(result?.derivedFrom, isNull);
    });

    test('returns null when fewer than two clips are supplied', () async {
      var called = false;
      VideoEditorRenderService.renderVideoOverride =
          ({
            required clips,
            required usePersistentStorage,
            aspectRatio,
            parameters,
            taskId,
            maxOutputDuration,
          }) async {
            called = true;
            return '/out.mp4';
          };

      final result = await VideoEditorMergeService.mergeClips(
        clips: [_createClip(id: 'a')],
        renderId: 'merge-1',
      );

      expect(result, isNull);
      expect(called, isFalse, reason: 'render should not run for one clip');
    });

    test(
      'replaces all baked flashes but preserves other transition settings',
      () async {
        const flash = ClipTransition(
          type: ClipTransitionType.flash,
          duration: Duration(milliseconds: 300),
          curve: AnimationCurve.easeOut,
          direction: ClipTransitionDirection.up,
        );
        const slide = ClipTransition(
          type: ClipTransitionType.slide,
          duration: Duration(milliseconds: 200),
          direction: ClipTransitionDirection.right,
        );
        List<DivineVideoClip>? rendered;
        VideoEditorRenderService.renderVideoOverride =
            ({
              required clips,
              required usePersistentStorage,
              aspectRatio,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              rendered = clips;
              return null;
            };

        await VideoEditorMergeService.mergeClips(
          clips: [
            _createClip(id: 'a').copyWith(transition: flash),
            _createClip(id: 'b').copyWith(transition: slide),
            _createClip(id: 'c').copyWith(transition: flash),
          ],
          renderId: 'merge-settings',
        );

        expect(rendered, hasLength(3));
        expect(
          rendered![0].transition,
          flash.copyWith(type: ClipTransitionType.dissolve),
        );
        expect(rendered![1].transition, slide);
        expect(
          rendered![2].transition,
          flash.copyWith(type: ClipTransitionType.dissolve),
        );
      },
    );

    test(
      'forwards clips + taskId and returns merged clip on success',
      () async {
        List<DivineVideoClip>? forwardedClips;
        String? forwardedTaskId;
        bool? forwardedPersistent;
        VideoEditorRenderService.renderVideoOverride =
            ({
              required clips,
              required usePersistentStorage,
              aspectRatio,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              forwardedClips = clips;
              forwardedTaskId = taskId;
              forwardedPersistent = usePersistentStorage;
              return '/documents/merged.mp4';
            };

        final clips = [
          _createClip(id: 'a'),
          _createClip(id: 'b', duration: const Duration(seconds: 3)),
        ];

        final result = await VideoEditorMergeService.mergeClips(
          clips: clips,
          renderId: 'merge-1',
        );

        expect(forwardedClips, same(clips));
        expect(forwardedTaskId, equals('merge-1'));
        expect(forwardedPersistent, isTrue);
        expect(result, isNotNull);
        expect(
          result!.requireVideo.file?.path,
          equals('/documents/merged.mp4'),
        );
        expect(result.duration, equals(_encodedLength));
        expect(result.trimStart, equals(Duration.zero));
        expect(result.trimEnd, equals(Duration.zero));
        expect(result.targetAspectRatio, equals(model.AspectRatio.vertical));
      },
    );

    test('keeps the full merged duration uncapped (no export limit)', () async {
      var capWasSet = true;
      VideoEditorRenderService.renderVideoOverride =
          ({
            required clips,
            required usePersistentStorage,
            aspectRatio,
            parameters,
            taskId,
            maxOutputDuration,
          }) async {
            capWasSet = maxOutputDuration != null;
            return '/documents/merged.mp4';
          };

      // 5s + 5s = 10s, well beyond the ~6.3s final-export cap, which must not
      // truncate an intermediate merged clip.
      final result = await VideoEditorMergeService.mergeClips(
        clips: [
          _createClip(id: 'a', duration: const Duration(seconds: 5)),
          _createClip(id: 'b', duration: const Duration(seconds: 5)),
        ],
        renderId: 'merge-1',
      );

      expect(result, isNotNull);
      expect(
        capWasSet,
        isFalse,
        reason:
            'the render must be uncapped, or the file is truncated at '
            'the export limit even though the clip claims the full duration',
      );
    });

    group('length', () {
      setUp(() {
        VideoEditorRenderService.renderVideoOverride = ({
          required clips,
          required usePersistentStorage,
          aspectRatio,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => '/documents/merged.mp4';
      });

      List<DivineVideoClip> dissolved() => [
        // The default length, 500 ms.
        _createClip(
          id: 'a',
          transition: const ClipTransition(type: ClipTransitionType.dissolve),
        ),
        _createClip(id: 'b'),
      ];

      test('takes the length the file reports, as when a blend fell back to '
          'a hard cut', () async {
        ProVideoEditor.instance = _MetadataProVideoEditor(
          const Duration(seconds: 4),
        );

        final result = await VideoEditorMergeService.mergeClips(
          clips: dissolved(),
          renderId: 'merge-hard-cut',
        );

        expect(result!.duration, equals(const Duration(seconds: 4)));
      });

      for (final (reason, reported) in [
        ('cannot be read', null),
        ('reports no length', Duration.zero),
      ]) {
        test('fails and deletes the merged file when it $reason', () async {
          final dir = Directory.systemTemp.createTempSync('merge_length_');
          addTearDown(() => dir.deleteSync(recursive: true));
          final output = File('${dir.path}/merged.mp4')..writeAsStringSync('');
          VideoEditorRenderService.renderVideoOverride = ({
            required clips,
            required usePersistentStorage,
            aspectRatio,
            parameters,
            taskId,
            maxOutputDuration,
          }) async => output.path;
          ProVideoEditor.instance = _MetadataProVideoEditor(reported);

          final result = await VideoEditorMergeService.mergeClips(
            clips: dissolved(),
            renderId: 'merge-unreadable',
          );

          expect(result, isNull);
          expect(output.existsSync(), isFalse);
        });
      }
    });

    test('marks the merged clip when one input has flashing effects baked '
        'in', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/merged.mp4';

      final marked = await VideoEditorMergeService.mergeClips(
        clips: [
          _createClip(id: 'a'),
          _createClip(id: 'b').copyWith(hasBakedFlashingEffects: true),
        ],
        renderId: 'merge-1',
      );
      final unmarked = await VideoEditorMergeService.mergeClips(
        clips: [
          _createClip(id: 'a'),
          _createClip(id: 'b'),
        ],
        renderId: 'merge-2',
      );

      expect(marked!.hasBakedFlashingEffects, isTrue);
      expect(unmarked!.hasBakedFlashingEffects, isFalse);
    });

    test('returns null when the render fails or is cancelled', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => null;

      final result = await VideoEditorMergeService.mergeClips(
        clips: [
          _createClip(id: 'a'),
          _createClip(id: 'b'),
        ],
        renderId: 'merge-1',
      );

      expect(result, isNull);
    });

    test(
      'preserves provenance when every clip shares the same source',
      () async {
        VideoEditorRenderService.renderVideoOverride = ({
          required clips,
          required usePersistentStorage,
          aspectRatio,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => '/documents/merged.mp4';

        DivineVideoClip sameSourceClip(String id) =>
            _createClip(id: id).copyWith(
              sourceCredits: const [
                model.ClipSourceCredit(
                  authorPubkey: 'source-author-pubkey',
                  eventId: 'source-event-id',
                  addressableId: '34236:source-author-pubkey:source-d-tag',
                  relayUrl: 'wss://relay.divine.video',
                ),
              ],
            );

        final result = await VideoEditorMergeService.mergeClips(
          clips: [sameSourceClip('a'), sameSourceClip('b')],
          renderId: 'merge-1',
        );

        expect(result!.sourceAuthorPubkey, equals('source-author-pubkey'));
        expect(result.sourceEventId, equals('source-event-id'));
        expect(
          result.sourceAddressableId,
          equals('34236:source-author-pubkey:source-d-tag'),
        );
        expect(result.sourceRelayHint, equals('wss://relay.divine.video'));
      },
    );

    test(
      'preserves provenance union when clips come from different sources',
      () async {
        VideoEditorRenderService.renderVideoOverride = ({
          required clips,
          required usePersistentStorage,
          aspectRatio,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => '/documents/merged.mp4';

        final result = await VideoEditorMergeService.mergeClips(
          clips: [
            _createClip(id: 'a').copyWith(
              sourceCredits: const [
                model.ClipSourceCredit(
                  authorPubkey: 'author-a',
                  eventId: 'event-a',
                  relayUrl: 'wss://relay-a',
                ),
              ],
            ),
            _createClip(id: 'b').copyWith(
              sourceCredits: const [
                model.ClipSourceCredit(
                  authorPubkey: 'author-b',
                  eventId: 'event-b',
                  relayUrl: 'wss://relay-b',
                ),
              ],
            ),
          ],
          renderId: 'merge-1',
        );

        expect(result!.sourceCredits, hasLength(2));
        expect(result.sourceCredits[0].authorPubkey, 'author-a');
        expect(result.sourceCredits[0].eventId, 'event-a');
        expect(result.sourceCredits[0].relayUrl, 'wss://relay-a');
        expect(result.sourceCredits[1].authorPubkey, 'author-b');
        expect(result.sourceCredits[1].eventId, 'event-b');
        expect(result.sourceCredits[1].relayUrl, 'wss://relay-b');
        expect(result.sourceAuthorPubkey, 'author-a');
        expect(result.sourceEventId, 'event-a');
      },
    );
  });
}
