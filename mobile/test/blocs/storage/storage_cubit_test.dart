import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/blocs/storage/storage_cubit.dart';
import 'package:openvine/constants/storage_cache_constants.dart';
import 'package:openvine/models/clip_trash_usage.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/storage_footprint.dart';
import 'package:openvine/services/device_storage_service.dart';
import 'package:openvine/services/storage_management_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as editor;

class _MockService extends Mock implements StorageManagementService {}

DivineVideoClip _clip(String id) => DivineVideoClip(
  id: id,
  video: editor.EditorVideo.file(File('/tmp/$id.mp4')),
  duration: const Duration(seconds: 3),
  recordedAt: DateTime(2024),
  targetAspectRatio: model.AspectRatio.square,
  originalAspectRatio: 1,
);

void main() {
  setUpAll(() => registerFallbackValue(<DivineVideoClip>[]));

  group(StorageCubit, () {
    late _MockService service;

    setUp(() => service = _MockService());

    StorageCubit build() => StorageCubit(service: service);

    // A non-default budget, mirrored by the stubbed `videoCacheLimitBytes`:
    // `cacheUsage()` builds the video category's limit from that same prefs
    // read, so the two can never disagree in production.
    const configuredVideoLimit = 1536 * 1024 * 1024;

    const cacheUsage = CacheUsage(
      video: CacheUsageCategory(
        usedBytes: 1024,
        limitBytes: configuredVideoLimit,
      ),
      player: CacheUsageCategory(
        usedBytes: 128,
        limitBytes: kDefaultCacheMaxSizeBytes,
      ),
      images: CacheUsageCategory(usedBytes: 512, limitBytes: 4 * 1024),
      transitionSeams: CacheUsageCategory(usedBytes: 256, limitBytes: 8 * 1024),
      tempRenders: CacheUsageCategory(usedBytes: 256),
    );

    group('loadCacheSize', () {
      // A non-default saved budget so the failure test proves the limit
      // survives a size-measurement failure rather than resetting to default.
      const savedLimit = 3 * 1024 * 1024 * 1024;

      blocTest<StorageCubit, StorageState>(
        'emits loading then ready with the size',
        setUp: () {
          when(service.videoCacheLimitBytes).thenReturn(configuredVideoLimit);
          when(service.isVideoCacheLimitAutomatic).thenReturn(false);
          when(service.cacheUsage).thenAnswer((_) async => cacheUsage);
        },
        build: build,
        act: (cubit) => cubit.loadCacheSize(),
        expect: () => const [
          StorageState(
            cacheStatus: StorageCacheStatus.loading,
            videoCacheLimitBytes: configuredVideoLimit,
            videoCacheLimitAutomatic: false,
          ),
          StorageState(
            cacheStatus: StorageCacheStatus.ready,
            cacheSizeBytes: 2176,
            cacheUsage: cacheUsage,
            videoCacheLimitBytes: configuredVideoLimit,
            videoCacheLimitAutomatic: false,
          ),
        ],
      );

      blocTest<StorageCubit, StorageState>(
        'reports automatic sizing and the budget it applied',
        setUp: () {
          when(service.videoCacheLimitBytes).thenReturn(64 * 1024 * 1024);
          when(service.isVideoCacheLimitAutomatic).thenReturn(true);
          when(service.cacheUsage).thenAnswer((_) async => cacheUsage);
        },
        build: build,
        act: (cubit) => cubit.loadCacheSize(),
        expect: () => const [
          StorageState(
            cacheStatus: StorageCacheStatus.loading,
            videoCacheLimitBytes: 64 * 1024 * 1024,
          ),
          StorageState(
            cacheStatus: StorageCacheStatus.ready,
            cacheSizeBytes: 2176,
            cacheUsage: cacheUsage,
            videoCacheLimitBytes: 64 * 1024 * 1024,
          ),
        ],
      );

      blocTest<StorageCubit, StorageState>(
        'keeps the saved limit and emits failure when sizing throws',
        setUp: () {
          when(service.videoCacheLimitBytes).thenReturn(savedLimit);
          when(service.isVideoCacheLimitAutomatic).thenReturn(false);
          when(service.cacheUsage).thenThrow(Exception('boom'));
        },
        build: build,
        act: (cubit) => cubit.loadCacheSize(),
        expect: () => const [
          StorageState(
            cacheStatus: StorageCacheStatus.loading,
            videoCacheLimitBytes: savedLimit,
            videoCacheLimitAutomatic: false,
          ),
          StorageState(
            cacheStatus: StorageCacheStatus.failure,
            videoCacheLimitBytes: savedLimit,
            videoCacheLimitAutomatic: false,
          ),
        ],
        errors: () => [isA<Exception>()],
      );
    });

    group('loadDocumentsUsage', () {
      const usage = DocumentsUsage(
        contentBytes: 8192,
        orphanedFileCount: 3,
        orphanedBytes: 1024,
      );

      blocTest<StorageCubit, StorageState>(
        'emits loading then ready with the usage',
        setUp: () =>
            when(service.documentsUsage).thenAnswer((_) async => usage),
        build: build,
        act: (cubit) => cubit.loadDocumentsUsage(),
        expect: () => const [
          StorageState(contentStatus: StorageContentStatus.loading),
          StorageState(
            contentStatus: StorageContentStatus.ready,
            documentsUsage: usage,
          ),
        ],
      );

      blocTest<StorageCubit, StorageState>(
        'emits failure when the measurement throws and leaves the cache '
        'section alone',
        setUp: () =>
            when(service.documentsUsage).thenThrow(Exception('db closed')),
        build: build,
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          cacheSizeBytes: 4096,
        ),
        act: (cubit) => cubit.loadDocumentsUsage(),
        expect: () => const [
          StorageState(
            cacheStatus: StorageCacheStatus.ready,
            cacheSizeBytes: 4096,
            contentStatus: StorageContentStatus.loading,
          ),
          StorageState(
            cacheStatus: StorageCacheStatus.ready,
            cacheSizeBytes: 4096,
            contentStatus: StorageContentStatus.failure,
          ),
        ],
        errors: () => [isA<Exception>()],
      );
    });

    group('freeUpSpace', () {
      const leftovers = DocumentsUsage(
        contentBytes: 8192,
        orphanedFileCount: 3,
        orphanedBytes: 1024,
      );
      const noLeftovers = DocumentsUsage(
        contentBytes: 8192,
        orphanedFileCount: 0,
        orphanedBytes: 0,
      );

      void stubRemeasure() {
        when(service.cacheUsage).thenAnswer((_) async => CacheUsage.empty);
        when(service.documentsUsage).thenAnswer((_) async => noLeftovers);
        when(service.videoCacheLimitBytes).thenReturn(kCacheLimitDefaultBytes);
        when(service.isVideoCacheLimitAutomatic).thenReturn(true);
      }

      blocTest<StorageCubit, StorageState>(
        'clears the caches and the leftover files, then reports what it freed',
        setUp: () {
          when(service.clearCaches).thenAnswer((_) async {});
          when(service.removeOrphanedFiles).thenAnswer((_) async => 1024);
          stubRemeasure();
        },
        build: build,
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          cacheSizeBytes: 4096,
          contentStatus: StorageContentStatus.ready,
          documentsUsage: leftovers,
        ),
        act: (cubit) => cubit.freeUpSpace(),
        // The caches and the documents are re-measured in parallel, so only
        // the first and the last state have a fixed order.
        expect: () => [
          const StorageState(
            cacheStatus: StorageCacheStatus.ready,
            cacheSizeBytes: 4096,
            contentStatus: StorageContentStatus.ready,
            documentsUsage: leftovers,
            freeUpStatus: StorageFreeUpStatus.freeing,
          ),
          isA<StorageState>(),
          isA<StorageState>(),
          const StorageState(
            cacheStatus: StorageCacheStatus.ready,
            contentStatus: StorageContentStatus.ready,
            documentsUsage: noLeftovers,
            freeUpStatus: StorageFreeUpStatus.freed,
            freedBytes: 4096 + 1024,
          ),
        ],
        verify: (_) {
          verify(service.clearCaches).called(1);
          verify(service.removeOrphanedFiles).called(1);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'skips the leftover sweep when there are no leftover files',
        setUp: () {
          when(service.clearCaches).thenAnswer((_) async {});
          stubRemeasure();
        },
        build: build,
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          cacheSizeBytes: 4096,
          contentStatus: StorageContentStatus.ready,
          documentsUsage: noLeftovers,
        ),
        act: (cubit) => cubit.freeUpSpace(),
        verify: (cubit) {
          verifyNever(service.removeOrphanedFiles);
          expect(cubit.state.freeUpStatus, StorageFreeUpStatus.freed);
          expect(cubit.state.freedBytes, 4096);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'refreshes the automatic cache budget when clearing frees space',
        setUp: () {
          when(service.clearCaches).thenAnswer((_) async {});
          stubRemeasure();
        },
        build: build,
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          cacheSizeBytes: 4096,
          videoCacheLimitBytes: 64 * 1024 * 1024,
        ),
        act: (cubit) => cubit.freeUpSpace(),
        verify: (cubit) => expect(
          cubit.state.videoCacheLimitBytes,
          kCacheLimitDefaultBytes,
        ),
      );

      blocTest<StorageCubit, StorageState>(
        'reports failure and what a partial clear freed when clearing throws',
        setUp: () {
          when(service.clearCaches).thenThrow(Exception('boom'));
          stubRemeasure();
          // The throw skipped the leftover files, so they are still there.
          when(service.documentsUsage).thenAnswer((_) async => leftovers);
        },
        build: build,
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          cacheSizeBytes: 4096,
          contentStatus: StorageContentStatus.ready,
          documentsUsage: leftovers,
        ),
        act: (cubit) => cubit.freeUpSpace(),
        errors: () => [isA<Exception>()],
        verify: (cubit) {
          expect(cubit.state.freeUpStatus, StorageFreeUpStatus.failure);
          expect(cubit.state.freedBytes, 4096);
          expect(cubit.state.cacheSizeBytes, 0);
          verify(service.cacheUsage).called(1);
          verifyNever(service.removeOrphanedFiles);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'ignores a second request while one is running',
        build: build,
        seed: () => const StorageState(
          cacheSizeBytes: 4096,
          freeUpStatus: StorageFreeUpStatus.freeing,
        ),
        act: (cubit) => cubit.freeUpSpace(),
        expect: () => const <StorageState>[],
        verify: (_) => verifyNever(service.clearCaches),
      );

      blocTest<StorageCubit, StorageState>(
        'leaves recordings no row uses for their own removal',
        setUp: () {
          when(service.clearCaches).thenAnswer((_) async {});
          when(service.removeOrphanedFiles).thenAnswer((_) async => 1024);
          stubRemeasure();
          when(service.documentsUsage).thenAnswer(
            (_) async => const DocumentsUsage(
              contentBytes: 8192,
              orphanedFileCount: 0,
              orphanedBytes: 0,
              unclaimedRecordingCount: 2,
              unclaimedRecordingBytes: 300,
            ),
          );
        },
        build: build,
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          cacheSizeBytes: 4096,
          contentStatus: StorageContentStatus.ready,
          documentsUsage: DocumentsUsage(
            contentBytes: 8192,
            orphanedFileCount: 3,
            orphanedBytes: 1024,
            unclaimedRecordingCount: 2,
            unclaimedRecordingBytes: 300,
          ),
        ),
        act: (cubit) => cubit.freeUpSpace(),
        verify: (cubit) {
          verifyNever(service.removeUnclaimedRecordings);
          expect(cubit.state.freedBytes, 4096 + 1024);
          expect(cubit.state.reclaimableBytes, 0);
          expect(cubit.state.keptBytes, 8192 + 300);
        },
      );

      test('completing after close does not emit', () async {
        final clear = Completer<void>();
        when(service.clearCaches).thenAnswer((_) => clear.future);
        stubRemeasure();
        final cubit = build();

        final freeing = cubit.freeUpSpace();
        await cubit.close();
        clear.complete();

        await expectLater(freeing, completes);
      });

      test('failing after close does not emit', () async {
        final clear = Completer<void>();
        when(service.clearCaches).thenAnswer((_) => clear.future);
        stubRemeasure();
        final cubit = build();

        final freeing = cubit.freeUpSpace();
        await cubit.close();
        clear.completeError(Exception('boom'));

        await expectLater(freeing, completes);
      });
    });

    group('device storage', () {
      const phone = DeviceStorageSpace(
        totalBytes: 128 * 1024 * 1024 * 1024,
        freeBytes: 40 * 1024 * 1024 * 1024,
      );

      setUp(() {
        when(service.videoCacheLimitBytes).thenReturn(configuredVideoLimit);
        when(service.isVideoCacheLimitAutomatic).thenReturn(false);
        when(service.cacheUsage).thenAnswer((_) async => cacheUsage);
      });

      blocTest<StorageCubit, StorageState>(
        'reads the phone with the caches and emits both at once',
        build: () => StorageCubit(
          service: service,
          readDeviceStorage: () async => phone,
        ),
        act: (cubit) => cubit.loadCacheSize(),
        expect: () => [
          isA<StorageState>()
              .having(
                (s) => s.cacheStatus,
                'cacheStatus',
                StorageCacheStatus.loading,
              )
              .having((s) => s.deviceStorage, 'deviceStorage', isNull),
          isA<StorageState>()
              .having(
                (s) => s.cacheStatus,
                'cacheStatus',
                StorageCacheStatus.ready,
              )
              .having((s) => s.deviceStorage, 'deviceStorage', phone),
        ],
      );

      blocTest<StorageCubit, StorageState>(
        'a failed reading leaves the phone unknown and the caches measured',
        build: () => StorageCubit(
          service: service,
          readDeviceStorage: () async => throw Exception('channel gone'),
        ),
        act: (cubit) => cubit.loadCacheSize(),
        errors: () => isEmpty,
        verify: (cubit) {
          expect(cubit.state.cacheStatus, StorageCacheStatus.ready);
          expect(cubit.state.cacheSizeBytes, 2176);
          expect(cubit.state.deviceStorage, isNull);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'a failed later reading keeps the last one',
        build: () => StorageCubit(
          service: service,
          readDeviceStorage: () async => null,
        ),
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          deviceStorage: phone,
        ),
        act: (cubit) => cubit.refresh(),
        setUp: () {
          when(service.documentsUsage).thenAnswer(
            (_) async => DocumentsUsage.empty,
          );
          when(service.findBrokenClips).thenAnswer((_) async => []);
        },
        verify: (cubit) => expect(cubit.state.deviceStorage, phone),
      );
    });

    group('loadAll', () {
      blocTest<StorageCubit, StorageState>(
        'measures the caches, the content, the trash and the library',
        setUp: () {
          when(service.videoCacheLimitBytes).thenReturn(configuredVideoLimit);
          when(service.isVideoCacheLimitAutomatic).thenReturn(false);
          when(service.cacheUsage).thenAnswer((_) async => cacheUsage);
          when(service.documentsUsage).thenAnswer(
            (_) async => const DocumentsUsage(
              contentBytes: 8192,
              orphanedFileCount: 1,
              orphanedBytes: 512,
            ),
          );
          when(service.findBrokenClips).thenAnswer((_) async => [_clip('a')]);
          when(service.trashUsage).thenAnswer(
            (_) async => const ClipTrashUsage(clipCount: 2, bytes: 4096),
          );
        },
        build: build,
        act: (cubit) => cubit.loadAll(),
        verify: (cubit) {
          expect(
            cubit.state.trashUsage,
            const ClipTrashUsage(clipCount: 2, bytes: 4096),
          );
          expect(cubit.state.usageMeasured, isTrue);
          expect(cubit.state.totalUsageBytes, 2176 + 8192 + 512);
          expect(cubit.state.reclaimableBytes, 2176 + 512);
          expect(cubit.state.libraryStatus, StorageLibraryStatus.scanned);
          expect(cubit.state.brokenClips, hasLength(1));
        },
      );
    });

    group('refresh', () {
      blocTest<StorageCubit, StorageState>(
        're-measures without passing through loading',
        setUp: () {
          when(service.videoCacheLimitBytes).thenReturn(configuredVideoLimit);
          when(service.isVideoCacheLimitAutomatic).thenReturn(false);
          when(service.cacheUsage).thenAnswer((_) async => cacheUsage);
          when(service.documentsUsage).thenAnswer(
            (_) async => DocumentsUsage.empty,
          );
          when(service.findBrokenClips).thenAnswer((_) async => []);
          when(service.trashUsage).thenAnswer((_) async => .empty);
        },
        build: build,
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          cacheSizeBytes: 4096,
          contentStatus: StorageContentStatus.ready,
        ),
        act: (cubit) => cubit.refresh(),
        verify: (cubit) {
          expect(cubit.state.cacheSizeBytes, 2176);
          expect(cubit.state.cacheStatus, StorageCacheStatus.ready);
          expect(cubit.state.contentStatus, StorageContentStatus.ready);
        },
        expect: () => isNot(
          contains(
            isA<StorageState>().having(
              (s) =>
                  s.cacheStatus == StorageCacheStatus.loading ||
                  s.contentStatus == StorageContentStatus.loading,
              'loading',
              isTrue,
            ),
          ),
        ),
      );
    });

    group('emptyTrash', () {
      const trash = ClipTrashUsage(clipCount: 2, bytes: 3000);
      const withTrash = StorageState(
        contentStatus: StorageContentStatus.ready,
        documentsUsage: DocumentsUsage(
          contentBytes: 8192,
          orphanedFileCount: 0,
          orphanedBytes: 0,
        ),
        trashUsage: trash,
      );

      blocTest<StorageCubit, StorageState>(
        'deletes the clips and reports the space that is really free',
        setUp: () {
          when(service.emptyTrash).thenAnswer((_) async {});
          // One file could not be deleted, so less than the 3000 is free.
          when(service.documentsUsage).thenAnswer(
            (_) async => const DocumentsUsage(
              contentBytes: 5192,
              orphanedFileCount: 1,
              orphanedBytes: 1000,
            ),
          );
          when(service.trashUsage).thenAnswer((_) async => .empty);
        },
        build: build,
        seed: () => withTrash,
        act: (cubit) => cubit.emptyTrash(),
        verify: (cubit) {
          verify(service.emptyTrash).called(1);
          expect(cubit.state.trashStatus, StorageTrashStatus.emptied);
          expect(cubit.state.trashUsage, ClipTrashUsage.empty);
          expect(cubit.state.freedBytes, 2000);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'reports failure and still re-measures when deleting throws',
        setUp: () {
          when(service.emptyTrash).thenThrow(Exception('db closed'));
          when(
            service.documentsUsage,
          ).thenAnswer((_) async => withTrash.documentsUsage);
          when(service.trashUsage).thenAnswer((_) async => trash);
        },
        build: build,
        seed: () => withTrash,
        act: (cubit) => cubit.emptyTrash(),
        errors: () => [isA<Exception>()],
        verify: (cubit) {
          expect(cubit.state.trashStatus, StorageTrashStatus.failure);
          expect(cubit.state.trashUsage, trash);
          verify(service.trashUsage).called(1);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'does nothing when the trash is empty',
        build: build,
        act: (cubit) => cubit.emptyTrash(),
        expect: () => const <StorageState>[],
        verify: (_) => verifyNever(service.emptyTrash),
      );

      blocTest<StorageCubit, StorageState>(
        'waits for a running "Free up space", and the other way round',
        build: build,
        seed: () => withTrash.copyWith(
          freeUpStatus: StorageFreeUpStatus.freeing,
        ),
        act: (cubit) async {
          await cubit.emptyTrash();
          cubit.emit(
            withTrash.copyWith(trashStatus: StorageTrashStatus.emptying),
          );
          await cubit.freeUpSpace();
        },
        verify: (_) {
          verifyNever(service.emptyTrash);
          verifyNever(service.clearCaches);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'keeps the last figure when the trash cannot be read',
        setUp: () {
          when(service.emptyTrash).thenAnswer((_) async {});
          when(
            service.documentsUsage,
          ).thenAnswer((_) async => withTrash.documentsUsage);
          when(service.trashUsage).thenThrow(Exception('db closed'));
        },
        build: build,
        seed: () => withTrash,
        act: (cubit) => cubit.emptyTrash(),
        errors: () => [isA<Exception>()],
        verify: (cubit) => expect(cubit.state.trashUsage, trash),
      );
    });

    group('removeUnclaimedRecordings', () {
      const withRecordings = DocumentsUsage(
        contentBytes: 8192,
        orphanedFileCount: 1,
        orphanedBytes: 64,
        unclaimedRecordingCount: 2,
        unclaimedRecordingBytes: 300,
      );
      const withoutRecordings = DocumentsUsage(
        contentBytes: 8192,
        orphanedFileCount: 1,
        orphanedBytes: 64,
      );

      blocTest<StorageCubit, StorageState>(
        'deletes the recordings and re-measures the documents',
        setUp: () {
          when(
            service.removeUnclaimedRecordings,
          ).thenAnswer((_) async => 300);
          when(
            service.documentsUsage,
          ).thenAnswer((_) async => withoutRecordings);
        },
        build: build,
        seed: () => const StorageState(
          contentStatus: StorageContentStatus.ready,
          documentsUsage: withRecordings,
        ),
        act: (cubit) => cubit.removeUnclaimedRecordings(),
        expect: () => const [
          StorageState(
            contentStatus: StorageContentStatus.ready,
            documentsUsage: withRecordings,
            recordingsStatus: StorageRecordingsStatus.removing,
          ),
          StorageState(
            contentStatus: StorageContentStatus.ready,
            documentsUsage: withoutRecordings,
            recordingsStatus: StorageRecordingsStatus.removing,
          ),
          StorageState(
            contentStatus: StorageContentStatus.ready,
            documentsUsage: withoutRecordings,
            recordingsStatus: StorageRecordingsStatus.removed,
          ),
        ],
        verify: (_) {
          verify(service.removeUnclaimedRecordings).called(1);
          verifyNever(service.removeOrphanedFiles);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'reports failure and still re-measures when deleting throws',
        setUp: () {
          when(
            service.removeUnclaimedRecordings,
          ).thenThrow(Exception('boom'));
          when(service.documentsUsage).thenAnswer((_) async => withRecordings);
        },
        build: build,
        seed: () => const StorageState(
          contentStatus: StorageContentStatus.ready,
          documentsUsage: withRecordings,
        ),
        act: (cubit) => cubit.removeUnclaimedRecordings(),
        errors: () => [isA<Exception>()],
        verify: (cubit) {
          expect(cubit.state.recordingsStatus, StorageRecordingsStatus.failure);
          verify(service.documentsUsage).called(1);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'reports failure when a recording survives the delete',
        setUp: () {
          // The service logs and skips a file it cannot delete.
          when(service.removeUnclaimedRecordings).thenAnswer((_) async => 150);
          when(service.documentsUsage).thenAnswer(
            (_) async => const DocumentsUsage(
              contentBytes: 8192,
              orphanedFileCount: 1,
              orphanedBytes: 64,
              unclaimedRecordingCount: 1,
              unclaimedRecordingBytes: 150,
            ),
          );
        },
        build: build,
        seed: () => const StorageState(
          contentStatus: StorageContentStatus.ready,
          documentsUsage: withRecordings,
        ),
        act: (cubit) => cubit.removeUnclaimedRecordings(),
        verify: (cubit) {
          expect(cubit.state.recordingsStatus, StorageRecordingsStatus.failure);
          expect(cubit.state.documentsUsage.unclaimedRecordingCount, 1);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'does nothing when no recording is unclaimed',
        build: build,
        seed: () => const StorageState(
          contentStatus: StorageContentStatus.ready,
          documentsUsage: withoutRecordings,
        ),
        act: (cubit) => cubit.removeUnclaimedRecordings(),
        expect: () => const <StorageState>[],
        verify: (_) => verifyNever(service.removeUnclaimedRecordings),
      );

      blocTest<StorageCubit, StorageState>(
        'ignores a second request while one is running',
        build: build,
        seed: () => const StorageState(
          documentsUsage: withRecordings,
          recordingsStatus: StorageRecordingsStatus.removing,
        ),
        act: (cubit) => cubit.removeUnclaimedRecordings(),
        expect: () => const <StorageState>[],
        verify: (_) => verifyNever(service.removeUnclaimedRecordings),
      );
    });

    group('scanLibrary', () {
      blocTest<StorageCubit, StorageState>(
        'emits scanning then scanned with the broken clips',
        setUp: () =>
            when(service.findBrokenClips).thenAnswer((_) async => [_clip('a')]),
        build: build,
        act: (cubit) => cubit.scanLibrary(),
        expect: () => [
          const StorageState(libraryStatus: StorageLibraryStatus.scanning),
          isA<StorageState>()
              .having(
                (s) => s.libraryStatus,
                'libraryStatus',
                StorageLibraryStatus.scanned,
              )
              .having((s) => s.brokenClips.map((c) => c.id), 'ids', ['a']),
        ],
      );

      // The page starts a scan on opening, so it can outlive the screen.
      test('completing after close does not emit', () async {
        final scan = Completer<List<DivineVideoClip>>();
        when(service.findBrokenClips).thenAnswer((_) => scan.future);
        final cubit = build();

        final scanning = cubit.scanLibrary();
        await cubit.close();
        scan.complete([_clip('a')]);

        await expectLater(scanning, completes);
      });
    });

    group('removeBrokenClips', () {
      blocTest<StorageCubit, StorageState>(
        'emits cleaning then cleaned and empties the list',
        setUp: () => when(
          () => service.removeBrokenClips(any()),
        ).thenAnswer((_) async {}),
        build: build,
        seed: () => StorageState(
          libraryStatus: StorageLibraryStatus.scanned,
          brokenClips: [_clip('a')],
        ),
        act: (cubit) => cubit.removeBrokenClips(),
        expect: () => [
          isA<StorageState>().having(
            (s) => s.libraryStatus,
            'status',
            StorageLibraryStatus.cleaning,
          ),
          const StorageState(libraryStatus: StorageLibraryStatus.cleaned),
        ],
      );

      blocTest<StorageCubit, StorageState>(
        'does nothing when there are no broken clips',
        build: build,
        act: (cubit) => cubit.removeBrokenClips(),
        expect: () => const <StorageState>[],
      );
    });

    group('cache limit', () {
      const oneGb = 1024 * 1024 * 1024;

      blocTest<StorageCubit, StorageState>(
        'previewVideoCacheLimit updates the limit without persisting',
        build: build,
        act: (cubit) => cubit.previewVideoCacheLimit(oneGb),
        expect: () => const [StorageState(videoCacheLimitBytes: oneGb)],
        verify: (_) => verifyNever(() => service.setVideoCacheLimit(any())),
      );

      blocTest<StorageCubit, StorageState>(
        'commitVideoCacheLimit persists the limit and refreshes the size',
        setUp: () {
          when(
            () => service.setVideoCacheLimit(any()),
          ).thenAnswer((_) async {});
          when(service.cacheUsage).thenAnswer(
            (_) async => const CacheUsage(
              video: CacheUsageCategory(usedBytes: 512, limitBytes: oneGb),
              player: CacheUsageCategory(
                usedBytes: 0,
                limitBytes: kDefaultCacheMaxSizeBytes,
              ),
              images: CacheUsageCategory(usedBytes: 0),
              transitionSeams: CacheUsageCategory(
                usedBytes: 0,
                limitBytes: kSeamCacheLimitBytes,
              ),
              tempRenders: CacheUsageCategory(usedBytes: 0),
            ),
          );
          when(service.videoCacheLimitBytes).thenReturn(oneGb);
          when(service.isVideoCacheLimitAutomatic).thenReturn(false);
        },
        build: build,
        act: (cubit) => cubit.commitVideoCacheLimit(oneGb),
        expect: () => const [
          StorageState(
            cacheStatus: StorageCacheStatus.loading,
            videoCacheLimitBytes: oneGb,
            videoCacheLimitAutomatic: false,
          ),
          StorageState(
            cacheStatus: StorageCacheStatus.ready,
            videoCacheLimitBytes: oneGb,
            videoCacheLimitAutomatic: false,
            cacheSizeBytes: 512,
            cacheUsage: CacheUsage(
              video: CacheUsageCategory(usedBytes: 512, limitBytes: oneGb),
              player: CacheUsageCategory(
                usedBytes: 0,
                limitBytes: kDefaultCacheMaxSizeBytes,
              ),
              images: CacheUsageCategory(usedBytes: 0),
              transitionSeams: CacheUsageCategory(
                usedBytes: 0,
                limitBytes: kSeamCacheLimitBytes,
              ),
              tempRenders: CacheUsageCategory(usedBytes: 0),
            ),
          ),
        ],
        verify: (_) =>
            verify(() => service.setVideoCacheLimit(oneGb)).called(1),
      );

      blocTest<StorageCubit, StorageState>(
        'setVideoCacheLimitAutomatic(true) hands the cache back to automatic '
        'sizing and shows the budget it chose',
        setUp: () {
          when(
            service.useAutomaticVideoCacheLimit,
          ).thenAnswer((_) async {});
          when(service.cacheUsage).thenAnswer((_) async => cacheUsage);
          when(service.videoCacheLimitBytes).thenReturn(64 * 1024 * 1024);
          when(service.isVideoCacheLimitAutomatic).thenReturn(true);
        },
        build: build,
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          videoCacheLimitBytes: oneGb,
          videoCacheLimitAutomatic: false,
        ),
        act: (cubit) => cubit.setVideoCacheLimitAutomatic(automatic: true),
        expect: () => const [
          StorageState(
            cacheStatus: StorageCacheStatus.loading,
            videoCacheLimitBytes: oneGb,
          ),
          StorageState(
            cacheStatus: StorageCacheStatus.ready,
            cacheSizeBytes: 2176,
            cacheUsage: cacheUsage,
            videoCacheLimitBytes: 64 * 1024 * 1024,
          ),
        ],
        verify: (_) => verify(service.useAutomaticVideoCacheLimit).called(1),
      );

      blocTest<StorageCubit, StorageState>(
        'setVideoCacheLimitAutomatic(false) fixes the size the slider can '
        'reach nearest to the current budget',
        setUp: () {
          when(
            () => service.setVideoCacheLimit(any()),
          ).thenAnswer((_) async {});
          when(service.cacheUsage).thenAnswer((_) async => cacheUsage);
          when(service.videoCacheLimitBytes).thenReturn(kCacheLimitMinBytes);
          when(service.isVideoCacheLimitAutomatic).thenReturn(false);
        },
        build: build,
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          videoCacheLimitBytes: 64 * 1024 * 1024,
        ),
        act: (cubit) => cubit.setVideoCacheLimitAutomatic(automatic: false),
        errors: () => isEmpty,
        verify: (cubit) {
          verify(() => service.setVideoCacheLimit(kCacheLimitMinBytes))
              .called(1);
          expect(cubit.state.videoCacheLimitAutomatic, isFalse);
        },
      );

      blocTest<StorageCubit, StorageState>(
        'emits failure with the mode and size the service still holds when '
        'handing back to automatic sizing throws',
        setUp: () {
          when(
            service.useAutomaticVideoCacheLimit,
          ).thenThrow(Exception('boom'));
          when(service.videoCacheLimitBytes).thenReturn(oneGb);
          when(service.isVideoCacheLimitAutomatic).thenReturn(false);
        },
        build: build,
        seed: () => const StorageState(
          cacheStatus: StorageCacheStatus.ready,
          videoCacheLimitBytes: oneGb,
          videoCacheLimitAutomatic: false,
        ),
        act: (cubit) => cubit.setVideoCacheLimitAutomatic(automatic: true),
        expect: () => const [
          StorageState(
            cacheStatus: StorageCacheStatus.loading,
            videoCacheLimitBytes: oneGb,
          ),
          StorageState(
            cacheStatus: StorageCacheStatus.failure,
            videoCacheLimitBytes: oneGb,
            videoCacheLimitAutomatic: false,
          ),
        ],
        errors: () => [isA<Exception>()],
      );

      group('after close', () {
        test('turning automatic sizing on lands without emitting', () async {
          final handBack = Completer<void>();
          when(
            service.useAutomaticVideoCacheLimit,
          ).thenAnswer((_) => handBack.future);
          when(service.cacheUsage).thenAnswer((_) async => cacheUsage);
          when(service.videoCacheLimitBytes).thenReturn(oneGb);
          when(service.isVideoCacheLimitAutomatic).thenReturn(true);
          final cubit = build();

          final toggle = cubit.setVideoCacheLimitAutomatic(automatic: true);
          await cubit.close();
          handBack.complete();

          await expectLater(toggle, completes);
        });

        test('a failed hand-back lands without emitting', () async {
          final handBack = Completer<void>();
          when(
            service.useAutomaticVideoCacheLimit,
          ).thenAnswer((_) => handBack.future);
          when(service.videoCacheLimitBytes).thenReturn(oneGb);
          when(service.isVideoCacheLimitAutomatic).thenReturn(false);
          final cubit = build();

          final toggle = cubit.setVideoCacheLimitAutomatic(automatic: true);
          await cubit.close();
          handBack.completeError(Exception('boom'));

          await expectLater(toggle, completes);
        });

        test('a committed size lands without emitting', () async {
          final commit = Completer<void>();
          when(
            () => service.setVideoCacheLimit(any()),
          ).thenAnswer((_) => commit.future);
          final cubit = build();

          final committed = cubit.commitVideoCacheLimit(oneGb);
          await cubit.close();
          commit.completeError(Exception('boom'));

          await expectLater(committed, completes);
        });

        test('a cache-size read lands without emitting', () async {
          final usage = Completer<CacheUsage>();
          when(service.cacheUsage).thenAnswer((_) => usage.future);
          when(service.videoCacheLimitBytes).thenReturn(oneGb);
          when(service.isVideoCacheLimitAutomatic).thenReturn(true);
          final cubit = build();

          final load = cubit.loadCacheSize();
          await cubit.close();
          usage.complete(cacheUsage);

          await expectLater(load, completes);
        });
      });
    });

    group(StorageState, () {
      test('reports a shrunk budget only while sizing is automatic', () {
        const shrunk = StorageState(videoCacheLimitBytes: 64 * 1024 * 1024);

        expect(shrunk.videoCacheShrunkForLowSpace, isTrue);
        expect(
          shrunk
              .copyWith(videoCacheLimitAutomatic: false)
              .videoCacheShrunkForLowSpace,
          isFalse,
        );
        expect(
          shrunk
              .copyWith(videoCacheLimitBytes: kCacheLimitDefaultBytes)
              .videoCacheShrunkForLowSpace,
          isFalse,
        );
      });
    });

    group('recovery', () {
      const footprintBytes = 42 * 1024 * 1024;

      blocTest<StorageCubit, StorageState>(
        'fails closed when cache recovery was not injected',
        build: build,
        act: (cubit) => cubit.recoverFromCorruptedCache(),
        expect: () => const [
          StorageState(recoveryStatus: StorageRecoveryStatus.recovering),
          StorageState(recoveryStatus: StorageRecoveryStatus.failure),
        ],
        errors: () => [isA<StateError>()],
      );

      blocTest<StorageCubit, StorageState>(
        'loadRecoveryFootprint emits measuring then the measured footprint',
        build: () => StorageCubit(
          service: service,
          measureRecoveryFootprint: () async => footprintBytes,
        ),
        act: (cubit) => cubit.loadRecoveryFootprint(),
        expect: () => const [
          StorageState(recoveryStatus: StorageRecoveryStatus.measuring),
          StorageState(
            recoveryStatus: StorageRecoveryStatus.measured,
            recoveryFootprintBytes: footprintBytes,
          ),
        ],
      );

      blocTest<StorageCubit, StorageState>(
        'loadRecoveryFootprint falls back to idle when measuring throws, so '
        'the sheet hides the size instead of reporting a failed wipe',
        build: () => StorageCubit(
          service: service,
          measureRecoveryFootprint: () async => throw Exception('boom'),
        ),
        act: (cubit) => cubit.loadRecoveryFootprint(),
        expect: () => const [
          StorageState(recoveryStatus: StorageRecoveryStatus.measuring),
          StorageState(),
        ],
        errors: () => [isA<Exception>()],
      );

      blocTest<StorageCubit, StorageState>(
        'recoverFromCorruptedCache clears the stale footprint on success',
        build: () => StorageCubit(
          service: service,
          recoverAllCaches: () async => true,
          measureRecoveryFootprint: () async => footprintBytes,
        ),
        act: (cubit) async {
          await cubit.loadRecoveryFootprint();
          await cubit.recoverFromCorruptedCache();
        },
        skip: 2,
        expect: () => const [
          StorageState(
            recoveryStatus: StorageRecoveryStatus.recovering,
            recoveryFootprintBytes: footprintBytes,
          ),
          StorageState(recoveryStatus: StorageRecoveryStatus.recovered),
        ],
      );

      blocTest<StorageCubit, StorageState>(
        'recoverFromCorruptedCache emits failure when the wipe reports false',
        build: () =>
            StorageCubit(service: service, recoverAllCaches: () async => false),
        act: (cubit) => cubit.recoverFromCorruptedCache(),
        expect: () => const [
          StorageState(recoveryStatus: StorageRecoveryStatus.recovering),
          StorageState(recoveryStatus: StorageRecoveryStatus.failure),
        ],
      );

      blocTest<StorageCubit, StorageState>(
        'recoverFromCorruptedCache emits failure when the wipe throws',
        build: () => StorageCubit(
          service: service,
          recoverAllCaches: () async => throw Exception('boom'),
        ),
        act: (cubit) => cubit.recoverFromCorruptedCache(),
        expect: () => const [
          StorageState(recoveryStatus: StorageRecoveryStatus.recovering),
          StorageState(recoveryStatus: StorageRecoveryStatus.failure),
        ],
        errors: () => [isA<Exception>()],
      );

      // The screen fires the measure unawaited alongside the sheet, so a slow
      // walk can still be in flight when the user confirms. Landing on top of
      // the wipe would clear the "Repairing" line and re-enable the
      // destructive button mid-wipe.
      test(
        'a measurement landing mid-wipe does not overwrite recovering',
        () async {
          final measure = Completer<int>();
          final wipe = Completer<bool>();
          final cubit = StorageCubit(
            service: service,
            measureRecoveryFootprint: () => measure.future,
            recoverAllCaches: () => wipe.future,
          );
          addTearDown(cubit.close);

          unawaited(cubit.loadRecoveryFootprint());
          unawaited(cubit.recoverFromCorruptedCache());
          expect(cubit.state.recoveryStatus, StorageRecoveryStatus.recovering);

          measure.complete(footprintBytes);
          await pumpEventQueue();

          expect(cubit.state.recoveryStatus, StorageRecoveryStatus.recovering);
          expect(cubit.state.recoveryFootprintBytes, 0);

          wipe.complete(true);
          await pumpEventQueue();

          expect(cubit.state.recoveryStatus, StorageRecoveryStatus.recovered);
        },
      );

      test('a measurement landing after close does not emit', () async {
        final measure = Completer<int>();
        final cubit = StorageCubit(
          service: service,
          measureRecoveryFootprint: () => measure.future,
        );

        unawaited(cubit.loadRecoveryFootprint());
        await cubit.close();
        measure.complete(footprintBytes);

        await expectLater(pumpEventQueue(), completes);
      });

      test('a failed measurement landing after close does not emit', () async {
        final measure = Completer<int>();
        final cubit = StorageCubit(
          service: service,
          measureRecoveryFootprint: () => measure.future,
        );

        unawaited(cubit.loadRecoveryFootprint());
        await cubit.close();
        measure.completeError(Exception('boom'));

        await expectLater(pumpEventQueue(), completes);
      });

      test('a wipe landing after close does not emit', () async {
        final wipe = Completer<bool>();
        final cubit = StorageCubit(
          service: service,
          recoverAllCaches: () => wipe.future,
        );

        unawaited(cubit.recoverFromCorruptedCache());
        await cubit.close();
        wipe.complete(true);

        await expectLater(pumpEventQueue(), completes);
      });
    });

    group('measureFootprint', () {
      const footprint = StorageFootprint(
        roots: [
          StorageFootprintRoot(
            label: 'Documents',
            path: '/documents',
            totalBytes: 2048,
            largestChildren: [
              StorageFootprintEntry(
                name: 'divine_1.mp4',
                bytes: 2048,
                isDirectory: false,
              ),
            ],
            childCount: 1,
          ),
        ],
      );

      blocTest<StorageCubit, StorageState>(
        'emits the measured footprint',
        setUp: () => when(
          () => service.measureFootprint(),
        ).thenAnswer((_) async => footprint),
        build: build,
        act: (cubit) => cubit.measureFootprint(),
        expect: () => const [
          StorageState(footprintStatus: StorageFootprintStatus.measuring),
          StorageState(
            footprintStatus: StorageFootprintStatus.measured,
            footprint: footprint,
          ),
        ],
      );

      blocTest<StorageCubit, StorageState>(
        'emits failure when the walk throws',
        setUp: () =>
            when(() => service.measureFootprint()).thenThrow(Exception('boom')),
        build: build,
        act: (cubit) => cubit.measureFootprint(),
        expect: () => const [
          StorageState(footprintStatus: StorageFootprintStatus.measuring),
          StorageState(footprintStatus: StorageFootprintStatus.failure),
        ],
        errors: () => [isA<Exception>()],
      );

      test('a measurement landing after close does not emit', () async {
        final walk = Completer<StorageFootprint>();
        when(() => service.measureFootprint()).thenAnswer((_) => walk.future);
        final cubit = build();

        unawaited(cubit.measureFootprint());
        await cubit.close();
        walk.complete(footprint);

        await expectLater(pumpEventQueue(), completes);
      });
    });
  });
}
