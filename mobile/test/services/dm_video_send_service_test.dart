// ABOUTME: Unit tests for DmVideoSendService: the upload step (encrypt, upload,
// ABOUTME: exact DmFileMetadata, ciphertext cleanup) and the publish step.

import 'dart:async';
import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/dm_video_encryption.dart';
import 'package:openvine/services/dm_video_preview.dart';
import 'package:openvine/services/dm_video_send_cancellation.dart';
import 'package:openvine/services/dm_video_send_service.dart';
// Not exported from pro_video_editor's barrel. Imported by path so the test
// can subclass MethodChannelProVideoEditor without its EventChannel setup.
import 'package:pro_video_editor/core/platform/native_method_channel.dart';
import 'package:pro_video_editor/core/platform/platform_interface.dart';

class _NoopInitProVideoEditor extends MethodChannelProVideoEditor {
  @override
  Stream<dynamic> initializeStream() => const Stream.empty();
}

class _MockDmRepository extends Mock implements DmRepository {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockDmVideoEncryption extends Mock implements DmVideoEncryption {}

class _MockFile extends Mock implements File {}

// Observe real filesystem completion without making the send await cleanup.
class _ObservedCiphertextFile extends _MockFile {
  _ObservedCiphertextFile(File file, {Future<void>? deleteGate}) {
    when(lengthSync).thenAnswer((_) => file.lengthSync());
    when(existsSync).thenAnswer((_) => file.existsSync());
    when(delete).thenAnswer((_) async {
      deleteStarted.complete();
      if (deleteGate != null) await deleteGate;
      final result = await file.delete();
      deleted.complete();
      return result;
    });
  }

  final deleteStarted = Completer<void>();
  final deleted = Completer<void>();
}

const _recipientPubkey =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _ciphertextHash =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _plaintextHash =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _key = 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const _nonce = 'dddddddddddddddddddddddddd';
const _fileUrl = 'https://media.divine.video/$_ciphertextHash';

void main() {
  late _MockDmRepository dmRepository;
  late _MockBlossomUploadService blossom;
  late _MockDmVideoEncryption encryption;
  late Directory tempDir;

  setUp(() {
    dmRepository = _MockDmRepository();
    blossom = _MockBlossomUploadService();
    encryption = _MockDmVideoEncryption();
    tempDir = Directory.systemTemp.createTempSync('dm_video_send_service_test');
    registerFallbackValue((int _) {});
    registerFallbackValue((String _) {});
    registerFallbackValue(<String>[]);
    registerFallbackValue(<String>{});
    registerFallbackValue(
      const DmFileMetadata(
        fileType: '',
        encryptionAlgorithm: '',
        decryptionKey: '',
        decryptionNonce: '',
        fileHash: '',
      ),
    );
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  _ObservedCiphertextFile ciphertextFile({Future<void>? deleteGate}) =>
      _ObservedCiphertextFile(
        File('${tempDir.path}/$_ciphertextHash')
          ..writeAsBytesSync(const [1, 2, 3, 4]),
        deleteGate: deleteGate,
      );

  EncryptedVideoFile encryptedVideo(File file) => EncryptedVideoFile(
    ciphertextFile: file,
    key: _key,
    nonce: _nonce,
    ciphertextHash: _ciphertextHash,
    plaintextHash: _plaintextHash,
    ciphertextSize: file.lengthSync(),
  );

  DmVideoSendService createService({DmVideoPreviewReader? readPreview}) =>
      DmVideoSendService(
        dmRepository: dmRepository,
        blossom: blossom,
        encryption: encryption,
        readPreview:
            readPreview ?? (_) async => (blurhash: null, dimensions: null),
      );

  /// Stubs a successful encrypt and upload of [videoFile], and captures the
  /// metadata the service hands to [DmRepository.sendFileMessage].
  List<DmFileMetadata> stubSuccessfulSend(
    File videoFile, {
    void Function()? onEncrypt,
  }) {
    final ciphertext = ciphertextFile();
    when(() => encryption.encryptFile(videoFile)).thenAnswer((_) async {
      onEncrypt?.call();
      return encryptedVideo(ciphertext);
    });
    when(
      () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
    ).thenAnswer(
      (_) async => const BlossomUploadResult(
        success: true,
        videoId: _ciphertextHash,
        url: _fileUrl,
      ),
    );
    final sent = <DmFileMetadata>[];
    when(
      () => dmRepository.sendFileMessage(
        recipientPubkey: any(named: 'recipientPubkey'),
        fileUrl: any(named: 'fileUrl'),
        fileMetadata: any(named: 'fileMetadata'),
        extraTags: any(named: 'extraTags'),
      ),
    ).thenAnswer((invocation) async {
      sent.add(invocation.namedArguments[#fileMetadata] as DmFileMetadata);
      return NIP17SendResult.success(
        rumorEventId: 'rumor-1',
        messageEventId: 'wrap-1',
        recipientPubkey: _recipientPubkey,
      );
    });
    return sent;
  }

  /// Uploads [videoFile], then publishes the upload to the recipient, the
  /// way the outbox runs a send that has no kept upload.
  Future<NIP17SendResult> uploadThenPublish(
    DmVideoSendService service, {
    required File videoFile,
    String? blurhash,
    String? dimensions,
    List<List<String>> extraTags = const [],
    void Function(DmVideoSendPhase phase)? onPhase,
    void Function(double fraction)? onUploadProgress,
  }) async {
    final uploaded = await service.uploadVideo(
      videoFile: videoFile,
      mimeType: 'video/mp4',
      blurhash: blurhash,
      dimensions: dimensions,
      onPhase: onPhase,
      onUploadProgress: onUploadProgress,
    );
    return service.publishVideo(
      recipientPubkey: _recipientPubkey,
      uploaded: uploaded,
      extraTags: extraTags,
      onPhase: onPhase,
    );
  }

  group(DmVideoSendService, () {
    test(
      'encrypts, uploads, then sends kind 15 with exact metadata and '
      'deletes the ciphertext temp file',
      () async {
        final videoFile = File('${tempDir.path}/clip.mp4')
          ..writeAsBytesSync(const [9, 9, 9]);
        final ciphertext = ciphertextFile();
        final ciphertextSize = ciphertext.lengthSync();
        final enc = encryptedVideo(ciphertext);
        final success = NIP17SendResult.success(
          rumorEventId: 'rumor-1',
          messageEventId: 'wrap-1',
          recipientPubkey: _recipientPubkey,
        );

        when(() => encryption.encryptFile(videoFile))
            .thenAnswer((_) async => enc);
        when(
          () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
        ).thenAnswer(
          (_) async => const BlossomUploadResult(
            success: true,
            videoId: _ciphertextHash,
            url: _fileUrl,
          ),
        );
        DmFileMetadata? sentMetadata;
        String? sentFileUrl;
        when(
          () => dmRepository.sendFileMessage(
            recipientPubkey: any(named: 'recipientPubkey'),
            fileUrl: any(named: 'fileUrl'),
            fileMetadata: any(named: 'fileMetadata'),
          ),
        ).thenAnswer((invocation) async {
          sentFileUrl = invocation.namedArguments[#fileUrl] as String?;
          sentMetadata =
              invocation.namedArguments[#fileMetadata] as DmFileMetadata?;
          return success;
        });

        final result = await uploadThenPublish(
          createService(),
          videoFile: videoFile,
          blurhash: 'LEHV6nWB2yk8',
          dimensions: '1080x1920',
        );

        expect(result, success);
        verifyInOrder([
          () => encryption.encryptFile(videoFile),
          () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
          () => dmRepository.sendFileMessage(
            recipientPubkey: _recipientPubkey,
            fileUrl: _fileUrl,
            fileMetadata: any(named: 'fileMetadata'),
          ),
        ]);

        expect(sentFileUrl, _fileUrl);
        expect(sentMetadata, isNotNull);
        expect(sentMetadata!.fileType, 'video/mp4');
        expect(sentMetadata!.encryptionAlgorithm, 'aes-gcm');
        expect(sentMetadata!.decryptionKey, _key);
        expect(sentMetadata!.decryptionNonce, _nonce);
        expect(sentMetadata!.fileHash, _ciphertextHash);
        expect(sentMetadata!.originalFileHash, _plaintextHash);
        expect(sentMetadata!.fileSize, ciphertextSize);
        expect(sentMetadata!.dimensions, '1080x1920');
        expect(sentMetadata!.blurhash, 'LEHV6nWB2yk8');
        expect(sentMetadata!.thumbnailUrl, isNull);

        // The delete is detached from the upload's return; wait for the I/O.
        await ciphertext.deleted.future;
        expect(ciphertext.existsSync(), isFalse);
      },
    );

    test(
      'returns the upload without waiting for the ciphertext delete, so '
      'publication never waits on file I/O',
      () async {
        final videoFile = File('${tempDir.path}/clip.mp4')
          ..writeAsBytesSync(const [9, 9, 9]);
        final ciphertext = _MockFile();
        final deleteCalled = Completer<void>();
        final deleteGate = Completer<FileSystemEntity>();
        when(ciphertext.delete).thenAnswer((_) {
          if (!deleteCalled.isCompleted) deleteCalled.complete();
          return deleteGate.future;
        });
        when(() => encryption.encryptFile(videoFile)).thenAnswer(
          (_) async => EncryptedVideoFile(
            ciphertextFile: ciphertext,
            key: _key,
            nonce: _nonce,
            ciphertextHash: _ciphertextHash,
            plaintextHash: _plaintextHash,
            ciphertextSize: 4,
          ),
        );
        when(
          () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
        ).thenAnswer(
          (_) async => const BlossomUploadResult(
            success: true,
            videoId: _ciphertextHash,
            url: _fileUrl,
          ),
        );

        final uploaded = await createService()
            .uploadVideo(videoFile: videoFile, mimeType: 'video/mp4')
            .timeout(const Duration(seconds: 10));

        expect(uploaded.fileUrl, _fileUrl);
        // The upload came back while the delete is still open.
        await deleteCalled.future;
        expect(deleteGate.isCompleted, isFalse);

        deleteGate.complete(ciphertext);
      },
    );

    test('forwards extraTags to sendFileMessage', () async {
      final videoFile = File('${tempDir.path}/clip.mp4')
        ..writeAsBytesSync(const [9, 9, 9]);
      final ciphertext = ciphertextFile();
      when(
        () => encryption.encryptFile(videoFile),
      ).thenAnswer((_) async => encryptedVideo(ciphertext));
      when(
        () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
      ).thenAnswer(
        (_) async => const BlossomUploadResult(
          success: true,
          videoId: _ciphertextHash,
          url: _fileUrl,
        ),
      );
      when(
        () => dmRepository.sendFileMessage(
          recipientPubkey: any(named: 'recipientPubkey'),
          fileUrl: any(named: 'fileUrl'),
          fileMetadata: any(named: 'fileMetadata'),
          extraTags: any(named: 'extraTags'),
        ),
      ).thenAnswer(
        (_) async => NIP17SendResult.success(
          rumorEventId: 'rumor-1',
          messageEventId: 'wrap-1',
          recipientPubkey: _recipientPubkey,
        ),
      );

      final result = await uploadThenPublish(
        createService(),
        videoFile: videoFile,
        extraTags: const [
          ['divine-clip', 'vertical'],
        ],
      );

      expect(result.success, isTrue);
      verify(
        () => dmRepository.sendFileMessage(
          recipientPubkey: _recipientPubkey,
          fileUrl: _fileUrl,
          fileMetadata: any(named: 'fileMetadata'),
          extraTags: const [
            ['divine-clip', 'vertical'],
          ],
        ),
      ).called(1);
    });

    group('preview', () {
      late File videoFile;

      setUp(() {
        videoFile = File('${tempDir.path}/clip.mp4')
          ..writeAsBytesSync(const [9, 9, 9]);
      });

      test(
        'sends the blurhash and size read from the video, so the recipient '
        'sees a preview instead of a blank card',
        () async {
          final sent = stubSuccessfulSend(videoFile);
          final readFrom = <String>[];

          final result = await uploadThenPublish(
            createService(
              readPreview: (file) async {
                readFrom.add(file.path);
                return (
                  blurhash: 'LKO2?U%2Tw=w]~RBVZRi};RPxuwH',
                  dimensions: '1080x1920',
                );
              },
            ),
            videoFile: videoFile,
          );

          expect(result.success, isTrue);
          expect(readFrom, equals([videoFile.path]));
          expect(sent.single.blurhash, 'LKO2?U%2Tw=w]~RBVZRi};RPxuwH');
          expect(sent.single.dimensions, '1080x1920');
          expect(sent.single.thumbnailUrl, isNull);
        },
      );

      test(
        'reads the preview only after the file is encrypted',
        () async {
          final order = <String>[];
          final sent = stubSuccessfulSend(
            videoFile,
            onEncrypt: () => order.add('encrypt'),
          );

          final result = await uploadThenPublish(
            createService(
              readPreview: (_) async {
                order.add('preview');
                return (blurhash: null, dimensions: null);
              },
            ),
            videoFile: videoFile,
          );

          expect(result.success, isTrue);
          expect(sent, hasLength(1));
          expect(order, equals(['encrypt', 'preview']));
        },
      );

      test('keeps a blurhash and size the caller already has', () async {
        final sent = stubSuccessfulSend(videoFile);

        final result = await uploadThenPublish(
          createService(
            readPreview: (_) async =>
                (blurhash: 'L00000fQfQfQfQfQfQfQfQfQfQfQ', dimensions: '1x1'),
          ),
          videoFile: videoFile,
          blurhash: 'LEHV6nWB2yk8',
          dimensions: '1080x1080',
        );

        expect(result.success, isTrue);
        expect(sent.single.blurhash, 'LEHV6nWB2yk8');
        expect(sent.single.dimensions, '1080x1080');
      });

      test('reads the preview from the video when none is injected', () async {
        final sent = stubSuccessfulSend(videoFile);
        final originalProVideoEditor = ProVideoEditor.instance;
        ProVideoEditor.instance = _NoopInitProVideoEditor();
        const channel = MethodChannel('pro_video_editor');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              return switch (call.method) {
                'getThumbnails' => [
                  img.encodePng(
                    img.fill(
                      img.Image(width: 16, height: 16),
                      color: img.ColorRgb8(255, 0, 0),
                    ),
                  ),
                ],
                'getMetadata' => const {'width': 1080, 'height': 1920},
                _ => null,
              };
            });
        addTearDown(() {
          ProVideoEditor.instance = originalProVideoEditor;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null);
        });

        final result = await uploadThenPublish(
          DmVideoSendService(
            dmRepository: dmRepository,
            blossom: blossom,
            encryption: encryption,
          ),
          videoFile: videoFile,
        );

        expect(result.success, isTrue);
        expect(sent.single.blurhash, isNotNull);
        expect(sent.single.dimensions, '1080x1920');
      });
    });

    test(
      'cancellation during encryption deletes late ciphertext without upload',
      () async {
        final video = File('${tempDir.path}/late.mp4');
        final encrypted = Completer<EncryptedVideoFile>();
        when(() => encryption.encryptFile(video))
            .thenAnswer((_) => encrypted.future);
        final attempt = DmVideoSendCancellation();
        addTearDown(attempt.finish);
        final result = createService().uploadVideo(
          videoFile: video,
          mimeType: 'video/mp4',
          cancellation: attempt,
        );
        final failure = expectLater(
          result,
          throwsA(isA<DmVideoSendCancelled>()),
        );
        attempt.cancel('expired');
        final ciphertext = ciphertextFile();
        encrypted.complete(encryptedVideo(ciphertext));
        await failure;
        await ciphertext.deleted.future;
        expect(ciphertext.existsSync(), isFalse);
        verifyZeroInteractions(blossom);
        verifyZeroInteractions(dmRepository);
      },
    );

    test(
      'account loss during upload ends the upload and cleans ciphertext',
      () async {
        final video = File('${tempDir.path}/switch.mp4');
        final ciphertext = ciphertextFile();
        var current = true;
        when(() => encryption.encryptFile(video))
            .thenAnswer((_) async => encryptedVideo(ciphertext));
        when(
          () => blossom.uploadEncryptedFile(
            ciphertextFile: ciphertext,
            cancelToken: any(named: 'cancelToken'),
            onUploadAttempt: any(named: 'onUploadAttempt'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer((_) async {
          current = false;
          return const BlossomUploadResult(
            success: true,
            videoId: _ciphertextHash,
            url: _fileUrl,
          );
        });
        final attempt = DmVideoSendCancellation(
          isAccountCurrent: () => current,
        );
        addTearDown(attempt.finish);
        await expectLater(
          createService().uploadVideo(
            videoFile: video,
            mimeType: 'video/mp4',
            cancellation: attempt,
          ),
          throwsA(isA<DmVideoSendCancelled>()),
        );
        await ciphertext.deleted.future;
        expect(ciphertext.existsSync(), isFalse);
        verifyZeroInteractions(dmRepository);
      },
    );

    test(
      'cancellation deletes ciphertext while an upload future is still pending',
      () async {
        final video = File('${tempDir.path}/stalled.mp4');
        final deleteGate = Completer<void>();
        final ciphertext = ciphertextFile(deleteGate: deleteGate.future);
        final upload = Completer<BlossomUploadResult>();
        final uploadStarted = Completer<void>();
        when(() => encryption.encryptFile(video))
            .thenAnswer((_) async => encryptedVideo(ciphertext));
        when(
          () => blossom.uploadEncryptedFile(
            ciphertextFile: ciphertext,
            cancelToken: any(named: 'cancelToken'),
            onUploadAttempt: any(named: 'onUploadAttempt'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer((_) {
          uploadStarted.complete();
          return upload.future;
        });
        final attempt = DmVideoSendCancellation();
        addTearDown(attempt.finish);
        final result = createService().uploadVideo(
          videoFile: video,
          mimeType: 'video/mp4',
          cancellation: attempt,
        );
        final failure = expectLater(
          result,
          throwsA(isA<DmVideoSendCancelled>()),
        );
        await uploadStarted.future;
        attempt.cancel('disposed');
        try {
          await ciphertext.deleteStarted.future;
          expect(ciphertext.existsSync(), isTrue);
          expect(upload.isCompleted, isFalse);
          deleteGate.complete();
          await ciphertext.deleted.future;
          expect(ciphertext.existsSync(), isFalse);
          expect(upload.isCompleted, isFalse);
          verifyZeroInteractions(dmRepository);
        } finally {
          if (!deleteGate.isCompleted) deleteGate.complete();
          upload.complete(
            const BlossomUploadResult(
              success: true,
              videoId: _ciphertextHash,
              url: _fileUrl,
            ),
          );
          await failure;
        }
        verifyZeroInteractions(dmRepository);
      },
    );

    test('upload failure throws, publishes nothing and cleans up', () async {
      final videoFile = File('${tempDir.path}/clip.mp4')
        ..writeAsBytesSync(const [9, 9, 9]);
      final ciphertext = ciphertextFile();
      final enc = encryptedVideo(ciphertext);

      when(() => encryption.encryptFile(videoFile))
          .thenAnswer((_) async => enc);
      when(
        () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
      ).thenAnswer(
        (_) async => const BlossomUploadResult(
          success: false,
          errorMessage: 'boom',
        ),
      );

      await expectLater(
        createService().uploadVideo(
          videoFile: videoFile,
          mimeType: 'video/mp4',
        ),
        throwsA(
          isA<DmVideoUploadFailed>().having((e) => e.reason, 'reason', 'boom'),
        ),
      );
      verifyNever(
        () => dmRepository.sendFileMessage(
          recipientPubkey: any(named: 'recipientPubkey'),
          fileUrl: any(named: 'fileUrl'),
          fileMetadata: any(named: 'fileMetadata'),
        ),
      );
      await ciphertext.deleted.future;
      expect(ciphertext.existsSync(), isFalse);
    });

    for (final (reason, cause) in [
      (
        BlossomUploadFailureReason.network,
        DmVideoUploadFailureCause.connection,
      ),
      (BlossomUploadFailureReason.server, DmVideoUploadFailureCause.server),
      (
        BlossomUploadFailureReason.fileTooLarge,
        DmVideoUploadFailureCause.other,
      ),
      (null, DmVideoUploadFailureCause.other),
    ]) {
      test('a ${reason?.name ?? 'unclassified'} upload failure has the '
          '${cause.name} cause', () async {
        final videoFile = File('${tempDir.path}/clip.mp4')
          ..writeAsBytesSync(const [9, 9, 9]);
        final ciphertext = ciphertextFile();
        final enc = encryptedVideo(ciphertext);

        when(
          () => encryption.encryptFile(videoFile),
        ).thenAnswer((_) async => enc);
        when(
          () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
        ).thenAnswer(
          (_) async => BlossomUploadResult(
            success: false,
            errorMessage: 'boom',
            failureReason: reason,
          ),
        );

        await expectLater(
          createService().uploadVideo(
            videoFile: videoFile,
            mimeType: 'video/mp4',
          ),
          throwsA(
            isA<DmVideoUploadFailed>().having(
              (e) => e.cause,
              'cause',
              cause,
            ),
          ),
        );
        await ciphertext.deleted.future;
      });
    }

    test(
      'upload reporting success without a videoId fails and publishes nothing',
      () async {
        final videoFile = File('${tempDir.path}/clip.mp4')
          ..writeAsBytesSync(const [9, 9, 9]);
        final ciphertext = ciphertextFile();
        final enc = encryptedVideo(ciphertext);

        when(
          () => encryption.encryptFile(videoFile),
        ).thenAnswer((_) async => enc);
        when(
          () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
        ).thenAnswer((_) async => const BlossomUploadResult(success: true));

        await expectLater(
          createService().uploadVideo(
            videoFile: videoFile,
            mimeType: 'video/mp4',
          ),
          throwsA(
            isA<DmVideoUploadFailed>().having(
              (e) => e.reason,
              'reason',
              'Encrypted upload failed',
            ),
          ),
        );
        verifyNever(
          () => dmRepository.sendFileMessage(
            recipientPubkey: any(named: 'recipientPubkey'),
            fileUrl: any(named: 'fileUrl'),
            fileMetadata: any(named: 'fileMetadata'),
          ),
        );
        await ciphertext.deleted.future;
        expect(ciphertext.existsSync(), isFalse);
      },
    );

    test(
      'falls back to the default media server when no url is returned',
      () async {
        final videoFile = File('${tempDir.path}/clip.mp4')
          ..writeAsBytesSync(const [9, 9, 9]);
        final ciphertext = ciphertextFile();
        final enc = encryptedVideo(ciphertext);

        when(() => encryption.encryptFile(videoFile))
            .thenAnswer((_) async => enc);
        when(
          () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
        ).thenAnswer(
          (_) async => const BlossomUploadResult(
            success: true,
            videoId: _ciphertextHash,
          ),
        );
        String? sentFileUrl;
        when(
          () => dmRepository.sendFileMessage(
            recipientPubkey: any(named: 'recipientPubkey'),
            fileUrl: any(named: 'fileUrl'),
            fileMetadata: any(named: 'fileMetadata'),
          ),
        ).thenAnswer((invocation) async {
          sentFileUrl = invocation.namedArguments[#fileUrl] as String?;
          return NIP17SendResult.success(
            rumorEventId: 'rumor-1',
            messageEventId: 'wrap-1',
            recipientPubkey: _recipientPubkey,
          );
        });

        final result = await uploadThenPublish(
          createService(),
          videoFile: videoFile,
        );

        expect(result.success, isTrue);
        expect(
          sentFileUrl,
          '${BlossomUploadService.defaultBlossomServer}/$_ciphertextHash',
        );
      },
    );

    test('forwards Blossom upload progress to onUploadProgress', () async {
      final videoFile = File('${tempDir.path}/clip.mp4')
        ..writeAsBytesSync(const [9, 9, 9]);
      final ciphertext = ciphertextFile();

      when(() => encryption.encryptFile(videoFile)).thenAnswer(
        (_) async => encryptedVideo(ciphertext),
      );
      when(
        () => blossom.uploadEncryptedFile(
          ciphertextFile: ciphertext,
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((invocation) async {
        final onProgress =
            invocation.namedArguments[#onProgress] as void Function(double)?;
        onProgress
          ?..call(0.1)
          ..call(0.55)
          ..call(1);
        return const BlossomUploadResult(
          success: true,
          videoId: _ciphertextHash,
          url: _fileUrl,
        );
      });
      when(
        () => dmRepository.sendFileMessage(
          recipientPubkey: any(named: 'recipientPubkey'),
          fileUrl: any(named: 'fileUrl'),
          fileMetadata: any(named: 'fileMetadata'),
        ),
      ).thenAnswer(
        (_) async => NIP17SendResult.success(
          rumorEventId: 'rumor-1',
          messageEventId: 'wrap-1',
          recipientPubkey: _recipientPubkey,
        ),
      );

      final fractions = <double>[];
      final result = await uploadThenPublish(
        createService(),
        videoFile: videoFile,
        onUploadProgress: fractions.add,
      );

      expect(result.success, isTrue);
      expect(fractions, equals([0.1, 0.55, 1.0]));
    });

    test('reports encrypt and upload, then send phases in order', () async {
      final videoFile = File('${tempDir.path}/clip.mp4')
        ..writeAsBytesSync(const [9, 9, 9]);
      final ciphertext = ciphertextFile();
      final enc = encryptedVideo(ciphertext);

      when(() => encryption.encryptFile(videoFile))
          .thenAnswer((_) async => enc);
      when(
        () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
      ).thenAnswer(
        (_) async => const BlossomUploadResult(
          success: true,
          videoId: _ciphertextHash,
          url: _fileUrl,
        ),
      );
      when(
        () => dmRepository.sendFileMessage(
          recipientPubkey: any(named: 'recipientPubkey'),
          fileUrl: any(named: 'fileUrl'),
          fileMetadata: any(named: 'fileMetadata'),
        ),
      ).thenAnswer(
        (_) async => NIP17SendResult.success(
          rumorEventId: 'rumor-1',
          messageEventId: 'wrap-1',
          recipientPubkey: _recipientPubkey,
        ),
      );

      final phases = <DmVideoSendPhase>[];
      final service = createService();
      final uploaded = await service.uploadVideo(
        videoFile: videoFile,
        mimeType: 'video/mp4',
        onPhase: phases.add,
      );

      expect(phases, [DmVideoSendPhase.encrypting, DmVideoSendPhase.uploading]);
      final result = await service.publishVideo(
        recipientPubkey: _recipientPubkey,
        uploaded: uploaded,
        onPhase: phases.add,
      );

      expect(result.success, isTrue);
      expect(phases, DmVideoSendPhase.values);
    });

    group('uploadVideo', () {
      test(
        'returns the file URL and exact metadata without publishing',
        () async {
          final videoFile = File('${tempDir.path}/clip.mp4')
            ..writeAsBytesSync(const [9, 9, 9]);
          final ciphertext = ciphertextFile();
          final ciphertextSize = ciphertext.lengthSync();
          when(
            () => encryption.encryptFile(videoFile),
          ).thenAnswer((_) async => encryptedVideo(ciphertext));
          when(
            () => blossom.uploadEncryptedFile(ciphertextFile: ciphertext),
          ).thenAnswer(
            (_) async => const BlossomUploadResult(
              success: true,
              videoId: _ciphertextHash,
              url: _fileUrl,
            ),
          );

          final uploaded = await createService().uploadVideo(
            videoFile: videoFile,
            mimeType: 'video/mp4',
            blurhash: 'LEHV6nWB2yk8',
            dimensions: '1080x1920',
          );

          expect(uploaded.fileUrl, _fileUrl);
          expect(
            uploaded.fileMetadata,
            DmFileMetadata(
              fileType: 'video/mp4',
              encryptionAlgorithm: 'aes-gcm',
              decryptionKey: _key,
              decryptionNonce: _nonce,
              fileHash: _ciphertextHash,
              originalFileHash: _plaintextHash,
              fileSize: ciphertextSize,
              dimensions: '1080x1920',
              blurhash: 'LEHV6nWB2yk8',
            ),
          );
          verifyZeroInteractions(dmRepository);
          await ciphertext.deleted.future;
        },
      );
    });

    group('publishVideo', () {
      const uploaded = DmVideoUpload(
        fileUrl: _fileUrl,
        fileMetadata: DmFileMetadata(
          fileType: 'video/mp4',
          encryptionAlgorithm: 'aes-gcm',
          decryptionKey: _key,
          decryptionNonce: _nonce,
          fileHash: _ciphertextHash,
        ),
      );

      void stubPublish(NIP17SendResult result) => when(
        () => dmRepository.sendFileMessage(
          recipientPubkey: any(named: 'recipientPubkey'),
          fileUrl: any(named: 'fileUrl'),
          fileMetadata: any(named: 'fileMetadata'),
          extraTags: any(named: 'extraTags'),
        ),
      ).thenAnswer((_) async => result);

      test(
        'replays the complete original rumor through the send adapter',
        () async {
          final initial = Event(
            'a' * 64,
            15,
            [
              ['p', _recipientPubkey],
              ['dm_push_ticket', '1' * 64],
            ],
            _fileUrl,
            createdAt: 1700000000,
          );
          final reported = <Event>[];
          when(
            () => dmRepository.sendFileMessage(
              recipientPubkey: any(named: 'recipientPubkey'),
              fileUrl: any(named: 'fileUrl'),
              fileMetadata: any(named: 'fileMetadata'),
              extraTags: any(named: 'extraTags'),
              rumor: any(named: 'rumor'),
              onRumorCreated: any(named: 'onRumorCreated'),
            ),
          ).thenAnswer((invocation) async {
            final rumor = invocation.namedArguments[#rumor] as Event?;
            if (rumor != null) {
              (invocation.namedArguments[#onRumorCreated]
                      as void Function(Event)?)
                  ?.call(rumor);
            }
            return const NIP17SendResult.failure('relay disconnected');
          });

          final result = await createService().publishVideo(
            recipientPubkey: _recipientPubkey,
            uploaded: uploaded,
            rumor: initial,
            onRumorCreated: reported.add,
          );

          expect(result.error, 'relay disconnected');
          expect(reported, hasLength(1));
          expect(reported.single, same(initial));
        },
      );

      test(
        'builds the rumor with the given created_at and reports the one it '
        'was built with',
        () async {
          when(
            () => dmRepository.sendFileMessage(
              recipientPubkey: any(named: 'recipientPubkey'),
              fileUrl: any(named: 'fileUrl'),
              fileMetadata: any(named: 'fileMetadata'),
              extraTags: any(named: 'extraTags'),
              createdAt: any(named: 'createdAt'),
              onRumorCreatedAt: any(named: 'onRumorCreatedAt'),
            ),
          ).thenAnswer((invocation) async {
            (invocation.namedArguments[#onRumorCreatedAt]
                    as void Function(int)?)
                ?.call(invocation.namedArguments[#createdAt] as int);
            return const NIP17SendResult.failure('relay rejected');
          });
          final reported = <int>[];

          final result = await createService().publishVideo(
            recipientPubkey: _recipientPubkey,
            uploaded: uploaded,
            createdAt: 1700000000,
            onRumorCreatedAt: reported.add,
          );

          verify(
            () => dmRepository.sendFileMessage(
              recipientPubkey: _recipientPubkey,
              fileUrl: _fileUrl,
              fileMetadata: uploaded.fileMetadata,
              createdAt: 1700000000,
              onRumorCreatedAt: any(named: 'onRumorCreatedAt'),
            ),
          ).called(1);
          expect(result.error, equals('relay rejected'));
          expect(reported, equals([1700000000]));
        },
      );

      test(
        'publishes a finished upload again without encrypting or uploading',
        () async {
          stubPublish(const NIP17SendResult.failure('inbox unreadable'));
          final service = createService();

          final first = await service.publishVideo(
            recipientPubkey: _recipientPubkey,
            uploaded: uploaded,
          );
          final second = await service.publishVideo(
            recipientPubkey: _recipientPubkey,
            uploaded: uploaded,
            extraTags: const [
              ['divine-clip', 'square'],
            ],
          );

          expect(first.success, isFalse);
          expect(second.success, isFalse);
          verify(
            () => dmRepository.sendFileMessage(
              recipientPubkey: _recipientPubkey,
              fileUrl: _fileUrl,
              fileMetadata: uploaded.fileMetadata,
            ),
          ).called(1);
          verify(
            () => dmRepository.sendFileMessage(
              recipientPubkey: _recipientPubkey,
              fileUrl: _fileUrl,
              fileMetadata: uploaded.fileMetadata,
              extraTags: const [
                ['divine-clip', 'square'],
              ],
            ),
          ).called(1);
          verifyZeroInteractions(encryption);
          verifyZeroInteractions(blossom);
        },
      );

      test('publishes nothing for an attempt that was cancelled', () async {
        stubPublish(
          NIP17SendResult.success(
            rumorEventId: 'rumor-1',
            messageEventId: 'wrap-1',
            recipientPubkey: _recipientPubkey,
          ),
        );
        final attempt = DmVideoSendCancellation()..cancel('expired');
        addTearDown(attempt.finish);
        final phases = <DmVideoSendPhase>[];

        await expectLater(
          createService().publishVideo(
            recipientPubkey: _recipientPubkey,
            uploaded: uploaded,
            onPhase: phases.add,
            cancellation: attempt,
          ),
          throwsA(isA<DmVideoSendCancelled>()),
        );

        expect(phases, isEmpty);
        verifyZeroInteractions(dmRepository);
      });

      test(
        'starts publication, so a later cancel cannot interrupt it',
        () async {
          final published = Completer<NIP17SendResult>();
          when(
            () => dmRepository.sendFileMessage(
              recipientPubkey: any(named: 'recipientPubkey'),
              fileUrl: any(named: 'fileUrl'),
              fileMetadata: any(named: 'fileMetadata'),
              extraTags: any(named: 'extraTags'),
            ),
          ).thenAnswer((_) => published.future);
          final attempt = DmVideoSendCancellation();
          addTearDown(attempt.finish);

          final result = createService().publishVideo(
            recipientPubkey: _recipientPubkey,
            uploaded: uploaded,
            cancellation: attempt,
          );
          attempt.cancel('session ended');

          expect(attempt.uploadCancelToken.isCancelled, isFalse);
          published.complete(
            NIP17SendResult.success(
              rumorEventId: 'rumor-1',
              messageEventId: 'wrap-1',
              recipientPubkey: _recipientPubkey,
            ),
          );
          expect((await result).success, isTrue);
        },
      );
    });

    group('publishGroupVideo', () {
      const uploaded = DmVideoUpload(
        fileUrl: _fileUrl,
        fileMetadata: DmFileMetadata(
          fileType: 'video/mp4',
          encryptionAlgorithm: 'aes-gcm',
          decryptionKey: _key,
          decryptionNonce: _nonce,
          fileHash: _ciphertextHash,
        ),
      );
      const secondMember =
          '2222222222222222222222222222222222222222222222222222222222222222';

      test('sends one file message to every member, skipping those that '
          'already have it, and reports each new one', () async {
        when(
          () => dmRepository.sendGroupFileMessage(
            recipientPubkeys: any(named: 'recipientPubkeys'),
            fileUrl: any(named: 'fileUrl'),
            fileMetadata: any(named: 'fileMetadata'),
            extraTags: any(named: 'extraTags'),
            createdAt: any(named: 'createdAt'),
            deliveredPubkeys: any(named: 'deliveredPubkeys'),
            onDelivered: any(named: 'onDelivered'),
          ),
        ).thenAnswer((invocation) async {
          (invocation.namedArguments[#onDelivered] as void Function(String)?)
              ?.call(secondMember);
          return const NIP17SendResult.failure('relay rejected');
        });
        final delivered = <String>[];
        final phases = <DmVideoSendPhase>[];

        final result = await createService().publishGroupVideo(
          recipientPubkeys: const [_recipientPubkey, secondMember],
          uploaded: uploaded,
          createdAt: 1700000000,
          deliveredPubkeys: const {_recipientPubkey},
          onDelivered: delivered.add,
          onPhase: phases.add,
        );

        verify(
          () => dmRepository.sendGroupFileMessage(
            recipientPubkeys: const [_recipientPubkey, secondMember],
            fileUrl: _fileUrl,
            fileMetadata: uploaded.fileMetadata,
            createdAt: 1700000000,
            deliveredPubkeys: const {_recipientPubkey},
            onDelivered: any(named: 'onDelivered'),
          ),
        ).called(1);
        verifyNever(
          () => dmRepository.sendFileMessage(
            recipientPubkey: any(named: 'recipientPubkey'),
            fileUrl: any(named: 'fileUrl'),
            fileMetadata: any(named: 'fileMetadata'),
          ),
        );
        expect(result.error, equals('relay rejected'));
        expect(delivered, equals([secondMember]));
        expect(phases, equals([DmVideoSendPhase.sending]));
      });

      test('does not publish once the attempt was cancelled', () async {
        final cancellation = DmVideoSendCancellation()..cancel('expired');

        await expectLater(
          createService().publishGroupVideo(
            recipientPubkeys: const [_recipientPubkey, secondMember],
            uploaded: uploaded,
            cancellation: cancellation,
          ),
          throwsA(isA<DmVideoSendCancelled>()),
        );
        verifyNever(
          () => dmRepository.sendGroupFileMessage(
            recipientPubkeys: any(named: 'recipientPubkeys'),
            fileUrl: any(named: 'fileUrl'),
            fileMetadata: any(named: 'fileMetadata'),
          ),
        );
      });
    });

    group(DmVideoUpload, () {
      test('leaves the decryption key and nonce out of toString', () {
        const uploaded = DmVideoUpload(
          fileUrl: _fileUrl,
          fileMetadata: DmFileMetadata(
            fileType: 'video/mp4',
            encryptionAlgorithm: 'aes-gcm',
            decryptionKey: _key,
            decryptionNonce: _nonce,
            fileHash: _ciphertextHash,
          ),
        );

        expect(uploaded.toString(), contains(_fileUrl));
        expect(uploaded.toString(), isNot(contains(_key)));
        expect(uploaded.toString(), isNot(contains(_nonce)));
      });
    });
  });
}
