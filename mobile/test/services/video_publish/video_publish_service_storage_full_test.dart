// ABOUTME: Pins that a retried post fails instead of waiting for good when the
// ABOUTME: phone is too full to save how its upload ended (#12669).

import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show AspectRatio;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/services/video_publish/video_publish_service.dart';
import 'package:openvine/services/video_thumbnail_service.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upload_repository/upload_repository.dart'
    show PendingUploadAdapter;

import '../../helpers/test_helpers.dart';
import '../../mocks/mock_path_provider_platform.dart';

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockAuthService extends Mock implements AuthService {}

class _MockVideoEventPublisher extends Mock implements VideoEventPublisher {}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

const _pubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

const _session = BlossomResumableUploadSession(
  uploadId: 'session-1',
  uploadUrl: 'https://media.divine.video/upload/session-1',
  chunkSize: 4,
  nextOffset: 4,
);

/// Fails every write of an upload record while [isFull] says so, as a full
/// phone does.
///
/// The error is thrown inside Hive's own write, so Hive puts the previous
/// record back, which is what leaves an upload at `uploading`.
class _StorageLimitedUploadAdapter extends PendingUploadAdapter {
  _StorageLimitedUploadAdapter({required this.isFull});

  final bool Function() isFull;

  @override
  void write(BinaryWriter writer, PendingUpload obj) {
    if (isFull()) {
      throw const FileSystemException(
        'writeFrom failed',
        // The digits in an iOS container id can read as an HTTP status.
        '/Application/9D1B7A52-1C3E-4040-8B2D-0A1B2C3D4E5F/uploads.hive',
        OSError('No space left on device', 28),
      );
    }
    super.write(writer, obj);
  }
}

Future<ThumbnailResult?> _noThumbnail({
  required String videoPath,
  required Duration targetTimestamp,
  required int quality,
}) async => null;

void main() {
  setUpAll(() async {
    await initializeServiceTestEnvironment();
    registerFallbackValue(File(''));
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(_draftOf(File('')));
  });

  group(VideoPublishService, () {
    group('Try Again on a full phone', () {
      late _MockBlossomUploadService blossom;
      late _MockDraftStorageService drafts;
      late UploadManager uploadManager;
      late VideoPublishService service;
      late File videoFile;
      late bool isStorageFull;

      setUp(() async {
        await TestHelpers.cleanupHiveBox('pending_uploads');
        SharedPreferences.setMockInitialValues({});

        final tempDir = await Directory.systemTemp.createTemp('storage_full_');
        final originalPathProvider = PathProviderPlatform.instance;
        addTearDown(() async {
          Hive.registerAdapter<PendingUpload>(
            PendingUploadAdapter(),
            override: true,
          );
          try {
            await TestHelpers.cleanupHiveBox('pending_uploads');
          } finally {
            TestHelpers.resetHiveHomeForTesting();
            PathProviderPlatform.instance = originalPathProvider;
            await tempDir.delete(recursive: true);
          }
        });
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setTemporaryPath(tempDir.path)
          ..setApplicationDocumentsPath('${tempDir.path}/documents')
          ..setApplicationSupportPath('${tempDir.path}/support');
        await TestHelpers.initHiveHome();
        videoFile = File('${tempDir.path}/video.mp4')
          ..writeAsBytesSync(List<int>.generate(32, (index) => index));

        blossom = _MockBlossomUploadService();
        when(blossom.isBlossomEnabled).thenAnswer((_) async => false);
        when(
          blossom.getBlossomServer,
        ).thenAnswer((_) async => 'https://media.divine.video');

        uploadManager = UploadManager(
          backgroundActivityManager: BackgroundActivityManager(),
          blossomService: blossom,
          retryConfig: const UploadRetryConfig(
            maxRetries: 0,
            initialDelay: Duration.zero,
            maxDelay: Duration.zero,
          ),
          thumbnailExtractor: _noThumbnail,
        );
        // Runs before the cleanup above, which deletes the manager's box.
        addTearDown(uploadManager.dispose);
        await uploadManager.initialize();
        isStorageFull = false;
        Hive.registerAdapter<PendingUpload>(
          _StorageLimitedUploadAdapter(isFull: () => isStorageFull),
          override: true,
        );

        final auth = _MockAuthService();
        when(() => auth.isAuthenticated).thenReturn(true);
        when(() => auth.currentPublicKeyHex).thenReturn(_pubkey);
        drafts = _MockDraftStorageService();
        when(
          () => drafts.isDraftOwnedByAnotherAccount(any()),
        ).thenAnswer((_) async => false);
        when(() => drafts.saveDraft(any())).thenAnswer((_) async {});
        service = VideoPublishService(
          isDmRestricted: () => false,
          uploadManager: uploadManager,
          authService: auth,
          videoEventPublisher: _MockVideoEventPublisher(),
          blossomService: blossom,
          draftService: drafts,
          onProgressChanged: ({
            required String draftId,
            required double progress,
          }) {},
        );

        _mockConnectivity();
      });

      void stubTransfer(Future<BlossomUploadResult> Function() transfer) {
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
        ).thenAnswer((_) => transfer());
      }

      Future<PendingUpload> saveUpload(
        UploadStatus status, {
        BlossomResumableUploadSession? session,
      }) async {
        final upload =
            PendingUpload.create(
              localVideoPath: videoFile.path,
              nostrPubkey: _pubkey,
            ).copyWith(
              status: status,
              errorMessage: 'Server is temporarily unavailable.',
              resumableSession: session,
            );
        await Hive.box<PendingUpload>('pending_uploads').put(upload.id, upload);
        return upload;
      }

      /// Gives up on a post that waits for good, so the test fails rather than
      /// hangs.
      Future<PublishResult> tryAgain() => service
          .publishVideo(draft: _draftOf(videoFile))
          .timeout(const Duration(seconds: 5));

      final failsForStorage = isA<PublishError>().having(
        (error) => error.kind,
        'kind',
        PublishErrorKind.lowStorage,
      );

      test('fails when the first upload could not save that it '
          'failed', () async {
        final upload = await saveUpload(UploadStatus.uploading);
        isStorageFull = true;

        expect(await tryAgain(), failsForStorage);
        expect(
          uploadManager.getUpload(upload.id)?.status,
          UploadStatus.uploading,
          reason: 'the saved status is the one that never changes',
        );
      });

      test('fails when the storage runs out during the second '
          'upload', () async {
        final upload = await saveUpload(
          UploadStatus.failed,
          session: _session,
        );
        stubTransfer(() async {
          isStorageFull = true;
          return const BlossomUploadResult(
            success: false,
            errorMessage: 'Service unavailable',
            statusCode: 503,
          );
        });

        expect(await tryAgain(), failsForStorage);
        expect(
          uploadManager.getUpload(upload.id)?.status,
          UploadStatus.uploading,
          reason: 'the saved status is the one that never changes',
        );
      });

      test('names the storage, not the older failure, when the second upload '
          'cannot even start', () async {
        await saveUpload(UploadStatus.failed, session: _session);
        isStorageFull = true;

        expect(await tryAgain(), failsForStorage);
      });
    });
  });
}

DivineVideoDraft _draftOf(File videoFile) => DivineVideoDraft.create(
  id: 'draft-1',
  clips: [
    DivineVideoClip(
      id: 'clip-1',
      video: EditorVideo.file(videoFile.path),
      duration: const Duration(seconds: 6),
      recordedAt: DateTime(2026),
      targetAspectRatio: AspectRatio.square,
      originalAspectRatio: 9 / 16,
    ),
  ],
  title: 'Test video',
  description: '',
  hashtags: const {},
  selectedApproach: 'test',
);

void _mockConnectivity() {
  const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(
          channel,
          (call) async => call.method == 'check' ? ['wifi'] : null,
        );
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}
