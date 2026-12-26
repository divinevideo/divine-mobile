import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/constants/storage_cache_constants.dart';
import 'package:openvine/models/clip_trash_usage.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/storage_footprint.dart';
import 'package:openvine/services/cache_recovery_service.dart';
import 'package:openvine/services/device_storage_service.dart';
import 'package:openvine/services/storage_management_service.dart';

part 'storage_state.dart';

/// Drives the settings "Storage" screens: reports what the caches and the
/// user's own content hold, frees the caches and the media nothing references
/// any more in one go, empties the trash, sets the video-cache budget, audits
/// the clip library for broken entries, and runs the last-resort repair wipe
/// for a corrupted install.
class StorageCubit extends Cubit<StorageState>
    with CloseGuardedEmit<StorageState> {
  /// Creates a cubit backed by [service] and loads the current cache size.
  ///
  /// [recoverAllCaches] must be injected by a screen that exposes repair so
  /// every disposable database table participates. When it is absent, repair
  /// fails closed instead of running an incomplete static wipe.
  ///
  /// [readDeviceStorage] reads the phone's capacity and free space alongside
  /// the caches. Screens that do not show the phone leave it out.
  StorageCubit({
    required StorageManagementService service,
    Future<bool> Function()? recoverAllCaches,
    Future<int> Function() measureRecoveryFootprint =
        CacheRecoveryService.cacheSizeBytes,
    Future<DeviceStorageSpace?> Function()? readDeviceStorage,
  }) : _service = service,
       _recoverAllCaches = recoverAllCaches,
       _measureRecoveryFootprint = measureRecoveryFootprint,
       _readDeviceStorage = readDeviceStorage,
       super(const StorageState());

  final StorageManagementService _service;
  final Future<bool> Function()? _recoverAllCaches;
  final Future<int> Function() _measureRecoveryFootprint;
  final Future<DeviceStorageSpace?> Function()? _readDeviceStorage;

  /// Measures everything the Storage screen shows: the caches, the user's own
  /// content, the trash and the clip library's health.
  Future<void> loadAll() async {
    await Future.wait([
      loadCacheSize(),
      loadDocumentsUsage(),
      _measureTrash(),
      scanLibrary(),
    ]);
  }

  /// Measures again after a screen that can change the usage closed, keeping
  /// the last figures on screen instead of flashing back to "Measuring…".
  Future<void> refresh() async {
    await Future.wait([
      _measureCache(),
      _measureDocuments(),
      _measureTrash(),
      scanLibrary(),
    ]);
  }

  /// Loads the current clearable cache size and configured limit.
  Future<void> loadCacheSize() async {
    // Read the persisted limit up front — a cheap in-memory prefs read that
    // can't fail — so a size-measurement failure below still leaves the slider
    // on the user's saved budget instead of resetting it to the default.
    emit(
      state.copyWith(
        cacheStatus: StorageCacheStatus.loading,
        videoCacheLimitBytes: _service.videoCacheLimitBytes(),
        videoCacheLimitAutomatic: _service.isVideoCacheLimitAutomatic(),
      ),
    );
    await _measureCache();
  }

  /// Measures the caches without announcing a load first.
  Future<void> _measureCache() async {
    try {
      await _emitCacheUsage();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(cacheStatus: StorageCacheStatus.failure));
    }
  }

  /// Measures the caches and the phone's free space, and emits them with the
  /// limit in force. Emitted together so the overview's bar does not redraw
  /// once for the caches and again for the phone.
  Future<void> _emitCacheUsage() async {
    final deviceRead = _deviceStorage();
    final usage = await _service.cacheUsage();
    final device = await deviceRead;
    emitIfOpen(
      state.copyWith(
        cacheStatus: StorageCacheStatus.ready,
        cacheSizeBytes: usage.totalBytes,
        cacheUsage: usage,
        deviceStorage: device,
        videoCacheLimitBytes: _service.videoCacheLimitBytes(),
        videoCacheLimitAutomatic: _service.isVideoCacheLimitAutomatic(),
      ),
    );
  }

  /// The phone's capacity and free space, or null when it is not read here or
  /// the reading fails.
  Future<DeviceStorageSpace?> _deviceStorage() async {
    final read = _readDeviceStorage;
    if (read == null) return null;
    try {
      return await read();
    } on Exception {
      // The phone's figures are optional: without them the overview shows
      // Divine's own usage alone, so a failed reading is not an error here.
      return null;
    }
  }

  /// Measures the documents directory: what the user's clips, drafts and
  /// sounds own, and how much sits in files no row references.
  ///
  /// Separate from [loadCacheSize] so a database failure here leaves the cache
  /// figures usable, and the other way round.
  Future<void> loadDocumentsUsage() async {
    emit(state.copyWith(contentStatus: StorageContentStatus.loading));
    await _measureDocuments();
  }

  /// Measures the documents directory without announcing a load first.
  Future<void> _measureDocuments() async {
    try {
      final usage = await _service.documentsUsage();
      emitIfOpen(
        state.copyWith(
          contentStatus: StorageContentStatus.ready,
          documentsUsage: usage,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(contentStatus: StorageContentStatus.failure));
    }
  }

  /// Measures the trash of every account. The screen offers to empty the trash
  /// only once there is a figure, so a failed reading keeps the last one.
  Future<void> _measureTrash() async {
    try {
      final usage = await _service.trashUsage();
      emitIfOpen(state.copyWith(trashUsage: usage));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }

  /// Reflects a slider drag without persisting — keeps the label live while
  /// the user is still choosing.
  void previewVideoCacheLimit(int bytes) =>
      emit(state.copyWith(videoCacheLimitBytes: bytes));

  /// Persists the chosen [bytes] limit, applies it, and refreshes the size
  /// (the cache may have been trimmed). Surfaces a busy status while the
  /// forced trim + re-measure runs so the stale size can't be acted on.
  Future<void> commitVideoCacheLimit(int bytes) async {
    emit(
      state.copyWith(
        cacheStatus: StorageCacheStatus.loading,
        videoCacheLimitBytes: bytes,
        videoCacheLimitAutomatic: false,
      ),
    );
    try {
      await _service.setVideoCacheLimit(bytes);
      await _emitCacheUsage();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(cacheStatus: StorageCacheStatus.failure));
    }
  }

  /// Switches the video cache between sizing itself to the disk and a size
  /// the user picks.
  ///
  /// Turning [automatic] off fixes the budget in force, raised to
  /// [kCacheLimitMinBytes] when automatic sizing had shrunk it below the
  /// slider's range.
  Future<void> setVideoCacheLimitAutomatic({required bool automatic}) async {
    if (!automatic) {
      final bytes = state.videoCacheLimitBytes.clamp(
        kCacheLimitMinBytes,
        kCacheLimitMaxBytes,
      );
      return commitVideoCacheLimit(bytes);
    }
    emit(
      state.copyWith(
        cacheStatus: StorageCacheStatus.loading,
        videoCacheLimitAutomatic: true,
      ),
    );
    try {
      await _service.useAutomaticVideoCacheLimit();
      await _emitCacheUsage();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      // The switch flipped ahead of the service; show where it really is.
      emitIfOpen(
        state.copyWith(
          cacheStatus: StorageCacheStatus.failure,
          videoCacheLimitBytes: _service.videoCacheLimitBytes(),
          videoCacheLimitAutomatic: _service.isVideoCacheLimitAutomatic(),
        ),
      );
    }
  }

  /// Clears the caches and deletes the leftover files [loadDocumentsUsage]
  /// found, then re-measures both so the readout shows what was actually
  /// freed. Neither touches a clip, draft, pending upload or unclaimed camera
  /// recording.
  Future<void> freeUpSpace() async {
    if (state.isFreeingSpace) return;
    final before = state.reclaimableBytes;
    final removeLeftovers = state.documentsUsage.orphanedFileCount > 0;
    emit(state.copyWith(freeUpStatus: StorageFreeUpStatus.freeing));
    var succeeded = true;
    try {
      await _service.clearCaches();
      if (removeLeftovers) await _service.removeOrphanedFiles();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      succeeded = false;
    }
    // Re-measure after a failure too: part of the space may be free already.
    await Future.wait([_measureCache(), _measureDocuments()]);
    final freed = before - state.reclaimableBytes;
    emitIfOpen(
      state.copyWith(
        freeUpStatus: succeeded
            ? StorageFreeUpStatus.freed
            : StorageFreeUpStatus.failure,
        freedBytes: freed < 0 ? 0 : freed,
      ),
    );
  }

  /// Permanently deletes the trashed clips of every account, then re-measures
  /// so the readout shows what was actually freed.
  Future<void> emptyTrash() async {
    if (state.isFreeingSpace || state.trashUsage.clipCount == 0) return;
    final before = state.documentsUsage.totalBytes;
    emit(state.copyWith(trashStatus: StorageTrashStatus.emptying));
    var succeeded = true;
    try {
      await _service.emptyTrash();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      succeeded = false;
    }
    await Future.wait([_measureDocuments(), _measureTrash()]);
    final freed = before - state.documentsUsage.totalBytes;
    emitIfOpen(
      state.copyWith(
        trashStatus: succeeded
            ? StorageTrashStatus.emptied
            : StorageTrashStatus.failure,
        freedBytes: freed < 0 ? 0 : freed,
      ),
    );
  }

  /// Deletes the camera recordings no clip, draft or pending upload uses, then
  /// re-measures the documents directory.
  ///
  /// Kept out of [freeUpSpace]: they are original footage, and Clip recovery
  /// can still restore the takes among them, so removing them is a separate,
  /// explicit choice.
  Future<void> removeUnclaimedRecordings() async {
    if (state.recordingsStatus == StorageRecordingsStatus.removing) return;
    if (state.documentsUsage.unclaimedRecordingCount == 0) return;
    emit(state.copyWith(recordingsStatus: StorageRecordingsStatus.removing));
    var succeeded = true;
    try {
      await _service.removeUnclaimedRecordings();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      succeeded = false;
    }
    // Re-measure after a failure too: some recordings may be gone already.
    await _measureDocuments();
    // The service skips a file it cannot delete, so only an empty re-count
    // proves every recording is gone.
    final allGone =
        succeeded && state.documentsUsage.unclaimedRecordingCount == 0;
    emitIfOpen(
      state.copyWith(
        recordingsStatus: allGone
            ? StorageRecordingsStatus.removed
            : StorageRecordingsStatus.failure,
      ),
    );
  }

  /// Scans the clip library for clips whose backing file is missing.
  Future<void> scanLibrary() async {
    emit(state.copyWith(libraryStatus: StorageLibraryStatus.scanning));
    try {
      final broken = await _service.findBrokenClips();
      emitIfOpen(
        state.copyWith(
          libraryStatus: StorageLibraryStatus.scanned,
          brokenClips: broken,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(libraryStatus: StorageLibraryStatus.failure));
    }
  }

  /// Measures everything a repair wipe would clear — Hive boxes, Application
  /// Support, temp and cache directories — which is a superset of the media
  /// cache [loadCacheSize] reports.
  ///
  /// A measurement failure falls back to [StorageRecoveryStatus.idle] rather
  /// than `failure`: the size is decoration on the confirmation sheet, and
  /// `failure` is what the UI renders when the wipe itself went wrong.
  ///
  /// The screen fires this unawaited alongside the confirmation sheet, so a
  /// slow walk can land after the page popped or after the user already
  /// confirmed. Both results are discarded rather than emitted over a wipe
  /// that has since started.
  Future<void> loadRecoveryFootprint() async {
    emit(state.copyWith(recoveryStatus: StorageRecoveryStatus.measuring));
    try {
      final footprint = await _measureRecoveryFootprint();
      if (_measurementSuperseded) return;
      emit(
        state.copyWith(
          recoveryStatus: StorageRecoveryStatus.measured,
          recoveryFootprintBytes: footprint,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      if (_measurementSuperseded) return;
      emit(state.copyWith(recoveryStatus: StorageRecoveryStatus.idle));
    }
  }

  /// Whether an in-flight measurement has been outlived by its screen or
  /// overtaken by the wipe it was measuring for.
  bool get _measurementSuperseded =>
      isClosed || state.recoveryStatus != StorageRecoveryStatus.measuring;

  /// Wipes the app's caches and databases to recover from corruption. The
  /// durable database directory is preserved by [CacheRecoveryService]; the
  /// user still has to restart the app afterwards.
  ///
  /// The wipe takes seconds and the user can navigate back while it runs, so
  /// the outcome is dropped if the screen closed the cubit first.
  Future<void> recoverFromCorruptedCache() async {
    emit(state.copyWith(recoveryStatus: StorageRecoveryStatus.recovering));
    try {
      final recoverAllCaches = _recoverAllCaches;
      if (recoverAllCaches == null) {
        throw StateError('Cache recovery was not configured for this screen');
      }
      final succeeded = await recoverAllCaches();
      if (isClosed) return;
      emit(
        state.copyWith(
          recoveryStatus: succeeded
              ? StorageRecoveryStatus.recovered
              : StorageRecoveryStatus.failure,
          recoveryFootprintBytes: 0,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      emit(state.copyWith(recoveryStatus: StorageRecoveryStatus.failure));
    }
  }

  /// Measures every directory the app writes to for the developer diagnostic.
  ///
  /// Unlike [loadCacheSize], this includes what no in-app action can reclaim —
  /// the documents directory and the durable database — which is the whole
  /// point: it answers where an unexplained OS-reported footprint sits.
  ///
  /// The walk takes seconds on a large install and the user can navigate away
  /// while it runs, so the result is dropped if the cubit closed first.
  Future<void> measureFootprint() async {
    emit(state.copyWith(footprintStatus: StorageFootprintStatus.measuring));
    try {
      final footprint = await _service.measureFootprint();
      if (isClosed) return;
      emit(
        state.copyWith(
          footprintStatus: StorageFootprintStatus.measured,
          footprint: footprint,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      emit(state.copyWith(footprintStatus: StorageFootprintStatus.failure));
    }
  }

  /// Removes the broken clips found by [scanLibrary].
  Future<void> removeBrokenClips() async {
    if (state.brokenClips.isEmpty) return;
    emit(state.copyWith(libraryStatus: StorageLibraryStatus.cleaning));
    try {
      await _service.removeBrokenClips(state.brokenClips);
      emitIfOpen(
        state.copyWith(
          libraryStatus: StorageLibraryStatus.cleaned,
          brokenClips: const [],
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(libraryStatus: StorageLibraryStatus.failure));
    }
  }
}
