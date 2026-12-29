// ABOUTME: Pins how a finished upload gets a new cover (#12746): only the
// ABOUTME: image is sent, and a failure leaves the stored upload as it was.

import 'dart:io';
import 'dart:typed_data';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:upload_repository/upload_repository.dart';

import 'helpers/hive_test_home.dart';

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockUploadCrashReporter extends Mock implements UploadCrashReporter {}

class _MockTransientRenderCleaner extends Mock
    implements TransientRenderCleaner {}

const _pubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _oldCover = 'https://media.divine.video/old-cover';
const _newCover = 'https://media.divine.video/new-cover';
const _oldTimestamp = Duration(milliseconds: 210);
const _newTimestamp = Duration(milliseconds: 3400);

Future<Box<PendingUpload>> _openUploadsBox({bool forceReinit = false}) async {
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(UploadStatusAdapter());
  }
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(PendingUploadAdapter());
  }
  if (!Hive.isAdapterRegistered(3)) {
    Hive.registerAdapter(BlossomResumableUploadSessionAdapter());
  }
  return Hive.openBox<PendingUpload>('pending_uploads');
}

void main() {
  group('$UploadRepository replaceCover', () {
    late _MockBlossomUploadService blossom;
    late UploadRepository repository;
    late List<Duration> extractedAt;
    late String? newBlurhash;

    final finished = PendingUpload(
      id: 'upload-1',
      localVideoPath: '/videos/final.mp4',
      nostrPubkey: _pubkey,
      status: UploadStatus.readyToPublish,
      createdAt: DateTime.utc(2026, 12, 29),
      videoId: 'vid-1',
      cdnUrl: 'https://media.divine.video/vid-1',
      thumbnailPath: _oldCover,
      thumbnailTimestampMillis: _oldTimestamp.inMilliseconds,
      blurhash: 'old-blurhash',
      nostrEventId: 'signed-before',
    );

    void stubImageUpload(BlossomUploadResult result) {
      when(
        () => blossom.uploadImageBytes(
          bytes: any(named: 'bytes'),
          nostrPubkey: _pubkey,
          filename: any(named: 'filename'),
          allowResumable: any(named: 'allowResumable'),
        ),
      ).thenAnswer((_) async => result);
    }

    setUpAll(() => registerFallbackValue(Uint8List(0)));

    setUp(() async {
      final tempDir = await Directory.systemTemp.createTemp('replace_cover_');
      setHiveTestHome(tempDir.path);
      addTearDown(() async {
        await Hive.close();
        await tempDir.delete(recursive: true);
      });
      final box = await _openUploadsBox();
      await box.put(finished.id, finished);

      blossom = _MockBlossomUploadService();
      extractedAt = [];
      newBlurhash = 'new-blurhash';
      repository = UploadRepository(
        blossomService: blossom,
        openPendingUploadsBox: _openUploadsBox,
        crashReporter: _MockUploadCrashReporter(),
        thumbnailExtractor:
            ({
              required String videoPath,
              required Duration targetTimestamp,
              required int quality,
            }) async {
              expect(videoPath, equals(finished.localVideoPath));
              extractedAt.add(targetTimestamp);
              return (bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF]));
            },
        blurhashGenerator: (_) async => newBlurhash,
        transientRenderCleaner: _MockTransientRenderCleaner(),
        connectivityProvider: () async => UploadConnectivity.wifi,
        debugStateProvider: () => const <String, Object?>{},
        platformName: 'test',
        isWeb: false,
        defaultThumbnailTimestamp: _oldTimestamp,
      );
      addTearDown(repository.dispose);
      await repository.initialize();
    });

    test('sends only the picked frame and stores it on the upload', () async {
      stubImageUpload(
        const BlossomUploadResult(
          success: true,
          url: _newCover,
          fallbackUrl: _newCover,
        ),
      );

      final replaced = await repository.replaceCover(
        finished.id,
        _newTimestamp,
      );

      expect(extractedAt, equals([_newTimestamp]));
      final stored = repository.getUpload(finished.id);
      for (final upload in [replaced, stored]) {
        expect(upload?.thumbnailPath, equals(_newCover));
        expect(upload?.thumbnailTimestamp, equals(_newTimestamp));
        expect(upload?.blurhash, equals('new-blurhash'));
        expect(upload?.status, equals(UploadStatus.readyToPublish));
        expect(upload?.cdnUrl, equals(finished.cdnUrl));
        expect(upload?.nostrEventId, equals('signed-before'));
      }
      verify(
        () => blossom.uploadImageBytes(
          bytes: any(named: 'bytes'),
          nostrPubkey: _pubkey,
          filename: any(named: 'filename'),
          allowResumable: any(named: 'allowResumable'),
        ),
      ).called(1);
      verifyNoMoreInteractions(blossom);
    });

    test('drops the blurhash of the old cover when the new one has '
        'none', () async {
      newBlurhash = null;
      stubImageUpload(
        const BlossomUploadResult(
          success: true,
          url: _newCover,
          fallbackUrl: _newCover,
        ),
      );

      final replaced = await repository.replaceCover(
        finished.id,
        _newTimestamp,
      );

      expect(replaced?.thumbnailPath, equals(_newCover));
      expect(replaced?.blurhash, isEmpty);
    });

    test('throws why the image was not sent and keeps the old cover, so a '
        'retry sends it again', () async {
      stubImageUpload(
        const BlossomUploadResult(
          success: false,
          statusCode: 503,
          errorMessage: 'Upload failed: 503 - Service Unavailable',
          failureReason: BlossomUploadFailureReason.server,
        ),
      );

      await expectLater(
        repository.replaceCover(finished.id, _newTimestamp),
        throwsA(
          isA<ThumbnailUploadException>().having(
            (error) => error.statusCode,
            'statusCode',
            503,
          ),
        ),
      );

      final stored = repository.getUpload(finished.id);
      expect(stored?.thumbnailPath, equals(_oldCover));
      expect(stored?.thumbnailTimestamp, equals(_oldTimestamp));
      expect(stored?.blurhash, equals('old-blurhash'));
    });

    test('returns null when the account cleanup removed the upload while the '
        'image was sent', () async {
      when(
        () => blossom.uploadImageBytes(
          bytes: any(named: 'bytes'),
          nostrPubkey: _pubkey,
          filename: any(named: 'filename'),
          allowResumable: any(named: 'allowResumable'),
        ),
      ).thenAnswer((_) async {
        await repository.deleteAllForOwner(_pubkey);
        return const BlossomUploadResult(
          success: true,
          url: _newCover,
          fallbackUrl: _newCover,
        );
      });

      expect(
        await repository.replaceCover(finished.id, _newTimestamp),
        isNull,
      );
      expect(repository.getUpload(finished.id), isNull);
    });
  });
}
