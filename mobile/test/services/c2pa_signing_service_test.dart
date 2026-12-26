// ABOUTME: Tests C2PA signing failure handling and derived-file re-signing
// ABOUTME: Covers typed failures, manifest gates, and parent ingredients

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:c2pa_flutter/c2pa.dart';
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/c2pa_creator_binding_signer.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:unified_logger/unified_logger.dart';

/// Any non-empty token: without one the service never reaches [C2pa].
const _testSigningToken = 'test-signing-token';

class _MockC2pa extends Mock implements C2pa {}

class _MockManifestBuilder extends Mock implements ManifestBuilder {}

/// Records what a layout pass is given, and signs [result] for it.
class _FakeBindingSigner extends Fake implements C2paCreatorBindingSigner {
  _FakeBindingSigner(this.result, {this.layoutBuilder});

  final BoundCreatorBinding? result;

  /// The builder of the layout pass, which the caller configures.
  final ManifestBuilder? layoutBuilder;

  int bindCalls = 0;
  String? sourcePath;
  String? layoutManifestJson;
  RemoteSigner? signer;
  final compared = <(String, BoundCreatorBinding)>[];

  @override
  Future<BoundCreatorBinding?> bind(
    PendingCreatorBinding binding, {
    required String sourcePath,
    required RemoteSigner signer,
    required String Function(NostrCreatorBindingAssertion binding) manifestJson,
    Future<void> Function(ManifestBuilder builder)? configure,
  }) async {
    bindCalls++;
    this.sourcePath = sourcePath;
    this.signer = signer;
    layoutManifestJson = manifestJson(binding.placeholder);
    if (layoutBuilder case final builder?) await configure!(builder);
    return result;
  }

  @override
  Future<void> reportIfUnbound(
    String signedPath,
    BoundCreatorBinding bound,
  ) async {
    // The caller replaces the recording with this file right afterwards.
    expect(File(signedPath).existsSync(), isTrue);
    compared.add((signedPath, bound));
  }
}

NostrCreatorBindingAssertion _binding(String signature) =>
    NostrCreatorBindingAssertion(
      assertionLabel: NostrCreatorBindingService.assertionLabel,
      payloadJson: '{"pubkey":"abc","signature":"$signature"}',
      signature: signature,
      pubkey: 'abc',
    );

final _pendingBinding = PendingCreatorBinding(
  placeholder: _binding('000'),
  sign: (_) async => null,
);

final _boundBinding = BoundCreatorBinding(
  assertion: _binding('sig'),
  hardBindingDigest: 'digest',
);

Future<ClipProvenanceResult> _verified(
  String path, {
  required bool unsettledSignerIsUnavailable,
}) async => const ClipProvenanceResult(ClipProvenanceStatus.verified);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(const IngredientConfig());
    registerFallbackValue(const ActionConfig(action: 'c2pa.edited'));
    registerFallbackValue(const RemoteSigner(configurationUrl: ''));
    registerFallbackValue(ManifestIntent.create);
    registerFallbackValue(DigitalSourceType.digitalCapture);
  });

  group(C2paSigningService, () {
    late _MockC2pa mockC2pa;
    late C2paSigningService service;
    late Directory tempDir;

    setUp(() {
      PackageInfo.setMockInitialValues(
        appName: 'Divine',
        packageName: 'app.divine',
        version: '1.2.3',
        buildNumber: '10',
        buildSignature: '',
      );
      mockC2pa = _MockC2pa();
      service = C2paSigningService(
        signingToken: _testSigningToken,
        c2pa: mockC2pa,
        checkSource: _verified,
      );
      tempDir = Directory.systemTemp.createTempSync('c2pa_resign_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    File writeFile(String name, List<int> bytes) {
      final file = File('${tempDir.path}/$name')..writeAsBytesSync(bytes);
      return file;
    }

    List<String> signedLeftovers() => tempDir
        .listSync()
        .whereType<File>()
        .map((file) => file.uri.pathSegments.last)
        .where((name) => name.startsWith('c2pa_signed_'))
        .toList();

    void stubSourcesAttested({Set<String> unattested = const {}}) {
      when(() => mockC2pa.readManifestFromFile(any())).thenAnswer(
        (invocation) async =>
            unattested.contains(invocation.positionalArguments.single)
            ? throw const C2paManifestNotFoundException(
                'ManifestNotFound: no JUMBF data found',
              )
            : const ManifestStoreInfo(activeManifest: 'urn:c2pa:x'),
      );
    }

    _MockManifestBuilder stubBuilder({required List<int> signedBytes}) {
      final builder = _MockManifestBuilder();
      when(() => mockC2pa.createBuilder(any()))
          .thenAnswer((_) async => builder);
      when(
        () => builder.addIngredientFromFile(
          path: any(named: 'path'),
          config: any(named: 'config'),
        ),
      ).thenAnswer((_) async {});
      when(() => builder.setIntent(any(), any())).thenAnswer((_) async {});
      when(() => builder.addAction(any())).thenAnswer((_) async {});
      when(builder.dispose).thenAnswer((_) async {});
      when(
        () => builder.signFile(
          sourcePath: any(named: 'sourcePath'),
          destPath: any(named: 'destPath'),
          signer: any(named: 'signer'),
        ),
      ).thenAnswer((invocation) async {
        File(
          invocation.namedArguments[#destPath] as String,
        ).writeAsBytesSync(signedBytes);
        return BuilderFileSignResult(manifestSize: signedBytes.length);
      });
      return builder;
    }

    group('failure classification', () {
      test('classifies iOS secure connection failures as TLS errors', () {
        final reason = C2paSigningService.classifyFailureReason(
          const C2paSdkException(
            'A TLS error caused the secure connection to fail.',
          ),
        );

        expect(reason, C2paSigningFailureReason.tls);
      });

      test('classifies connection failures as network errors', () {
        final reason = C2paSigningService.classifyFailureReason(
          const C2paSdkException(
            'Connection reset by peer',
          ),
        );

        expect(reason, C2paSigningFailureReason.network);
      });

      test('classifies cannot-connect failures as network errors', () {
        final reason = C2paSigningService.classifyFailureReason(
          const C2paSdkException(
            'Could not connect to the server.',
          ),
        );

        expect(reason, C2paSigningFailureReason.network);
      });

      test('classifies signing timeouts as network errors', () {
        final reason = C2paSigningService.classifyFailureReason(
          TimeoutException('signing timed out'),
        );

        expect(reason, C2paSigningFailureReason.network);
      });

      test('classifies COSE signature failures as signing credentials', () {
        final reason = C2paSigningService.classifyFailureReason(
          const C2paPlatformException(
            'ERROR',
            'Signature: internal error (COSE signature invalid)',
          ),
        );

        expect(reason, C2paSigningFailureReason.signingCredential);
      });

      test('returns typed failure reason when remote signing throws', () async {
        final video = writeFile('video.mp4', const [0, 1, 2, 3]);
        final failingService = C2paSigningService(
          signingToken: _testSigningToken,
          c2pa: _FailingC2pa(
            const C2paSdkException(
              'A TLS error caused the secure connection to fail.',
            ),
          ),
        );

        final result = await failingService.signVideoInPlace(
          videoPath: video.path,
        );

        expect(result.success, isFalse);
        expect(result.signedFilePath, video.path);
        expect(result.failureReason, C2paSigningFailureReason.tls);
        expect(result.missingC2paReason, equals('tls.C2PA_ERROR'));
        expect(result.error, contains('A TLS error caused'));
      });

      test(
        'times out a hung remote-signing call and fails best-effort (#6058)',
        () async {
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final hangingService = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: _HangingC2pa(),
            signingTimeout: const Duration(milliseconds: 10),
          );

          final result = await hangingService.signVideoInPlace(
            videoPath: video.path,
          );

          expect(result.success, isFalse);
          expect(
            result.signedFilePath,
            video.path,
            reason: 'the original file is returned untouched on failure',
          );
          expect(result.failureReason, C2paSigningFailureReason.network);
          expect(result.missingC2paReason, equals('network.timeout'));
        },
      );

      test(
        'deletes the orphaned signed file when the native call finishes after '
        'the timeout (#6058)',
        () async {
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final native = _HeldWritingC2pa();
          final slowService = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: native,
            signingTimeout: const Duration(milliseconds: 10),
          );

          final result = await slowService.signVideoInPlace(
            videoPath: video.path,
          );
          expect(result.success, isFalse);
          expect(result.failureReason, C2paSigningFailureReason.network);

          expect(native.outputPath, isNotNull);
          final removed = video.parent
              .watch(events: FileSystemEvent.delete)
              .firstWhere((event) => event.path == native.outputPath);
          native.release.complete();
          await removed;

          expect(
            signedLeftovers(),
            isEmpty,
            reason:
                'a signing call that finishes past the timeout must not leave '
                'a stray c2pa_signed_*.mp4 behind',
          );
        },
      );
    });

    group('signVideoInPlace', () {
      test(
        'deletes the partial output when the native call throws (#7739)',
        () async {
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final failingService = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: _WriteThenThrowC2pa(
              const [7, 7, 7],
              const C2paPlatformException(
                'ERROR',
                'Signature: internal error (COSE signature invalid)',
              ),
            ),
          );

          final result = await failingService.signVideoInPlace(
            videoPath: video.path,
          );

          expect(result.success, isFalse);
          expect(
            result.failureReason,
            C2paSigningFailureReason.signingCredential,
          );
          expect(result.signedFilePath, video.path);
          expect(video.readAsBytesSync(), equals([0, 1, 2, 3]));
          expect(
            signedLeftovers(),
            isEmpty,
            reason:
                'a signing call that throws after writing its output must not '
                'leave a stray c2pa_signed_*.mp4 behind',
          );
        },
      );

      test(
        'does not replace the recording with a zero-byte output (#7739)',
        () async {
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final emptyOutputService = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: _WritingC2pa(const []),
          );

          final result = await emptyOutputService.signVideoInPlace(
            videoPath: video.path,
          );

          expect(result.success, isFalse);
          expect(result.failureReason, C2paSigningFailureReason.outputMissing);
          expect(result.signedFilePath, video.path);
          expect(
            video.readAsBytesSync(),
            equals([0, 1, 2, 3]),
            reason:
                'an empty signing output must never overwrite the recording',
          );
          expect(signedLeftovers(), isEmpty);
        },
      );

      test(
        'replaces the original in place and leaves nothing else behind',
        () async {
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final c2pa = _WritingC2pa(const [7, 8, 9, 10, 11]);
          final service = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: c2pa,
          );

          final result = await service.signVideoInPlace(videoPath: video.path);

          expect(result.success, isTrue);
          expect(result.error, isNull);
          expect(result.failureReason, isNull);
          expect(result.signedFilePath, video.path);
          expect(video.readAsBytesSync(), equals([7, 8, 9, 10, 11]));
          // No `.old` original, no orphaned `c2pa_signed_*` temp file.
          expect(
            tempDir.listSync().whereType<File>().map(
              (file) => file.uri.pathSegments.last,
            ),
            equals(['video.mp4']),
          );
          // Handed to the caller so ProofMode does not read the same manifest
          // off the same file a second time (#8799).
          expect(result.manifest?.activeManifest, 'urn:c2pa:signed');
          expect(c2pa.readManifestCallCount, 1);
        },
      );

      test('signs with the token the service was built with', () async {
        final video = writeFile('video.mp4', const [0, 1, 2, 3]);
        final c2pa = _WritingC2pa(const [7, 8, 9]);
        final service = C2paSigningService(
          signingToken: _testSigningToken,
          c2pa: c2pa,
        );

        await service.signVideoInPlace(videoPath: video.path);

        expect(
          c2pa.lastSigner,
          isA<RemoteSigner>().having(
            (signer) => signer.bearerToken,
            'bearerToken',
            _testSigningToken,
          ),
        );
      });

      test(
        'does not contact the signer in a build without a token',
        () async {
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final tokenless = C2paSigningService(
            c2pa: mockC2pa,
            signingToken: '',
          );

          final result = await tokenless.signVideoInPlace(
            videoPath: video.path,
          );

          expect(result.success, isFalse);
          expect(result.failureReason, C2paSigningFailureReason.missingToken);
          expect(result.signedFilePath, video.path);
          expect(video.readAsBytesSync(), equals([0, 1, 2, 3]));
          verifyZeroInteractions(mockC2pa);
        },
      );

      test('treats a whitespace-only token as no token', () async {
        final video = writeFile('video.mp4', const [0, 1, 2, 3]);
        final blank = C2paSigningService(c2pa: mockC2pa, signingToken: ' \n');

        final result = await blank.signVideoInPlace(videoPath: video.path);

        expect(result.failureReason, C2paSigningFailureReason.missingToken);
        verifyZeroInteractions(mockC2pa);
      });

      test(
        'keeps the recording when the output carries no manifest (#8799)',
        () async {
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final service = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: _WritingC2pa(const [7, 8, 9], manifest: null),
          );

          final result = await service.signVideoInPlace(videoPath: video.path);

          expect(result.success, isFalse);
          expect(result.failureReason, C2paSigningFailureReason.outputMissing);
          expect(result.signedFilePath, video.path);
          expect(result.manifest, isNull);
          expect(
            video.readAsBytesSync(),
            equals([0, 1, 2, 3]),
            reason:
                'a non-empty output that was never stamped must not replace '
                'the only copy of the recording',
          );
          expect(signedLeftovers(), isEmpty);
        },
      );

      test(
        'keeps the recording when the manifest has no active claim (#8799)',
        () async {
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final service = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: _WritingC2pa(
              const [7, 8, 9],
              manifest: const ManifestStoreInfo(),
            ),
          );

          final result = await service.signVideoInPlace(videoPath: video.path);

          expect(result.success, isFalse);
          expect(result.failureReason, C2paSigningFailureReason.outputMissing);
          expect(video.readAsBytesSync(), equals([0, 1, 2, 3]));
          expect(signedLeftovers(), isEmpty);
        },
      );

      test(
        'keeps the recording when the manifest fails validation (#8799)',
        () async {
          // How a signed file reads back once its media bytes change: the
          // untrusted-credential finding every ProofSign file carries, plus a
          // hash mismatch, which is the actual evidence of breakage.
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final service = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: _WritingC2pa(
              const [7, 8, 9],
              manifest: const ManifestStoreInfo(
                activeManifest: 'urn:c2pa:broken',
                validationErrors: [
                  ValidationError(
                    code: 'signingCredential.untrusted',
                    message: 'signing certificate untrusted',
                  ),
                  ValidationError(
                    code: 'assertion.bmffHash.mismatch',
                    message: 'asset hash error',
                  ),
                ],
                validationStatus: ValidationStatus.invalid,
              ),
            ),
          );

          final result = await service.signVideoInPlace(videoPath: video.path);

          expect(result.success, isFalse);
          expect(result.failureReason, C2paSigningFailureReason.outputMissing);
          expect(result.error, contains('assertion.bmffHash.mismatch'));
          expect(video.readAsBytesSync(), equals([0, 1, 2, 3]));
          expect(signedLeftovers(), isEmpty);
        },
      );

      test(
        'accepts a genuine ProofSign signature, whose only finding is an '
        'untrusted signing credential (#8799)',
        () async {
          // What the native reader returns for a real Divine-signed capture.
          // The app loads no C2PA trust anchors, so this is the normal
          // success shape, and the plugin still flags it `invalid`.
          final genuine = ManifestStoreInfo.fromMap(const <String, dynamic>{
            'active_manifest': 'urn:c2pa:signed',
            'validation_status': <dynamic>[
              <String, dynamic>{
                'code': 'signingCredential.untrusted',
                'url': 'self#jumbf=/c2pa/urn:c2pa:signed/c2pa.signature',
                'explanation': 'signing certificate untrusted',
              },
            ],
          });
          expect(genuine.validationStatus, ValidationStatus.invalid);
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final service = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: _WritingC2pa(const [7, 8, 9], manifest: genuine),
          );

          final result = await service.signVideoInPlace(videoPath: video.path);

          expect(result.success, isTrue);
          expect(result.manifest?.activeManifest, 'urn:c2pa:signed');
          expect(video.readAsBytesSync(), equals([7, 8, 9]));
          expect(signedLeftovers(), isEmpty);
        },
      );

      test(
        'keeps the recording when the output cannot be read at all (#8799)',
        () async {
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final service = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: _UnreadableManifestC2pa(const [7, 8, 9]),
          );

          final result = await service.signVideoInPlace(videoPath: video.path);

          expect(result.success, isFalse);
          expect(result.failureReason, C2paSigningFailureReason.outputMissing);
          expect(video.readAsBytesSync(), equals([0, 1, 2, 3]));
          expect(signedLeftovers(), isEmpty);
        },
      );

      test(
        'accepts an unknown validation status, which is a clean read (#8799)',
        () async {
          // `unknown` is what the plugin reports when the native read returned
          // no `validation_status` key at all, e.g. with trust checks off.
          final video = writeFile('video.mp4', const [0, 1, 2, 3]);
          final service = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: _WritingC2pa(
              const [7, 8, 9],
              manifest: const ManifestStoreInfo(
                activeManifest: 'urn:c2pa:signed',
              ),
            ),
          );

          final result = await service.signVideoInPlace(videoPath: video.path);

          expect(result.success, isTrue);
          expect(video.readAsBytesSync(), equals([7, 8, 9]));
        },
      );
    });

    group('signPhotoInPlace', () {
      test('signs a photo as a captured image of its own type', () async {
        final photo = writeFile('backdrop.png', const [0, 1, 2, 3]);
        final c2pa = _WritingC2pa(const [7, 8, 9]);
        final service = C2paSigningService(
          signingToken: _testSigningToken,
          c2pa: c2pa,
        );

        final result = await service.signPhotoInPlace(photoPath: photo.path);

        expect(result.success, isTrue);
        expect(result.signedFilePath, photo.path);
        expect(photo.readAsBytesSync(), equals([7, 8, 9]));
        expect(c2pa.lastDestPath, endsWith('.png'));
        final manifest = jsonDecode(c2pa.lastManifestJson!) as Map;
        expect(manifest['format'], 'image/png');
        expect(
          jsonEncode(manifest['assertions']),
          allOf(contains('c2pa.created'), contains('digitalCapture')),
        );
        expect(signedLeftovers(), isEmpty);
      });

      test('gives photos signed at once in one folder their own copies', () {
        final first = writeFile('first.jpg', const [0, 1]);
        final second = writeFile('second.jpg', const [2, 3]);
        final c2pa = _WritingC2pa(const [7, 8, 9]);
        final service = C2paSigningService(
          signingToken: _testSigningToken,
          c2pa: c2pa,
        );

        return withClock(Clock.fixed(DateTime.utc(2026, 12, 8)), () async {
          final results = await Future.wait([
            service.signPhotoInPlace(photoPath: first.path),
            service.signPhotoInPlace(photoPath: second.path),
          ]);

          expect(results.every((result) => result.success), isTrue);
          expect(c2pa.destPaths.toSet(), hasLength(2));
          expect(signedLeftovers(), isEmpty);
        });
      });

      test('leaves a file that is not a photo it signs alone', () async {
        final animation = writeFile('sticker.gif', const [0, 1, 2, 3]);
        final c2pa = _WritingC2pa(const [7, 8, 9]);
        final service = C2paSigningService(
          signingToken: _testSigningToken,
          c2pa: c2pa,
        );

        final result = await service.signPhotoInPlace(
          photoPath: animation.path,
        );

        expect(result.success, isFalse);
        expect(c2pa.lastManifestJson, isNull);
        expect(animation.readAsBytesSync(), equals([0, 1, 2, 3]));
      });
    });

    group('resignDerived', () {
      test(
        'does not contact the signer or change either file without a token',
        () async {
          final output = writeFile('out.mp4', const [1, 2, 3]);
          final source = writeFile('src.mp4', const [4, 5, 6]);
          final tokenless = C2paSigningService(
            c2pa: mockC2pa,
            signingToken: '',
          );

          final result = await tokenless.resignDerived(
            outputPath: output.path,
            sourcePath: source.path,
            action: C2paEditActions.edited,
          );

          expect(result.success, isFalse);
          expect(result.failureReason, C2paSigningFailureReason.missingToken);
          expect(result.signedFilePath, output.path);
          expect(output.readAsBytesSync(), equals([1, 2, 3]));
          expect(source.readAsBytesSync(), equals([4, 5, 6]));
          verifyZeroInteractions(mockC2pa);
        },
      );

      test(
        'records why a derived re-sign was skipped without a token',
        () async {
          await LogCaptureService().clearAllLogs();
          addTearDown(LogCaptureService().clearAllLogs);
          final output = writeFile('out.mp4', const [1, 2, 3]);
          final source = writeFile('src.mp4', const [4, 5, 6]);
          final tokenless = C2paSigningService(
            c2pa: mockC2pa,
            signingToken: '',
          );

          await tokenless.resignDerived(
            outputPath: output.path,
            sourcePath: source.path,
            action: C2paEditActions.edited,
          );

          expect(
            LogCaptureService().getRecentLogs().map((entry) => entry.message),
            contains(contains('no signing token')),
          );
        },
      );

      test('skips re-signing and leaves the file untouched when the source '
          'carries no manifest', () async {
        when(
          () => mockC2pa.readManifestFromFile(any()),
        ).thenAnswer((_) async => const ManifestStoreInfo());

        final output = writeFile('out.mp4', const [1, 2, 3]);
        final source = writeFile('src.mp4', const [4, 5, 6]);

        final result = await service.resignDerived(
          outputPath: output.path,
          sourcePath: source.path,
          action: C2paEditActions.edited,
        );

        expect(result.success, isFalse);
        verifyNever(() => mockC2pa.createBuilder(any()));
        expect(output.readAsBytesSync(), equals([1, 2, 3]));
      });

      test('carries the source manifest forward: the source file as a '
          'parentOf ingredient, an edit action, and the signed copy in '
          'place of the output', () async {
        stubSourcesAttested();
        final builder = stubBuilder(signedBytes: const [9, 9, 9, 9, 9]);
        final output = writeFile('out.mp4', const [1, 2, 3]);
        final source = writeFile('src.mp4', const [4, 5, 6]);

        final result = await service.resignDerived(
          outputPath: output.path,
          sourcePath: source.path,
          action: C2paEditActions.edited,
        );

        expect(result.success, isTrue);
        final ingredient =
            verify(
                  () => builder.addIngredientFromFile(
                    path: source.path,
                    config: captureAny(named: 'config'),
                  ),
                ).captured.single
                as IngredientConfig;
        expect(ingredient.relationship, Relationship.parentOf);
        final recordedAction =
            verify(() => builder.addAction(captureAny())).captured.single
                as ActionConfig;
        // Literal token: pins the protocol surface, not just the constant.
        expect(recordedAction.action, 'c2pa.edited');
        verify(() => builder.setIntent(ManifestIntent.edit)).called(1);
        verifyNever(
          () => builder.addIngredient(
            data: any(named: 'data'),
            mimeType: any(named: 'mimeType'),
            config: any(named: 'config'),
          ),
        );
        verify(builder.dispose).called(1);
        expect(output.readAsBytesSync(), equals([9, 9, 9, 9, 9]));
        expect(signedLeftovers(), isEmpty);
      });

      test(
        'leaves the derived file untouched when signing writes nothing',
        () async {
          stubSourcesAttested();
          final builder = stubBuilder(signedBytes: const []);
          final output = writeFile('out.mp4', const [1, 2, 3]);
          final source = writeFile('src.mp4', const [4, 5, 6]);

          final result = await service.resignDerived(
            outputPath: output.path,
            sourcePath: source.path,
            action: C2paEditActions.edited,
          );

          expect(result.success, isFalse);
          expect(result.failureReason, C2paSigningFailureReason.outputMissing);
          expect(output.readAsBytesSync(), equals([1, 2, 3]));
          expect(signedLeftovers(), isEmpty);
          verify(builder.dispose).called(1);
        },
      );

      test(
        'returns failure without signing when the output does not exist',
        () async {
          final result = await service.resignDerived(
            outputPath: '${tempDir.path}/missing.mp4',
            sourcePath: '${tempDir.path}/also-missing.mp4',
            action: C2paEditActions.edited,
          );

          expect(result.success, isFalse);
          verifyNever(() => mockC2pa.readManifestFromFile(any()));
          verifyNever(() => mockC2pa.createBuilder(any()));
        },
      );
    });

    group('signEditInPlace', () {
      group('checks who signed each source video', () {
        late List<String> checked;
        late List<bool> unsettledAsUnavailable;

        Future<C2paSigningResult> signWith(ClipProvenanceStatus status) {
          checked = [];
          unsettledAsUnavailable = [];
          final checkedService = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: mockC2pa,
            checkSource: (path, {required unsettledSignerIsUnavailable}) async {
              checked.add(path);
              unsettledAsUnavailable.add(unsettledSignerIsUnavailable);
              return ClipProvenanceResult(status);
            },
          );
          final output = writeFile('edit.mp4', const [1]);
          final source = writeFile('source.mp4', const [2]);
          return checkedService.signEditInPlace(
            outputPath: output.path,
            sources: [C2paEditSource(path: source.path)],
          );
        }

        setUp(stubSourcesAttested);

        test('refuses a source that a ProofSign signer did not make', () async {
          final result = await signWith(ClipProvenanceStatus.untrustedSigner);

          expect(result.success, isFalse);
          expect(
            result.failureReason,
            C2paSigningFailureReason.sourceUnattested,
          );
          expect(
            result.missingC2paReason,
            equals('sourceUnattested.untrustedSigner'),
          );
          expect(checked, ['${tempDir.path}/source.mp4']);
          verifyNever(() => mockC2pa.createBuilder(any()));
        });

        test('refuses a source whose manifest does not validate', () async {
          final result = await signWith(ClipProvenanceStatus.invalid);

          expect(
            result.failureReason,
            C2paSigningFailureReason.sourceUnattested,
          );
          verifyNever(() => mockC2pa.createBuilder(any()));
        });

        test(
          'signs nothing, for a later try, when the check cannot run',
          () async {
            final result = await signWith(ClipProvenanceStatus.unavailable);

            expect(result.success, isFalse);
            expect(
              result.failureReason,
              C2paSigningFailureReason.sourceUnverifiable,
            );
            verifyNever(() => mockC2pa.createBuilder(any()));
          },
        );

        test(
          'asks for a signer the anchors cannot settle to count as '
          'unchecked, so the edit stays retryable',
          () async {
            stubBuilder(signedBytes: const [7]);

            await signWith(ClipProvenanceStatus.verified);

            expect(unsettledAsUnavailable, [isTrue]);
          },
        );

        test('signs against an edit of the app that holds an image', () async {
          stubBuilder(signedBytes: const [7]);

          final result = await signWith(ClipProvenanceStatus.notCameraCapture);

          expect(result.success, isTrue);
        });

        test(
          'reports an untrusted source even after a source without a manifest',
          () async {
            final output = writeFile('edit.mp4', const [1]);
            final unsigned = writeFile('own_pending.mp4', const [2]);
            final foreign = writeFile('foreign.mp4', const [3]);
            stubSourcesAttested(unattested: {unsigned.path});
            final checkedService = C2paSigningService(
              signingToken: _testSigningToken,
              c2pa: mockC2pa,
              checkSource:
                  (path, {required unsettledSignerIsUnavailable}) async {
                    return const ClipProvenanceResult(
                      ClipProvenanceStatus.untrustedSigner,
                    );
                  },
            );

            final result = await checkedService.signEditInPlace(
              outputPath: output.path,
              sources: [
                C2paEditSource(path: unsigned.path),
                C2paEditSource(path: foreign.path),
              ],
            );

            expect(result.success, isFalse);
            expect(
              result.failureReason,
              C2paSigningFailureReason.sourceUnattested,
            );
            expect(
              result.missingC2paReason,
              equals('sourceUnattested.untrustedSigner'),
            );
            verifyNever(() => mockC2pa.createBuilder(any()));
          },
        );

        test(
          'reports a broken manifest even after a source without a manifest',
          () async {
            final output = writeFile('edit.mp4', const [1]);
            final unsigned = writeFile('own_pending.mp4', const [2]);
            final broken = writeFile('broken.mp4', const [3]);
            when(() => mockC2pa.readManifestFromFile(any())).thenAnswer((
              invocation,
            ) async {
              final path = invocation.positionalArguments.single as String;
              if (path == unsigned.path) {
                throw const C2paManifestNotFoundException(
                  'ManifestNotFound: no JUMBF data found',
                );
              }
              return const ManifestStoreInfo(
                activeManifest: 'urn:c2pa:broken',
                validationErrors: [
                  ValidationError(
                    code: 'assertion.bmffHash.mismatch',
                    message: 'the video no longer matches its hash',
                  ),
                ],
              );
            });
            final checkedService = C2paSigningService(
              signingToken: _testSigningToken,
              c2pa: mockC2pa,
              checkSource:
                  (path, {required unsettledSignerIsUnavailable}) async {
                    return const ClipProvenanceResult(
                      ClipProvenanceStatus.verified,
                    );
                  },
            );

            final result = await checkedService.signEditInPlace(
              outputPath: output.path,
              sources: [
                C2paEditSource(path: unsigned.path),
                C2paEditSource(path: broken.path),
              ],
            );

            expect(result.success, isFalse);
            expect(
              result.failureReason,
              C2paSigningFailureReason.sourceUnattested,
            );
            expect(
              result.missingC2paReason,
              equals('sourceUnattested.brokenManifest'),
            );
            verifyNever(() => mockC2pa.createBuilder(any()));
          },
        );

        test(
          'reports a missing manifest even after an unverifiable signed source',
          () async {
            final output = writeFile('edit.mp4', const [1]);
            final signed = writeFile('signed.mp4', const [2]);
            final unsigned = writeFile('no_manifest.mp4', const [3]);
            stubSourcesAttested(unattested: {unsigned.path});
            final checkedService = C2paSigningService(
              signingToken: _testSigningToken,
              c2pa: mockC2pa,
              checkSource:
                  (path, {required unsettledSignerIsUnavailable}) async {
                    return const ClipProvenanceResult(
                      ClipProvenanceStatus.unavailable,
                    );
                  },
            );

            final result = await checkedService.signEditInPlace(
              outputPath: output.path,
              sources: [
                C2paEditSource(path: signed.path),
                C2paEditSource(path: unsigned.path),
              ],
            );

            expect(result.success, isFalse);
            expect(
              result.failureReason,
              C2paSigningFailureReason.sourceUnattested,
            );
            expect(
              result.missingC2paReason,
              equals('sourceUnattested.noManifest'),
            );
            verifyNever(() => mockC2pa.createBuilder(any()));
          },
        );

        test(
          'reports an untrusted source even after an unverifiable signed source',
          () async {
            final output = writeFile('edit.mp4', const [1]);
            final signed = writeFile('signed.mp4', const [2]);
            final untrusted = writeFile('untrusted.mp4', const [3]);
            final checkedService = C2paSigningService(
              signingToken: _testSigningToken,
              c2pa: mockC2pa,
              checkSource:
                  (path, {required unsettledSignerIsUnavailable}) async {
                    if (path == signed.path) {
                      return const ClipProvenanceResult(
                        ClipProvenanceStatus.unavailable,
                      );
                    }
                    return const ClipProvenanceResult(
                      ClipProvenanceStatus.untrustedSigner,
                    );
                  },
            );

            final result = await checkedService.signEditInPlace(
              outputPath: output.path,
              sources: [
                C2paEditSource(path: signed.path),
                C2paEditSource(path: untrusted.path),
              ],
            );

            expect(result.success, isFalse);
            expect(
              result.failureReason,
              C2paSigningFailureReason.sourceUnattested,
            );
            expect(
              result.missingC2paReason,
              equals('sourceUnattested.untrustedSigner'),
            );
            verifyNever(() => mockC2pa.createBuilder(any()));
          },
        );
      });

      test('signs several videos as a composite of their captures', () async {
        stubSourcesAttested();
        final builder = stubBuilder(signedBytes: const [7, 7, 7]);
        final output = writeFile('merged.mp4', const [1]);
        final first = writeFile('a.mp4', const [2]);
        final second = writeFile('b.mp4', const [3]);

        final result = await service.signEditInPlace(
          outputPath: output.path,
          sources: [
            C2paEditSource(path: first.path),
            C2paEditSource(path: second.path),
          ],
        );

        expect(result.success, isTrue);
        verify(
          () => builder.setIntent(
            ManifestIntent.create,
            DigitalSourceType.compositeCapture,
          ),
        ).called(1);
        final configs = verify(
          () => builder.addIngredientFromFile(
            path: any(named: 'path'),
            config: captureAny(named: 'config'),
          ),
        ).captured.cast<IngredientConfig>();
        expect(
          configs.map((config) => config.relationship),
          everyElement(Relationship.componentOf),
        );
        expect(configs, hasLength(2));
      });

      test('signs videos with a generated history as a plain composite, '
          'not as captures', () async {
        final output = writeFile('merged.mp4', const [1]);
        final take = writeFile('take.mp4', const [2]);
        final generated = writeFile('generated.mp4', const [3]);
        when(() => mockC2pa.readManifestFromFile(any())).thenAnswer(
          (invocation) async =>
              invocation.positionalArguments.single == generated.path
              ? ManifestStoreInfo(
                  activeManifest: 'urn:c2pa:generated',
                  manifests: {
                    'urn:c2pa:generated': ManifestInfo(
                      label: 'urn:c2pa:generated',
                      assertions: [
                        AssertionInfo(
                          label: 'c2pa.actions.v2',
                          data: {
                            'actions': [
                              {
                                'action': 'c2pa.created',
                                'digitalSourceType': DigitalSourceType
                                    .trainedAlgorithmicMedia
                                    .url,
                              },
                            ],
                          },
                        ),
                      ],
                    ),
                  },
                )
              : const ManifestStoreInfo(activeManifest: 'urn:c2pa:x'),
        );
        final builder = stubBuilder(signedBytes: const [7, 7, 7]);

        final result = await service.signEditInPlace(
          outputPath: output.path,
          sources: [
            C2paEditSource(path: take.path),
            C2paEditSource(path: generated.path),
          ],
        );

        expect(result.success, isTrue);
        verify(
          () => builder.setIntent(
            ManifestIntent.create,
            DigitalSourceType.composite,
          ),
        ).called(1);
      });

      test('signs a merge embedding a generated image as a plain composite, '
          'not as captures', () async {
        final output = writeFile('merged.mp4', const [1]);
        final first = writeFile('a.mp4', const [2]);
        final second = writeFile('b.mp4', const [3]);
        final backdrop = writeFile('backdrop.png', const [4]);
        when(() => mockC2pa.readManifestFromFile(any())).thenAnswer(
          (invocation) async =>
              invocation.positionalArguments.single == backdrop.path
              ? ManifestStoreInfo(
                  activeManifest: 'urn:c2pa:generated',
                  manifests: {
                    'urn:c2pa:generated': ManifestInfo(
                      label: 'urn:c2pa:generated',
                      assertions: [
                        AssertionInfo(
                          label: 'c2pa.actions.v2',
                          data: {
                            'actions': [
                              {
                                'action': 'c2pa.created',
                                'digitalSourceType': DigitalSourceType
                                    .trainedAlgorithmicMedia
                                    .url,
                              },
                            ],
                          },
                        ),
                      ],
                    ),
                  },
                )
              : const ManifestStoreInfo(activeManifest: 'urn:c2pa:x'),
        );
        final builder = stubBuilder(signedBytes: const [7, 7, 7]);

        final result = await service.signEditInPlace(
          outputPath: output.path,
          sources: [
            C2paEditSource(path: first.path),
            C2paEditSource(path: second.path),
            C2paEditSource(path: backdrop.path, kind: C2paSourceKind.image),
          ],
        );

        expect(result.success, isTrue);
        verify(
          () => builder.setIntent(
            ManifestIntent.create,
            DigitalSourceType.composite,
          ),
        ).called(1);
      });

      test('signs nothing when a source video failed validation', () async {
        final output = writeFile('edited.mp4', const [1, 2]);
        final source = writeFile('altered.mp4', const [3]);
        when(() => mockC2pa.readManifestFromFile(any())).thenAnswer(
          (_) async => const ManifestStoreInfo(
            activeManifest: 'urn:c2pa:x',
            validationErrors: [
              ValidationError(
                code: 'assertion.bmffHash.mismatch',
                message: 'the video no longer matches its hash',
              ),
            ],
          ),
        );

        final result = await service.signEditInPlace(
          outputPath: output.path,
          sources: [C2paEditSource(path: source.path)],
        );

        expect(
          result.failureReason,
          C2paSigningFailureReason.sourceUnattested,
        );
        verifyNever(() => mockC2pa.createBuilder(any()));
        expect(output.readAsBytesSync(), equals([1, 2]));
      });

      test('signs nothing when a source video carries no manifest', () async {
        final output = writeFile('edited.mp4', const [1, 2]);
        final source = writeFile('unsigned.mp4', const [3]);
        stubSourcesAttested(unattested: {source.path});

        final result = await service.signEditInPlace(
          outputPath: output.path,
          sources: [C2paEditSource(path: source.path)],
        );

        expect(result.success, isFalse);
        expect(
          result.failureReason,
          C2paSigningFailureReason.sourceUnattested,
        );
        expect(
          result.missingC2paReason,
          equals('sourceUnattested.noManifest'),
        );
        verifyNever(() => mockC2pa.createBuilder(any()));
        expect(output.readAsBytesSync(), equals([1, 2]));
      });

      group('a still or still video made from one photo', () {
        test('is signed as an edit of that photo, in its own format', () async {
          final output = writeFile('turned.jpg', const [1]);
          final photo = writeFile('photo.jpg', const [2]);
          stubSourcesAttested();
          final builder = stubBuilder(signedBytes: const [8]);

          final result = await service.signEditInPlace(
            outputPath: output.path,
            sources: [
              C2paEditSource(path: photo.path, kind: C2paSourceKind.image),
            ],
          );

          expect(result.success, isTrue);
          expect(output.readAsBytesSync(), equals([8]));
          verify(() => builder.setIntent(ManifestIntent.edit)).called(1);
          final config =
              verify(
                    () => builder.addIngredientFromFile(
                      path: photo.path,
                      config: captureAny(named: 'config'),
                    ),
                  ).captured.single
                  as IngredientConfig;
          expect(config.relationship, Relationship.parentOf);
          final manifest = jsonDecode(
            verify(
                  () => mockC2pa.createBuilder(captureAny()),
                ).captured.single
                as String,
          ) as Map<String, dynamic>;
          expect(manifest['format'], 'image/jpeg');
          final destPath =
              verify(
                    () => builder.signFile(
                      sourcePath: any(named: 'sourcePath'),
                      destPath: captureAny(named: 'destPath'),
                      signer: any(named: 'signer'),
                    ),
                  ).captured.single
                  as String;
          expect(destPath, endsWith('.jpg'));
          expect(signedLeftovers(), isEmpty);
        });

        test('is not signed when no ProofSign signer made the photo', () async {
          final output = writeFile('turned.jpg', const [1]);
          final photo = writeFile('photo.jpg', const [2]);
          stubSourcesAttested();
          final checkedService = C2paSigningService(
            signingToken: _testSigningToken,
            c2pa: mockC2pa,
            checkSource:
                (path, {required unsettledSignerIsUnavailable}) async =>
                    const ClipProvenanceResult(
                      ClipProvenanceStatus.untrustedSigner,
                    ),
          );

          final result = await checkedService.signEditInPlace(
            outputPath: output.path,
            sources: [
              C2paEditSource(path: photo.path, kind: C2paSourceKind.image),
            ],
          );

          expect(result.success, isFalse);
          expect(
            result.failureReason,
            C2paSigningFailureReason.sourceUnattested,
          );
          verifyNever(() => mockC2pa.createBuilder(any()));
          expect(output.readAsBytesSync(), equals([1]));
        });

        test('is not signed when the photo carries no manifest', () async {
          final output = writeFile('placeholder.mp4', const [1]);
          final photo = writeFile('photo.jpg', const [2]);
          stubSourcesAttested(unattested: {photo.path});

          final result = await service.signEditInPlace(
            outputPath: output.path,
            sources: [
              C2paEditSource(path: photo.path, kind: C2paSourceKind.image),
            ],
          );

          expect(
            result.failureReason,
            C2paSigningFailureReason.sourceUnattested,
          );
          verifyNever(() => mockC2pa.createBuilder(any()));
        });
      });

      test('declares an image without a manifest instead of embedding it, and '
          'records who made the edit', () async {
        final output = writeFile('keyed.mp4', const [1]);
        final video = writeFile('take.mp4', const [2]);
        final backdrop = writeFile('backdrop.png', const [3]);
        stubSourcesAttested(unattested: {backdrop.path});
        final builder = stubBuilder(signedBytes: const [8]);

        final result = await service.signEditInPlace(
          outputPath: output.path,
          sources: [
            C2paEditSource(path: video.path),
            C2paEditSource(path: backdrop.path, kind: C2paSourceKind.image),
          ],
        );

        expect(result.success, isTrue);
        verify(
          () => builder.addIngredientFromFile(
            path: video.path,
            config: any(named: 'config'),
          ),
        ).called(1);
        verifyNever(
          () => builder.addIngredientFromFile(
            path: backdrop.path,
            config: any(named: 'config'),
          ),
        );
        final manifest = jsonDecode(
          verify(
                () => mockC2pa.createBuilder(captureAny()),
              ).captured.single
              as String,
        ) as Map<String, dynamic>;
        final ingredients = manifest['ingredients'] as List<dynamic>;
        expect(
          ingredients.single,
          allOf(
            containsPair('title', 'backdrop.png'),
            containsPair('relationship', 'componentOf'),
          ),
        );
      });

      test('declares a library sound by the name in its URL', () async {
        final output = writeFile('scored.mp4', const [1]);
        final video = writeFile('take.mp4', const [2]);
        stubSourcesAttested();
        stubBuilder(signedBytes: const [8]);

        final result = await service.signEditInPlace(
          outputPath: output.path,
          sources: [
            C2paEditSource(path: video.path),
            const C2paEditSource(
              path: 'https://media.example/sounds/song.mp3?v=2',
              kind: C2paSourceKind.audio,
            ),
          ],
        );

        expect(result.success, isTrue);
        // Only a local file can carry a manifest; a URL is never read.
        verifyNever(
          () => mockC2pa.readManifestFromFile(
            'https://media.example/sounds/song.mp3?v=2',
          ),
        );
        final manifest = jsonDecode(
          verify(
                () => mockC2pa.createBuilder(captureAny()),
              ).captured.single
              as String,
        ) as Map<String, dynamic>;
        expect(
          (manifest['ingredients'] as List<dynamic>).single,
          allOf(
            containsPair('title', 'song.mp3'),
            containsPair('format', 'audio/mpeg'),
          ),
        );
      });

      test('declares an imported FLAC as audio/flac', () async {
        final output = writeFile('scored.mp4', const [1]);
        final video = writeFile('take.mp4', const [2]);
        final sound = writeFile('Field Recording.flac', const [3]);
        stubSourcesAttested(unattested: {sound.path});
        stubBuilder(signedBytes: const [8]);

        final result = await service.signEditInPlace(
          outputPath: output.path,
          sources: [
            C2paEditSource(path: video.path),
            C2paEditSource(path: sound.path, kind: C2paSourceKind.audio),
          ],
        );

        expect(result.success, isTrue);
        final manifest = jsonDecode(
          verify(
                () => mockC2pa.createBuilder(captureAny()),
              ).captured.single
              as String,
        ) as Map<String, dynamic>;
        expect(
          (manifest['ingredients'] as List<dynamic>).single,
          allOf(
            containsPair('title', 'Field Recording.flac'),
            containsPair('format', 'audio/flac'),
          ),
        );
      });
    });

    group('creator binding', () {
      /// [manifestJson] without its creator binding, and that binding's data.
      (Map<String, dynamic>, Object?) split(String manifestJson) {
        final manifest = jsonDecode(manifestJson) as Map<String, dynamic>;
        final assertions = (manifest['assertions'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        Object? data;
        assertions.removeWhere((assertion) {
          if (assertion['label'] != NostrCreatorBindingService.assertionLabel) {
            return false;
          }
          data = assertion['data'];
          return true;
        });
        return (manifest, data);
      }

      group('of a recording', () {
        late File video;
        late _WritingC2pa c2pa;

        setUp(() {
          video = writeFile('take.mp4', const [1]);
          c2pa = _WritingC2pa(const [7, 8]);
        });

        Future<C2paSigningResult> sign(
          _FakeBindingSigner bindingSigner, {
          PendingCreatorBinding? binding,
        }) => C2paSigningService(
          signingToken: _testSigningToken,
          c2pa: c2pa,
          creatorBindingSigner: bindingSigner,
        ).signVideoInPlace(videoPath: video.path, creatorBinding: binding);

        // Anything else that differed would shift the hard binding away from
        // the one that was signed.
        test('is all that changes between the layout and the signed '
            'manifest', () async {
          final bindingSigner = _FakeBindingSigner(_boundBinding);

          final result = await sign(bindingSigner, binding: _pendingBinding);

          expect(result.success, isTrue);
          expect(bindingSigner.sourcePath, equals(video.path));
          expect(bindingSigner.signer, same(c2pa.lastSigner));
          final (layout, placeholder) = split(
            bindingSigner.layoutManifestJson!,
          );
          final (signed, binding) = split(c2pa.lastManifestJson!);
          expect(placeholder, containsPair('signature', '000'));
          expect(binding, containsPair('signature', 'sig'));
          expect(signed, equals(layout));
        });

        test('is compared with the manifest that was signed', () async {
          final bindingSigner = _FakeBindingSigner(_boundBinding);

          await sign(bindingSigner, binding: _pendingBinding);

          expect(
            bindingSigner.compared,
            equals([(c2pa.lastDestPath, _boundBinding)]),
          );
        });

        test('is left out when it cannot be signed', () async {
          final bindingSigner = _FakeBindingSigner(null);

          final result = await sign(bindingSigner, binding: _pendingBinding);

          expect(result.success, isTrue);
          expect(video.readAsBytesSync(), equals(const [7, 8]));
          final (_, binding) = split(c2pa.lastManifestJson!);
          expect(binding, isNull);
          expect(bindingSigner.compared, isEmpty);
        });

        test('needs no layout when there is none to sign', () async {
          final bindingSigner = _FakeBindingSigner(_boundBinding);

          final result = await sign(bindingSigner);

          expect(result.success, isTrue);
          expect(bindingSigner.bindCalls, isZero);
        });
      });

      group('of an edit', () {
        // The plugin's configs do not override ==.
        Object? comparable(Object? captured) => switch (captured) {
          final IngredientConfig config => (config.title, config.relationship),
          final ActionConfig config => (
            config.action,
            config.softwareAgent,
            config.when,
          ),
          _ => captured,
        };

        List<Object?> configurationOf(_MockManifestBuilder builder) {
          final configs = verify(
            () => builder.addIngredientFromFile(
              path: captureAny(named: 'path'),
              config: captureAny(named: 'config'),
            ),
          ).captured;
          final intents = verify(
            () => builder.setIntent(captureAny(), captureAny()),
          ).captured;
          final actions = verify(
            () => builder.addAction(captureAny()),
          ).captured;
          return [
            ...configs.map(comparable),
            ...intents,
            ...actions.map(comparable),
          ];
        }

        test('is all that changes between the layout and the signed '
            'manifest', () async {
          final output = writeFile('merged.mp4', const [1]);
          final first = writeFile('first.mp4', const [2]);
          final second = writeFile('second.mp4', const [3]);
          stubSourcesAttested();
          final layoutBuilder = stubBuilder(signedBytes: const []);
          final builder = stubBuilder(signedBytes: const [8]);
          final bindingSigner = _FakeBindingSigner(
            _boundBinding,
            layoutBuilder: layoutBuilder,
          );

          final result =
              await C2paSigningService(
                signingToken: _testSigningToken,
                c2pa: mockC2pa,
                checkSource: _verified,
                creatorBindingSigner: bindingSigner,
              ).signEditInPlace(
                outputPath: output.path,
                sources: [
                  C2paEditSource(path: first.path),
                  C2paEditSource(path: second.path),
                ],
                creatorBinding: _pendingBinding,
              );

          expect(result.success, isTrue);
          expect(bindingSigner.sourcePath, equals(output.path));
          final (layout, placeholder) = split(
            bindingSigner.layoutManifestJson!,
          );
          final (signed, binding) = split(
            verify(
                  () => mockC2pa.createBuilder(captureAny()),
                ).captured.single
                as String,
          );
          expect(placeholder, containsPair('signature', '000'));
          expect(binding, containsPair('signature', 'sig'));
          expect(signed, equals(layout));
          final configuration = configurationOf(builder);
          expect(configuration, contains(first.path));
          expect(configurationOf(layoutBuilder), equals(configuration));
          expect(bindingSigner.compared.single.$2, same(_boundBinding));
        });

        test('is left out when it cannot be signed', () async {
          final output = writeFile('cropped.mp4', const [1]);
          final source = writeFile('take.mp4', const [2]);
          stubSourcesAttested();
          stubBuilder(signedBytes: const [8]);

          final result =
              await C2paSigningService(
                signingToken: _testSigningToken,
                c2pa: mockC2pa,
                checkSource: _verified,
                creatorBindingSigner: _FakeBindingSigner(null),
              ).signEditInPlace(
                outputPath: output.path,
                sources: [C2paEditSource(path: source.path)],
                creatorBinding: _pendingBinding,
              );

          expect(result.success, isTrue);
          final (_, binding) = split(
            verify(
                  () => mockC2pa.createBuilder(captureAny()),
                ).captured.single
                as String,
          );
          expect(binding, isNull);
        });
      });
    });
  });
}

class _FailingC2pa extends C2pa {
  _FailingC2pa(this.error);

  final Object error;

  @override
  Future<void> signFile({
    required String sourcePath,
    required String destPath,
    required String manifestJson,
    required C2paSigner signer,
  }) async {
    throw error;
  }
}

/// Simulates a remote-signing call that never returns — the network-hang
/// failure mode that [C2paSigningService]'s timeout guards against (#6058).
class _HangingC2pa extends C2pa {
  @override
  Future<void> signFile({
    required String sourcePath,
    required String destPath,
    required String manifestJson,
    required C2paSigner signer,
  }) => Completer<void>().future;
}

/// Simulates a remote-signing call that outlives the timeout: it eventually
/// writes [destPath] after its gate opens, leaving an orphan the service must clean
/// up because it already bailed with a [TimeoutException] (#6058).
class _HeldWritingC2pa extends C2pa {
  final release = Completer<void>();
  String? outputPath;

  @override
  Future<void> signFile({
    required String sourcePath,
    required String destPath,
    required String manifestJson,
    required C2paSigner signer,
  }) async {
    outputPath = destPath;
    await release.future;
    File(destPath).writeAsBytesSync(const [7, 7, 7]);
  }
}

/// Simulates a remote-signing call that fails *after* the native side has
/// already created its output — the leak observed in #7739.
class _WriteThenThrowC2pa extends C2pa {
  _WriteThenThrowC2pa(this.bytes, this.error);

  final List<int> bytes;
  final Object error;

  @override
  Future<void> signFile({
    required String sourcePath,
    required String destPath,
    required String manifestJson,
    required C2paSigner signer,
  }) async {
    File(destPath).writeAsBytesSync(bytes);
    throw error;
  }
}

/// Simulates a signing call that writes [bytes] and, on read-back, reports
/// [manifest].
///
/// The manifest matters as much as the bytes: signing reads its own output
/// back before it is allowed to replace the recording, so a fake that reports
/// nothing is a fake whose output must be rejected (#8799).
class _WritingC2pa extends C2pa {
  _WritingC2pa(
    this.bytes, {
    this.manifest = const ManifestStoreInfo(
      activeManifest: 'urn:c2pa:signed',
      validationStatus: ValidationStatus.valid,
    ),
  });

  final List<int> bytes;
  final ManifestStoreInfo? manifest;
  int readManifestCallCount = 0;
  C2paSigner? lastSigner;
  String? lastDestPath;
  String? lastManifestJson;
  final destPaths = <String>[];

  @override
  Future<void> signFile({
    required String sourcePath,
    required String destPath,
    required String manifestJson,
    required C2paSigner signer,
  }) async {
    lastSigner = signer;
    lastDestPath = destPath;
    lastManifestJson = manifestJson;
    destPaths.add(destPath);
    File(destPath).writeAsBytesSync(bytes);
  }

  @override
  Future<ManifestStoreInfo> readManifestFromFile(
    String path, {
    ReaderOptions options = const ReaderOptions(),
  }) async {
    readManifestCallCount += 1;
    return manifest ??
        (throw const C2paManifestNotFoundException(
          'ManifestNotFound: no JUMBF data found',
        ));
  }
}

/// Simulates an output the native reader cannot parse at all.
class _UnreadableManifestC2pa extends C2pa {
  _UnreadableManifestC2pa(this.bytes);

  final List<int> bytes;

  @override
  Future<void> signFile({
    required String sourcePath,
    required String destPath,
    required String manifestJson,
    required C2paSigner signer,
  }) async {
    File(destPath).writeAsBytesSync(bytes);
  }

  @override
  Future<ManifestStoreInfo> readManifestFromFile(
    String path, {
    ReaderOptions options = const ReaderOptions(),
  }) async {
    throw const FormatException('not a C2PA container');
  }
}
