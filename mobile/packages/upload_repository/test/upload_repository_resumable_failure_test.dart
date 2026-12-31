// ABOUTME: Pins what an upload does when the resumable transfer gives up on a
// ABOUTME: server outage: it retries, keeps its session, and is not reported.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:upload_repository/upload_repository.dart';

import 'helpers/hive_test_home.dart';

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _RecordingCrashReporter implements UploadCrashReporter {
  final recorded = <({Object error, String? reason})>[];
  final logs = <String>[];

  @override
  void log(String message) => logs.add(message);

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    recorded.add((error: error, reason: reason));
  }

  @override
  Future<void> setCustomKey(String key, Object value) async {}
}

class _NoopTransientRenderCleaner implements TransientRenderCleaner {
  @override
  Future<void> cleanupMaterializedOutputPath(String filePath) async {}

  @override
  bool isMaterializedOutputPath(String filePath) => false;
}

const _pubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _thumbnailUrl = 'https://media.divine.video/thumb-1';

const _session = BlossomResumableUploadSession(
  uploadId: 'session-1',
  uploadUrl: 'https://media.divine.video/upload/session-1',
  chunkSize: 2,
  nextOffset: 2,
);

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

/// The result `BlossomUploadService` returns for a Divine-hosted upload whose
/// chunk PUT kept failing with [statusCode]: the recoverable resumable
/// exception, turned into a failed result that keeps its typed reason and
/// message but not its status.
BlossomUploadResult _recoverableResumableFailure(int statusCode) {
  final requestOptions = RequestOptions(path: '/upload/session-1');
  final dioException = DioException.badResponse(
    statusCode: statusCode,
    requestOptions: requestOptions,
    response: Response<void>(
      requestOptions: requestOptions,
      statusCode: statusCode,
    ),
  );
  return BlossomUploadResult(
    success: false,
    errorMessage: 'Recoverable resumable upload failure: $dioException',
    failureReason: BlossomUploadFailureReason.fromDioException(dioException),
  );
}

void main() {
  group('$UploadRepository resumable transfer failures', () {
    late Directory tempDir;
    late _MockBlossomUploadService blossom;
    late _RecordingCrashReporter crashReporter;
    late File videoFile;
    late List<BlossomResumableUploadSession?> sessionsPassed;

    UploadRepository buildRepository({
      bool useBackgroundUpload = false,
      Duration retryDelay = Duration.zero,
      Future<UploadConnectivity> Function()? connectivity,
    }) {
      final repository = UploadRepository(
        blossomService: blossom,
        openPendingUploadsBox: _openUploadsBox,
        crashReporter: crashReporter,
        thumbnailExtractor:
            ({
              required String videoPath,
              required Duration targetTimestamp,
              required int quality,
            }) async => (bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF])),
        blurhashGenerator: (Uint8List bytes) async => null,
        transientRenderCleaner: _NoopTransientRenderCleaner(),
        connectivityProvider:
            connectivity ?? () async => UploadConnectivity.wifi,
        debugStateProvider: () => const <String, Object?>{},
        platformName: 'test',
        isWeb: false,
        defaultThumbnailTimestamp: Duration.zero,
        useBackgroundUpload: useBackgroundUpload,
        retryConfig: UploadRetryConfig(
          maxRetries: 2,
          initialDelay: retryDelay,
          maxDelay: retryDelay,
        ),
      );
      addTearDown(repository.dispose);
      return repository;
    }

    /// Answers every video transfer with [result]. The first one also
    /// reports a committed chunk, as a transfer that got partway would.
    void stubVideoTransfer(BlossomUploadResult result) {
      when(() => blossom.isBlossomEnabled()).thenAnswer((_) async => false);
      when(
        () => blossom.uploadImageBytes(
          bytes: any(named: 'bytes'),
          nostrPubkey: any(named: 'nostrPubkey'),
          filename: any(named: 'filename'),
          allowResumable: any(named: 'allowResumable'),
        ),
      ).thenAnswer(
        (_) async => const BlossomUploadResult(
          success: true,
          url: _thumbnailUrl,
          fallbackUrl: _thumbnailUrl,
        ),
      );
      when(
        () => blossom.uploadVideoWithResume(
          videoFile: any(named: 'videoFile'),
          nostrPubkey: any(named: 'nostrPubkey'),
          taskId: any(named: 'taskId'),
          title: any(named: 'title'),
          description: any(named: 'description'),
          hashtags: any(named: 'hashtags'),
          proofManifestJson: any(named: 'proofManifestJson'),
          useBackgroundFirst: any(named: 'useBackgroundFirst'),
          directUploadThresholdBytes: any(named: 'directUploadThresholdBytes'),
          resumableTimeout: any(named: 'resumableTimeout'),
          resumableSession: any(named: 'resumableSession'),
          onResumableSessionUpdated: any(named: 'onResumableSessionUpdated'),
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((invocation) async {
        sessionsPassed.add(
          invocation.namedArguments[#resumableSession]
              as BlossomResumableUploadSession?,
        );
        if (sessionsPassed.length == 1) {
          final onSessionUpdated =
              invocation.namedArguments[#onResumableSessionUpdated]
                  as void Function(BlossomResumableUploadSession)?;
          onSessionUpdated?.call(_session);
        }
        return result;
      });
    }

    setUpAll(() {
      registerFallbackValue(File(''));
      registerFallbackValue(Uint8List(0));
    });

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('resumable_failure_');
      setHiveTestHome(tempDir.path);
      addTearDown(() async {
        await Hive.close();
        await tempDir.delete(recursive: true);
      });
      blossom = _MockBlossomUploadService();
      crashReporter = _RecordingCrashReporter();
      sessionsPassed = [];
      videoFile = File('${tempDir.path}/video.mp4')
        ..writeAsBytesSync([0, 1, 2, 3]);
    });

    test(
      'fails as SERVER_ERROR after retrying a 503, without reporting it',
      () async {
        final repository = buildRepository();
        await repository.initialize();
        stubVideoTransfer(_recoverableResumableFailure(503));

        await expectLater(
          repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
          throwsA(isA<Exception>()),
        );

        final failed = repository.pendingUploads.single;
        expect(failed.status, equals(UploadStatus.failed));
        expect(
          failed.errorMessage,
          equals(
            UploadProgressReporter.userFriendlyErrorMessage(
              'SERVER_ERROR',
              UploadConnectivity.wifi,
            ),
          ),
        );
        expect(sessionsPassed, hasLength(3), reason: '1 try + 2 retries');
        // The failure report ran, then decided not to record the error.
        expect(
          crashReporter.logs.where((log) => log.startsWith('UPLOAD_FAILURE')),
          [contains('Error Category: SERVER_ERROR')],
        );
        expect(crashReporter.recorded, isEmpty);
      },
    );

    test(
      'stops offering a resumable session once manual retries are exhausted',
      () async {
        final repository = buildRepository();
        await repository.initialize();
        stubVideoTransfer(_recoverableResumableFailure(503));

        await expectLater(
          repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
          throwsA(isA<Exception>()),
        );

        final id = repository.pendingUploads.single.id;
        for (var attempt = 0; attempt < 3; attempt++) {
          final reusable = repository.findReusableUpload(videoFile.path);
          expect(reusable?.id, id);
          expect(reusable?.retryCount, attempt);
          await repository.retryUpload(id);
        }

        final failed = repository.pendingUploads.single;
        expect(failed.status, UploadStatus.failed);
        expect(failed.retryCount, 3);
        expect(failed.resumableSession?.uploadId, _session.uploadId);
        expect(failed.canRetry, isFalse);
        expect(repository.findReusableUpload(videoFile.path), isNull);
      },
    );

    test(
      'resumes the session on each retry and keeps it for a manual retry',
      () async {
        final repository = buildRepository();
        await repository.initialize();
        stubVideoTransfer(_recoverableResumableFailure(503));

        await expectLater(
          repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
          throwsA(isA<Exception>()),
        );

        expect(
          sessionsPassed.map((session) => session?.uploadId),
          equals([null, _session.uploadId, _session.uploadId]),
        );
        expect(
          repository.pendingUploads.single.resumableSession?.uploadId,
          equals(_session.uploadId),
        );
      },
    );

    /// Fails every video upload and records what each attempt was offered.
    List<(bool, int?)> recordAttempts() {
      final attempts = <(bool, int?)>[];
      when(() => blossom.isBlossomEnabled()).thenAnswer((_) async => false);
      when(
        () => blossom.uploadImageBytes(
          bytes: any(named: 'bytes'),
          nostrPubkey: any(named: 'nostrPubkey'),
          filename: any(named: 'filename'),
          allowResumable: any(named: 'allowResumable'),
        ),
      ).thenAnswer(
        (_) async => const BlossomUploadResult(
          success: true,
          url: _thumbnailUrl,
          fallbackUrl: _thumbnailUrl,
        ),
      );
      when(
        () => blossom.uploadVideoWithResume(
          videoFile: any(named: 'videoFile'),
          nostrPubkey: any(named: 'nostrPubkey'),
          taskId: any(named: 'taskId'),
          title: any(named: 'title'),
          description: any(named: 'description'),
          hashtags: any(named: 'hashtags'),
          proofManifestJson: any(named: 'proofManifestJson'),
          useBackgroundFirst: any(named: 'useBackgroundFirst'),
          directUploadThresholdBytes: any(
            named: 'directUploadThresholdBytes',
          ),
          resumableTimeout: any(named: 'resumableTimeout'),
          resumableSession: any(named: 'resumableSession'),
          onResumableSessionUpdated: any(named: 'onResumableSessionUpdated'),
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((invocation) async {
        attempts.add((
          invocation.namedArguments[#useBackgroundFirst] as bool,
          invocation.namedArguments[#directUploadThresholdBytes] as int?,
        ));
        return _recoverableResumableFailure(503);
      });
      return attempts;
    }

    test(
      'offers the OS transfer to every attempt, but sends retries in chunks '
      'wherever the server supports them',
      () async {
        final repository = buildRepository(useBackgroundUpload: true);
        await repository.initialize();

        final attempts = recordAttempts();

        await expectLater(
          repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
          throwsA(isA<Exception>()),
        );

        expect(attempts, equals([(true, null), (true, 0), (true, 0)]));

        final id = repository.pendingUploads.single.id;
        attempts.clear();
        await repository.retryUpload(id);

        expect(attempts, equals([(true, 0), (true, 0), (true, 0)]));
      },
    );

    test('cancelling during server lookup prevents the transfer', () async {
      final repository = buildRepository();
      await repository.initialize();
      final attempts = recordAttempts();
      final lookup = Completer<bool>();
      final thumbnail = Completer<BlossomUploadResult>();
      when(
        () => blossom.uploadImageBytes(
          bytes: any(named: 'bytes'),
          nostrPubkey: any(named: 'nostrPubkey'),
          filename: any(named: 'filename'),
          allowResumable: any(named: 'allowResumable'),
        ),
      ).thenAnswer((_) => thumbnail.future);
      when(() => blossom.isBlossomEnabled()).thenAnswer((_) => lookup.future);
      final nativeCancel = Completer<void>();
      when(
        () => blossom.cancelBackgroundUpload(any()),
      ).thenAnswer((_) => nativeCancel.future);

      var finished = false;
      final stopped = expectLater(
        repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
        throwsA(isA<Exception>()),
      ).then((_) => finished = true);
      await pumpEventQueue();
      verify(() => blossom.isBlossomEnabled()).called(1);
      final cancel = repository.cancelUpload(
        repository.pendingUploads.single.id,
      );
      lookup.complete(false);
      await pumpEventQueue();
      expect(finished, isFalse);
      thumbnail.complete(
        const BlossomUploadResult(success: true, url: _thumbnailUrl),
      );
      await stopped;
      nativeCancel.complete();
      await cancel;

      expect(attempts, isEmpty);
    });

    for (final nativeFailure in [false, true]) {
      test('cancelling during backoff stops the next video attempt '
          '(native failure: $nativeFailure)', () async {
        final repository = buildRepository(
          retryDelay: const Duration(minutes: 5),
        );
        await repository.initialize();
        final attempts = recordAttempts();
        when(() => blossom.cancelBackgroundUpload(any())).thenAnswer((_) async {
          if (nativeFailure) throw StateError('native transport unavailable');
        });

        final stopped = expectLater(
          repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
          throwsA(isA<Exception>()),
        );
        await pumpEventQueue();
        final id = repository.pendingUploads.single.id;
        expect(repository.isUploadWaitingForRetryBackoff(id), isTrue);

        final cancel = repository.cancelUpload(id);
        if (nativeFailure) {
          await expectLater(cancel, throwsStateError);
        } else {
          await cancel;
        }
        await stopped;

        expect(attempts, hasLength(1));
        expect(repository.getUpload(id)?.status, UploadStatus.failed);
        expect(
          repository.getUpload(id)?.errorMessage,
          'Upload cancelled by user',
        );
      }, timeout: const Timeout(Duration(seconds: 10)));
    }

    test('a retry waits for the stopped run and then uploads again', () async {
      final repository = buildRepository();
      await repository.initialize();
      final attempts = recordAttempts();
      final thumbnail = Completer<BlossomUploadResult>();
      when(
        () => blossom.uploadImageBytes(
          bytes: any(named: 'bytes'),
          nostrPubkey: any(named: 'nostrPubkey'),
          filename: any(named: 'filename'),
          allowResumable: any(named: 'allowResumable'),
        ),
      ).thenAnswer((_) => thumbnail.future);
      final lookup = Completer<bool>();
      when(() => blossom.isBlossomEnabled()).thenAnswer((_) => lookup.future);
      when(
        () => blossom.cancelBackgroundUpload(any()),
      ).thenAnswer((_) async {});

      final stopped = expectLater(
        repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
        throwsA(isA<Exception>()),
      );
      await pumpEventQueue();
      final id = repository.pendingUploads.single.id;
      await repository.cancelUpload(id);
      lookup.complete(false);
      final retried = repository.retryUpload(id);
      await pumpEventQueue();
      expect(attempts, isEmpty);

      thumbnail.complete(
        const BlossomUploadResult(success: true, url: _thumbnailUrl),
      );
      await stopped;
      await retried;

      expect(attempts, hasLength(3), reason: '1 try + 2 retries');
      expect(repository.getUpload(id)?.status, UploadStatus.failed);
    });

    for (final retryAgain in [false, true]) {
      test('a second stop drops the retry that is still waiting '
          '(retried again: $retryAgain)', () async {
        final repository = buildRepository();
        await repository.initialize();
        final attempts = recordAttempts();
        final thumbnail = Completer<BlossomUploadResult>();
        when(
          () => blossom.uploadImageBytes(
            bytes: any(named: 'bytes'),
            nostrPubkey: any(named: 'nostrPubkey'),
            filename: any(named: 'filename'),
            allowResumable: any(named: 'allowResumable'),
          ),
        ).thenAnswer((_) => thumbnail.future);
        final running = Completer<void>();
        final lookup = Completer<bool>();
        when(() => blossom.isBlossomEnabled()).thenAnswer((_) {
          if (!running.isCompleted) running.complete();
          return lookup.future;
        });
        when(
          () => blossom.cancelBackgroundUpload(any()),
        ).thenAnswer((_) async {});

        final stopped = expectLater(
          repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
          throwsA(isA<Exception>()),
        );
        await running.future;
        final id = repository.pendingUploads.single.id;
        await repository.cancelUpload(id);
        lookup.complete(false);
        final retries = [repository.retryUpload(id)];
        await repository.cancelUpload(id);
        if (retryAgain) retries.add(repository.retryUpload(id));

        thumbnail.complete(
          const BlossomUploadResult(success: true, url: _thumbnailUrl),
        );
        await stopped;
        await Future.wait(retries);

        // Only a retry asked for after the last stop may upload.
        expect(attempts, hasLength(retryAgain ? 3 : 0));
        final upload = repository.getUpload(id);
        expect(upload?.status, UploadStatus.failed);
        expect(upload?.retryCount, retryAgain ? 1 : 0);
        expect(
          upload?.errorMessage,
          retryAgain
              ? isNot('Upload cancelled by user')
              : 'Upload cancelled by user',
        );
      });
    }

    test(
      'a stop while a failure is being handled keeps the stop message',
      () async {
        final handlingFailure = Completer<void>();
        final connectivity = Completer<UploadConnectivity>();
        final repository = buildRepository(
          connectivity: () {
            if (!handlingFailure.isCompleted) handlingFailure.complete();
            return connectivity.future;
          },
        );
        await repository.initialize();
        final attempts = recordAttempts();
        when(
          () => blossom.cancelBackgroundUpload(any()),
        ).thenAnswer((_) async {});

        final failed = expectLater(
          repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
          throwsA(isA<Exception>()),
        );
        await handlingFailure.future;
        expect(attempts, hasLength(3), reason: '1 try + 2 retries');
        final id = repository.pendingUploads.single.id;
        expect(repository.isUploadInFlight(id), isTrue);
        await repository.cancelUpload(id);
        connectivity.complete(UploadConnectivity.wifi);
        await failed;

        final upload = repository.getUpload(id);
        expect(upload?.status, UploadStatus.failed);
        expect(upload?.errorMessage, 'Upload cancelled by user');
      },
    );

    test('an interrupted upload that was stopped can be retried', () async {
      final repository = buildRepository();
      await repository.initialize();
      final attempts = recordAttempts();
      when(
        () => blossom.cancelBackgroundUpload(any()),
      ).thenAnswer((_) async {});
      // The row an earlier app run left behind. Nothing is running for it.
      final interrupted = PendingUpload.create(
        localVideoPath: videoFile.path,
        nostrPubkey: _pubkey,
      ).copyWith(status: UploadStatus.uploading);
      await Hive.box<PendingUpload>(
        'pending_uploads',
      ).put(interrupted.id, interrupted);

      await repository.cancelUpload(interrupted.id);
      await repository.retryUpload(interrupted.id);

      expect(attempts, hasLength(3), reason: '1 try + 2 retries');
      expect(repository.getUpload(interrupted.id)?.status, UploadStatus.failed);
    });

    test(
      'a stop while the upload is being saved prevents the transfer',
      () async {
        final repository = buildRepository();
        await repository.initialize();
        final attempts = recordAttempts();
        when(
          () => blossom.cancelBackgroundUpload(any()),
        ).thenAnswer((_) async {});
        final saved = Hive.box<PendingUpload>('pending_uploads').watch().first;

        final stopped = expectLater(
          repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
          throwsA(
            isA<Exception>().having(
              (error) => error.toString(),
              'message',
              contains('Upload cancelled by user'),
            ),
          ),
        );
        final id = (await saved).key as String;
        expect(repository.isUploadInFlight(id), isFalse);
        await repository.cancelUpload(id);
        await stopped;

        expect(attempts, isEmpty);
      },
    );

    test('a stop while a run fails without its video does not block a later '
        'retry', () async {
      final connectivity = Completer<UploadConnectivity>();
      final repository = buildRepository(
        connectivity: () => connectivity.future,
      );
      await repository.initialize();
      final attempts = recordAttempts();
      when(
        () => blossom.cancelBackgroundUpload(any()),
      ).thenAnswer((_) async {});
      videoFile.deleteSync();

      final failed = expectLater(
        repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
        throwsA(isA<Exception>()),
      );
      await pumpEventQueue();
      final id = repository.pendingUploads.single.id;
      expect(repository.isUploadInFlight(id), isTrue);
      await repository.cancelUpload(id);
      connectivity.complete(UploadConnectivity.wifi);
      await failed;

      videoFile.writeAsBytesSync([0, 1, 2, 3]);
      await repository.retryUpload(id);

      expect(attempts, hasLength(3), reason: '1 try + 2 retries');
    });

    test('offers the OS transfer to no attempt when it is off', () async {
      final repository = buildRepository();
      await repository.initialize();
      final attempts = recordAttempts();

      await expectLater(
        repository.startUpload(videoFile: videoFile, nostrPubkey: _pubkey),
        throwsA(isA<Exception>()),
      );

      expect(attempts, equals([(false, null), (false, 0), (false, 0)]));
    });
  });
}
