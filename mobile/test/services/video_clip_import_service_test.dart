// ABOUTME: Tests for importing videos into the local clip library.
// ABOUTME: Covers validation, file copying, clip creation, and save failures.

import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as models;
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/repositories/published_clip_repository.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/published_clip_source_resolver.dart';
import 'package:openvine/services/video_clip_import_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockClipLibraryService extends Mock implements ClipLibraryService {}

class _MockPublishedClipSourceResolver extends Mock
    implements PublishedClipSourceResolver {}

class _FakeDivineVideoClip extends Fake implements DivineVideoClip {}

/// Answers for an account with [account] and for a video with [video], or as
/// for its creator's account when there is none.
class _FakeRemixConsentRepository extends Fake
    implements RemixConsentRepository {
  _FakeRemixConsentRepository(this.account, {this.video});

  final Future<RemixConsent> Function(String authorPubkey) account;
  final Future<RemixConsent> Function(models.VideoEvent video)? video;

  @override
  Future<RemixConsent> consentFor(String authorPubkey) => account(authorPubkey);

  @override
  Future<RemixConsent> consentForVideo(models.VideoEvent video) =>
      this.video?.call(video) ?? account(video.pubkey);
}

/// Answers every check with [result] and keeps the paths it was asked about.
class _FakeClipProvenanceVerifier extends Fake
    implements ClipProvenanceVerifier {
  _FakeClipProvenanceVerifier([
    this.result = const ClipProvenanceResult(
      ClipProvenanceStatus.verified,
      activeManifestId: _c2paManifestId,
    ),
  ]);

  final ClipProvenanceResult result;
  final List<String> checkedPaths = [];

  @override
  Future<ClipProvenanceResult> verify(
    String filePath, {
    bool unsettledSignerIsUnavailable = false,
  }) async {
    checkedPaths.add(filePath);
    return result;
  }
}

/// Answers each file by its path.
class _PerFileProvenanceVerifier extends Fake
    implements ClipProvenanceVerifier {
  _PerFileProvenanceVerifier(this.results);

  final Map<String, ClipProvenanceResult> results;

  @override
  Future<ClipProvenanceResult> verify(
    String filePath, {
    bool unsettledSignerIsUnavailable = false,
  }) async => results[filePath]!;
}

const _defaultVineId = 'vine-123';
const _senderPubkey =
    '5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e';
const _messageId =
    '7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d';
const _receivedClipHash =
    '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08';
const _c2paManifestId = 'urn:c2pa:3fa85f64-5717-4562-b3fc-2c963f66afa6';
const _ownerPubkey =
    '6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f6f';

models.VideoEvent _video({
  String id = 'classic-vine-event-id',
  String pubkey = 'classic-vine-author-pubkey',
  String? videoUrl = 'https://cdn.example.com/classic.mp4',
  int? duration = 6,
  String? dimensions = '480x480',
  Map<String, String> rawTags = const {'platform': 'vine'},
  String? vineId = _defaultVineId,
  String? title,
  String content = 'classic vine',
  String? textTrackContent,
  String? sourceRelay = 'wss://relay.divine.video',
  bool? isVerifiedArchive,
}) {
  return models.VideoEvent(
    id: id,
    pubkey: pubkey,
    createdAt: 1451606400,
    content: content,
    timestamp: DateTime.fromMillisecondsSinceEpoch(
      1451606400 * 1000,
      isUtc: true,
    ),
    title: title,
    videoUrl: videoUrl,
    duration: duration,
    dimensions: dimensions,
    rawTags: rawTags,
    vineId: vineId,
    addressableDTag: vineId,
    textTrackContent: textTrackContent,
    sourceRelay: sourceRelay,
    isVerifiedArchive: isVerifiedArchive ?? rawTags['platform'] == 'vine',
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeDivineVideoClip());
  });

  late Directory tempDir;
  late Directory docsDir;
  late File sourceVideo;
  late _MockClipLibraryService clipLibraryService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'classic_vine_import_test_',
    );
    docsDir = Directory('${tempDir.path}/documents')..createSync();
    sourceVideo = File('${tempDir.path}/source.mp4')
      ..writeAsBytesSync(List<int>.filled(16, 7));
    clipLibraryService = _MockClipLibraryService();
    when(() => clipLibraryService.saveClip(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  VideoClipImportService buildService({
    Future<File?> Function({required String url, required String cacheKey})?
    downloadVideo,
    Future<VideoClipThumbnail?> Function({
      required String videoPath,
      required Duration targetTimestamp,
    })?
    extractThumbnail,
    Future<String?> Function({
      required String videoPath,
      required Duration videoDuration,
    })?
    extractLastFrame,
    Future<VideoMetadata> Function(EditorVideo video)? readVideoMetadata,
    DocumentsPathProvider? getDocumentsPath,
    DateTime? now,
    FileSha256Hasher? hashFile,
    PublishedClipSourceResolver? publishedSourceResolver,
    ClipLibraryService? library,
    RemixConsentRepository? remixConsentRepository,
    bool withRemixConsentRepository = true,
    ClipProvenanceVerifier? provenanceVerifier,
  }) {
    return VideoClipImportService(
      clipLibraryService: library ?? clipLibraryService,
      getDocumentsPath: getDocumentsPath ?? () async => docsDir.path,
      downloadVideo:
          downloadVideo ??
          ({required url, required cacheKey}) async => sourceVideo,
      extractThumbnail:
          extractThumbnail ??
          ({required videoPath, required targetTimestamp}) async {
            final thumbnail = File('${docsDir.path}/thumb.jpg')
              ..writeAsBytesSync(const [1, 2, 3]);
            return VideoClipThumbnail(
              path: thumbnail.path,
              timestamp: targetTimestamp,
            );
          },
      extractLastFrame:
          extractLastFrame ??
          ({required videoPath, required videoDuration}) async {
            final ghost = File('${docsDir.path}/ghost.jpg')
              ..writeAsBytesSync(const [4, 5, 6]);
            return ghost.path;
          },
      // Default to a stub so the production ctor never evaluates its
      // `?? ProVideoEditor.instance.getMetadata` fallback, which would construct
      // the real MethodChannelProVideoEditor and leak EventChannel subscriptions
      // into the merged VGV optimizer isolate (#5159). Tests that exercise the
      // metadata path inject their own reader.
      readVideoMetadata:
          readVideoMetadata ??
          (video) async => VideoMetadata(
            duration: Duration.zero,
            extension: 'mp4',
            fileSize: 0,
            resolution: Size.zero,
            rotation: 0,
            bitrate: 0,
          ),
      provenanceVerifier: provenanceVerifier ?? _FakeClipProvenanceVerifier(),
      now: () => now ?? DateTime.utc(2026, 4, 27, 12),
      hashFile: hashFile ?? (_) async => _receivedClipHash,
      publishedSourceResolver: publishedSourceResolver,
      remixConsentRepository: withRemixConsentRepository
          ? remixConsentRepository ??
                _FakeRemixConsentRepository((_) async => RemixConsent.allowed)
          : null,
    );
  }

  group('importToLibrary', () {
    test('imports a classic Vine as a saved square library clip', () async {
      final service = buildService();

      final result = await service.importToLibrary(_video());

      expect(result, isA<VideoClipImportSuccess>());
      final success = result as VideoClipImportSuccess;
      expect(success.clip.id, startsWith('classic_vine_vine-123_'));
      expect(success.clip.duration, const Duration(seconds: 6));
      expect(success.clip.targetAspectRatio, models.AspectRatio.square);
      expect(success.clip.originalAspectRatio, 1);
      expect(success.clip.thumbnailPath, endsWith('thumb.jpg'));
      expect(success.clip.ghostFramePath, endsWith('ghost.jpg'));
      expect(success.clip.requireVideo.file!.path, startsWith(docsDir.path));
      expect(success.clip.libraryTitle, 'classic vine');
      expect(success.clip.sourceAuthorPubkey, 'classic-vine-author-pubkey');
      expect(success.clip.sourceEventId, 'classic-vine-event-id');
      expect(
        success.clip.sourceAddressableId,
        '34236:classic-vine-author-pubkey:vine-123',
      );
      expect(success.clip.sourceRelayHint, 'wss://relay.divine.video');
      expect(success.clip.importedSource, isTrue);
      expect(
        File(success.clip.requireVideo.file!.path).readAsBytesSync(),
        sourceVideo.readAsBytesSync(),
      );

      final captured =
          verify(
                () => clipLibraryService.saveClip(captureAny()),
              ).captured.single
              as DivineVideoClip;
      expect(captured.id, success.clip.id);
      expect(captured.sourceAuthorPubkey, success.clip.sourceAuthorPubkey);
      expect(captured.sourceEventId, success.clip.sourceEventId);
      expect(captured.sourceAddressableId, success.clip.sourceAddressableId);
      expect(captured.sourceRelayHint, success.clip.sourceRelayHint);
      expect(captured.importedSource, isTrue);
    });

    test('uses an explicit user title when importing to the library', () async {
      final service = buildService();

      final result = await service.importToLibrary(
        _video(title: 'Published title'),
        libraryTitle: 'My local cut',
      );

      final success = result as VideoClipImportSuccess;
      expect(success.clip.libraryTitle, 'My local cut');
    });

    test('derives the default library title from post title first', () async {
      final service = buildService();

      final result = await service.importToLibrary(
        _video(title: 'Published title', content: 'Published description'),
      );

      final success = result as VideoClipImportSuccess;
      expect(success.clip.libraryTitle, 'Published title');
    });

    test(
      'derives the default library title from description when title is empty',
      () async {
        final service = buildService();

        final result = await service.importToLibrary(
          _video(title: '  ', content: 'A useful description'),
        );

        final success = result as VideoClipImportSuccess;
        expect(success.clip.libraryTitle, 'A useful description');
      },
    );

    test('derives the default library title from embedded subtitles', () async {
      final service = buildService();

      final result = await service.importToLibrary(
        _video(
          title: '',
          content: '',
          textTrackContent: '''
  WEBVTT

  00:00.000 --> 00:02.000
  First useful caption
  ''',
        ),
      );

      final success = result as VideoClipImportSuccess;
      expect(success.clip.libraryTitle, 'First useful caption');
    });

    group('camera proof', () {
      const uploadHash =
          'c1b2a3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90';

      models.VideoEvent post({
        Map<String, String> rawTags = const {},
        bool isVerifiedArchive = false,
      }) => _video(
        id: 'post-event-id',
        videoUrl: 'https://media.divine.video/$uploadHash/720p.mp4',
        rawTags: rawTags,
        isVerifiedArchive: isVerifiedArchive,
      );

      Matcher failsWith(VideoClipImportFailureReason reason) =>
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            reason,
          );

      void expectNothingImported() {
        verifyNever(() => clipLibraryService.saveClip(any()));
        expect(docsDir.listSync(), isEmpty);
      }

      _FakeClipProvenanceVerifier answering(ClipProvenanceStatus status) =>
          _FakeClipProvenanceVerifier(ClipProvenanceResult(status));

      test('is read from the upload, not from the rendition the feed cached, '
          'and kept with the clip', () async {
        final downloads = <(String, String)>[];
        final verifier = _FakeClipProvenanceVerifier();
        final service = buildService(
          provenanceVerifier: verifier,
          downloadVideo: ({required url, required cacheKey}) async {
            downloads.add((url, cacheKey));
            return sourceVideo;
          },
        );

        final result = await service.importToLibrary(post());

        expect(downloads, [
          (
            'https://media.divine.video/$uploadHash',
            'post-event-id_original',
          ),
        ]);
        expect(verifier.checkedPaths, [sourceVideo.path]);
        final clip = (result as VideoClipImportSuccess).clip;
        expect(jsonDecode(clip.proofManifestJson!), {
          'videoHash': _receivedClipHash,
          'c2paManifestId': _c2paManifestId,
        });
      });

      for (final status in [
        ClipProvenanceStatus.noCredentials,
        ClipProvenanceStatus.untrustedSigner,
        ClipProvenanceStatus.invalid,
        ClipProvenanceStatus.notCameraCapture,
      ]) {
        test('refuses a video that is ${status.name}', () async {
          final service = buildService(provenanceVerifier: answering(status));

          final result = await service.importToLibrary(post());

          expect(result, failsWith(VideoClipImportFailureReason.noCameraProof));
          expectNothingImported();
        });
      }

      test('refuses a video that cannot be checked, for a later try', () async {
        final service = buildService(
          provenanceVerifier: answering(ClipProvenanceStatus.unavailable),
        );

        final result = await service.importToLibrary(post());

        expect(
          result,
          failsWith(VideoClipImportFailureReason.cameraProofUnknown),
        );
        expectNothingImported();
      });

      test('is not asked of a Vine the server verifies', () async {
        final cacheKeys = <String>[];
        final verifier = answering(ClipProvenanceStatus.noCredentials);
        final service = buildService(
          provenanceVerifier: verifier,
          downloadVideo: ({required url, required cacheKey}) async {
            cacheKeys.add(cacheKey);
            return sourceVideo;
          },
        );

        final result = await service.importToLibrary(
          post(rawTags: const {'platform': 'vine'}, isVerifiedArchive: true),
        );

        expect(
          (result as VideoClipImportSuccess).clip.proofManifestJson,
          isNull,
        );
        expect(cacheKeys, ['post-event-id']);
        expect(verifier.checkedPaths, isEmpty);
      });

      group('of a post that only says it is a Vine', () {
        final claimsVine = post(rawTags: const {'platform': 'vine'});
        late _MockPublishedClipSourceResolver resolver;

        setUp(() => resolver = _MockPublishedClipSourceResolver());

        test("lets the archive's exact file in", () async {
          when(
            () => resolver.findArchivedVine(_receivedClipHash),
          ).thenAnswer((_) async => _video());
          final service = buildService(
            publishedSourceResolver: resolver,
            provenanceVerifier: answering(ClipProvenanceStatus.noCredentials),
          );

          final result = await service.importToLibrary(claimsVine);

          expect(result, isA<VideoClipImportSuccess>());
        });

        test('refuses any other file', () async {
          when(
            () => resolver.findArchivedVine(_receivedClipHash),
          ).thenAnswer((_) async => null);
          final service = buildService(
            publishedSourceResolver: resolver,
            provenanceVerifier: answering(ClipProvenanceStatus.noCredentials),
          );

          final result = await service.importToLibrary(claimsVine);

          expect(result, failsWith(VideoClipImportFailureReason.noCameraProof));
          expectNothingImported();
        });

        test('asks to try again when the archive cannot be asked', () async {
          when(() => resolver.findArchivedVine(_receivedClipHash)).thenThrow(
            const PublishedClipSourceLookupException('offline'),
          );
          final service = buildService(
            publishedSourceResolver: resolver,
            provenanceVerifier: answering(ClipProvenanceStatus.noCredentials),
          );

          final result = await service.importToLibrary(claimsVine);

          expect(
            result,
            failsWith(VideoClipImportFailureReason.cameraProofUnknown),
          );
          expectNothingImported();
        });

        test(
          'does not look up a file whose manifest fails the check',
          () async {
            final service = buildService(
              publishedSourceResolver: resolver,
              provenanceVerifier: answering(
                ClipProvenanceStatus.untrustedSigner,
              ),
            );

            final result = await service.importToLibrary(claimsVine);

            expect(
              result,
              failsWith(VideoClipImportFailureReason.noCameraProof),
            );
            verifyZeroInteractions(resolver);
          },
        );
      });
    });
  });

  group('findImportedClipOf', () {
    test('finds the import in the library the service imports into', () async {
      final video = _video();
      final imported = _FakeDivineVideoClip();
      when(
        () => clipLibraryService.findImportedClipOf(video),
      ).thenAnswer((_) async => imported);

      expect(await buildService().findImportedClipOf(video), same(imported));
    });

    group('of a video that is no archived Vine', () {
      final video = _video(rawTags: const {});
      late DivineVideoClip imported;

      setUp(() {
        imported = DivineVideoClip(
          id: 'video_earlier_import',
          video: EditorVideo.file(sourceVideo.path),
          duration: const Duration(seconds: 6),
          recordedAt: DateTime.utc(2026),
          targetAspectRatio: models.AspectRatio.square,
          originalAspectRatio: 1,
        );
        when(
          () => clipLibraryService.findImportedClipOf(video),
        ).thenAnswer((_) async => imported);
      });

      test('finds an import whose file has a camera proof', () async {
        final verifier = _FakeClipProvenanceVerifier();
        final service = buildService(provenanceVerifier: verifier);

        final found = await service.findImportedClipOf(video);

        expect(found?.id, imported.id);
        expect(found?.importChecked, isTrue);
        expect(verifier.checkedPaths, [sourceVideo.path]);
      });

      test('passes over an import whose file has none', () async {
        final service = buildService(
          provenanceVerifier: _FakeClipProvenanceVerifier(
            const ClipProvenanceResult(ClipProvenanceStatus.noCredentials),
          ),
        );

        expect(await service.findImportedClipOf(video), isNull);
      });

      test(
        'throws when it cannot tell, so nothing is imported twice',
        () async {
          final service = buildService(
            provenanceVerifier: _FakeClipProvenanceVerifier(
              const ClipProvenanceResult(ClipProvenanceStatus.unavailable),
            ),
          );

          await expectLater(
            service.findImportedClipOf(video),
            throwsA(
              isA<ImportedClipCheckException>().having(
                (error) => error.reason,
                'reason',
                VideoClipImportFailureReason.cameraProofUnknown,
              ),
            ),
          );
        },
      );
    });
  });

  group('checkImportedClip', () {
    const address = '34236:$_senderPubkey:$_receivedClipHash';
    const signed = ClipProvenanceResult(
      ClipProvenanceStatus.verified,
      activeManifestId: _c2paManifestId,
    );
    const unsigned = ClipProvenanceResult(ClipProvenanceStatus.noCredentials);
    late _MockPublishedClipSourceResolver resolver;
    late File rendition;

    setUp(() {
      resolver = _MockPublishedClipSourceResolver();
      rendition = File('${docsDir.path}/video_earlier.mp4')
        ..writeAsBytesSync(const [1, 2, 3]);
    });

    DivineVideoClip clipOf({
      String id = 'video_earlier',
      String? addressableId = address,
      String? proofManifestJson,
    }) => DivineVideoClip(
      id: id,
      video: EditorVideo.file(rendition.path),
      duration: const Duration(seconds: 6),
      recordedAt: DateTime.utc(2026),
      targetAspectRatio: models.AspectRatio.square,
      originalAspectRatio: 1,
      libraryTitle: 'Mine',
      proofManifestJson: proofManifestJson,
      sourceAuthorPubkey: _senderPubkey,
      sourceAddressableId: addressableId,
    );

    /// Answers [original] for the file the post was uploaded with, and
    /// [unsigned] for the clip's own.
    _PerFileProvenanceVerifier verifying(ClipProvenanceResult original) =>
        _PerFileProvenanceVerifier({
          rendition.path: unsigned,
          sourceVideo.path: original,
        });

    void postIs(models.VideoEvent? post) => when(
      () => resolver.findPostAt(address),
    ).thenAnswer((_) async => post);

    VideoClipImportFailureReason? reasonOf(VideoClipImportResult result) =>
        switch (result) {
          VideoClipImportFailure(:final reason) => reason,
          VideoClipImportSuccess() => null,
        };

    test('leaves a recording and a checked import alone', () async {
      final service = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: _FakeClipProvenanceVerifier(unsigned),
      );
      final untouched = [
        clipOf(id: 'clip_recording'),
        clipOf().copyWith(importChecked: true),
        clipOf(
          proofManifestJson: '{"videoHash":"a","c2paManifestId":"urn:c2pa:1"}',
        ),
      ];

      for (final clip in untouched) {
        final result = await service.checkImportedClip(clip);
        expect((result as VideoClipImportSuccess).clip, same(clip));
      }
      verifyNever(() => clipLibraryService.saveClip(any()));
    });

    test('makes a rendition play the signed file of its post', () async {
      postIs(_video(rawTags: const {}));
      final service = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: verifying(signed),
      );

      final result = await service.checkImportedClip(clipOf());

      final clip = (result as VideoClipImportSuccess).clip;
      expect(clip.id, 'video_earlier');
      expect(clip.libraryTitle, 'Mine');
      final path = clip.video!.file!.path;
      expect(path, isNot(rendition.path));
      expect(File(path).readAsBytesSync(), sourceVideo.readAsBytesSync());
      expect(clip.proofManifestJson, contains(_c2paManifestId));
      expect(VideoClipImportService.needsCheck(clip), isFalse);
      // A draft may still play the rendition.
      expect(rendition.existsSync(), isTrue);
      verify(() => clipLibraryService.saveClip(clip)).called(1);
    });

    group('gives a clip that plays the original', () {
      Future<DivineVideoClip> swapped(
        DivineVideoClip clip, {
        required Duration original,
      }) async {
        postIs(_video(rawTags: const {}));
        final result = await buildService(
          publishedSourceResolver: resolver,
          provenanceVerifier: verifying(signed),
          readVideoMetadata: (_) async => VideoMetadata(
            duration: original,
            extension: 'mp4',
            fileSize: 1,
            resolution: Size.zero,
            rotation: 0,
            bitrate: 0,
          ),
        ).checkImportedClip(clip);
        return (result as VideoClipImportSuccess).clip;
      }

      test('no more of it than the clip was cut to', () async {
        // The first half of a split keeps its cut in its duration.
        final half = clipOf().copyWith(duration: const Duration(seconds: 2));

        final clip = await swapped(half, original: const Duration(seconds: 6));

        expect(clip.duration, const Duration(seconds: 2));
      });

      test('no more than there is', () async {
        const original = Duration(milliseconds: 5900);

        expect(
          (await swapped(clipOf(), original: original)).duration,
          original,
        );
      });
    });

    test("judges the original upload, not the feed's rendition", () async {
      const uploadHash =
          'c1b2a3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90';
      postIs(
        _video(
          id: 'post-event-id',
          videoUrl: 'https://media.divine.video/$uploadHash/720p.mp4',
          rawTags: const {},
        ),
      );
      final downloads = <(String, String)>[];
      final service = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: verifying(signed),
        downloadVideo: ({required url, required cacheKey}) async {
          downloads.add((url, cacheKey));
          return sourceVideo;
        },
      );

      await service.checkImportedClip(clipOf());

      expect(downloads, [
        ('https://media.divine.video/$uploadHash', 'post-event-id_original'),
      ]);
    });

    test('does not take a post at its word that it is a Vine', () async {
      postIs(_video(isVerifiedArchive: false));
      when(
        () => resolver.findArchivedVine(_receivedClipHash),
      ).thenAnswer((_) async => null);
      final service = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: verifying(unsigned),
      );

      expect(
        reasonOf(await service.checkImportedClip(clipOf())),
        VideoClipImportFailureReason.noCameraProof,
      );
    });

    test('keeps the file of an archived Vine and checks it once', () async {
      postIs(_video());
      final service = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: verifying(unsigned),
      );

      final result = await service.checkImportedClip(clipOf());

      final clip = (result as VideoClipImportSuccess).clip;
      expect(clip.video!.file!.path, rendition.path);
      expect(VideoClipImportService.needsCheck(clip), isFalse);
      verify(() => clipLibraryService.saveClip(clip)).called(1);
    });

    test('refuses footage whose post has no camera proof', () async {
      postIs(_video(rawTags: const {}));
      final service = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: verifying(unsigned),
      );

      expect(
        reasonOf(await service.checkImportedClip(clipOf())),
        VideoClipImportFailureReason.noCameraProof,
      );
      verifyNever(() => clipLibraryService.saveClip(any()));
    });

    test('knows an early Vine import, which names no post, by its '
        'file', () async {
      when(
        () => resolver.findArchivedVine(_receivedClipHash),
      ).thenAnswer((_) async => _video());
      final service = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: verifying(unsigned),
      );

      final result = await service.checkImportedClip(
        clipOf(id: 'classic_vine_abc_1', addressableId: null),
      );

      final clip = (result as VideoClipImportSuccess).clip;
      expect(VideoClipImportService.needsCheck(clip), isFalse);
    });

    test('refuses footage whose post is gone or was never named', () async {
      postIs(null);
      when(
        () => resolver.findArchivedVine(_receivedClipHash),
      ).thenAnswer((_) async => null);
      final service = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: verifying(signed),
      );

      for (final clip in [clipOf(), clipOf(addressableId: null)]) {
        expect(
          reasonOf(await service.checkImportedClip(clip)),
          VideoClipImportFailureReason.noCameraProof,
        );
      }
    });

    test('does not call footage unproven when it could not be told', () async {
      when(() => resolver.findPostAt(address)).thenThrow(
        const PublishedClipSourceLookupException('offline'),
      );
      final offline = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: verifying(signed),
      );
      final noAnchors = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: _FakeClipProvenanceVerifier(
          const ClipProvenanceResult(ClipProvenanceStatus.unavailable),
        ),
      );

      expect(
        reasonOf(await offline.checkImportedClip(clipOf())),
        VideoClipImportFailureReason.sourceLookupFailed,
      );
      postIs(_video(rawTags: const {}));
      final noDownload = buildService(
        publishedSourceResolver: resolver,
        provenanceVerifier: verifying(signed),
        downloadVideo: ({required url, required cacheKey}) async => null,
      );
      expect(
        reasonOf(await noDownload.checkImportedClip(clipOf())),
        VideoClipImportFailureReason.downloadFailed,
      );
      expect(
        reasonOf(await noAnchors.checkImportedClip(clipOf())),
        VideoClipImportFailureReason.cameraProofUnknown,
      );
    });
  });

  group('unarchiveImportedClip', () {
    test(
      'unarchiving a remix restores its existing row without copying footage',
      () async {
        final database = AppDatabase.test(NativeDatabase.memory());
        addTearDown(database.close);
        final library = ClipLibraryService(
          clipsDao: database.clipsDao,
          draftsDao: database.draftsDao,
          clipCategoriesDao: database.clipCategoriesDao,
          ownerPubkey: _ownerPubkey,
        );
        final clip = DivineVideoClip(
          id: 'archived_import',
          video: EditorVideo.file(sourceVideo.path),
          duration: const Duration(seconds: 6),
          recordedAt: DateTime.utc(2026),
          targetAspectRatio: models.AspectRatio.square,
          originalAspectRatio: 1,
        );
        await library.saveClip(clip);
        await library.setClipArchived(clipId: clip.id, archived: true);
        final archived = await library.getClipById(clip.id);
        expect(archived!.archivedAt, isNotNull);

        final restored = await buildService(library: library)
            .unarchiveImportedClip(archived);

        expect(restored!.id, clip.id);
        expect(restored.archivedAt, isNull);
        final stored = await library.getAllClips();
        expect(stored, hasLength(1));
        expect(stored.single.id, clip.id);
        expect(stored.single.archivedAt, isNull);
        expect(sourceVideo.existsSync(), isTrue);
      },
    );
  });

  group('defaultLibraryTitleFor', () {
    test('uses a timestamp fallback when metadata has no title text', () {
      final title = PublishedClipRepository.defaultLibraryTitleFor(
        _video(title: '', content: '', textTrackContent: ''),
        fallbackTime: DateTime(2026, 6, 13, 15, 45),
      );

      expect(title, 'Clip Jun 13, 3:45 PM');
    });

    test('normalizes whitespace and truncates long library titles', () {
      final title = PublishedClipRepository.defaultLibraryTitleFor(
        _video(
          title: '  This title has     extra spaces and it keeps going past the eighty character limit for local clip names  ',
          content: 'fallback description',
        ),
      );

      expect(title, hasLength(80));
      expect(
        title,
        'This title has extra spaces and it keeps going past the eighty character limi...',
      );
    });

    // Regression for #7295: truncating by UTF-16 code unit split the emoji at
    // the 77-unit boundary and left a lone high surrogate, which then threw
    // "string is not well-formed UTF-16" out of the paragraph builder when the
    // clip title was rendered. Truncation now counts grapheme clusters, so the
    // emoji is either kept whole or dropped whole.
    test('truncates long library titles without splitting an emoji', () {
      final title = PublishedClipRepository.defaultLibraryTitleFor(
        _video(
          title: '${'a' * 76}\u{1F600} trailing text past the eighty limit',
          content: 'fallback description',
        ),
      );

      // The old code-unit cut produced 'a' * 76 + a lone high surrogate, which
      // this expectation rejects.
      expect(title, equals('${'a' * 76}\u{1F600}...'));
    });

    // Regression for #7295: `textTrackContent` is the only title source here
    // that no model display boundary covers — `SubtitleService.parseVtt` hands
    // a relay-served cue through verbatim — so a cue under the length cap
    // carried its lone surrogate straight into `libraryTitle`, which renders as
    // a plain `Text`.
    test('sanitizes a lone surrogate carried in a subtitle cue', () {
      final loneSurrogate = String.fromCharCode(0xD83D);

      final title = PublishedClipRepository.defaultLibraryTitleFor(
        _video(
          title: '',
          content: '',
          textTrackContent:
              '''
  WEBVTT

  00:00.000 --> 00:02.000
  cue text $loneSurrogate here
  ''',
        ),
      );

      expect(title, equals('cue text \uFFFD here'));
    });
  });

  group('dimension and aspect ratio resolution', () {
    test(
      'imports an own (non-classic) video as a saved library clip',
      () async {
        final service = buildService();

        final result = await service.importToLibrary(
          _video(
            id: 'own-video-event-id',
            pubkey: 'own-video-author-pubkey',
            rawTags: const {'platform': 'divine'},
            vineId: null,
          ),
        );

        expect(result, isA<VideoClipImportSuccess>());
        final success = result as VideoClipImportSuccess;
        expect(success.clip.id, startsWith('video_own-video-event-id_'));
        expect(success.clip.sourceAuthorPubkey, 'own-video-author-pubkey');
        expect(success.clip.sourceEventId, 'own-video-event-id');
        expect(success.clip.sourceAddressableId, isNull);
        expect(success.clip.sourceRelayHint, 'wss://relay.divine.video');
        verify(() => clipLibraryService.saveClip(any())).called(1);
      },
    );

    test(
      'falls back to ProVideoEditor metadata when event dimensions are missing '
      'and resolves a vertical target ratio',
      () async {
        final service = buildService(
          readVideoMetadata: (video) async => VideoMetadata(
            duration: const Duration(seconds: 6),
            extension: 'mp4',
            fileSize: 1024,
            resolution: const Size(1080, 1920),
            rotation: 0,
            bitrate: 1000,
          ),
        );

        final result = await service.importToLibrary(
          _video(
            id: 'own-no-dims',
            rawTags: const {'platform': 'divine'},
            vineId: null,
            dimensions: null,
          ),
        );

        final success = result as VideoClipImportSuccess;
        expect(success.clip.targetAspectRatio, models.AspectRatio.vertical);
        expect(success.clip.originalAspectRatio, closeTo(1080 / 1920, 0.001));
      },
    );

    test('falls back to ProVideoEditor metadata for square own videos without '
        'dimensions', () async {
      final service = buildService(
        readVideoMetadata: (video) async => VideoMetadata(
          duration: const Duration(seconds: 6),
          extension: 'mp4',
          fileSize: 1024,
          resolution: const Size(720, 720),
          rotation: 0,
          bitrate: 1000,
        ),
      );

      final result = await service.importToLibrary(
        _video(
          id: 'own-square',
          rawTags: const {'platform': 'divine'},
          vineId: null,
          dimensions: null,
        ),
      );

      final success = result as VideoClipImportSuccess;
      expect(success.clip.targetAspectRatio, models.AspectRatio.square);
      expect(success.clip.originalAspectRatio, 1);
    });

    test('maps landscape own video to square target ratio', () async {
      final service = buildService(
        readVideoMetadata: (video) async => VideoMetadata(
          duration: const Duration(seconds: 6),
          extension: 'mp4',
          fileSize: 1024,
          resolution: const Size(1920, 1080),
          rotation: 0,
          bitrate: 1000,
        ),
      );

      final result = await service.importToLibrary(
        _video(
          id: 'own-landscape',
          rawTags: const {'platform': 'divine'},
          vineId: null,
          dimensions: null,
        ),
      );

      final success = result as VideoClipImportSuccess;
      // Landscape videos (ratio > 1.0) satisfy _squareishMinAspectRatio and
      // intentionally map to square to match the clip library's crop policy.
      expect(success.clip.targetAspectRatio, models.AspectRatio.square);
      expect(success.clip.originalAspectRatio, closeTo(1920 / 1080, 0.001));
    });

    test(
      'uses display dimensions when metadata reports a rotated portrait video',
      () async {
        final service = buildService(
          readVideoMetadata: (video) async => VideoMetadata(
            duration: const Duration(seconds: 6),
            extension: 'mp4',
            fileSize: 1024,
            resolution: const Size(1080, 1920),
            rotation: 90,
            bitrate: 1000,
          ),
        );

        final result = await service.importToLibrary(
          _video(
            id: 'own-rotated',
            rawTags: const {'platform': 'divine'},
            vineId: null,
            dimensions: null,
          ),
        );

        final success = result as VideoClipImportSuccess;
        expect(success.clip.targetAspectRatio, models.AspectRatio.vertical);
        expect(success.clip.originalAspectRatio, closeTo(1080 / 1920, 0.001));
      },
    );

    test('keeps a rotated landscape display as square', () async {
      final service = buildService(
        readVideoMetadata: (video) async => VideoMetadata(
          duration: const Duration(seconds: 6),
          extension: 'mp4',
          fileSize: 1024,
          resolution: const Size(1920, 1080),
          rotation: 90,
          bitrate: 1000,
        ),
      );

      final result = await service.importToLibrary(
        _video(
          id: 'own-rotated-landscape',
          rawTags: const {'platform': 'divine'},
          vineId: null,
          dimensions: null,
        ),
      );

      final success = result as VideoClipImportSuccess;
      expect(success.clip.targetAspectRatio, models.AspectRatio.square);
      expect(success.clip.originalAspectRatio, closeTo(1920 / 1080, 0.001));
    });

    test('prefers imeta dimensions over the probed resolution', () async {
      var metadataRead = false;
      final service = buildService(
        readVideoMetadata: (video) async {
          metadataRead = true;
          // A resolution that disagrees with the imeta `dim` tag, so the
          // assertions below can tell which source won.
          return VideoMetadata(
            duration: const Duration(seconds: 5),
            extension: 'mp4',
            fileSize: 1024,
            resolution: const Size(720, 720),
            rotation: 0,
            bitrate: 1000,
          );
        },
      );

      final event = Event(
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
        34236,
        [
          ['url', 'https://cdn.example.com/own-imeta-dim.mp4'],
          ['platform', 'divine'],
          [
            'imeta',
            'url https://cdn.example.com/own-imeta-dim.mp4',
            'dim 1080x1920',
          ],
        ],
        'Divine portrait post',
        createdAt: 1786231401,
      );

      final result = await service.importToLibrary(
        models.VideoEvent.fromNostrEvent(event),
      );

      final success = result as VideoClipImportSuccess;
      // The file is still probed — the duration needs it — but the ratio comes
      // from the event.
      expect(metadataRead, isTrue);
      expect(success.clip.targetAspectRatio, models.AspectRatio.vertical);
      expect(success.clip.originalAspectRatio, closeTo(1080 / 1920, 0.001));
    });

    test(
      'falls back to vertical target ratio when metadata probe throws',
      () async {
        final service = buildService(
          readVideoMetadata: (video) async => throw StateError('probe failed'),
        );

        final result = await service.importToLibrary(
          _video(
            id: 'own-probe-fail',
            rawTags: const {'platform': 'divine'},
            vineId: null,
            dimensions: null,
          ),
        );

        final success = result as VideoClipImportSuccess;
        expect(success.clip.targetAspectRatio, models.AspectRatio.vertical);
        expect(success.clip.originalAspectRatio, 1);
      },
    );
  });

  group('import failure reasons', () {
    test('returns missingVideoUrl when no playable URL is available', () async {
      final service = buildService();

      final result = await service.importToLibrary(_video(videoUrl: null));

      expect(
        result,
        isA<VideoClipImportFailure>().having(
          (result) => result.reason,
          'reason',
          VideoClipImportFailureReason.missingVideoUrl,
        ),
      );
      verifyNever(() => clipLibraryService.saveClip(any()));
    });

    test(
      'returns downloadFailed when the cache cannot provide a file',
      () async {
        final service = buildService(
          downloadVideo: ({required url, required cacheKey}) async => null,
        );

        final result = await service.importToLibrary(_video());

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.downloadFailed,
          ),
        );
        verifyNever(() => clipLibraryService.saveClip(any()));
      },
    );

    test('returns copyFailed when the video cannot be copied', () async {
      final importedAt = DateTime.utc(2026, 4, 27, 12);
      // Deliberately couple this collision to the generated clip ID: if the ID
      // scheme changes, this regression test must choose a new failing target.
      final target = Directory(
        '${docsDir.path}/classic_vine_vine-123_'
        '${importedAt.microsecondsSinceEpoch}.mp4',
      )..createSync();
      final service = buildService(now: importedAt);

      final result = await service.importToLibrary(_video());

      expect(
        result,
        isA<VideoClipImportFailure>().having(
          (result) => result.reason,
          'reason',
          VideoClipImportFailureReason.copyFailed,
        ),
      );
      verifyNever(() => clipLibraryService.saveClip(any()));
      expect(target.existsSync(), isTrue);
      expect(docsDir.listSync().whereType<File>(), isEmpty);
    });

    test(
      'returns copyFailed when the documents directory cannot be created',
      () async {
        final service = buildService(
          getDocumentsPath: () async => '${sourceVideo.path}/documents',
        );

        final result = await service.importToLibrary(_video());

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.copyFailed,
          ),
        );
        verifyNever(() => clipLibraryService.saveClip(any()));
        expect(docsDir.listSync().whereType<File>(), isEmpty);
      },
    );

    test('never overwrites a previous import at the same path', () async {
      final service = buildService();
      final first = await service.importToLibrary(_video());
      final saved = File(
        (first as VideoClipImportSuccess).clip.requireVideo.file!.path,
      );
      final original = saved.readAsBytesSync();
      sourceVideo.writeAsBytesSync([8, 9]);

      // The test clock produces the same clip id on both calls.
      final second = await service.importToLibrary(_video());

      expect(
        second,
        isA<VideoClipImportFailure>().having(
          (result) => result.reason,
          'reason',
          VideoClipImportFailureReason.copyFailed,
        ),
      );
      verify(() => clipLibraryService.saveClip(any())).called(1);
      expect(saved.readAsBytesSync(), original);
    });

    test('returns saveFailed when the clip cannot be saved', () async {
      when(
        () => clipLibraryService.saveClip(any()),
      ).thenThrow(Exception('save failed'));
      final keep = File('${docsDir.path}/existing.mp4')..writeAsBytesSync([9]);
      final service = buildService();

      final result = await service.importToLibrary(_video());

      expect(
        result,
        isA<VideoClipImportFailure>().having(
          (result) => result.reason,
          'reason',
          VideoClipImportFailureReason.saveFailed,
        ),
      );
      verify(() => clipLibraryService.saveClip(any())).called(1);
      expect(docsDir.listSync().map((file) => file.path), [keep.path]);
      expect(sourceVideo.existsSync(), isTrue);
    });

    test('cleans up a partial copy when last-frame extraction fails', () async {
      final service = buildService(
        extractLastFrame: ({required videoPath, required videoDuration}) async {
          throw const FileSystemException('last frame unavailable');
        },
      );

      final result = await service.importToLibrary(_video());

      expect(
        result,
        isA<VideoClipImportFailure>().having(
          (result) => result.reason,
          'reason',
          VideoClipImportFailureReason.copyFailed,
        ),
      );
      verifyNever(() => clipLibraryService.saveClip(any()));
      expect(docsDir.listSync(), isEmpty);
      expect(sourceVideo.existsSync(), isTrue);
    });

    test(
      'returns unsupportedPlatform without downloading the video',
      () async {
        var downloadAttempts = 0;
        final service = buildService(
          getDocumentsPath: () async => '',
          downloadVideo: ({required url, required cacheKey}) async {
            downloadAttempts++;
            return sourceVideo;
          },
        );

        final result = await service.importToLibrary(_video());

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.unsupportedPlatform,
          ),
        );
        expect(downloadAttempts, isZero);
        verifyNever(() => clipLibraryService.saveClip(any()));
      },
    );
  });

  group('clip duration', () {
    VideoMetadata metadataWith(Duration duration) => VideoMetadata(
      duration: duration,
      extension: 'mp4',
      fileSize: 1024,
      resolution: const Size(480, 480),
      rotation: 0,
      bitrate: 1000,
    );

    test(
      'measures the file instead of trusting the archive duration tag',
      () async {
        // Every Vine archive event advertises `duration 6`; the real assets
        // measure 5.201s-6.548s. Trusting the tag makes the export cut a
        // full-length Vine short and lets custom audio outlive the video on
        // Android (#7920).
        final service = buildService(
          readVideoMetadata: (video) async =>
              metadataWith(const Duration(milliseconds: 6548)),
        );

        final result = await service.importToLibrary(_video());

        final success = result as VideoClipImportSuccess;
        expect(success.clip.duration, const Duration(milliseconds: 6548));
      },
    );

    test('extracts the ghost frame at the measured duration', () async {
      Duration? ghostFrameDuration;
      final service = buildService(
        readVideoMetadata: (video) async =>
            metadataWith(const Duration(milliseconds: 5201)),
        extractLastFrame: ({required videoPath, required videoDuration}) async {
          ghostFrameDuration = videoDuration;
          return null;
        },
      );

      await service.importToLibrary(_video());

      expect(ghostFrameDuration, const Duration(milliseconds: 5201));
    });

    test('falls back to the event tag when the probe reports zero', () async {
      final service = buildService(
        readVideoMetadata: (video) async => metadataWith(Duration.zero),
      );

      final result = await service.importToLibrary(_video(duration: 7));

      final success = result as VideoClipImportSuccess;
      expect(success.clip.duration, const Duration(seconds: 7));
    });

    test('falls back to the event tag when the probe throws', () async {
      final service = buildService(
        readVideoMetadata: (video) async => throw StateError('probe failed'),
      );

      final result = await service.importToLibrary(_video(duration: 7));

      final success = result as VideoClipImportSuccess;
      expect(success.clip.duration, const Duration(seconds: 7));
    });

    test('falls back to six seconds when neither source is usable', () async {
      final service = buildService(
        readVideoMetadata: (video) async => metadataWith(Duration.zero),
      );

      final result = await service.importToLibrary(_video(duration: null));

      final success = result as VideoClipImportSuccess;
      expect(success.clip.duration, const Duration(seconds: 6));
    });
  });

  group('importReceivedClip', () {
    const messageClipId = 'dm_clip_$_messageId';

    setUp(() {
      when(
        () => clipLibraryService.getClipById(messageClipId),
      ).thenAnswer((_) async => null);
    });

    VideoMetadata metadataOf(Size resolution) => VideoMetadata(
      duration: const Duration(milliseconds: 5800),
      extension: 'mp4',
      fileSize: 16,
      resolution: resolution,
      rotation: 0,
      bitrate: 0,
    );

    test(
      'saves a copy that credits the sender and carries the proof',
      () async {
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        );

        final result = await service.importReceivedClip(
          source: sourceVideo,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          c2paManifestId: _c2paManifestId,
          targetAspectRatio: models.AspectRatio.square,
        );

        final clip = (result as VideoClipImportSuccess).clip;
        expect(clip.video!.file!.path, startsWith(docsDir.path));
        expect(File(clip.video!.file!.path).existsSync(), isTrue);
        expect(sourceVideo.existsSync(), isTrue);
        expect(clip.duration, equals(const Duration(milliseconds: 5800)));
        expect(clip.targetAspectRatio, equals(models.AspectRatio.square));
        expect(clip.originalAspectRatio, closeTo(9 / 16, 0.0001));
        expect(clip.sourceAuthorPubkey, equals(_senderPubkey));
        expect(clip.importedSource, isTrue);
        expect(
          models.NativeProofData.fromJson(
            jsonDecode(clip.proofManifestJson!) as Map<String, dynamic>,
          ),
          isA<models.NativeProofData>()
              .having((p) => p.videoHash, 'videoHash', _receivedClipHash)
              .having(
                (p) => p.c2paManifestId,
                'c2paManifestId',
                _c2paManifestId,
              ),
        );
        verify(() => clipLibraryService.saveClip(clip)).called(1);
      },
    );

    test(
      'credits everyone the signed history names after the sender',
      () async {
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        );
        final recorder = 'a' * 64;

        final result = await service.importReceivedClip(
          source: sourceVideo,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          c2paManifestId: _c2paManifestId,
          contributorPubkeys: [recorder, _senderPubkey],
        );

        // The sender edited footage a friend recorded; both are credited, the
        // sender once.
        final clip = (result as VideoClipImportSuccess).clip;
        expect(
          clip.sourceCredits.map((credit) => credit.authorPubkey),
          equals([_senderPubkey, recorder]),
        );
      },
    );

    test('does not credit the account whose library it goes into', () async {
      when(() => clipLibraryService.ownerPubkey).thenReturn(_ownerPubkey);
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
      );

      final result = await service.importReceivedClip(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: _senderPubkey,
        c2paManifestId: _c2paManifestId,
        contributorPubkeys: [_ownerPubkey, _senderPubkey],
      );

      // The sender edited a clip the recipient recorded and sent back.
      expect(
        (result as VideoClipImportSuccess).clip.sourceCredits.map(
          (credit) => credit.authorPubkey,
        ),
        equals([_senderPubkey]),
      );
    });

    group("the credited creator's remix consent", () {
      const creatorPubkey =
          '4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c';
      final asked = <String>[];

      setUp(asked.clear);

      /// A service whose resolver finds the file published by [publishedBy],
      /// or by nobody, answering every consent check with [consent].
      VideoClipImportService serviceAnswering(
        RemixConsent consent, {
        String? publishedBy,
      }) {
        final resolver = _MockPublishedClipSourceResolver();
        when(() => resolver.resolve(_receivedClipHash)).thenAnswer(
          (_) async => publishedBy == null
              ? null
              : PublishedClipSource(
                  ownerPubkey: publishedBy,
                  video: _video(id: 'creator-post-id', pubkey: publishedBy),
                ),
        );
        return buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
          publishedSourceResolver: resolver,
          remixConsentRepository: _FakeRemixConsentRepository((author) async {
            asked.add(author);
            return consent;
          }),
        );
      }

      Future<VideoClipImportResult> importFrom(
        VideoClipImportService service, {
        String senderPubkey = _senderPubkey,
      }) => service.importReceivedClip(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: senderPubkey,
        c2paManifestId: _c2paManifestId,
      );

      test(
        "refuses someone else's forward of a creator who blocks remixes",
        () async {
          final result = await importFrom(
            serviceAnswering(RemixConsent.blocked, publishedBy: creatorPubkey),
          );

          expect(
            result,
            isA<VideoClipImportFailure>().having(
              (result) => result.reason,
              'reason',
              VideoClipImportFailureReason.remixBlocked,
            ),
          );
          expect(asked, equals([creatorPubkey]));
          expect(docsDir.listSync(), isEmpty);
          verifyNever(() => clipLibraryService.saveClip(any()));
        },
      );

      test(
        'refuses a forwarded post that declines remixes, even though its '
        "creator's account allows them",
        () async {
          final post = _video(id: 'creator-post-id', pubkey: creatorPubkey);
          final resolver = _MockPublishedClipSourceResolver();
          when(() => resolver.resolve(_receivedClipHash)).thenAnswer(
            (_) async =>
                PublishedClipSource(ownerPubkey: creatorPubkey, video: post),
          );
          final askedAbout = <models.VideoEvent>[];

          final result = await importFrom(
            buildService(
              readVideoMetadata: (_) async =>
                  metadataOf(const Size(1080, 1920)),
              publishedSourceResolver: resolver,
              remixConsentRepository: _FakeRemixConsentRepository(
                (_) async => RemixConsent.allowed,
                video: (video) async {
                  askedAbout.add(video);
                  return RemixConsent.blocked;
                },
              ),
            ),
          );

          expect(
            result,
            isA<VideoClipImportFailure>().having(
              (result) => result.reason,
              'reason',
              VideoClipImportFailureReason.remixBlocked,
            ),
          );
          expect(askedAbout, equals([post]));
          verifyNever(() => clipLibraryService.saveClip(any()));
        },
      );

      test("refuses a clip whose creator's consent cannot be read", () async {
        final result = await importFrom(
          serviceAnswering(RemixConsent.unknown, publishedBy: creatorPubkey),
        );

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.remixConsentUnknown,
          ),
        );
        verifyNever(() => clipLibraryService.saveClip(any()));
      });

      group('when the search for the published post failed', () {
        VideoClipImportService serviceWithoutPost() {
          final resolver = _MockPublishedClipSourceResolver();
          when(() => resolver.resolve(_receivedClipHash)).thenAnswer(
            (_) async => const PublishedClipSource(
              ownerPubkey: creatorPubkey,
              postLookupFailed: true,
            ),
          );
          return buildService(
            readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
            publishedSourceResolver: resolver,
            remixConsentRepository: _FakeRemixConsentRepository(
              (_) async => RemixConsent.allowed,
            ),
          );
        }

        test(
          "refuses someone else's forward, even though the creator's account "
          'allows remixes',
          () async {
            final result = await importFrom(serviceWithoutPost());

            expect(
              result,
              isA<VideoClipImportFailure>().having(
                (result) => result.reason,
                'reason',
                VideoClipImportFailureReason.remixConsentUnknown,
              ),
            );
            expect(docsDir.listSync(), isEmpty);
            verifyNever(() => clipLibraryService.saveClip(any()));
          },
        );

        test('saves what the creator sent themselves', () async {
          final result = await importFrom(
            serviceWithoutPost(),
            senderPubkey: creatorPubkey,
          );

          expect(
            (result as VideoClipImportSuccess).clip.sourceAuthorPubkey,
            equals(creatorPubkey),
          );
        });
      });

      test("asks the creator's account when no post of theirs has the "
          'file', () async {
        final resolver = _MockPublishedClipSourceResolver();
        when(() => resolver.resolve(_receivedClipHash)).thenAnswer(
          (_) async => const PublishedClipSource(ownerPubkey: creatorPubkey),
        );
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
          publishedSourceResolver: resolver,
          remixConsentRepository: _FakeRemixConsentRepository((author) async {
            asked.add(author);
            return RemixConsent.allowed;
          }),
        );

        final result = await importFrom(service);

        expect(result, isA<VideoClipImportSuccess>());
        expect(asked, equals([creatorPubkey]));
      });

      test('refuses when nothing can read the consent', () async {
        final resolver = _MockPublishedClipSourceResolver();
        when(() => resolver.resolve(_receivedClipHash)).thenAnswer(
          (_) async => const PublishedClipSource(ownerPubkey: creatorPubkey),
        );
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
          publishedSourceResolver: resolver,
          withRemixConsentRepository: false,
        );

        final result = await importFrom(service);

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.remixConsentUnknown,
          ),
        );
      });

      test('saves a forward of a creator who allows remixes', () async {
        final result = await importFrom(
          serviceAnswering(RemixConsent.allowed, publishedBy: creatorPubkey),
        );

        expect(result, isA<VideoClipImportSuccess>());
        expect(asked, equals([creatorPubkey]));
      });

      test(
        'saves a recording the creator sent themselves, even while they '
        'block remixes',
        () async {
          final result = await importFrom(
            serviceAnswering(RemixConsent.blocked),
            senderPubkey: creatorPubkey,
          );

          expect(
            (result as VideoClipImportSuccess).clip.sourceAuthorPubkey,
            equals(creatorPubkey),
          );
          expect(asked, isEmpty);
        },
      );

      test(
        'saves a post the creator forwarded themselves, even while they '
        'block remixes',
        () async {
          final result = await importFrom(
            serviceAnswering(RemixConsent.blocked, publishedBy: creatorPubkey),
            senderPubkey: creatorPubkey,
          );

          expect(result, isA<VideoClipImportSuccess>());
          expect(asked, isEmpty);
        },
      );

      test(
        'does not ask about the account whose library it goes into',
        () async {
          when(() => clipLibraryService.ownerPubkey).thenReturn(_ownerPubkey);

          final result = await importFrom(
            serviceAnswering(RemixConsent.blocked, publishedBy: _ownerPubkey),
          );

          expect(result, isA<VideoClipImportSuccess>());
          expect(asked, isEmpty);
        },
      );
    });

    test('derives the crop from the file when the sender named none', () async {
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1080)),
      );

      final result = await service.importReceivedClip(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: _senderPubkey,
        c2paManifestId: _c2paManifestId,
      );

      expect(
        (result as VideoClipImportSuccess).clip.targetAspectRatio,
        equals(models.AspectRatio.square),
      );
    });

    test('returns the clip already saved from the same message', () async {
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
      );
      final first = await service.importReceivedClip(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: _senderPubkey,
        c2paManifestId: _c2paManifestId,
      );
      final saved = (first as VideoClipImportSuccess).clip;
      expect(saved.id, equals(messageClipId));
      when(
        () => clipLibraryService.getClipById(messageClipId),
      ).thenAnswer((_) async => saved);

      final second = await service.importReceivedClip(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: _senderPubkey,
        c2paManifestId: _c2paManifestId,
      );

      expect((second as VideoClipImportSuccess).clip, same(saved));
      expect(second.alreadyInLibrary, isTrue);
      verify(() => clipLibraryService.saveClip(any())).called(1);
    });

    test(
      'restores the clip saved from the same message from the trash',
      () async {
        final restored = DivineVideoClip(
          id: messageClipId,
          video: EditorVideo.file('${docsDir.path}/$messageClipId.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime.utc(2026, 4, 27),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        );
        final trashed = restored.copyWith(
          deletedAt: DateTime.utc(2026, 4, 28),
        );
        final lookups = [trashed, restored];
        when(
          () => clipLibraryService.getClipById(messageClipId),
        ).thenAnswer((_) async => lookups.removeAt(0));
        when(
          () => clipLibraryService.belongsToAnotherAccount(messageClipId),
        ).thenAnswer((_) async => false);
        when(
          () => clipLibraryService.restore(messageClipId),
        ).thenAnswer((_) async => true);
        final service = buildService();

        final result = await service.importReceivedClip(
          source: sourceVideo,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          c2paManifestId: _c2paManifestId,
        );

        expect(
          result,
          isA<VideoClipImportSuccess>()
              .having((r) => r.clip, 'clip', same(restored))
              .having((r) => r.alreadyInLibrary, 'alreadyInLibrary', isFalse),
        );
        verify(() => clipLibraryService.restore(messageClipId)).called(1);
        verifyNever(() => clipLibraryService.saveClip(any()));
      },
    );

    test(
      "leaves another account's trashed clip from the same message alone",
      () async {
        final othersClip = DivineVideoClip(
          id: messageClipId,
          video: EditorVideo.file('${docsDir.path}/$messageClipId.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime.utc(2026, 4, 27),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          deletedAt: DateTime.utc(2026, 4, 28),
        );
        when(
          () => clipLibraryService.getClipById(messageClipId),
        ).thenAnswer((_) async => othersClip);
        when(
          () => clipLibraryService.belongsToAnotherAccount(messageClipId),
        ).thenAnswer((_) async => true);
        final service = buildService();

        final result = await service.importReceivedClip(
          source: sourceVideo,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          c2paManifestId: _c2paManifestId,
        );

        expect(
          result,
          isA<VideoClipImportSuccess>().having(
            (r) => r.alreadyInLibrary,
            'alreadyInLibrary',
            isTrue,
          ),
        );
        verifyNever(() => clipLibraryService.restore(any()));
        verifyNever(() => clipLibraryService.saveClip(any()));
      },
    );

    test('credits whoever published a forwarded post, linked to it', () async {
      final resolver = _MockPublishedClipSourceResolver();
      final post = _video(
        id: 'published-post-event-id',
        pubkey: 'published-post-author-pubkey',
        vineId: 'published-post-d-tag',
      );
      when(() => resolver.resolve(_receivedClipHash)).thenAnswer(
        (_) async => PublishedClipSource(
          ownerPubkey: post.pubkey,
          video: post,
        ),
      );
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        publishedSourceResolver: resolver,
      );

      final result = await service.importReceivedClip(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: _senderPubkey,
        c2paManifestId: _c2paManifestId,
      );

      final clip = (result as VideoClipImportSuccess).clip;
      expect(clip.sourceAuthorPubkey, equals(post.pubkey));
      expect(clip.sourceEventId, equals(post.id));
      expect(clip.sourceAddressableId, equals(post.addressableId));
    });

    test(
      'asks whether it may still keep the clip just before saving it, once '
      'the lookup, the copy and its frames are done',
      () async {
        final order = <String>[];
        final resolver = _MockPublishedClipSourceResolver();
        when(() => resolver.resolve(_receivedClipHash)).thenAnswer((_) async {
          order.add('lookup');
          return null;
        });
        when(() => clipLibraryService.saveClip(any())).thenAnswer((_) async {
          order.add('save');
        });
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
          publishedSourceResolver: resolver,
          extractThumbnail:
              ({required videoPath, required targetTimestamp}) async {
                order.add('thumbnail');
                return null;
              },
          extractLastFrame:
              ({required videoPath, required videoDuration}) async {
                order.add('last frame');
                return null;
              },
        );

        await service.importReceivedClip(
          source: sourceVideo,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          c2paManifestId: _c2paManifestId,
          beforeSave: () async => order.add('check'),
        );

        expect(
          order,
          equals(['lookup', 'thumbnail', 'last frame', 'check', 'save']),
        );
      },
    );

    test(
      'leaves neither the copy nor its frames behind, and saves nothing, when '
      'it may not keep the clip',
      () async {
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        );
        int? filesWhenAsked;

        final result = await service.importReceivedClip(
          source: sourceVideo,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          c2paManifestId: _c2paManifestId,
          beforeSave: () async {
            filesWhenAsked = docsDir.listSync().whereType<File>().length;
            throw StateError('the message was retracted');
          },
        );

        expect(result, isA<VideoClipImportFailure>());
        // The copy, its thumbnail and its last frame.
        expect(filesWhenAsked, equals(3));
        expect(docsDir.listSync(), isEmpty);
        verifyNever(() => clipLibraryService.saveClip(any()));
      },
    );

    test(
      'leaves neither the copy nor its frames behind when the library cannot '
      'save the clip',
      () async {
        when(
          () => clipLibraryService.saveClip(any()),
        ).thenThrow(StateError('database closed'));
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        );

        final result = await service.importReceivedClip(
          source: sourceVideo,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          c2paManifestId: _c2paManifestId,
        );

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.saveFailed,
          ),
        );
        expect(docsDir.listSync(), isEmpty);
      },
    );

    test('imports nothing when it cannot tell whether the clip was '
        'published', () async {
      final resolver = _MockPublishedClipSourceResolver();
      when(() => resolver.resolve(_receivedClipHash)).thenThrow(
        const PublishedClipSourceLookupException('media server down'),
      );
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        publishedSourceResolver: resolver,
      );

      final result = await service.importReceivedClip(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: _senderPubkey,
        c2paManifestId: _c2paManifestId,
      );

      expect(
        result,
        isA<VideoClipImportFailure>().having(
          (result) => result.reason,
          'reason',
          VideoClipImportFailureReason.sourceLookupFailed,
        ),
      );
      verifyNever(() => clipLibraryService.saveClip(any()));
      expect(docsDir.listSync().whereType<File>(), isEmpty);
    });

    group('logs a failure without the kept file it names', () {
      // Named the way the video DM store keeps a received file.
      late File kept;

      setUp(() async {
        kept = File('${tempDir.path}/dm_videos/$_ownerPubkey/$_messageId.mp4');
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);
      });

      List<String> importLog() => LogCaptureService()
          .getRecentLogs()
          .where((entry) => entry.name == 'VideoClipImportService')
          .map((entry) => '${entry.message} ${entry.error}')
          .toList();

      void expectNoFileNamed(List<String> log) {
        expect(log, isNotEmpty);
        for (final line in log) {
          expect(line, isNot(contains(_messageId)));
          expect(line, isNot(contains(_ownerPubkey)));
          expect(line, isNot(contains(tempDir.path)));
        }
      }

      test('when the kept file cannot be copied', () async {
        // Gone before the copy: dart:io quotes both paths.
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        );

        final result = await service.importReceivedClip(
          source: kept,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          c2paManifestId: _c2paManifestId,
        );

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.copyFailed,
          ),
        );
        final log = importLog();
        expectNoFileNamed(log);
        expect(log, contains(contains('PathNotFoundException (OS code: 2)')));
      });

      test('when the library cannot save the clip', () async {
        kept
          ..createSync(recursive: true)
          ..writeAsBytesSync(List<int>.filled(16, 7));
        when(() => clipLibraryService.saveClip(any())).thenAnswer((call) {
          final clip = call.positionalArguments.single as DivineVideoClip;
          throw StateError('could not save ${clip.video!.file!.path}');
        });
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        );

        final result = await service.importReceivedClip(
          source: kept,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          c2paManifestId: _c2paManifestId,
        );

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.saveFailed,
          ),
        );
        final log = importLog();
        expectNoFileNamed(log);
        expect(log, contains(contains('StateError')));
      });

      test('when the copy cannot be probed', () async {
        kept
          ..createSync(recursive: true)
          ..writeAsBytesSync(List<int>.filled(16, 7));
        final service = buildService(
          readVideoMetadata: (video) async => throw PlatformException(
            code: 'METADATA_ERROR',
            message: 'Cannot open ${video.file!.path}',
          ),
        );

        final result = await service.importReceivedClip(
          source: kept,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          c2paManifestId: _c2paManifestId,
        );

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.unreadableVideo,
          ),
        );
        final log = importLog();
        expectNoFileNamed(log);
        expect(log, contains(contains('PlatformException')));
      });
    });

    test('refuses a file with no readable duration and leaves no copy '
        'behind', () async {
      final service = buildService();

      final result = await service.importReceivedClip(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: _senderPubkey,
        c2paManifestId: _c2paManifestId,
      );

      expect(
        result,
        isA<VideoClipImportFailure>().having(
          (result) => result.reason,
          'reason',
          VideoClipImportFailureReason.unreadableVideo,
        ),
      );
      verifyNever(() => clipLibraryService.saveClip(any()));
      expect(docsDir.listSync().whereType<File>(), isEmpty);
    });
  });

  group('importReceivedVine', () {
    const messageClipId = 'dm_clip_$_messageId';
    late _MockPublishedClipSourceResolver resolver;

    setUp(() {
      resolver = _MockPublishedClipSourceResolver();
      when(
        () => clipLibraryService.getClipById(messageClipId),
      ).thenAnswer((_) async => null);
    });

    VideoClipImportService buildVineService() => buildService(
      readVideoMetadata: (_) async => VideoMetadata(
        duration: const Duration(milliseconds: 6200),
        extension: 'mp4',
        fileSize: 16,
        resolution: const Size(480, 480),
        rotation: 0,
        bitrate: 0,
      ),
      publishedSourceResolver: resolver,
    );

    test(
      'saves the Vine like a feed import, crediting the viner, not the sender',
      () async {
        final vine = _video();
        when(
          () => resolver.findArchivedVine(_receivedClipHash),
        ).thenAnswer((_) async => vine);

        final result = await buildVineService().importReceivedVine(
          source: sourceVideo,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
        );

        final clip = (result as VideoClipImportSuccess).clip;
        expect(clip.id, equals(messageClipId));
        expect(clip.isFromDirectMessage, isTrue);
        expect(clip.sourceAuthorPubkey, equals(vine.pubkey));
        expect(clip.sourceEventId, equals(vine.id));
        expect(clip.sourceAddressableId, equals(vine.addressableId));
        expect(clip.importedSource, isTrue);
        expect(clip.targetAspectRatio, equals(models.AspectRatio.square));
        expect(clip.duration, equals(const Duration(milliseconds: 6200)));
        expect(clip.libraryTitle, equals('classic vine'));
        expect(clip.proofManifestJson, isNull);
        expect(
          File(clip.requireVideo.file!.path).readAsBytesSync(),
          sourceVideo.readAsBytesSync(),
        );
        expect(sourceVideo.existsSync(), isTrue);
        verify(() => clipLibraryService.saveClip(clip)).called(1);
      },
    );

    group("the viner's remix consent", () {
      final asked = <String>[];

      setUp(asked.clear);

      VideoClipImportService vineServiceAnswering(RemixConsent consent) =>
          buildService(
            readVideoMetadata: (_) async => VideoMetadata(
              duration: const Duration(milliseconds: 6200),
              extension: 'mp4',
              fileSize: 16,
              resolution: const Size(480, 480),
              rotation: 0,
              bitrate: 0,
            ),
            publishedSourceResolver: resolver,
            remixConsentRepository: _FakeRemixConsentRepository((
              author,
            ) async {
              asked.add(author);
              return consent;
            }),
          );

      test('refuses a Vine whose viner blocks remixes', () async {
        final vine = _video();
        when(
          () => resolver.findArchivedVine(_receivedClipHash),
        ).thenAnswer((_) async => vine);

        final result =
            await vineServiceAnswering(
              RemixConsent.blocked,
            ).importReceivedVine(
              source: sourceVideo,
              messageId: _messageId,
              senderPubkey: _senderPubkey,
            );

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.remixBlocked,
          ),
        );
        expect(asked, equals([vine.pubkey]));
        expect(docsDir.listSync(), isEmpty);
        verifyNever(() => clipLibraryService.saveClip(any()));
      });

      test("refuses a Vine whose viner's consent cannot be read", () async {
        when(
          () => resolver.findArchivedVine(_receivedClipHash),
        ).thenAnswer((_) async => _video());

        final result =
            await vineServiceAnswering(
              RemixConsent.unknown,
            ).importReceivedVine(
              source: sourceVideo,
              messageId: _messageId,
              senderPubkey: _senderPubkey,
            );

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.remixConsentUnknown,
          ),
        );
        verifyNever(() => clipLibraryService.saveClip(any()));
      });

      test('saves a Vine whose viner allows remixes', () async {
        final vine = _video();
        when(
          () => resolver.findArchivedVine(_receivedClipHash),
        ).thenAnswer((_) async => vine);

        final result =
            await vineServiceAnswering(
              RemixConsent.allowed,
            ).importReceivedVine(
              source: sourceVideo,
              messageId: _messageId,
              senderPubkey: _senderPubkey,
            );

        expect(result, isA<VideoClipImportSuccess>());
        expect(asked, equals([vine.pubkey]));
      });

      test(
        'saves a Vine the viner sent themselves, even while they block '
        'remixes',
        () async {
          final vine = _video();
          when(
            () => resolver.findArchivedVine(_receivedClipHash),
          ).thenAnswer((_) async => vine);

          final result = await vineServiceAnswering(RemixConsent.blocked)
              .importReceivedVine(
                source: sourceVideo,
                messageId: _messageId,
                senderPubkey: vine.pubkey,
              );

          expect(result, isA<VideoClipImportSuccess>());
          expect(asked, isEmpty);
        },
      );

      test("does not ask about the viewer's own Vine", () async {
        when(() => clipLibraryService.ownerPubkey).thenReturn(_ownerPubkey);
        when(
          () => resolver.findArchivedVine(_receivedClipHash),
        ).thenAnswer((_) async => _video(pubkey: _ownerPubkey));

        final result =
            await vineServiceAnswering(
              RemixConsent.blocked,
            ).importReceivedVine(
              source: sourceVideo,
              messageId: _messageId,
              senderPubkey: _senderPubkey,
            );

        expect(result, isA<VideoClipImportSuccess>());
        expect(asked, isEmpty);
      });
    });

    test('turns away a file no Vine post names', () async {
      when(
        () => resolver.findArchivedVine(_receivedClipHash),
      ).thenAnswer((_) async => null);

      final result = await buildVineService().importReceivedVine(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: _senderPubkey,
      );

      expect(
        result,
        isA<VideoClipImportFailure>().having(
          (result) => result.reason,
          'reason',
          VideoClipImportFailureReason.notArchivedVine,
        ),
      );
      expect(docsDir.listSync(), isEmpty);
      verifyNever(() => clipLibraryService.saveClip(any()));
    });

    test('imports nothing when it cannot tell whether it is a Vine', () async {
      when(() => resolver.findArchivedVine(_receivedClipHash)).thenThrow(
        const PublishedClipSourceLookupException('no relay took the read'),
      );

      final result = await buildVineService().importReceivedVine(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: _senderPubkey,
      );

      expect(
        result,
        isA<VideoClipImportFailure>().having(
          (result) => result.reason,
          'reason',
          VideoClipImportFailureReason.sourceLookupFailed,
        ),
      );
      verifyNever(() => clipLibraryService.saveClip(any()));
    });

    test('returns the clip already saved from the message', () async {
      final saved = DivineVideoClip(
        id: messageClipId,
        video: EditorVideo.file('${docsDir.path}/$messageClipId.mp4'),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime.utc(2026, 10, 25),
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 1,
      );
      when(
        () => clipLibraryService.getClipById(messageClipId),
      ).thenAnswer((_) async => saved);

      final result = await buildVineService().importReceivedVine(
        source: sourceVideo,
        messageId: _messageId,
        senderPubkey: _senderPubkey,
      );

      expect(
        result,
        isA<VideoClipImportSuccess>()
            .having((result) => result.clip, 'clip', same(saved))
            .having((result) => result.alreadyInLibrary, 'already', isTrue),
      );
      verifyNever(() => resolver.findArchivedVine(any()));
    });

    test(
      'leaves neither the copy nor its frames behind when it may no longer '
      'keep the Vine',
      () async {
        when(
          () => resolver.findArchivedVine(_receivedClipHash),
        ).thenAnswer((_) async => _video());

        final result = await buildVineService().importReceivedVine(
          source: sourceVideo,
          messageId: _messageId,
          senderPubkey: _senderPubkey,
          beforeSave: () async => throw StateError('the message was retracted'),
        );

        expect(result, isA<VideoClipImportFailure>());
        expect(docsDir.listSync(), isEmpty);
        verifyNever(() => clipLibraryService.saveClip(any()));
      },
    );
  });

  group('importGalleryClip', () {
    const galleryClipId = 'gallery_clip_${_ownerPubkey}_$_receivedClipHash';

    setUp(() {
      when(
        () => clipLibraryService.getClipById(galleryClipId),
      ).thenAnswer((_) async => null);
      when(() => clipLibraryService.ownerPubkey).thenReturn(_ownerPubkey);
      when(() => clipLibraryService.getAllClips()).thenAnswer((_) async => []);
    });

    VideoMetadata metadataOf(Size resolution) => VideoMetadata(
      duration: const Duration(milliseconds: 5800),
      extension: 'mp4',
      fileSize: 16,
      resolution: resolution,
      rotation: 0,
      bitrate: 0,
    );

    test(
      'saves a copy that carries the proof, named by account and hash',
      () async {
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        );

        final result = await service.importGalleryClip(
          source: sourceVideo,
          c2paManifestId: _c2paManifestId,
        );

        final clip = (result as VideoClipImportSuccess).clip;
        expect(clip.id, equals(galleryClipId));
        expect(clip.video!.file!.path, startsWith(docsDir.path));
        expect(File(clip.video!.file!.path).existsSync(), isTrue);
        expect(sourceVideo.existsSync(), isTrue);
        expect(clip.duration, equals(const Duration(milliseconds: 5800)));
        expect(clip.targetAspectRatio, equals(models.AspectRatio.vertical));
        expect(
          models.NativeProofData.fromJson(
            jsonDecode(clip.proofManifestJson!) as Map<String, dynamic>,
          ),
          isA<models.NativeProofData>()
              .having((p) => p.videoHash, 'videoHash', _receivedClipHash)
              .having(
                (p) => p.c2paManifestId,
                'c2paManifestId',
                _c2paManifestId,
              ),
        );
        verify(() => clipLibraryService.saveClip(clip)).called(1);
      },
    );

    test('brings an own recording back without a credit', () async {
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
      );

      final result = await service.importGalleryClip(
        source: sourceVideo,
        c2paManifestId: _c2paManifestId,
        contributorPubkeys: [_ownerPubkey],
      );

      final clip = (result as VideoClipImportSuccess).clip;
      expect(clip.sourceCredits, isEmpty);
      // The device's own footage coming back is not someone else's clip.
      expect(clip.importedSource, isFalse);
    });

    test('credits everyone else its signed history names', () async {
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
      );

      final result = await service.importGalleryClip(
        source: sourceVideo,
        c2paManifestId: _c2paManifestId,
        contributorPubkeys: [_ownerPubkey, _senderPubkey],
      );

      // The owner edited a clip a friend sent them, then saved it to the
      // gallery; only the friend is credited.
      expect(
        (result as VideoClipImportSuccess).clip.sourceCredits.map(
          (credit) => credit.authorPubkey,
        ),
        equals([_senderPubkey]),
      );
    });

    test('credits whoever published a downloaded post, linked to it', () async {
      final resolver = _MockPublishedClipSourceResolver();
      final post = _video(
        id: 'published-post-event-id',
        pubkey: 'published-post-author-pubkey',
        vineId: 'published-post-d-tag',
      );
      when(() => resolver.resolve(_receivedClipHash)).thenAnswer(
        (_) async => PublishedClipSource(ownerPubkey: post.pubkey, video: post),
      );
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        publishedSourceResolver: resolver,
      );

      final result = await service.importGalleryClip(
        source: sourceVideo,
        c2paManifestId: _c2paManifestId,
      );

      final clip = (result as VideoClipImportSuccess).clip;
      expect(clip.sourceAuthorPubkey, equals(post.pubkey));
      expect(clip.sourceEventId, equals(post.id));
      expect(clip.sourceAddressableId, equals(post.addressableId));
    });

    group("the publisher's remix consent", () {
      const creatorPubkey =
          '4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c4c';

      final askedAbout = <String>[];

      setUp(askedAbout.clear);

      /// Imports a file whose lookup gives [published], from a creator whose
      /// account allows remixes while the post itself answers [postConsent].
      Future<VideoClipImportResult> importPublished(
        PublishedClipSource published, {
        required RemixConsent postConsent,
      }) {
        final resolver = _MockPublishedClipSourceResolver();
        when(
          () => resolver.resolve(_receivedClipHash),
        ).thenAnswer((_) async => published);
        return buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
          publishedSourceResolver: resolver,
          remixConsentRepository: _FakeRemixConsentRepository(
            (_) async => RemixConsent.allowed,
            video: (video) async {
              askedAbout.add(video.id);
              return postConsent;
            },
          ),
        ).importGalleryClip(
          source: sourceVideo,
          c2paManifestId: _c2paManifestId,
        );
      }

      PublishedClipSource postOf(String publisher) => PublishedClipSource(
        ownerPubkey: publisher,
        video: _video(id: 'downloaded-post-id', pubkey: publisher),
      );

      for (final (consent, reason) in [
        (RemixConsent.blocked, VideoClipImportFailureReason.remixBlocked),
        (
          RemixConsent.unknown,
          VideoClipImportFailureReason.remixConsentUnknown,
        ),
      ]) {
        test(
          "refuses someone else's downloaded post when its consent is "
          "${consent.name}, even though the creator's account allows remixes",
          () async {
            final result = await importPublished(
              postOf(creatorPubkey),
              postConsent: consent,
            );

            expect(
              result,
              isA<VideoClipImportFailure>().having(
                (result) => result.reason,
                'reason',
                reason,
              ),
            );
            expect(askedAbout, equals(['downloaded-post-id']));
            expect(docsDir.listSync(), isEmpty);
            verifyNever(() => clipLibraryService.saveClip(any()));
          },
        );
      }

      test("refuses someone else's file when the search for its post failed, "
          "even though the creator's account allows remixes", () async {
        final result = await importPublished(
          const PublishedClipSource(
            ownerPubkey: creatorPubkey,
            postLookupFailed: true,
          ),
          postConsent: RemixConsent.allowed,
        );

        expect(
          result,
          isA<VideoClipImportFailure>().having(
            (result) => result.reason,
            'reason',
            VideoClipImportFailureReason.remixConsentUnknown,
          ),
        );
        expect(docsDir.listSync(), isEmpty);
        verifyNever(() => clipLibraryService.saveClip(any()));
      });

      test('brings an own post back even while it declines remixes', () async {
        final result = await importPublished(
          postOf(_ownerPubkey),
          postConsent: RemixConsent.blocked,
        );

        expect(result, isA<VideoClipImportSuccess>());
        expect(askedAbout, isEmpty);
      });

      test('brings an own post back when the search for it failed', () async {
        final result = await importPublished(
          const PublishedClipSource(
            ownerPubkey: _ownerPubkey,
            postLookupFailed: true,
          ),
          postConsent: RemixConsent.allowed,
        );

        expect(result, isA<VideoClipImportSuccess>());
      });
    });

    test('does not credit the importing account for its own post', () async {
      final resolver = _MockPublishedClipSourceResolver();
      final post = _video(
        id: 'own-post-event-id',
        pubkey: _ownerPubkey,
        vineId: 'own-post-d-tag',
      );
      when(() => resolver.resolve(_receivedClipHash)).thenAnswer(
        (_) async => PublishedClipSource(ownerPubkey: post.pubkey, video: post),
      );
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        publishedSourceResolver: resolver,
      );

      final result = await service.importGalleryClip(
        source: sourceVideo,
        c2paManifestId: _c2paManifestId,
        contributorPubkeys: [_senderPubkey],
      );

      final clip = (result as VideoClipImportSuccess).clip;
      expect(
        clip.sourceCredits.map((credit) => credit.authorPubkey),
        equals([_senderPubkey]),
      );
    });

    test(
      'names the clip by its hash alone in a library with no account',
      () async {
        const unownedClipId = 'gallery_clip_$_receivedClipHash';
        when(() => clipLibraryService.ownerPubkey).thenReturn(null);
        when(
          () => clipLibraryService.getClipById(unownedClipId),
        ).thenAnswer((_) async => null);
        final service = buildService(
          readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        );

        final result = await service.importGalleryClip(
          source: sourceVideo,
          c2paManifestId: _c2paManifestId,
        );

        expect(
          (result as VideoClipImportSuccess).clip.id,
          equals(unownedClipId),
        );
      },
    );

    test('returns the clip already imported from the same file', () async {
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
      );
      final first = await service.importGalleryClip(
        source: sourceVideo,
        c2paManifestId: _c2paManifestId,
      );
      final saved = (first as VideoClipImportSuccess).clip;
      when(
        () => clipLibraryService.getClipById(galleryClipId),
      ).thenAnswer((_) async => saved);

      final second = await service.importGalleryClip(
        source: sourceVideo,
        c2paManifestId: _c2paManifestId,
      );

      expect((second as VideoClipImportSuccess).clip, same(saved));
      expect(second.alreadyInLibrary, isTrue);
      verify(() => clipLibraryService.saveClip(any())).called(1);
    });

    test(
      'adds nothing when the library holds the same signed footage',
      () async {
        final recording = DivineVideoClip(
          id: 'recording',
          video: EditorVideo.file('${docsDir.path}/recording.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime.utc(2026, 4, 20),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          proofManifestJson: jsonEncode(
            const models.NativeProofData(
              videoHash: 'hash-before-signing',
              c2paManifestId: _c2paManifestId,
            ).toJson(),
          ),
        );
        when(
          () => clipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [recording]);
        final service = buildService();

        final result = await service.importGalleryClip(
          source: sourceVideo,
          c2paManifestId: _c2paManifestId,
        );

        expect(
          result,
          isA<VideoClipImportSuccess>()
              .having((r) => r.clip, 'clip', same(recording))
              .having((r) => r.alreadyInLibrary, 'alreadyInLibrary', isTrue),
        );
        verifyNever(() => clipLibraryService.saveClip(any()));
        expect(docsDir.listSync().whereType<File>(), isEmpty);
      },
    );

    test('adds nothing when the library holds a recording signed late, '
        'for example back online', () async {
      final database = AppDatabase.test(NativeDatabase.memory());
      addTearDown(database.close);
      final library = ClipLibraryService(
        clipsDao: database.clipsDao,
        draftsDao: database.draftsDao,
        clipCategoriesDao: database.clipCategoriesDao,
        ownerPubkey: _ownerPubkey,
      );
      // Recorded offline: its proof names no manifest until it is signed.
      await library.saveClip(
        DivineVideoClip(
          id: 'recording',
          video: EditorVideo.file('${docsDir.path}/recording.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime.utc(2026, 4, 20),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          proofManifestJson: jsonEncode(
            const models.NativeProofData(
              videoHash: 'hash-before-signing',
            ).toJson(),
          ),
        ),
      );
      await library.recordLateProof(
        fileName: 'recording.mp4',
        proof: const models.NativeProofData(
          videoHash: 'hash-after-signing',
          c2paManifestId: _c2paManifestId,
        ),
      );
      final service = buildService(library: library);

      final result = await service.importGalleryClip(
        source: sourceVideo,
        c2paManifestId: _c2paManifestId,
      );

      expect(
        result,
        isA<VideoClipImportSuccess>()
            .having((r) => r.clip.id, 'clip id', 'recording')
            .having((r) => r.alreadyInLibrary, 'alreadyInLibrary', isTrue),
      );
      expect(await library.getAllClips(), hasLength(1));
    });

    test(
      'restores an earlier import of the same file from the trash',
      () async {
        final restored = DivineVideoClip(
          id: galleryClipId,
          video: EditorVideo.file('${docsDir.path}/$galleryClipId.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime.utc(2026, 4, 27),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        );
        final trashed = restored.copyWith(
          deletedAt: DateTime.utc(2026, 4, 28),
        );
        final lookups = [trashed, restored];
        when(
          () => clipLibraryService.getClipById(galleryClipId),
        ).thenAnswer((_) async => lookups.removeAt(0));
        when(
          () => clipLibraryService.belongsToAnotherAccount(galleryClipId),
        ).thenAnswer((_) async => false);
        when(
          () => clipLibraryService.restore(galleryClipId),
        ).thenAnswer((_) async => true);
        final service = buildService();

        final result = await service.importGalleryClip(
          source: sourceVideo,
          c2paManifestId: _c2paManifestId,
        );

        expect(
          result,
          isA<VideoClipImportSuccess>()
              .having((r) => r.clip, 'clip', same(restored))
              .having((r) => r.alreadyInLibrary, 'alreadyInLibrary', isFalse),
        );
        verify(() => clipLibraryService.restore(galleryClipId)).called(1);
        verifyNever(() => clipLibraryService.saveClip(any()));
      },
    );

    test('imports nothing when it cannot tell whether the clip was '
        'published', () async {
      final resolver = _MockPublishedClipSourceResolver();
      when(() => resolver.resolve(_receivedClipHash)).thenThrow(
        const PublishedClipSourceLookupException('media server down'),
      );
      final service = buildService(
        readVideoMetadata: (_) async => metadataOf(const Size(1080, 1920)),
        publishedSourceResolver: resolver,
      );

      final result = await service.importGalleryClip(
        source: sourceVideo,
        c2paManifestId: _c2paManifestId,
      );

      expect(
        result,
        isA<VideoClipImportFailure>().having(
          (result) => result.reason,
          'reason',
          VideoClipImportFailureReason.sourceLookupFailed,
        ),
      );
      verifyNever(() => clipLibraryService.saveClip(any()));
      expect(docsDir.listSync().whereType<File>(), isEmpty);
    });
  });

  group('verified clip restore failures', () {
    for (final fromGallery in [false, true]) {
      final origin = fromGallery ? 'gallery' : 'DM';
      for (final failure in [
        'not restored',
        'deleted after restore',
        'trashed again',
      ]) {
        test('$origin import fails when the clip is $failure', () async {
          final clipId = fromGallery
              ? 'gallery_clip_${_ownerPubkey}_$_receivedClipHash'
              : 'dm_clip_${_messageId.replaceAll(RegExp('[^a-zA-Z0-9]'), '')}';
          final trashed = DivineVideoClip(
            id: clipId,
            video: EditorVideo.file('${docsDir.path}/$clipId.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.utc(2026, 4, 27),
            targetAspectRatio: models.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            deletedAt: DateTime.utc(2026, 4, 28),
          );
          when(() => clipLibraryService.ownerPubkey).thenReturn(_ownerPubkey);
          when(() => clipLibraryService.getAllClips())
              .thenAnswer((_) async => []);
          var lookupCount = 0;
          when(() => clipLibraryService.getClipById(clipId))
              .thenAnswer((_) async {
                lookupCount++;
                return lookupCount == 1 || failure == 'trashed again'
                    ? trashed
                    : null;
              });
          when(() => clipLibraryService.belongsToAnotherAccount(clipId))
              .thenAnswer((_) async => false);
          when(() => clipLibraryService.restore(clipId))
              .thenAnswer((_) async => failure != 'not restored');
          final service = buildService();

          final result = fromGallery
              ? await service.importGalleryClip(
                  source: sourceVideo,
                  c2paManifestId: _c2paManifestId,
                )
              : await service.importReceivedClip(
                  source: sourceVideo,
                  messageId: _messageId,
                  senderPubkey: _senderPubkey,
                  c2paManifestId: _c2paManifestId,
                );

          expect(
            result,
            isA<VideoClipImportFailure>().having(
              (result) => result.reason,
              'reason',
              VideoClipImportFailureReason.saveFailed,
            ),
          );
          verifyNever(() => clipLibraryService.saveClip(any()));
        });
      }
    }
  });
}
