// ABOUTME: Tests the wiring of the Storage screen's service: which uploads its
// ABOUTME: cleanups spare, with a real upload manager and real storage.

import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/constants/hive_box_names.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/storage_providers.dart';
import 'package:openvine/providers/upload_media_providers.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/storage_management_service.dart';
import 'package:openvine/services/upload_initialization_helper.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_helpers.dart';
import '../helpers/test_pubkeys.dart';
import '../mocks/mock_path_provider_platform.dart';

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockClipLibrary extends Mock implements ClipLibraryService {}

void main() {
  setUpAll(initializeServiceTestEnvironment);

  group('storageManagementServiceProvider', () {
    const signedIn = syntheticTestPubkey;
    const otherAccount = syntheticOtherTestPubkey;

    late Directory root;
    late Directory temp;
    late Directory docs;
    late AppDatabase db;
    late SharedPreferences prefs;
    late PathProviderPlatform originalPathProvider;

    setUp(() async {
      await TestHelpers.cleanupHiveBox(HiveBoxNames.pendingUploads);
      root = Directory.systemTemp.createTempSync('storage_providers_');
      temp = Directory('${root.path}/temp')..createSync();
      docs = Directory('${root.path}/documents')..createSync();
      originalPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setTemporaryPath(temp.path)
        ..setApplicationDocumentsPath(docs.path)
        ..setApplicationSupportPath('${root.path}/support')
        ..setApplicationCachePath('${root.path}/caches');
      await TestHelpers.initHiveHome();
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      db = AppDatabase.test(NativeDatabase.memory());
    });

    tearDown(() async {
      PathProviderPlatform.instance = originalPathProvider;
      await db.close();
      try {
        await TestHelpers.cleanupHiveBox(HiveBoxNames.pendingUploads);
      } finally {
        if (root.existsSync()) root.deleteSync(recursive: true);
      }
    });

    /// A finished render old enough for every cleanup to judge.
    File oldRender(String path) => File(path)
      ..writeAsBytesSync(List<int>.filled(100, 0))
      ..setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 2)));

    Future<void> storeUpload(File video, {required String owner}) async {
      final box = await UploadInitializationHelper.initializeUploadsBox();
      final upload = PendingUpload.create(
        localVideoPath: video.path,
        nostrPubkey: owner,
      ).copyWith(status: UploadStatus.uploading);
      await box.put(upload.id, upload);
    }

    /// The upload manager the app builds for [signedIn]. An account switch
    /// builds a new one that nothing initializes until the next publish.
    UploadManager buildUploadManager() {
      final manager = UploadManager(
        backgroundActivityManager: BackgroundActivityManager(),
        blossomService: _MockBlossomUploadService(),
        currentNostrPubkey: signedIn,
        scopeUploadsToCurrentUser: true,
      );
      addTearDown(manager.dispose);
      return manager;
    }

    StorageManagementService readService(UploadManager uploadManager) {
      final container = ProviderContainer(
        overrides: [
          uploadManagerProvider.overrideWithValue(uploadManager),
          databaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          clipLibraryServiceProvider.overrideWithValue(_MockClipLibrary()),
        ],
      );
      addTearDown(container.dispose);
      return container.read(storageManagementServiceProvider);
    }

    // The Storage screen measures the caches and the documents at once, which
    // makes both open the uploads after an account switch.
    test('counts no unfinished upload as space to free when both '
        'measurements open the uploads at once', () async {
      final render = oldRender('${temp.path}/merged_1.mp4');
      final video = oldRender('${docs.path}/stop_motion_1.mp4');
      await storeUpload(render, owner: otherAccount);
      await storeUpload(video, owner: otherAccount);
      final service = readService(buildUploadManager());

      final (cache, documents) = await (
        service.cacheUsage(),
        service.documentsUsage(),
      ).wait;

      expect(cache.tempRenders.usedBytes, 0);
      expect(documents.orphanedFileCount, 0);
      expect(documents.contentBytes, 100);
    });

    for (final owner in [signedIn, otherAccount]) {
      final whose = owner == signedIn ? 'the signed-in' : 'another';
      for (final initialized in [true, false]) {
        final when = initialized ? 'at startup' : 'after an account switch';

        test("removeOrphanedFiles keeps the video of $whose account's "
            'unfinished upload $when', () async {
          final manager = buildUploadManager();
          if (initialized) await manager.initialize();
          final video = oldRender('${docs.path}/stop_motion_1.mp4');
          final leftover = oldRender('${docs.path}/stop_motion_2.mp4');
          await storeUpload(video, owner: owner);

          await readService(manager).removeOrphanedFiles();

          expect(video.existsSync(), isTrue);
          expect(leftover.existsSync(), isFalse);
        });

        test("clearCaches keeps the video of $whose account's "
            'unfinished upload $when', () async {
          final manager = buildUploadManager();
          if (initialized) await manager.initialize();
          final video = oldRender('${temp.path}/merged_1.mp4');
          final leftover = oldRender('${temp.path}/merged_2.mp4');
          await storeUpload(video, owner: owner);

          await readService(manager).clearCaches();

          expect(video.existsSync(), isTrue);
          expect(leftover.existsSync(), isFalse);
        });
      }
    }
  });
}
