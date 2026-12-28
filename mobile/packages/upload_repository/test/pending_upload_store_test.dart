// ABOUTME: Unit tests for PendingUploadStore – the Hive persistence layer.
// ABOUTME: Covers CRUD, save-queue fallback, owner scoping, reuse detection,
// ABOUTME: and both cleanup routines on a package-local Hive home.

import 'dart:async';
import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:upload_repository/upload_repository.dart';

import 'helpers/hive_test_home.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

const _boxName = 'pending_uploads';

const _pubkeyA =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _pubkeyB =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

/// Open the uploads box the way the app adapter does, but directly on the
/// Hive home the test configured. The store depends on the opener port only,
/// so the package owns this half of the contract.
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
  return Hive.openBox<PendingUpload>(_boxName);
}

/// Storage that can never open, so `save()` must fall back to the deferred
/// queue and every reopen attempt fails deterministically.
Future<Box<PendingUpload>> _failingBox({bool forceReinit = false}) async {
  throw Exception('storage unavailable');
}

PendingUploadStore _newStore({
  required bool scopeUploadsToCurrentUser,
  required String? currentNostrPubkey,
  PendingUploadBoxOpener openBox = _openUploadsBox,
}) => PendingUploadStore(
  scopeUploadsToCurrentUser: scopeUploadsToCurrentUser,
  currentNostrPubkey: currentNostrPubkey,
  openBox: openBox,
  isWeb: false,
);

/// Create and open an unscoped store backed by a fresh Hive box.
Future<PendingUploadStore> _openStore({
  bool scopeUploadsToCurrentUser = false,
  String? currentNostrPubkey,
}) async {
  final store = _newStore(
    scopeUploadsToCurrentUser: scopeUploadsToCurrentUser,
    currentNostrPubkey: currentNostrPubkey,
  );
  await store.open();
  return store;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group(PendingUploadStore, () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp(
        'pending_upload_store_',
      );
      setHiveTestHome(tempDir.path);
    });

    tearDown(() async {
      try {
        await Hive.close();
      } catch (_) {
        // A failing-opener test can leave the registry mid-teardown; cleanup
        // must never mask the test result.
      }
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    // -----------------------------------------------------------------------
    // Lifecycle
    // -----------------------------------------------------------------------

    group('lifecycle', () {
      test('isReady is false before open', () {
        final store = _newStore(
          scopeUploadsToCurrentUser: false,
          currentNostrPubkey: null,
        );
        expect(store.isReady, isFalse);
      });

      test('isReady is true after open()', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);
        expect(store.isReady, isTrue);
      });

      test('disposeStore() makes isReady false', () async {
        final store = await _openStore();
        store.disposeStore();
        expect(store.isReady, isFalse);
      });

      test('ensureOpen() stays inert when dispose lands mid-open', () async {
        final store = _newStore(
          scopeUploadsToCurrentUser: false,
          currentNostrPubkey: null,
        );

        final reopen = store.ensureOpen();
        store.disposeStore();
        await reopen;

        expect(store.isReady, isFalse);
      });

      test('open() stays inert when dispose lands mid-open', () async {
        final store = _newStore(
          scopeUploadsToCurrentUser: false,
          currentNostrPubkey: null,
        );

        final open = store.open();
        store.disposeStore();
        await open;

        expect(store.isDisposed, isTrue);
        expect(store.isReady, isFalse);
      });

      test('length returns 0 before open', () {
        final store = _newStore(
          scopeUploadsToCurrentUser: false,
          currentNostrPubkey: null,
        );
        expect(store.length, equals(0));
      });

      test('queuedCount starts at 0', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);
        expect(store.queuedCount, equals(0));
      });
    });

    // -----------------------------------------------------------------------
    // CRUD round-trips
    // -----------------------------------------------------------------------

    group('save / get / update / delete', () {
      test('save() persists and get() retrieves the record', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload = PendingUpload.create(
          localVideoPath: '${tempDir.path}/video.mp4',
          nostrPubkey: _pubkeyA,
          title: 'Test video',
        );

        await store.save(upload);

        expect(store.length, equals(1));
        final retrieved = store.getUpload(upload.id);
        expect(retrieved, isNotNull);
        expect(retrieved!.id, equals(upload.id));
        expect(retrieved.title, equals('Test video'));
      });

      test('update() overwrites an existing record', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload = PendingUpload.create(
          localVideoPath: '${tempDir.path}/video.mp4',
          nostrPubkey: _pubkeyA,
          title: 'Original',
        );
        await store.save(upload);

        final updated = upload.copyWith(
          status: UploadStatus.uploading,
          uploadProgress: 0.5,
        );
        await store.update(updated);

        final retrieved = store.getUpload(upload.id);
        expect(retrieved!.status, equals(UploadStatus.uploading));
        expect(retrieved.uploadProgress, equals(0.5));
      });

      test(
        'update() cannot overwrite a different owner at the same id',
        () async {
          final store = await _openStore();
          addTearDown(store.disposeStore);
          final stale = PendingUpload.create(
            localVideoPath: '${tempDir.path}/a.mp4',
            nostrPubkey: _pubkeyA,
          );
          final current = stale.copyWith(
            nostrPubkey: _pubkeyB,
            localVideoPath: '${tempDir.path}/b.mp4',
          );
          await store.save(current);

          await store.update(stale.copyWith(status: UploadStatus.failed));

          final saved = store.getUpload(current.id);
          expect(saved?.nostrPubkey, _pubkeyB);
          expect(saved?.localVideoPath, current.localVideoPath);
          expect(saved?.status, current.status);
        },
      );

      test('delete() removes the record', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload = PendingUpload.create(
          localVideoPath: '${tempDir.path}/video.mp4',
          nostrPubkey: _pubkeyA,
          title: 'To delete',
        );
        await store.save(upload);
        expect(store.length, equals(1));

        await store.delete(upload.id);
        expect(store.length, equals(0));
        expect(store.getUpload(upload.id), isNull);
      });

      test('get() returns null for unknown id', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);
        expect(store.getUpload('no-such-id'), isNull);
      });

      test('update() is a no-op when box is not ready', () async {
        final store = _newStore(
          scopeUploadsToCurrentUser: false,
          currentNostrPubkey: null,
        );
        final upload = PendingUpload.create(
          localVideoPath: '${tempDir.path}/video.mp4',
          nostrPubkey: _pubkeyA,
        );
        // Should not throw.
        await store.update(upload);
      });

      test('pendingUploads returns uploads sorted newest-first', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        // Pin createdAt explicitly so newest-first ordering is deterministic
        // rather than depending on a wall-clock gap between the two saves.
        final older = PendingUpload.create(
          localVideoPath: '${tempDir.path}/old.mp4',
          nostrPubkey: _pubkeyA,
          title: 'Older',
        ).copyWith(createdAt: DateTime(2024, 1, 1, 12));
        await store.save(older);

        final newer = PendingUpload.create(
          localVideoPath: '${tempDir.path}/new.mp4',
          nostrPubkey: _pubkeyA,
          title: 'Newer',
        ).copyWith(createdAt: DateTime(2024, 1, 1, 13));
        await store.save(newer);

        final uploads = store.pendingUploads;
        expect(uploads.first.id, equals(newer.id));
        expect(uploads.last.id, equals(older.id));
      });
    });

    // -----------------------------------------------------------------------
    // Save-queue fallback
    // -----------------------------------------------------------------------

    group('deferred save queue', () {
      test(
        'queues the upload and throws when storage cannot be opened',
        () async {
          final store = _newStore(
            scopeUploadsToCurrentUser: false,
            currentNostrPubkey: null,
            openBox: _failingBox,
          );

          final upload = PendingUpload.create(
            localVideoPath: '${tempDir.path}/video.mp4',
            nostrPubkey: _pubkeyA,
          );

          // save() can neither use an existing box nor reopen one, so it
          // queues the upload for a later retry and rethrows.
          await expectLater(
            () => store.save(upload),
            throwsA(isA<Exception>()),
          );

          expect(store.queuedCount, equals(1));

          // Cancel the retry timer the store scheduled and clear the queue.
          store.disposeStore();
          expect(store.queuedCount, equals(0));
        },
      );

      test(
        'draining a still-failing upload does not double-enqueue it',
        () async {
          final store = _newStore(
            scopeUploadsToCurrentUser: false,
            currentNostrPubkey: null,
            openBox: _failingBox,
          );
          addTearDown(store.disposeStore);

          final upload = PendingUpload.create(
            localVideoPath: '${tempDir.path}/video.mp4',
            nostrPubkey: _pubkeyA,
          );

          // First save fails and enqueues exactly one entry.
          await expectLater(
            () => store.save(upload),
            throwsA(isA<Exception>()),
          );
          expect(store.queuedCount, equals(1));

          // A failed retry leaves the original entry in place.
          await store.drainPendingSaves();
          expect(store.queuedCount, equals(1));
        },
      );

      test(
        'drain reschedules exactly one store-owned (cancellable) retry timer',
        () async {
          final store = _newStore(
            scopeUploadsToCurrentUser: false,
            currentNostrPubkey: null,
            openBox: _failingBox,
          );

          final upload = PendingUpload.create(
            localVideoPath: '${tempDir.path}/video.mp4',
            nostrPubkey: _pubkeyA,
          );
          await expectLater(
            () => store.save(upload),
            throwsA(isA<Exception>()),
          );

          // After the drain a retry is scheduled, and it is owned by the store:
          // disposeStore() cancels it. Pre-fix, the 5 s timer set during the
          // drain was orphaned by the 30 s reschedule and survived disposal.
          await store.drainPendingSaves();
          expect(store.hasScheduledRetry, isTrue);

          store.disposeStore();
          expect(store.hasScheduledRetry, isFalse);
        },
      );

      test('a drain is a no-op while another drain is in flight', () async {
        // Park the drain's reopen on a gate so the second call runs while the
        // first is genuinely in flight; the immediate failing opener would
        // settle the first drain before the second call observes it.
        final gate = Completer<void>();
        var openCalls = 0;
        Future<Box<PendingUpload>> gatedBox({bool forceReinit = false}) async {
          if (openCalls++ > 0) {
            await gate.future;
          }
          throw Exception('storage unavailable');
        }

        final store = _newStore(
          scopeUploadsToCurrentUser: false,
          currentNostrPubkey: null,
          openBox: gatedBox,
        );
        addTearDown(store.disposeStore);

        final upload = PendingUpload.create(
          localVideoPath: '${tempDir.path}/video.mp4',
          nostrPubkey: _pubkeyA,
        );
        await expectLater(
          () => store.save(upload),
          throwsA(isA<Exception>()),
        );

        // Start a drain but don't await it — it suspends on the gated reopen.
        final inFlight = store.drainPendingSaves();
        expect(store.isDraining, isTrue);

        // A second drain triggered while the first runs returns immediately
        // (the re-entrancy guard) instead of starting a concurrent drain.
        await store.drainPendingSaves();
        expect(store.isDraining, isTrue);

        gate.complete();
        await inFlight;
        expect(store.isDraining, isFalse);
      });

      test(
        'a drain that resumes after disposeStore() leaves no timer and an '
        'empty queue',
        () async {
          final store = _newStore(
            scopeUploadsToCurrentUser: false,
            currentNostrPubkey: null,
            openBox: _failingBox,
          );

          final upload = PendingUpload.create(
            localVideoPath: '${tempDir.path}/video.mp4',
            nostrPubkey: _pubkeyA,
          );
          await expectLater(
            () => store.save(upload),
            throwsA(isA<Exception>()),
          );
          expect(store.queuedCount, equals(1));

          // Start a drain while storage is still unavailable.
          final inFlight = store.drainPendingSaves();
          expect(store.isDraining, isTrue);

          // Dispose while the retry is waiting for storage.
          store.disposeStore();
          expect(store.isDisposed, isTrue);

          // The failure must not recreate the entry or arm another timer.
          await inFlight;

          expect(
            store.queuedCount,
            equals(0),
            reason: 'a disposed store must not repopulate its queue',
          );
          expect(
            store.hasScheduledRetry,
            isFalse,
            reason: 'no retry timer may survive disposal',
          );
        },
      );

      test(
        'open() clears the disposed latch so a reused store can queue again',
        () async {
          final store = await _openStore();
          addTearDown(store.disposeStore);

          store.disposeStore();
          expect(store.isDisposed, isTrue);

          // Re-initialising the same instance (the manager's initialize() path)
          // must restore a fully usable store — including the deferred-save
          // queue, which the disposed latch otherwise keeps inert.
          await store.open();
          expect(store.isDisposed, isFalse);
          expect(store.isReady, isTrue);
        },
      );

      test(
        'ensureOpen() does not revive the box after disposeStore()',
        () async {
          final store = await _openStore();
          addTearDown(store.disposeStore);

          store.disposeStore();
          expect(store.isReady, isFalse);

          // A drain can resume through _persist()'s slow path -> ensureOpen()
          // with storage now healthy. ensureOpen() must stay inert: reviving the
          // box would leave a disposed store reporting isReady == true (a live,
          // open box behind a disposed latch). Only open() re-inits.
          await store.ensureOpen();

          expect(
            store.isReady,
            isFalse,
            reason: 'a disposed store must stay inert until open() re-inits it',
          );
          expect(store.isDisposed, isTrue);
        },
      );
    });

    // -----------------------------------------------------------------------
    // getUploadByFilePath
    // -----------------------------------------------------------------------

    group('getUploadByFilePath', () {
      test('returns upload matching the file path', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload = PendingUpload.create(
          localVideoPath: '${tempDir.path}/video.mp4',
          nostrPubkey: _pubkeyA,
        );
        await store.save(upload);

        final result = store.getUploadByFilePath('${tempDir.path}/video.mp4');
        expect(result, isNotNull);
        expect(result!.id, equals(upload.id));
      });

      test('returns null when no upload matches the path', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        expect(store.getUploadByFilePath('/no/such/file.mp4'), isNull);
      });
    });

    // -----------------------------------------------------------------------
    // Owner-scope filtering
    // -----------------------------------------------------------------------

    group('owner-scope filtering', () {
      Future<Map<String, PendingUpload>> seedTwoAccounts(
        PendingUploadStore store,
      ) async {
        final aUpload = PendingUpload.create(
          localVideoPath: '${tempDir.path}/a.mp4',
          nostrPubkey: _pubkeyA,
          title: 'Account A upload',
        );
        final bUpload = PendingUpload.create(
          localVideoPath: '${tempDir.path}/b.mp4',
          nostrPubkey: _pubkeyB,
          title: 'Account B upload',
        );
        // Write directly to the box so both records exist regardless of scope.
        final box = Hive.box<PendingUpload>('pending_uploads');
        await box.put(aUpload.id, aUpload);
        await box.put(bUpload.id, bUpload);
        return {'a': aUpload, 'b': bUpload};
      }

      test(
        'unscoped store returns all uploads regardless of pubkey',
        () async {
          final store = await _openStore();
          addTearDown(store.disposeStore);
          await seedTwoAccounts(store);

          expect(store.pendingUploads, hasLength(2));
        },
      );

      test(
        'scoped store returns only uploads belonging to currentNostrPubkey',
        () async {
          final store = await _openStore(
            scopeUploadsToCurrentUser: true,
            currentNostrPubkey: _pubkeyA,
          );
          addTearDown(store.disposeStore);
          final uploads = await seedTwoAccounts(store);

          final visible = store.pendingUploads;
          expect(visible, hasLength(1));
          expect(visible.single.nostrPubkey, equals(_pubkeyA));

          // get() also respects scope.
          expect(store.getUpload(uploads['a']!.id), isNotNull);
          expect(store.getUpload(uploads['b']!.id), isNull);
        },
      );

      test(
        'scoped store with no current pubkey hides all uploads',
        () async {
          final store = await _openStore(
            scopeUploadsToCurrentUser: true,
          );
          addTearDown(store.disposeStore);
          await seedTwoAccounts(store);

          expect(store.pendingUploads, isEmpty);
        },
      );

      test('getUploadByFilePath obeys scope', () async {
        final store = await _openStore(
          scopeUploadsToCurrentUser: true,
          currentNostrPubkey: _pubkeyA,
        );
        addTearDown(store.disposeStore);
        await seedTwoAccounts(store);

        expect(
          store.getUploadByFilePath('${tempDir.path}/a.mp4'),
          isNotNull,
        );
        expect(
          store.getUploadByFilePath('${tempDir.path}/b.mp4'),
          isNull,
        );
      });

      test('uploadStats reflects only scoped uploads', () async {
        final store = await _openStore(
          scopeUploadsToCurrentUser: true,
          currentNostrPubkey: _pubkeyA,
        );
        addTearDown(store.disposeStore);
        await seedTwoAccounts(store);

        final stats = store.uploadStats;
        expect(stats['total'], equals(1));
      });

      test('uploadsForOwner opens the box and ignores the current '
          'account', () async {
        await _openUploadsBox();
        final store = _newStore(
          scopeUploadsToCurrentUser: true,
          currentNostrPubkey: _pubkeyB,
        );
        addTearDown(store.disposeStore);
        final uploads = await seedTwoAccounts(store);

        final owned = await store.uploadsForOwner(_pubkeyA);

        expect(owned.map((upload) => upload.id), [uploads['a']!.id]);
      });

      test('uploadsForOwner fails until the box opens and then includes '
          'uploads still waiting to be saved', () async {
        var storageAvailable = false;
        final store = _newStore(
          scopeUploadsToCurrentUser: false,
          currentNostrPubkey: null,
          openBox: ({bool forceReinit = false}) =>
              storageAvailable ? _openUploadsBox() : _failingBox(),
        );
        addTearDown(store.disposeStore);
        final stored = PendingUpload.create(
          localVideoPath: '${tempDir.path}/stored.mp4',
          nostrPubkey: _pubkeyA,
        );
        await (await _openUploadsBox()).put(stored.id, stored);
        for (final owner in [_pubkeyA, _pubkeyB]) {
          final upload = PendingUpload.create(
            localVideoPath: '${tempDir.path}/$owner.mp4',
            nostrPubkey: owner,
          );
          await expectLater(store.save(upload), throwsA(isA<Exception>()));
        }

        await expectLater(
          store.uploadsForOwner(_pubkeyA),
          throwsA(isA<UploadStorageUnavailableException>()),
        );

        storageAvailable = true;
        final owned = await store.uploadsForOwner(_pubkeyA);

        expect(owned.map((upload) => upload.localVideoPath), [
          stored.localVideoPath,
          '${tempDir.path}/$_pubkeyA.mp4',
        ]);
      });

      for (final reopenSucceeds in [true, false]) {
        test(
          'owner cleanup sees and retires a retry while its reopen '
          '${reopenSucceeds ? 'succeeds' : 'fails'}',
          () async {
            final gate = Completer<Box<PendingUpload>>();
            var attempts = 0;
            final store = _newStore(
              scopeUploadsToCurrentUser: false,
              currentNostrPubkey: null,
              openBox: ({bool forceReinit = false}) => switch (++attempts) {
                1 || 2 || 3 => _failingBox(),
                4 => gate.future,
                _ => _openUploadsBox(),
              },
            );
            addTearDown(store.disposeStore);
            final departing = PendingUpload.create(
              localVideoPath: '${tempDir.path}/departing.mp4',
              nostrPubkey: _pubkeyA,
            );
            final retained = PendingUpload.create(
              localVideoPath: '${tempDir.path}/retained.mp4',
              nostrPubkey: _pubkeyB,
            );
            final later = PendingUpload.create(
              localVideoPath: '${tempDir.path}/later.mp4',
              nostrPubkey: _pubkeyA,
            );
            for (final upload in [departing, retained, later]) {
              await expectLater(store.save(upload), throwsException);
            }

            final drain = store.drainPendingSaves();
            expect(attempts, 4);
            final owned = await store.uploadsForOwner(_pubkeyA);
            await store.deleteAllForOwner(_pubkeyA);
            if (reopenSucceeds) {
              gate.complete(await _openUploadsBox());
            } else {
              gate.completeError(Exception('storage unavailable'));
            }
            await drain;

            expect(store.getUpload(departing.id), isNull);
            expect(store.getUpload(later.id), isNull);
            expect(store.getUpload(retained.id), isNotNull);
            expect(store.queuedCount, 0);
            expect(store.hasScheduledRetry, isFalse);
            expect(owned.map((upload) => upload.id), [departing.id, later.id]);
          },
        );
      }

      test('uploadsForOwner counts a persisted retry only once', () async {
        var available = false;
        final store = _newStore(
          scopeUploadsToCurrentUser: false,
          currentNostrPubkey: null,
          openBox: ({bool forceReinit = false}) =>
              available ? _openUploadsBox() : _failingBox(),
        );
        addTearDown(store.disposeStore);
        final upload = PendingUpload.create(
          localVideoPath: '${tempDir.path}/pending.mp4',
          nostrPubkey: _pubkeyA,
        );
        await expectLater(store.save(upload), throwsException);
        await (await _openUploadsBox()).put(upload.id, upload);
        available = true;

        expect(store.queuedCount, 1);
        final owned = await store.uploadsForOwner(_pubkeyA);
        expect(store.getUpload(upload.id), isNotNull);
        expect(owned.map((item) => item.id), [upload.id]);
      });

      test('unfinishedUploadsOfAllOwners opens the box and returns every '
          "account's uploads except published ones", () async {
        final box = await _openUploadsBox();
        final store = _newStore(
          scopeUploadsToCurrentUser: true,
          currentNostrPubkey: _pubkeyB,
        );
        addTearDown(store.disposeStore);
        final uploads = await seedTwoAccounts(store);
        final failed = PendingUpload.create(
          localVideoPath: '${tempDir.path}/failed.mp4',
          nostrPubkey: _pubkeyA,
        ).copyWith(status: UploadStatus.failed);
        final published = PendingUpload.create(
          localVideoPath: '${tempDir.path}/published.mp4',
          nostrPubkey: _pubkeyA,
        ).copyWith(status: UploadStatus.published);
        await box.put(failed.id, failed);
        await box.put(published.id, published);

        final unfinished = await store.unfinishedUploadsOfAllOwners();

        expect(
          unfinished.map((upload) => upload.id),
          unorderedEquals([uploads['a']!.id, uploads['b']!.id, failed.id]),
        );
      });

      test('unfinishedUploadsOfAllOwners fails until the box opens and then '
          'includes uploads still waiting to be saved', () async {
        var storageAvailable = false;
        final store = _newStore(
          scopeUploadsToCurrentUser: true,
          currentNostrPubkey: _pubkeyB,
          openBox: ({bool forceReinit = false}) =>
              storageAvailable ? _openUploadsBox() : _failingBox(),
        );
        addTearDown(store.disposeStore);
        final waiting = PendingUpload.create(
          localVideoPath: '${tempDir.path}/waiting.mp4',
          nostrPubkey: _pubkeyA,
        );
        await expectLater(store.save(waiting), throwsA(isA<Exception>()));

        await expectLater(
          store.unfinishedUploadsOfAllOwners(),
          throwsA(isA<UploadStorageUnavailableException>()),
        );

        storageAvailable = true;
        expect(await store.unfinishedUploadsOfAllOwners(), [waiting]);
      });

      test('deleteAllForOwner removes only the requested owner', () async {
        final store = await _openStore(
          scopeUploadsToCurrentUser: true,
          currentNostrPubkey: _pubkeyA,
        );
        addTearDown(store.disposeStore);
        final uploads = await seedTwoAccounts(store);

        final deleted = await store.deleteAllForOwner(_pubkeyA);

        expect(deleted, equals(1));
        expect(store.getUpload(uploads['a']!.id), isNull);

        final box = Hive.box<PendingUpload>('pending_uploads');
        expect(box.get(uploads['b']!.id), isNotNull);
        expect(box.values.map((upload) => upload.nostrPubkey), [_pubkeyB]);
      });

      test(
        'deleteAllForOwner purges queued saves for the requested owner',
        () async {
          final store = _newStore(
            scopeUploadsToCurrentUser: false,
            currentNostrPubkey: null,
            openBox: _failingBox,
          );
          addTearDown(store.disposeStore);

          final uploadA = PendingUpload.create(
            localVideoPath: '${tempDir.path}/a.mp4',
            nostrPubkey: _pubkeyA,
          );
          final uploadB = PendingUpload.create(
            localVideoPath: '${tempDir.path}/b.mp4',
            nostrPubkey: _pubkeyB,
          );

          await expectLater(
            () => store.save(uploadA),
            throwsA(isA<Exception>()),
          );
          await expectLater(
            () => store.save(uploadB),
            throwsA(isA<Exception>()),
          );
          expect(store.queuedCount, equals(2));

          final deleted = await store.deleteAllForOwner(_pubkeyA);

          expect(deleted, equals(0));
          expect(store.queuedCount, equals(1));
        },
      );
    });

    // -----------------------------------------------------------------------
    // findReusableUpload
    // -----------------------------------------------------------------------

    group('findReusableUpload', () {
      late File videoFile;

      setUp(() {
        videoFile = File('${tempDir.path}/video.mp4')
          ..writeAsBytesSync(List<int>.generate(32, (i) => i));
      });

      test('returns upload in uploading status with matching path', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload =
            PendingUpload.create(
              localVideoPath: videoFile.path,
              nostrPubkey: _pubkeyA,
            ).copyWith(
              status: UploadStatus.uploading,
              resumableSession: const BlossomResumableUploadSession(
                uploadId: 'up_1',
                uploadUrl: 'https://upload.divine.video/sessions/up_1',
                chunkSize: 8,
                nextOffset: 8,
              ),
            );
        await store.save(upload);

        final result = store.findReusableUpload(videoFile.path);
        expect(result, isNotNull);
        expect(result!.id, equals(upload.id));
      });

      test('returns publishable readyToPublish upload', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload =
            PendingUpload.create(
              localVideoPath: videoFile.path,
              nostrPubkey: _pubkeyA,
            ).copyWith(
              status: UploadStatus.readyToPublish,
              videoId: 'ready-video-id',
              cdnUrl: 'https://media.divine.video/ready-video',
              thumbnailPath: 'https://media.divine.video/ready-video-thumb.jpg',
            );
        await store.save(upload);

        final result = store.findReusableUpload(videoFile.path);
        expect(result, isNotNull);
        expect(result!.status, equals(UploadStatus.readyToPublish));
      });

      test('skips readyToPublish upload without HTTP thumbnail', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload =
            PendingUpload.create(
              localVideoPath: videoFile.path,
              nostrPubkey: _pubkeyA,
            ).copyWith(
              status: UploadStatus.readyToPublish,
              videoId: 'ready-video-id',
              cdnUrl: 'https://media.divine.video/ready-video',
              // thumbnailPath intentionally omitted → not publishable
            );
        await store.save(upload);

        expect(store.findReusableUpload(videoFile.path), isNull);
      });

      test('skips failed upload with no resumable session', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload = PendingUpload.create(
          localVideoPath: videoFile.path,
          nostrPubkey: _pubkeyA,
        ).copyWith(status: UploadStatus.failed);
        await store.save(upload);

        expect(store.findReusableUpload(videoFile.path), isNull);
      });

      test('returns failed upload that has a resumable session', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload =
            PendingUpload.create(
              localVideoPath: videoFile.path,
              nostrPubkey: _pubkeyA,
            ).copyWith(
              status: UploadStatus.failed,
              resumableSession: const BlossomResumableUploadSession(
                uploadId: 'up_2',
                uploadUrl: 'https://upload.divine.video/sessions/up_2',
                chunkSize: 8,
                nextOffset: 0,
              ),
            );
        await store.save(upload);

        final result = store.findReusableUpload(videoFile.path);
        expect(result, isNotNull);
      });

      test(
        'an exhausted session does not hide an older publishable upload',
        () async {
          final store = await _openStore();
          addTearDown(store.disposeStore);
          final ready = PendingUpload(
            id: 'ready',
            localVideoPath: videoFile.path,
            nostrPubkey: _pubkeyA,
            createdAt: DateTime.utc(2026),
            status: UploadStatus.readyToPublish,
            retryCount: 3,
            videoId: 'ready-video',
            cdnUrl: 'https://media.example.com/video.mp4',
            thumbnailPath: 'https://media.example.com/thumb.jpg',
          );
          await store.save(ready);
          await store.save(
            PendingUpload(
              id: 'failed',
              localVideoPath: videoFile.path,
              nostrPubkey: _pubkeyA,
              createdAt: DateTime.utc(2026, 1, 2),
              status: UploadStatus.failed,
              retryCount: 3,
              resumableSession: const BlossomResumableUploadSession(
                uploadId: 'up_2',
                uploadUrl: 'https://upload.example.com/sessions/up_2',
                chunkSize: 8,
                nextOffset: 8,
              ),
            ),
          );

          expect(store.findReusableUpload(videoFile.path)?.id, ready.id);
        },
      );

      test('skips pending and published uploads', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        for (final status in [
          UploadStatus.pending,
          UploadStatus.published,
          UploadStatus.paused,
        ]) {
          final box = Hive.box<PendingUpload>('pending_uploads');
          await box.clear();

          final upload = PendingUpload.create(
            localVideoPath: videoFile.path,
            nostrPubkey: _pubkeyA,
          ).copyWith(status: status);
          await box.put(upload.id, upload);

          expect(
            store.findReusableUpload(videoFile.path),
            isNull,
            reason: 'Expected null for status $status',
          );
        }
      });

      test('returns null when path does not match', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload = PendingUpload.create(
          localVideoPath: videoFile.path,
          nostrPubkey: _pubkeyA,
        ).copyWith(status: UploadStatus.uploading);
        await store.save(upload);

        expect(store.findReusableUpload('/other/path.mp4'), isNull);
      });
    });

    // -----------------------------------------------------------------------
    // cleanupCompletedUploads
    // -----------------------------------------------------------------------

    group('cleanupCompletedUploads', () {
      test('removes published uploads immediately', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final upload =
            PendingUpload.create(
              localVideoPath: '${tempDir.path}/pub.mp4',
              nostrPubkey: _pubkeyA,
            ).copyWith(
              status: UploadStatus.published,
              completedAt: DateTime.now(),
            );
        await store.save(upload);
        expect(store.length, equals(1));

        await store.cleanupCompletedUploads();
        expect(store.length, equals(0));
      });

      test(
        'removes failed upload whose video file no longer exists',
        () async {
          final store = await _openStore();
          addTearDown(store.disposeStore);

          // Path points to a non-existent file.
          final upload = PendingUpload.create(
            localVideoPath: '${tempDir.path}/gone.mp4',
            nostrPubkey: _pubkeyA,
          ).copyWith(status: UploadStatus.failed);
          await store.save(upload);
          expect(store.length, equals(1));

          await store.cleanupCompletedUploads();
          expect(store.length, equals(0));
        },
      );

      test('keeps failed upload whose file still exists', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final videoFile = File('${tempDir.path}/keep.mp4')
          ..writeAsBytesSync([0]);
        final upload = PendingUpload.create(
          localVideoPath: videoFile.path,
          nostrPubkey: _pubkeyA,
        ).copyWith(status: UploadStatus.failed);
        await store.save(upload);

        await store.cleanupCompletedUploads();
        expect(store.length, equals(1));
      });

      test('operates on all uploads (not just owner-scoped)', () async {
        final store = await _openStore(
          scopeUploadsToCurrentUser: true,
          currentNostrPubkey: _pubkeyA,
        );
        addTearDown(store.disposeStore);

        // Record belonging to pubkeyB – outside owner scope.
        final otherPublished =
            PendingUpload.create(
              localVideoPath: '${tempDir.path}/other_pub.mp4',
              nostrPubkey: _pubkeyB,
            ).copyWith(
              status: UploadStatus.published,
              completedAt: DateTime.now(),
            );
        final box = Hive.box<PendingUpload>('pending_uploads');
        await box.put(otherPublished.id, otherPublished);

        await store.cleanupCompletedUploads();
        // Should be removed even though it belongs to pubkeyB.
        expect(store.length, equals(0));
      });
    });

    // -----------------------------------------------------------------------
    // cleanupProblematicUploads
    // -----------------------------------------------------------------------

    group('cleanupProblematicUploads', () {
      test(
        'moves readyToPublish without required CDN fields to failed',
        () async {
          final store = await _openStore();
          addTearDown(store.disposeStore);

          // Missing videoId / cdnUrl → not publishable.
          final stuck = PendingUpload.create(
            localVideoPath: '${tempDir.path}/stuck.mp4',
            nostrPubkey: _pubkeyA,
          ).copyWith(status: UploadStatus.readyToPublish);
          await store.save(stuck);

          await store.cleanupProblematicUploads();

          final afterClean = store.getUpload(stuck.id);
          expect(afterClean, isNotNull);
          expect(afterClean!.status, equals(UploadStatus.failed));
        },
      );

      test('leaves publishable readyToPublish uploads untouched', () async {
        final store = await _openStore();
        addTearDown(store.disposeStore);

        final good =
            PendingUpload.create(
              localVideoPath: '${tempDir.path}/good.mp4',
              nostrPubkey: _pubkeyA,
            ).copyWith(
              status: UploadStatus.readyToPublish,
              videoId: 'vid-123',
              cdnUrl: 'https://media.divine.video/vid-123',
              thumbnailPath: 'https://media.divine.video/vid-123-thumb.jpg',
            );
        await store.save(good);

        await store.cleanupProblematicUploads();

        final afterClean = store.getUpload(good.id);
        expect(afterClean!.status, equals(UploadStatus.readyToPublish));
      });

      test('respects owner scope (only fixes visible uploads)', () async {
        final store = await _openStore(
          scopeUploadsToCurrentUser: true,
          currentNostrPubkey: _pubkeyA,
        );
        addTearDown(store.disposeStore);

        // Stuck record for pubkeyB – outside scope.
        final stuckB = PendingUpload.create(
          localVideoPath: '${tempDir.path}/stuck_b.mp4',
          nostrPubkey: _pubkeyB,
        ).copyWith(status: UploadStatus.readyToPublish);
        final box = Hive.box<PendingUpload>('pending_uploads');
        await box.put(stuckB.id, stuckB);

        await store.cleanupProblematicUploads();

        // Should remain readyToPublish (outside scope, not touched).
        final afterClean = box.get(stuckB.id);
        expect(afterClean!.status, equals(UploadStatus.readyToPublish));
      });
    });
  });
}
