import 'dart:convert';
import 'dart:io';

import 'package:c2pa_flutter/c2pa.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/services/c2pa_creator_binding_factory.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:unified_logger/unified_logger.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const proofModeChannel = MethodChannel('org.openvine/proofmode');
  const attestationChannel = MethodChannel('app_attestation');
  const proofHash =
      'bfe97053586981c5d2373625c3ee921d8af88c79fca442e189a82230d99bdc78';

  setUp(() async {
    await LogCaptureService().clearAllLogs();
  });

  tearDown(() async {
    NativeProofModeService.c2paSigningServiceFactoryOverride = null;
    NativeProofModeService.buildSignsOverride = null;
    NativeProofModeService.recordingHashLookup = null;
    NativeProofModeService.lateProofRecorder = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(proofModeChannel, null);
    await LogCaptureService().clearAllLogs();
  });

  group('readProofMetadata logging', () {
    test(
      'logs missing proof directory as debug for expected pre-generation read',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(proofModeChannel, (call) async {
              expect(call.method, 'getProofDir');
              expect(call.arguments, {'proofHash': proofHash});
              return null;
            });

        final metadata = await NativeProofModeService.readProofMetadata(
          proofHash,
          warnIfMissing: false,
        );

        expect(metadata, isNull);
        expect(
          _logsContaining(
            'No proof directory found for hash',
          ).where((log) => log.level == LogLevel.warning),
          isEmpty,
        );
        expect(
          _latestLogContaining('No proof directory found for hash')?.level,
          LogLevel.debug,
        );
      },
    );

    test(
      'logs missing proof directory as warning for unexpected post-generation read',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(proofModeChannel, (call) async {
              expect(call.method, 'getProofDir');
              expect(call.arguments, {'proofHash': proofHash});
              return null;
            });

        final metadata = await NativeProofModeService.readProofMetadata(
          proofHash,
        );

        expect(metadata, isNull);
        expect(
          _latestLogContaining('No proof directory found for hash')?.level,
          LogLevel.warning,
        );
      },
    );

    test(
      'logs nonexistent proof directory as debug when missing proof is expected',
      () async {
        final missingProofDir =
            '${Directory.systemTemp.path}/missing-proofmode-$proofHash';
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(proofModeChannel, (call) async {
              expect(call.method, 'getProofDir');
              expect(call.arguments, {'proofHash': proofHash});
              return missingProofDir;
            });

        final metadata = await NativeProofModeService.readProofMetadata(
          proofHash,
          warnIfMissing: false,
        );

        expect(metadata, isNull);
        expect(
          _logsContaining(
            'Proof directory does not exist',
          ).where((log) => log.level == LogLevel.warning),
          isEmpty,
        );
        expect(
          _latestLogContaining('Proof directory does not exist')?.level,
          LogLevel.debug,
        );
      },
    );
  });

  group('generateSha256FileHash', () {
    test('returns the hex SHA-256 of the file contents', () async {
      final directory = await Directory.systemTemp.createTemp(
        'native-proofmode-hash-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/clip.mp4');
      await file.writeAsString('abc');

      expect(
        await NativeProofModeService.generateSha256FileHash(file.path),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('throws when the file does not exist', () async {
      await expectLater(
        NativeProofModeService.generateSha256FileHash('/no/such/clip.mp4'),
        throwsA(isA<FileSystemException>()),
      );
    });
  });

  group('proofFile C2PA failure handling', () {
    test('skips manifest read after failed signing', () async {
      final directory = await Directory.systemTemp.createTemp(
        'native-proofmode-test-',
      );
      addTearDown(() async {
        if (directory.existsSync()) {
          await directory.delete(recursive: true);
        }
      });

      final video = File('${directory.path}/video.mp4');
      await video.writeAsBytes(const [1, 2, 3, 4]);

      const generatedProofHash =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      final proofDir = Directory('${directory.path}/$generatedProofHash');
      await proofDir.create();
      await File(
        '${proofDir.path}/$generatedProofHash.asc',
      ).writeAsString('signature');

      final c2paService = _FailingC2paSigningService(video.path);
      NativeProofModeService.c2paSigningServiceFactoryOverride = () =>
          c2paService;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, (call) async {
            switch (call.method) {
              case 'isAvailable':
                return true;
              case 'getProofDir':
                final args = call.arguments as Map<Object?, Object?>;
                return args['proofHash'] == generatedProofHash
                    ? proofDir.path
                    : null;
              case 'generateProof':
                return generatedProofHash;
              default:
                fail('Unexpected proof mode method call: ${call.method}');
            }
          });

      final proofData = await NativeProofModeService.proofFile(video);

      expect(proofData, isNotNull);
      expect(proofData!.videoHash, generatedProofHash);
      expect(proofData.missingC2paReason, equals('tls'));
      expect(c2paService.readManifestCallCount, 0);
      expect(
        _latestLogContaining('C2PA signing failed (tls; continuing without)'),
        isNotNull,
      );
    });
  });

  group('proofFile C2PA manifest handling', () {
    test('preserves the active manifest ID from an existing proof', () async {
      final directory = await Directory.systemTemp.createTemp(
        'native-proofmode-existing-test-',
      );
      addTearDown(() async {
        if (directory.existsSync()) {
          await directory.delete(recursive: true);
        }
      });

      final video = File('${directory.path}/video.mp4');
      await video.writeAsBytes(const [1, 2, 3, 4]);
      final videoHash = await NativeProofModeService.generateSha256FileHash(
        video.path,
      );
      final proofDir = Directory('${directory.path}/$videoHash');
      await proofDir.create();
      await File(
        '${proofDir.path}/$videoHash.asc',
      ).writeAsString('signature');

      final c2paService = _ExistingProofC2paSigningService();
      NativeProofModeService.c2paSigningServiceFactoryOverride = () =>
          c2paService;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, (call) async {
            switch (call.method) {
              case 'isAvailable':
                return true;
              case 'getProofDir':
                return proofDir.path;
              default:
                fail('Unexpected proof mode method call: ${call.method}');
            }
          });

      final proofData = await NativeProofModeService.proofFile(video);

      expect(proofData, isNotNull);
      expect(proofData!.c2paManifestId, 'urn:c2pa:existing');
      expect(c2paService.readManifestCallCount, 1);
      expect(c2paService.signVideoInPlaceCallCount, 0);
    });

    test('preserves the active manifest ID after generating a proof', () async {
      final directory = await Directory.systemTemp.createTemp(
        'native-proofmode-generated-test-',
      );
      addTearDown(() async {
        if (directory.existsSync()) {
          await directory.delete(recursive: true);
        }
      });

      final video = File('${directory.path}/video.mp4');
      await video.writeAsBytes(const [1, 2, 3, 4]);
      const generatedProofHash =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      final proofDir = Directory('${directory.path}/$generatedProofHash');
      await proofDir.create();
      await File(
        '${proofDir.path}/$generatedProofHash.asc',
      ).writeAsString('signature');

      final c2paService = _SuccessfulC2paSigningService(video.path);
      NativeProofModeService.c2paSigningServiceFactoryOverride = () =>
          c2paService;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, (call) async {
            switch (call.method) {
              case 'isAvailable':
                return true;
              case 'getProofDir':
                final args = call.arguments as Map<Object?, Object?>;
                return args['proofHash'] == generatedProofHash
                    ? proofDir.path
                    : null;
              case 'generateProof':
                return generatedProofHash;
              default:
                fail('Unexpected proof mode method call: ${call.method}');
            }
          });

      final proofData = await NativeProofModeService.proofFile(video);

      expect(proofData, isNotNull);
      expect(proofData!.c2paManifestId, 'urn:c2pa:generated');
      expect(c2paService.signVideoInPlaceCallCount, 1);
      // Signing already read the manifest back to decide it was safe to
      // replace the recording, so proofFile reuses that read rather than
      // performing a second one over the same file (#8799).
      expect(c2paService.readManifestCallCount, 0);
    });
  });

  group('proofFile and proofEdit as edits', () {
    const generatedProofHash =
        'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

    late Directory directory;
    late File output;
    late _EditC2paSigningService c2paService;

    DivineVideoClip clipAt(String path, {String? recordingSha256}) =>
        DivineVideoClip(
          id: path,
          video: EditorVideo.file(path),
          duration: const Duration(seconds: 1),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          recordingSha256: recordingSha256,
        );

    setUp(() async {
      directory = await Directory.systemTemp.createTemp(
        'native-proofmode-edit-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      output = File('${directory.path}/render.mp4');
      await output.writeAsBytes(const [9, 9, 9]);
      final proofDir = Directory('${directory.path}/$generatedProofHash');
      await proofDir.create();
      await File(
        '${proofDir.path}/$generatedProofHash.asc',
      ).writeAsString('signature');

      c2paService = _EditC2paSigningService();
      NativeProofModeService.c2paSigningServiceFactoryOverride = () =>
          c2paService;
      NativeProofModeService.buildSignsOverride = true;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, (call) async {
            switch (call.method) {
              case 'isAvailable':
                return true;
              case 'getProofDir':
                final args = call.arguments as Map<Object?, Object?>;
                return args['proofHash'] == generatedProofHash
                    ? proofDir.path
                    : null;
              case 'generateProof':
                return generatedProofHash;
              default:
                fail('Unexpected proof mode method call: ${call.method}');
            }
          });
    });

    test('signs a derived file as an edit, never as a capture', () async {
      const sources = [C2paEditSource(path: '/clips/a.mp4')];

      final proofData = await NativeProofModeService.proofFile(
        output,
        derivedFrom: sources,
      );

      expect(c2paService.signVideoInPlaceCallCount, 0);
      expect(c2paService.editSources, equals([sources]));
      expect(proofData?.c2paManifestId, equals('urn:c2pa:edit'));
      expect(proofData?.unattestedSources, isFalse);
      expect(proofData?.missingC2paReason, isNull);
    });

    test('marks a proof whose sources carry no camera proof', () async {
      c2paService.editFailure = C2paSigningFailureReason.sourceUnattested;

      final proofData = await NativeProofModeService.proofFile(
        output,
        derivedFrom: const [C2paEditSource(path: '/clips/gallery.mp4')],
      );

      expect(proofData, isNotNull);
      expect(proofData!.c2paManifestId, isNull);
      expect(proofData.unattestedSources, isTrue);
    });

    test('names every clip, layer clip and other source once', () async {
      const backdrop = C2paEditSource(
        path: '/clips/beach.jpg',
        kind: C2paSourceKind.image,
      );

      await NativeProofModeService.proofEdit(
        output,
        clips: [clipAt('/clips/a.mp4'), clipAt('/clips/a.mp4')],
        layerClips: [clipAt('/clips/b.mp4')],
        otherSources: const [backdrop],
      );

      expect(
        c2paService.editSources.single,
        equals(const [
          C2paEditSource(path: '/clips/a.mp4'),
          C2paEditSource(path: '/clips/b.mp4'),
          backdrop,
        ]),
      );
    });

    test('names no sources when a clip has no media to name', () async {
      final stills = DivineVideoClip(
        id: 'stills',
        stopMotionFrames: const [
          StopMotionClipFrame(
            path: '/stills/a.jpg',
            duration: Duration(milliseconds: 83),
          ),
        ],
        duration: const Duration(milliseconds: 83),
        recordedAt: DateTime(2026),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );

      await NativeProofModeService.proofEdit(
        output,
        clips: [clipAt('/clips/a.mp4'), stills],
      );

      // Signing the attested clip alone would claim the stills came from it.
      expect(c2paService.editSources.single, isEmpty);
    });

    group('signOwnRecordings', () {
      late File recording;
      late String recordingHash;

      setUp(() async {
        recording = File('${directory.path}/recording.mp4');
        await recording.writeAsBytes(const [1, 2, 3]);
        recordingHash = await NativeProofModeService.generateSha256FileHash(
          recording.path,
        );
      });

      test('signs an unsigned recording as a capture', () async {
        await NativeProofModeService.signOwnRecordings([
          clipAt(recording.path, recordingSha256: recordingHash),
        ]);

        expect(c2paService.signVideoInPlaceCallCount, 1);
      });

      test('signs a recording that a merged clip was made from', () async {
        final merged = clipAt('${directory.path}/merged.mp4').copyWith(
          derivedFrom: [
            C2paEditSource(
              path: recording.path,
              recordingSha256: recordingHash,
            ),
          ],
        );

        await NativeProofModeService.signOwnRecordings([merged]);

        expect(c2paService.signVideoInPlaceCallCount, 1);
      });

      test('keeps an edit retryable while its recording is unsigned', () async {
        c2paService.editFailure = C2paSigningFailureReason.sourceUnattested;

        final proofData = await NativeProofModeService.proofEdit(
          output,
          clips: [clipAt(recording.path, recordingSha256: recordingHash)],
        );

        // Signing the recording failed, as it does offline, so the edit is
        // unsigned for now but not footage without a camera proof.
        expect(c2paService.signVideoInPlaceCallCount, 1);
        expect(proofData?.c2paManifestId, isNull);
        expect(proofData?.unattestedSources, isFalse);
      });

      test('does not vouch for unproven footage beside a recording that is '
          'still unsigned', () async {
        final foreign = File('${directory.path}/foreign.mp4');
        await foreign.writeAsBytes(const [5]);
        final own = clipAt(recording.path, recordingSha256: recordingHash);
        c2paService.editFailure = C2paSigningFailureReason.sourceUnattested;

        for (final clips in [
          [own, clipAt(foreign.path)],
          [clipAt(foreign.path), own],
        ]) {
          final proof = await NativeProofModeService.proofEdit(
            output,
            clips: clips,
          );
          // Signing the recording later would not make the edit signable.
          expect(proof?.unattestedSources, isTrue);
          expect(proof?.verificationLevel, 'basic_proof');
        }

        c2paService
          ..sourcesWithManifest.add(foreign.path)
          ..refusedSignedSource = 'untrustedSigner';
        final proof = await NativeProofModeService.proofEdit(
          output,
          clips: [clipAt(foreign.path), own],
        );
        expect(proof?.unattestedSources, isTrue);
      });

      group('says why the edit has no manifest', () {
        Future<model.NativeProofData?> refuse(List<DivineVideoClip> clips) {
          c2paService.editFailure = C2paSigningFailureReason.sourceUnattested;
          return NativeProofModeService.proofEdit(output, clips: clips);
        }

        Future<String?> reasonFor(List<DivineVideoClip> clips) async =>
            (await refuse(clips))?.missingC2paReason;

        test('when its recording could not be signed', () async {
          c2paService.captureFailure = C2paSigningFailureReason.network;

          expect(
            await reasonFor([
              clipAt(recording.path, recordingSha256: recordingHash),
            ]),
            equals('sourceUnattested.recordingUnsigned.network'),
          );
        });

        test('when its footage is no recording of ours', () async {
          final proof = await refuse([clipAt(recording.path)]);

          expect(
            proof?.missingC2paReason,
            equals('sourceUnattested.notARecording'),
          );
          // Signing it again later cannot succeed.
          expect(proof?.unattestedSources, isTrue);
        });

        test('when its recording changed since', () async {
          expect(
            await reasonFor([
              clipAt(recording.path, recordingSha256: 'f' * 64),
            ]),
            equals('sourceUnattested.recordingChanged'),
          );
        });

        test('when its footage is gone', () async {
          expect(
            await reasonFor([clipAt('${directory.path}/gone.mp4')]),
            equals('sourceUnattested.fileMissing'),
          );
        });

        test('naming the unsigned clip, not a signed one beside it', () async {
          final signed = File('${directory.path}/signed.mp4');
          await signed.writeAsBytes(const [4]);
          c2paService.sourcesWithManifest.add(signed.path);

          expect(
            await reasonFor([
              clipAt(signed.path),
              clipAt(recording.path, recordingSha256: 'f' * 64),
            ]),
            equals('sourceUnattested.recordingChanged'),
          );
        });

        test('in the words of the signer when it refuses a signed clip '
            'beside an unsigned one', () async {
          final foreign = File('${directory.path}/foreign.mp4');
          await foreign.writeAsBytes(const [5]);
          c2paService.sourcesWithManifest.add(foreign.path);
          c2paService.refusedSignedSource = 'untrustedSigner';

          expect(
            await reasonFor([clipAt(foreign.path), clipAt(recording.path)]),
            equals('sourceUnattested.untrustedSigner'),
          );
        });

        test('when a clip has no media to name', () async {
          final unnamed = DivineVideoClip(
            id: 'stills',
            stopMotionFrames: const [
              StopMotionClipFrame(
                path: '/stills/a.jpg',
                duration: Duration(milliseconds: 83),
              ),
            ],
            duration: const Duration(milliseconds: 83),
            recordedAt: DateTime(2026),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
          );

          expect(
            await reasonFor([unnamed]),
            equals('sourceUnattested.unnamedMedia'),
          );
        });

        test('from the signing itself when the footage is fine', () async {
          c2paService.sourcesWithManifest.add(recording.path);
          c2paService.editFailure = C2paSigningFailureReason.network;

          final proof = await NativeProofModeService.proofEdit(
            output,
            clips: [clipAt(recording.path)],
          );

          expect(proof?.missingC2paReason, equals('network'));
          expect(proof?.unattestedSources, isFalse);
        });
      });

      test('signs no recording in a build that cannot sign', () async {
        NativeProofModeService.buildSignsOverride = false;

        await NativeProofModeService.proofEdit(
          output,
          clips: [clipAt(recording.path, recordingSha256: recordingHash)],
        );

        expect(c2paService.signVideoInPlaceCallCount, 0);
        expect(c2paService.editSources, hasLength(1));
      });

      test('records the proof of a recording it signs', () async {
        c2paService.captureManifest = 'urn:c2pa:capture';
        final recorded = <(String, model.NativeProofData)>[];
        NativeProofModeService.lateProofRecorder = (path, proof) async =>
            recorded.add((path, proof));

        await NativeProofModeService.signOwnRecordings([
          clipAt(recording.path, recordingSha256: recordingHash),
        ]);

        final (path, proof) = recorded.single;
        expect(path, recording.path);
        expect(proof.c2paManifestId, 'urn:c2pa:capture');
      });

      test('records nothing for a recording it could not sign', () async {
        final recorded = <String>[];
        NativeProofModeService.lateProofRecorder = (path, _) async =>
            recorded.add(path);

        final leftUnsigned = await NativeProofModeService.signOwnRecordings([
          clipAt(recording.path, recordingSha256: recordingHash),
        ]);

        expect(c2paService.signVideoInPlaceCallCount, 1);
        expect(leftUnsigned, isTrue);
        expect(recorded, isEmpty);
      });

      test('leaves a recording that changed since alone', () async {
        await NativeProofModeService.signOwnRecordings([
          clipAt(recording.path, recordingSha256: 'f' * 64),
        ]);

        expect(c2paService.signVideoInPlaceCallCount, 0);
      });

      test('never signs a clip that is not a recording', () async {
        await NativeProofModeService.signOwnRecordings([
          clipAt(recording.path),
        ]);

        expect(c2paService.signVideoInPlaceCallCount, 0);
      });

      test('leaves a recording that is already signed alone', () async {
        c2paService.sourcesWithManifest.add(recording.path);

        await NativeProofModeService.signOwnRecordings([
          clipAt(recording.path, recordingSha256: recordingHash),
        ]);

        expect(c2paService.signVideoInPlaceCallCount, 0);
      });

      group('with hashes from the clip library', () {
        void libraryKnows(String hash) =>
            NativeProofModeService.recordingHashLookup = () async => {
              'recording.mp4': {hash},
            };

        test('signs a recording whose clip lost its hash', () async {
          libraryKnows(recordingHash);

          await NativeProofModeService.signOwnRecordings([
            clipAt(recording.path),
          ]);

          expect(c2paService.signVideoInPlaceCallCount, 1);
        });

        test('leaves a file that no longer matches the hash alone', () async {
          libraryKnows('f' * 64);

          await NativeProofModeService.signOwnRecordings([
            clipAt(recording.path),
          ]);

          expect(c2paService.signVideoInPlaceCallCount, 0);
        });

        test('signs a recording an edit uses as a backdrop', () async {
          libraryKnows(recordingHash);

          await NativeProofModeService.proofEdit(
            output,
            clips: [clipAt('${directory.path}/missing.mp4')],
            otherSources: [C2paEditSource(path: recording.path)],
          );

          expect(c2paService.signVideoInPlaceCallCount, 1);
        });
      });
    });

    group('signOwnClips', () {
      late File recording;
      late String recordingHash;
      late File edit;
      late String editHash;

      DivineVideoClip editOf(
        List<C2paEditSource> sources, {
        String? renderedHash,
      }) => clipAt(edit.path).copyWith(
        derivedFrom: sources,
        proofManifestJson: jsonEncode({'videoHash': renderedHash ?? editHash}),
      );

      setUp(() async {
        recording = File('${directory.path}/recording.mp4');
        await recording.writeAsBytes(const [1, 2, 3]);
        recordingHash = await NativeProofModeService.generateSha256FileHash(
          recording.path,
        );
        edit = File('${directory.path}/edit.mp4');
        await edit.writeAsBytes(const [4, 5, 6]);
        editHash = await NativeProofModeService.generateSha256FileHash(
          edit.path,
        );
      });

      test('reports a recording whose signing still cannot run', () async {
        final clip = clipAt(recording.path, recordingSha256: recordingHash);

        final pending = await NativeProofModeService.signOwnClips([clip]);

        expect(c2paService.signVideoInPlaceCallCount, 1);
        expect(pending, {clip.id});
      });

      test('signs an edit left unsigned as an edit of its sources', () async {
        const sources = [C2paEditSource(path: '/clips/signed.mp4')];
        final recorded = <(String, model.NativeProofData)>[];
        NativeProofModeService.lateProofRecorder = (path, proof) async =>
            recorded.add((path, proof));

        final pending = await NativeProofModeService.signOwnClips([
          editOf(sources),
        ]);

        expect(c2paService.editSources, equals([sources]));
        expect(pending, isEmpty);
        // The library learns the new proof, so the gallery import knows it.
        final (path, proof) = recorded.single;
        expect(path, edit.path);
        expect(proof.c2paManifestId, 'urn:c2pa:edit');
      });

      test('keeps an edit pending while its signing cannot run', () async {
        c2paService.editFailure = C2paSigningFailureReason.network;
        final clip = editOf(const [C2paEditSource(path: '/clips/signed.mp4')]);

        final pending = await NativeProofModeService.signOwnClips([clip]);

        expect(pending, {clip.id});
      });

      test('does not keep an edit of unproven footage pending', () async {
        c2paService.editFailure = C2paSigningFailureReason.sourceUnattested;

        final pending = await NativeProofModeService.signOwnClips([
          editOf(const [C2paEditSource(path: '/clips/gallery.mp4')]),
        ]);

        expect(c2paService.editSources, hasLength(1));
        expect(pending, isEmpty);
      });

      test('leaves an edit that changed since it was rendered alone', () async {
        final pending = await NativeProofModeService.signOwnClips([
          editOf(const [
            C2paEditSource(path: '/clips/signed.mp4'),
          ], renderedHash: 'f' * 64),
        ]);

        expect(c2paService.editSources, isEmpty);
        expect(pending, isEmpty);
      });

      test('waits for the unsigned recording an edit was made from', () async {
        final clip = editOf([
          C2paEditSource(path: recording.path, recordingSha256: recordingHash),
        ]);

        final pending = await NativeProofModeService.signOwnClips([clip]);

        expect(c2paService.signVideoInPlaceCallCount, 1);
        expect(c2paService.editSources, isEmpty);
        expect(pending, {clip.id});
      });
    });

    group('signEditSteps', () {
      const sources = [C2paEditSource(path: '/clips/signed.mp4')];
      late File step;

      setUp(() async {
        step = File('${directory.path}/reversed.mp4');
        await step.writeAsBytes(const [7, 8, 9]);
      });

      test('signs a step as an edit of its sources', () async {
        final recorded = <String>[];
        NativeProofModeService.lateProofRecorder = (path, _) async =>
            recorded.add(path);

        final pending = await NativeProofModeService.signEditSteps([
          (path: step.path, sources: sources),
        ]);

        expect(c2paService.editSources, equals([sources]));
        expect(c2paService.signVideoInPlaceCallCount, 0);
        expect(pending, isEmpty);
        expect(recorded, equals([step.path]));
      });

      test('signs a file two steps name once', () async {
        await NativeProofModeService.signEditSteps([
          (path: step.path, sources: sources),
          (path: step.path, sources: sources),
        ]);

        expect(c2paService.editSources, hasLength(1));
      });

      test('leaves a step that is already signed alone', () async {
        c2paService.sourcesWithManifest.add(step.path);

        final pending = await NativeProofModeService.signEditSteps([
          (path: step.path, sources: sources),
        ]);

        expect(c2paService.editSources, isEmpty);
        expect(pending, isEmpty);
      });

      test('leaves footage named among its own sources alone', () async {
        final pending = await NativeProofModeService.signEditSteps([
          (path: step.path, sources: [C2paEditSource(path: step.path)]),
          (path: step.path, sources: const []),
        ]);

        expect(c2paService.editSources, isEmpty);
        expect(c2paService.signVideoInPlaceCallCount, 0);
        expect(pending, isEmpty);
      });

      test('keeps a step pending while its signing cannot run', () async {
        c2paService.editFailure = C2paSigningFailureReason.network;

        final pending = await NativeProofModeService.signEditSteps([
          (path: step.path, sources: sources),
        ]);

        expect(pending, {step.path});
      });

      test('does not keep a step of unproven footage pending', () async {
        c2paService.editFailure = C2paSigningFailureReason.sourceUnattested;

        final pending = await NativeProofModeService.signEditSteps([
          (path: step.path, sources: sources),
        ]);

        expect(c2paService.editSources, hasLength(1));
        expect(pending, isEmpty);
      });

      test('skips a step whose file is gone', () async {
        await step.delete();

        final pending = await NativeProofModeService.signEditSteps([
          (path: step.path, sources: sources),
        ]);

        expect(c2paService.editSources, isEmpty);
        expect(pending, isEmpty);
      });
    });
  });

  group('photos the camera took', () {
    const binding = NostrCreatorBindingAssertion(
      assertionLabel: NostrCreatorBindingService.assertionLabel,
      payloadJson: '{"pubkey":"sender"}',
      signature: 'sender-signature',
      pubkey: 'sender',
    );

    late Directory directory;
    late File photo;
    late _EditC2paSigningService c2paService;
    late List<String> provenPaths;
    late bool available;

    Future<void> prove(File file) async {
      final hash = await NativeProofModeService.generateSha256FileHash(
        file.path,
      );
      final proofDir = Directory('${directory.path}/$hash');
      await proofDir.create();
      await File('${proofDir.path}/$hash.asc').writeAsString('signature');
    }

    setUp(() async {
      directory = await Directory.systemTemp.createTemp(
        'native-proofmode-photo-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      photo = File('${directory.path}/still.jpg');
      await photo.writeAsBytes(const [1, 2, 3]);
      c2paService = _EditC2paSigningService();
      NativeProofModeService.c2paSigningServiceFactoryOverride = () =>
          c2paService;
      provenPaths = [];
      available = true;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, (call) async {
            final args = call.arguments as Map<Object?, Object?>?;
            switch (call.method) {
              case 'isAvailable':
                return available;
              case 'generateProof':
                provenPaths.add(args!['mediaPath']! as String);
                return 'a' * 64;
              case 'getProofDir':
                final dir = Directory(
                  '${directory.path}/${args!['proofHash']}',
                );
                return dir.existsSync() ? dir.path : null;
              default:
                fail('Unexpected proof mode method call: ${call.method}');
            }
          });
    });

    group('recordCapturedPhoto', () {
      test('proves the photo', () async {
        await NativeProofModeService.recordCapturedPhoto(photo.path);

        expect(provenPaths, equals([photo.path]));
      });

      test('proves nothing where ProofMode is unavailable', () async {
        available = false;

        await NativeProofModeService.recordCapturedPhoto(photo.path);

        expect(provenPaths, isEmpty);
      });
    });

    group('signOwnPhotos', () {
      test('never signs a still whose signing as an edit failed', () async {
        c2paService.editFailure = C2paSigningFailureReason.network;

        final pending = await NativeProofModeService.signEditSteps([
          (
            path: photo.path,
            sources: const [C2paEditSource(path: '/clips/footage.mp4')],
          ),
        ]);
        await NativeProofModeService.signOwnPhotos([photo.path]);

        expect(c2paService.editSources, hasLength(1));
        expect(pending, equals({photo.path}));
        expect(provenPaths, isEmpty);
        expect(c2paService.signedPhotos, isEmpty);
      });

      test(
        'leaves a still made from unattested sources unsigned for good',
        () async {
          c2paService.editFailure = C2paSigningFailureReason.sourceUnattested;

          final pending = await NativeProofModeService.signEditSteps([
            (
              path: photo.path,
              sources: const [C2paEditSource(path: '/clips/footage.mp4')],
            ),
          ]);

          expect(pending, isEmpty);
          expect(provenPaths, isEmpty);
        },
      );

      test('signs a proven photo once as a capture', () async {
        await prove(photo);

        final pending = await NativeProofModeService.signOwnPhotos([
          photo.path,
          photo.path,
        ]);

        expect(c2paService.signedPhotos.map((signed) => signed.$1), [
          photo.path,
        ]);
        expect(pending, isEmpty);
      });

      test('leaves a photo without a proof alone', () async {
        final pending = await NativeProofModeService.signOwnPhotos([
          photo.path,
        ]);

        expect(c2paService.signedPhotos, isEmpty);
        expect(pending, isEmpty);
      });

      test('leaves a proven video alone', () async {
        // A rendered edit has a proof too, and is no photo the camera took.
        final render = File('${directory.path}/render.mp4');
        await render.writeAsBytes(const [4, 5, 6]);
        await prove(render);

        await NativeProofModeService.signOwnPhotos([render.path]);

        expect(c2paService.signedPhotos, isEmpty);
        expect(c2paService.signVideoInPlaceCallCount, 0);
      });

      test('leaves a signed photo alone', () async {
        await prove(photo);
        c2paService.sourcesWithManifest.add(photo.path);

        final pending = await NativeProofModeService.signOwnPhotos([
          photo.path,
        ]);

        expect(c2paService.signedPhotos, isEmpty);
        expect(pending, isEmpty);
      });

      test('keeps a photo pending while its signing cannot run', () async {
        await prove(photo);
        c2paService.photoSigningFails = true;

        final pending = await NativeProofModeService.signOwnPhotos([
          photo.path,
        ]);

        expect(pending, {photo.path});
      });

      test('binds the photo to the account it is signed for', () async {
        await prove(photo);

        await NativeProofModeService.withCreatorBindingFactory(
          (_) async => binding,
          () => NativeProofModeService.signOwnPhotos([photo.path]),
        );

        expect(c2paService.signedPhotos.single.$2, binding);
      });

      test('leaves a photo unsigned once the account changed', () async {
        await prove(photo);

        final pending = await NativeProofModeService.withCreatorBindingFactory(
          (_) async => throw const CreatorBindingAccountChangedException(),
          () => NativeProofModeService.signOwnPhotos([photo.path]),
        );

        expect(c2paService.signedPhotos, isEmpty);
        expect(pending, {photo.path});
      });
    });
  });

  group('proofFile creator binding', () {
    const accountBinding = NostrCreatorBindingAssertion(
      assertionLabel: NostrCreatorBindingService.assertionLabel,
      payloadJson: '{"pubkey":"account"}',
      signature: 'account-signature',
      pubkey: 'account',
    );
    const publishBinding = NostrCreatorBindingAssertion(
      assertionLabel: NostrCreatorBindingService.assertionLabel,
      payloadJson: '{"pubkey":"publish"}',
      signature: 'publish-signature',
      pubkey: 'publish',
    );
    const generatedProofHash =
        'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

    late File video;
    late _SuccessfulC2paSigningService c2paService;
    late List<String> boundPaths;

    setUp(() async {
      final directory = await Directory.systemTemp.createTemp(
        'native-proofmode-binding-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      video = File('${directory.path}/video.mp4');
      await video.writeAsBytes(const [1, 2, 3, 4]);
      final proofDir = Directory('${directory.path}/$generatedProofHash');
      await proofDir.create();
      await File(
        '${proofDir.path}/$generatedProofHash.asc',
      ).writeAsString('signature');

      c2paService = _SuccessfulC2paSigningService(video.path);
      NativeProofModeService.c2paSigningServiceFactoryOverride = () =>
          c2paService;
      boundPaths = [];
      NativeProofModeService.creatorBindingFactory = (path) async {
        boundPaths.add(path);
        return accountBinding;
      };
      addTearDown(() => NativeProofModeService.creatorBindingFactory = null);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, (call) async {
            switch (call.method) {
              case 'isAvailable':
                return true;
              case 'getProofDir':
                final args = call.arguments as Map<Object?, Object?>;
                return args['proofHash'] == generatedProofHash
                    ? proofDir.path
                    : null;
              case 'generateProof':
                return generatedProofHash;
              default:
                fail('Unexpected proof mode method call: ${call.method}');
            }
          });
    });

    test('embeds the signed-in account in the manifest it signs', () async {
      final proofData = await NativeProofModeService.proofFile(video);

      expect(boundPaths, equals([video.path]));
      expect(c2paService.signedCreatorBinding, same(accountBinding));
      // Only the publish flow reports a binding in the proof metadata, so a
      // recording's proof reads exactly as it did before bindings existed.
      expect(proofData, isNotNull);
      expect(proofData!.hasCreatorIdentityMetadata, isFalse);
    });

    test(
      'binds through the factory a caller pinned, not the live one',
      () async {
        const pinnedBinding = NostrCreatorBindingAssertion(
          assertionLabel: NostrCreatorBindingService.assertionLabel,
          payloadJson: '{"pubkey":"pinned"}',
          signature: 'pinned-signature',
          pubkey: 'pinned',
        );
        final pinnedPaths = <String>[];

        await NativeProofModeService.withCreatorBindingFactory((path) async {
          pinnedPaths.add(path);
          return pinnedBinding;
        }, () => NativeProofModeService.proofFile(video));

        expect(pinnedPaths, equals([video.path]));
        expect(boundPaths, isEmpty);
        expect(c2paService.signedCreatorBinding, same(pinnedBinding));
      },
    );

    test('binds through the live factory again once the pin ends', () async {
      await NativeProofModeService.withCreatorBindingFactory(
        (path) async => null,
        () async {},
      );

      await NativeProofModeService.proofFile(video);

      expect(boundPaths, equals([video.path]));
      expect(c2paService.signedCreatorBinding, same(accountBinding));
    });

    test('signs with the binding the caller passes instead', () async {
      final proofData = await NativeProofModeService.proofFile(
        video,
        creatorBindingAssertion: publishBinding,
      );

      expect(boundPaths, isEmpty);
      expect(c2paService.signedCreatorBinding, same(publishBinding));
      expect(
        proofData?.creatorBindingPayloadJson,
        equals(publishBinding.payloadJson),
      );
    });
  });

  group('readProofMetadata', () {
    test('hands on the stored device attestation unchanged', () async {
      const hash =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      const chain =
          '-----BEGIN CERTIFICATE-----\nMIIB8jCCAXqgAwIB\nAgIR\n'
          '-----END CERTIFICATE-----\n'
          '-----BEGIN CERTIFICATE-----\nMIIDkzCCAXugAwIB\n'
          '-----END CERTIFICATE-----\n';
      final proofDir = await Directory.systemTemp.createTemp(
        'native-proofmode-metadata-test-',
      );
      addTearDown(() => proofDir.delete(recursive: true));
      await File('${proofDir.path}/$hash.attest').writeAsString(chain);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            proofModeChannel,
            (call) async => proofDir.path,
          );

      final metadata = await NativeProofModeService.readProofMetadata(hash);

      expect(
        model.NativeProofData.fromMetadata(metadata!).deviceAttestation,
        equals(chain),
      );
    });
  });

  group('proofFile Android device attestation', () {
    // ProofMode leaves the attestation out while the phone is offline and
    // never adds it later, so the app asks the keystore itself.
    const chain =
        '-----BEGIN CERTIFICATE-----\nMIIB\n-----END CERTIFICATE-----\n';

    late Directory directory;
    late File video;
    late String videoHash;
    late List<String> calls;
    late Future<void> Function() attest;

    File attestationFile() => File('${directory.path}/$videoHash.attest');

    setUp(() async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      directory = await Directory.systemTemp.createTemp(
        'native-proofmode-android-attest-test-',
      );
      video = File('${directory.path}/video.mp4');
      await video.writeAsBytes(const [1, 2, 3, 4]);
      videoHash = await NativeProofModeService.generateSha256FileHash(
        video.path,
      );
      await File(
        '${directory.path}/$videoHash.asc',
      ).writeAsString('signature');

      calls = [];
      attest = () => attestationFile().writeAsString(chain);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, (call) async {
            calls.add(call.method);
            switch (call.method) {
              case 'isAvailable':
                return true;
              case 'getProofDir':
                return directory.path;
              case 'generateProof':
                return videoHash;
              case 'attestProof':
                final args = call.arguments as Map<Object?, Object?>;
                expect(args['proofHash'], videoHash);
                await attest();
                return null;
              default:
                fail('Unexpected proof mode method call: ${call.method}');
            }
          });
    });

    tearDown(() async {
      debugDefaultTargetPlatformOverride = null;
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    test('attests the file it generates a proof for', () async {
      NativeProofModeService.c2paSigningServiceFactoryOverride = () =>
          _FailingC2paSigningService(video.path);

      final proofData = await NativeProofModeService.proofFile(video);

      expect(proofData!.deviceAttestation, chain);
      expect(calls, containsAllInOrder(['generateProof', 'attestProof']));
    });

    test('makes up for an attestation an existing proof lacks', () async {
      NativeProofModeService.c2paSigningServiceFactoryOverride =
          _ExistingProofC2paSigningService.new;

      final proofData = await NativeProofModeService.proofFile(video);

      expect(proofData!.deviceAttestation, chain);
      expect(proofData.c2paManifestId, 'urn:c2pa:existing');
      expect(proofData.pgpSignature, 'signature');
      expect(calls, isNot(contains('generateProof')));
    });

    test('leaves the attestation of an existing proof alone', () async {
      NativeProofModeService.c2paSigningServiceFactoryOverride =
          _ExistingProofC2paSigningService.new;
      await attestationFile().writeAsString('stored chain');

      final proofData = await NativeProofModeService.proofFile(video);

      expect(proofData!.deviceAttestation, 'stored chain');
      expect(calls, isNot(contains('attestProof')));
    });

    test('keeps the proof and logs why when attesting fails', () async {
      NativeProofModeService.c2paSigningServiceFactoryOverride = () =>
          _FailingC2paSigningService(video.path);
      attest = () async => throw PlatformException(
        code: 'ATTESTATION_FAILED',
        message: 'java.security.ProviderException: no attestation keys',
      );

      final proofData = await NativeProofModeService.proofFile(video);

      expect(proofData!.pgpSignature, 'signature');
      expect(proofData.deviceAttestation, isNull);
      expect(
        _latestLogContaining('No device attestation for $videoHash')?.message,
        contains('no attestation keys'),
      );
    });
  });

  group('proofFile iOS device attestation', () {
    // Pins the split introduced with per-account App Attest keys: generation
    // runs before the publishing account is fixed, so it cannot mint a payload
    // that binds one. [IosDeviceAttestationService] does that at publish time.
    late Directory directory;
    late File video;
    late Directory proofDir;

    const generatedProofHash =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

    setUp(() async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      directory = await Directory.systemTemp.createTemp(
        'native-proofmode-attest-test-',
      );
      video = File('${directory.path}/video.mp4');
      await video.writeAsBytes(const [1, 2, 3, 4]);

      proofDir = Directory('${directory.path}/$generatedProofHash');
      await proofDir.create();
      await File(
        '${proofDir.path}/$generatedProofHash.asc',
      ).writeAsString('signature');

      NativeProofModeService.c2paSigningServiceFactoryOverride = () =>
          _SuccessfulC2paSigningService(video.path);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, (call) async {
            switch (call.method) {
              case 'isAvailable':
                return true;
              case 'getProofDir':
                final args = call.arguments as Map<Object?, Object?>;
                return args['proofHash'] == generatedProofHash
                    ? proofDir.path
                    : null;
              case 'generateProof':
                return generatedProofHash;
              default:
                fail('Unexpected proof mode method call: ${call.method}');
            }
          });
    });

    tearDown(() async {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(attestationChannel, null);
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    test('defers App Attest to publish time', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            attestationChannel,
            (call) async => fail(
              'App Attest must wait for the publishing account to be known',
            ),
          );

      final proofData = await NativeProofModeService.proofFile(video);

      expect(proofData, isNotNull);
      expect(proofData!.videoHash, generatedProofHash);
      expect(proofData.deviceAttestation, isNull);
      expect(
        File('${proofDir.path}/$generatedProofHash.attest').existsSync(),
        isFalse,
      );
    });
  });
}

Iterable<LogEntry> _logsContaining(String message) {
  return LogCaptureService().getRecentLogs().where(
    (log) => log.message.contains(message),
  );
}

LogEntry? _latestLogContaining(String message) {
  final matches = _logsContaining(message);
  return matches.isEmpty ? null : matches.last;
}

class _FailingC2paSigningService extends C2paSigningService {
  _FailingC2paSigningService(this.videoPath);

  final String videoPath;
  int readManifestCallCount = 0;

  @override
  Future<C2paSigningResult> signVideoInPlace({
    required String videoPath,
    NostrCreatorBindingAssertion? creatorBindingAssertion,
    Map<String, dynamic>? cawgIdentityAssertion,
    bool enableAdvancedCawgEmbedding = false,
  }) async {
    return C2paSigningResult(
      signedFilePath: this.videoPath,
      success: false,
      error: 'PlatformException(C2PA_ERROR, A TLS error caused the secure connection to fail., null, null)',
      failureReason: C2paSigningFailureReason.tls,
    );
  }

  @override
  Future<ManifestStoreInfo?> readManifest(String filePath) async {
    readManifestCallCount += 1;
    return null;
  }
}

class _ExistingProofC2paSigningService extends C2paSigningService {
  int readManifestCallCount = 0;
  int signVideoInPlaceCallCount = 0;

  @override
  Future<C2paSigningResult> signVideoInPlace({
    required String videoPath,
    NostrCreatorBindingAssertion? creatorBindingAssertion,
    Map<String, dynamic>? cawgIdentityAssertion,
    bool enableAdvancedCawgEmbedding = false,
  }) async {
    signVideoInPlaceCallCount += 1;
    throw StateError('Existing proof must not be signed again');
  }

  @override
  Future<ManifestStoreInfo?> readManifest(String filePath) async {
    readManifestCallCount += 1;
    return const ManifestStoreInfo(activeManifest: 'urn:c2pa:existing');
  }
}

class _SuccessfulC2paSigningService extends C2paSigningService {
  _SuccessfulC2paSigningService(this.videoPath);

  final String videoPath;
  int readManifestCallCount = 0;
  int signVideoInPlaceCallCount = 0;
  NostrCreatorBindingAssertion? signedCreatorBinding;

  @override
  Future<C2paSigningResult> signVideoInPlace({
    required String videoPath,
    NostrCreatorBindingAssertion? creatorBindingAssertion,
    Map<String, dynamic>? cawgIdentityAssertion,
    bool enableAdvancedCawgEmbedding = false,
  }) async {
    signVideoInPlaceCallCount += 1;
    signedCreatorBinding = creatorBindingAssertion;
    return C2paSigningResult(
      signedFilePath: this.videoPath,
      success: true,
      manifest: const ManifestStoreInfo(activeManifest: 'urn:c2pa:generated'),
    );
  }

  @override
  Future<ManifestStoreInfo?> readManifest(String filePath) async {
    readManifestCallCount += 1;
    return const ManifestStoreInfo(activeManifest: 'urn:c2pa:generated');
  }
}

class _EditC2paSigningService extends C2paSigningService {
  final editSources = <List<C2paEditSource>>[];
  final sourcesWithManifest = <String>{};
  final signedPhotos = <(String, NostrCreatorBindingAssertion?)>[];
  C2paSigningFailureReason? editFailure;

  /// The signer's word for a source it refuses although it has a manifest.
  String? refusedSignedSource;
  bool photoSigningFails = false;
  int signVideoInPlaceCallCount = 0;

  @override
  Future<C2paSigningResult> signPhotoInPlace({
    required String photoPath,
    NostrCreatorBindingAssertion? creatorBindingAssertion,
  }) async {
    if (photoSigningFails) {
      return C2paSigningResult(signedFilePath: photoPath, success: false);
    }
    signedPhotos.add((photoPath, creatorBindingAssertion));
    return C2paSigningResult(signedFilePath: photoPath, success: true);
  }

  /// The manifest a capture is signed with; null fails it, as offline.
  String? captureManifest;

  /// Why signing a capture fails while [captureManifest] is null.
  C2paSigningFailureReason? captureFailure;

  @override
  Future<C2paSigningResult> signEditInPlace({
    required String outputPath,
    required List<C2paEditSource> sources,
    List<String> actions = const [C2paEditActions.edited],
    NostrCreatorBindingAssertion? creatorBindingAssertion,
  }) async {
    editSources.add(sources);
    final failure = editFailure;
    return failure == null
        ? C2paSigningResult(
            signedFilePath: outputPath,
            success: true,
            manifest: const ManifestStoreInfo(activeManifest: 'urn:c2pa:edit'),
          )
        : C2paSigningResult(
            signedFilePath: outputPath,
            success: false,
            failureReason: failure,
            failureDetail: failure == C2paSigningFailureReason.sourceUnattested
                ? refusedSignedSource ??
                      (sources.isEmpty
                          ? C2paSigningResult.noSourceVideo
                          : C2paSigningResult.noManifest)
                : null,
          );
  }

  @override
  Future<C2paSigningResult> signVideoInPlace({
    required String videoPath,
    NostrCreatorBindingAssertion? creatorBindingAssertion,
    Map<String, dynamic>? cawgIdentityAssertion,
    bool enableAdvancedCawgEmbedding = false,
  }) async {
    signVideoInPlaceCallCount += 1;
    final manifest = captureManifest;
    return manifest == null
        ? C2paSigningResult(
            signedFilePath: videoPath,
            success: false,
            failureReason: captureFailure,
          )
        : C2paSigningResult(
            signedFilePath: videoPath,
            success: true,
            manifest: ManifestStoreInfo(activeManifest: manifest),
          );
  }

  @override
  Future<ManifestStoreInfo?> readManifest(String filePath) async =>
      sourcesWithManifest.contains(filePath)
      ? const ManifestStoreInfo(activeManifest: 'urn:c2pa:existing')
      : null;
}
