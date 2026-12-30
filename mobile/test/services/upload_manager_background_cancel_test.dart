// ABOUTME: Regression test for the cancel race on OS background uploads.
// ABOUTME: A user-initiated stop must not be reported as a failure.

import 'dart:async';
import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:upload_repository/upload_repository.dart'
    show PendingUploadAdapter, UploadStatusAdapter;

import '../helpers/test_helpers.dart';

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockUploadCrashReporter extends Mock implements UploadCrashReporter {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockBlossomUploadService mockBlossomService;
  late _MockUploadCrashReporter mockCrashReporter;
  late UploadManager uploadManager;
  late Directory testDir;

  setUpAll(() {
    registerFallbackValue(File(''));
    registerFallbackValue(StackTrace.empty);
  });

  setUp(() async {
    testDir = await Directory.systemTemp.createTemp(
      'upload_manager_bg_cancel_test_',
    );
    TestHelpers.setHiveHomeForTesting(testDir.path);
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(UploadStatusAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(PendingUploadAdapter());
    }

    mockBlossomService = _MockBlossomUploadService();
    mockCrashReporter = _MockUploadCrashReporter();
    when(() => mockBlossomService.isBlossomEnabled()).thenAnswer((_) async {
      return false;
    });
    when(
      () => mockCrashReporter.recordError(
        any(),
        any(),
        reason: any(named: 'reason'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockCrashReporter.setCustomKey(any(), any()),
    ).thenAnswer((_) async {});

    uploadManager = UploadManager(
      backgroundActivityManager: BackgroundActivityManager(),
      blossomService: mockBlossomService,
      crashReporter: mockCrashReporter,
      useBackgroundUpload: true,
    );
    await uploadManager.initialize();
  });

  tearDown(() async {
    uploadManager.dispose();
    try {
      await Hive.close();
    } on PathNotFoundException catch (_) {
      // Hive may already have removed the lock file during async shutdown.
    }
    try {
      await testDir.delete(recursive: true);
    } on PathNotFoundException catch (_) {
      // Lock file may already be deleted by Hive.close().
    }
  });

  // Stubs an OS background transfer that never finishes on its own; cancelling
  // it resolves the future with a `cancelled` failure — the race trigger.
  ({Completer<BlossomUploadResult> transfer, Future<void> started})
  stubCancellableTransfer() {
    final transfer = Completer<BlossomUploadResult>();
    final started = Completer<void>();
    when(
      () => mockBlossomService.uploadVideoWithResume(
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
    ).thenAnswer((_) {
      started.complete();
      return transfer.future;
    });
    when(() => mockBlossomService.cancelBackgroundUpload(any())).thenAnswer((
      _,
    ) async {
      if (!transfer.isCompleted) {
        transfer.complete(
          const BlossomUploadResult(
            success: false,
            errorMessage: 'Upload cancelled',
            failureReason: BlossomUploadFailureReason.cancelled,
          ),
        );
      }
    });
    return (transfer: transfer, started: started.future);
  }

  Future<File> newVideoFile() async {
    final videoFile = File(
      '${testDir.path}/${DateTime.now().microsecondsSinceEpoch}.mp4',
    );
    await videoFile.writeAsString('fake video content');
    return videoFile;
  }

  /// Starts an upload for account `pk` whose transfer runs until cancelled.
  ///
  /// Waits for the transfer, not for [UploadStatus.uploading]: that status is
  /// visible before the transfer starts, and stopping the upload in between
  /// ends `run` early. Listen to `run` before stopping the upload, or its error
  /// can arrive unhandled.
  Future<
    ({
      PendingUpload upload,
      Future<PendingUpload> run,
      Completer<BlossomUploadResult> transfer,
    })
  >
  startRunningUpload() async {
    final (:transfer, :started) = stubCancellableTransfer();
    final run = uploadManager.startUpload(
      videoFile: await newVideoFile(),
      nostrPubkey: 'pk',
      title: 'T',
    );
    await started;
    return (
      upload: uploadManager.pendingUploads.single,
      run: run,
      transfer: transfer,
    );
  }

  group('UploadManager background cancel race', () {
    test('cancelling an in-flight background upload marks it failed without a '
        'crash report', () async {
      final (:upload, :run, transfer: _) = await startRunningUpload();
      expect(upload.status, equals(UploadStatus.uploading));

      // startUpload surfaces the cancellation to its caller rather than
      // swallowing it; the persisted row is still the authoritative record.
      final runFails = expectLater(
        run,
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'toString',
            contains('Upload cancelled by user'),
          ),
        ),
      );
      await uploadManager.cancelUpload(upload.id);
      await runFails;

      final result = uploadManager.getUpload(upload.id);
      expect(result?.status, equals(UploadStatus.failed));
      expect(result?.errorMessage, equals('Upload cancelled by user'));
      // A deliberate cancel must not be reported to Crashlytics as a failure.
      verifyNever(
        () => mockCrashReporter.recordError(
          any(),
          any(),
          reason: any(named: 'reason'),
        ),
      );
    });

    test('stopping the uploads of an account cancels the running one, keeps it '
        'stored and sends no crash report', () async {
      final (:upload, :run, transfer: _) = await startRunningUpload();
      final runFails = expectLater(run, throwsA(isA<StateError>()));

      final stopped = await uploadManager.stopAllForOwner('pk');

      expect(stopped.single.localVideoPath, upload.localVideoPath);
      verify(
        () => mockBlossomService.cancelBackgroundUpload(upload.id),
      ).called(1);
      await runFails;
      expect(uploadManager.getUpload(upload.id), isNotNull);
      verifyNever(
        () => mockCrashReporter.recordError(
          any(),
          any(),
          reason: any(named: 'reason'),
        ),
      );
    });

    test('stopping the uploads of an account still returns one that cannot be '
        'cancelled', () async {
      final (:upload, :run, :transfer) = await startRunningUpload();
      final runFails = expectLater(run, throwsA(isA<StateError>()));
      when(
        () => mockBlossomService.cancelBackgroundUpload(any()),
      ).thenThrow(StateError('not cancelled'));

      final stopped = await uploadManager.stopAllForOwner('pk');

      expect(stopped.single.localVideoPath, upload.localVideoPath);
      // Nothing cancelled the transfer, so end it here with the upload.
      transfer.complete(const BlossomUploadResult(success: false));
      await runFails;
    });

    test('a failed upload stays deleted when failure reporting finishes '
        'after account cleanup', () async {
      final (:upload, :run, :transfer) = await startRunningUpload();
      final runFails = expectLater(run, throwsStateError);
      final reporting = Completer<void>();
      final resume = Completer<void>();
      // Hold the first reporting write after the transfer fails.
      when(() => mockCrashReporter.setCustomKey(any(), any())).thenAnswer((_) {
        if (!reporting.isCompleted) reporting.complete();
        return resume.future;
      });

      transfer.complete(
        const BlossomUploadResult(
          success: false,
          errorMessage: 'Upload refused',
          failureReason: BlossomUploadFailureReason.auth,
        ),
      );
      await reporting.future;
      final box = Hive.box<PendingUpload>('pending_uploads');
      final removed = await uploadManager.deleteAllForOwner(upload.nostrPubkey);
      expect(removed, 1);
      expect(box.containsKey(upload.id), isFalse);

      resume.complete();
      await runFails;
      expect(box.containsKey(upload.id), isFalse);
    });

    test('a late background cancellation cannot recreate a deleted upload', () async {
      final box = Hive.box<PendingUpload>('pending_uploads');
      final upload = PendingUpload.create(
        localVideoPath: (await newVideoFile()).path,
        nostrPubkey:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      ).copyWith(status: UploadStatus.uploading);
      await box.put(upload.id, upload);

      // The user's cancel waits on the OS. Account cleanup issues its own
      // cancellation and finishes before the first call returns.
      final pendingCancel = Completer<void>();
      final cancelStarted = Completer<void>();
      when(() => mockBlossomService.cancelBackgroundUpload(upload.id))
          .thenAnswer((_) {
            cancelStarted.complete();
            return pendingCancel.future;
          });
      final cancel = uploadManager.cancelUpload(upload.id);
      await cancelStarted.future;
      when(() => mockBlossomService.cancelBackgroundUpload(upload.id))
          .thenAnswer((_) async {});

      final removed = await uploadManager.deleteAllForOwner(upload.nostrPubkey);
      expect(removed, 1);
      expect(box.containsKey(upload.id), isFalse);

      pendingCancel.complete();
      await cancel;
      expect(box.containsKey(upload.id), isFalse);
    });

    test('deleting the uploads of an account cancels the running '
        'one', () async {
      final (:upload, :run, transfer: _) = await startRunningUpload();
      final runFails = expectLater(run, throwsA(isA<StateError>()));

      await uploadManager.deleteAllForOwner('pk');

      verify(
        () => mockBlossomService.cancelBackgroundUpload(upload.id),
      ).called(1);
      await runFails;
      expect(uploadManager.getUpload(upload.id), isNull);
    });
  });
}
