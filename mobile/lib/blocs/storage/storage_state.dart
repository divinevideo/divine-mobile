part of 'storage_cubit.dart';

/// Lifecycle of the cache section.
enum StorageCacheStatus {
  /// Not loaded yet.
  initial,

  /// Computing the current cache size.
  loading,

  /// Size known and idle.
  ready,

  /// The last cache operation failed.
  failure,
}

/// Lifecycle of the "your content" section — the documents directory split
/// into what the user's clips, drafts and sounds own and what nothing
/// references any more.
enum StorageContentStatus {
  /// Not measured yet.
  initial,

  /// Walking the documents directory and checking references.
  loading,

  /// Usage known and idle; see [StorageState.documentsUsage].
  ready,

  /// The last measurement failed.
  failure,
}

/// Lifecycle of "Free up space", which clears the caches and the leftover
/// files nothing references in one go.
enum StorageFreeUpStatus {
  /// Nothing in flight.
  idle,

  /// Clearing and re-measuring.
  freeing,

  /// Finished; see [StorageState.freedBytes]. Distinct from [idle] so the UI
  /// can confirm the result once.
  freed,

  /// Clearing failed. The usage was still re-measured.
  failure,
}

/// Lifecycle of removing the camera recordings no clip or draft uses.
enum StorageRecordingsStatus {
  /// Nothing in flight.
  idle,

  /// Deleting the recordings and re-measuring.
  removing,

  /// Finished. Distinct from [idle] so the UI can confirm the result once.
  removed,

  /// Deleting failed. The usage was still re-measured.
  failure,
}

/// Lifecycle of emptying the trash of every account on this device.
enum StorageTrashStatus {
  /// Nothing in flight.
  idle,

  /// Deleting the trashed clips and re-measuring.
  emptying,

  /// Finished; see [StorageState.freedBytes]. Distinct from [idle] so the UI
  /// can confirm the result once.
  emptied,

  /// Emptying failed. The usage was still re-measured.
  failure,
}

/// Lifecycle of the clip-library audit section.
enum StorageLibraryStatus {
  /// Not scanned yet.
  idle,

  /// A scan is running.
  scanning,

  /// Scan complete; see [StorageState.brokenClips].
  scanned,

  /// Removing the broken clips.
  cleaning,

  /// Broken clips removed.
  cleaned,

  /// The last library operation failed.
  failure,
}

/// Lifecycle of the repair-install section.
enum StorageRecoveryStatus {
  /// Nothing in flight. Also where a failed measurement lands — the footprint
  /// is decoration on the confirmation sheet, so losing it hides the size line
  /// instead of claiming the reset itself failed.
  idle,

  /// Measuring the total on-disk footprint.
  measuring,

  /// Footprint known and idle; see [StorageState.recoveryFootprintBytes].
  measured,

  /// A full recovery wipe is running.
  recovering,

  /// The wipe finished; the app needs a restart.
  recovered,

  /// The wipe failed.
  failure,
}

/// Lifecycle of the developer footprint diagnostic.
enum StorageFootprintStatus {
  /// Not measured yet.
  idle,

  /// Walking every directory the app writes to.
  measuring,

  /// Footprint known; see [StorageState.footprint].
  measured,

  /// The measurement failed.
  failure,
}

/// State for the settings "Storage" screen.
class StorageState extends Equatable {
  /// Creates a state.
  const StorageState({
    this.cacheStatus = StorageCacheStatus.initial,
    this.cacheSizeBytes = 0,
    this.cacheUsage = CacheUsage.empty,
    this.videoCacheLimitBytes = kCacheLimitDefaultBytes,
    this.videoCacheLimitAutomatic = true,
    this.deviceStorage,
    this.contentStatus = StorageContentStatus.initial,
    this.documentsUsage = DocumentsUsage.empty,
    this.freeUpStatus = StorageFreeUpStatus.idle,
    this.freedBytes = 0,
    this.recordingsStatus = StorageRecordingsStatus.idle,
    this.trashStatus = StorageTrashStatus.idle,
    this.trashUsage = ClipTrashUsage.empty,
    this.libraryStatus = StorageLibraryStatus.idle,
    this.brokenClips = const [],
    this.recoveryStatus = StorageRecoveryStatus.idle,
    this.recoveryFootprintBytes = 0,
    this.footprintStatus = StorageFootprintStatus.idle,
    this.footprint = StorageFootprint.empty,
  });

  /// Lifecycle of the cache section.
  final StorageCacheStatus cacheStatus;

  /// Bytes currently held by the clearable caches.
  final int cacheSizeBytes;

  /// Clearable cache usage split by category and matching budget.
  final CacheUsage cacheUsage;

  /// The maximum video-cache size in force, in bytes: the size the user
  /// fixed, or the one automatic sizing chose for the disk.
  final int videoCacheLimitBytes;

  /// Whether the video cache sizes itself to the disk rather than to a size
  /// the user fixed.
  final bool videoCacheLimitAutomatic;

  /// The phone's capacity and free space, read with the caches, or null where
  /// the platform does not report it. A failed later reading keeps this one.
  final DeviceStorageSpace? deviceStorage;

  /// Whether automatic sizing has shrunk the video cache below its usual
  /// size because the disk is filling up.
  bool get videoCacheShrunkForLowSpace =>
      videoCacheLimitAutomatic &&
      videoCacheLimitBytes < kCacheLimitDefaultBytes;

  /// Lifecycle of the "your content" section.
  final StorageContentStatus contentStatus;

  /// The documents directory split into the user's content and the files
  /// nothing references any more.
  final DocumentsUsage documentsUsage;

  /// Lifecycle of "Free up space".
  final StorageFreeUpStatus freeUpStatus;

  /// Bytes the last "Free up space" or emptied trash released.
  final int freedBytes;

  /// Whether "Free up space" or emptying the trash is running. Only one of
  /// them runs at a time, so each reports what it freed itself.
  bool get isFreeingSpace =>
      freeUpStatus == StorageFreeUpStatus.freeing ||
      trashStatus == StorageTrashStatus.emptying;

  /// Whether both the caches and the documents directory have been measured,
  /// successfully or not.
  bool get usageMeasured =>
      (cacheStatus == StorageCacheStatus.ready ||
          cacheStatus == StorageCacheStatus.failure) &&
      (contentStatus == StorageContentStatus.ready ||
          contentStatus == StorageContentStatus.failure);

  /// Everything the app keeps on disk that this screen accounts for: the
  /// clearable caches plus the user's own content and leftover files.
  int get totalUsageBytes => cacheSizeBytes + documentsUsage.totalBytes;

  /// What "Free up space" can release: the caches and the leftover files.
  /// Unclaimed recordings are not part of it.
  int get reclaimableBytes => cacheSizeBytes + documentsUsage.orphanedBytes;

  /// What "Free up space" leaves alone: the user's content, including the
  /// camera recordings no clip or draft uses any more.
  int get keptBytes =>
      documentsUsage.contentBytes + documentsUsage.unclaimedRecordingBytes;

  /// Lifecycle of removing the unclaimed camera recordings.
  final StorageRecordingsStatus recordingsStatus;

  /// Lifecycle of emptying the trash.
  final StorageTrashStatus trashStatus;

  /// What the trash of every account on this device holds. Its bytes are part
  /// of [keptBytes].
  final ClipTrashUsage trashUsage;

  /// Lifecycle of the clip-library audit section.
  final StorageLibraryStatus libraryStatus;

  /// Library clips whose backing file is missing (populated after a scan).
  final List<DivineVideoClip> brokenClips;

  /// Lifecycle of the repair-install section.
  final StorageRecoveryStatus recoveryStatus;

  /// Total bytes a repair wipe would clear, or zero while unmeasured.
  final int recoveryFootprintBytes;

  /// Lifecycle of the developer footprint diagnostic.
  final StorageFootprintStatus footprintStatus;

  /// Every directory the app writes to, measured on demand.
  final StorageFootprint footprint;

  /// Returns a copy with the given fields replaced.
  StorageState copyWith({
    StorageCacheStatus? cacheStatus,
    int? cacheSizeBytes,
    CacheUsage? cacheUsage,
    int? videoCacheLimitBytes,
    bool? videoCacheLimitAutomatic,
    DeviceStorageSpace? deviceStorage,
    StorageContentStatus? contentStatus,
    DocumentsUsage? documentsUsage,
    StorageFreeUpStatus? freeUpStatus,
    int? freedBytes,
    StorageRecordingsStatus? recordingsStatus,
    StorageTrashStatus? trashStatus,
    ClipTrashUsage? trashUsage,
    StorageLibraryStatus? libraryStatus,
    List<DivineVideoClip>? brokenClips,
    StorageRecoveryStatus? recoveryStatus,
    int? recoveryFootprintBytes,
    StorageFootprintStatus? footprintStatus,
    StorageFootprint? footprint,
  }) {
    return StorageState(
      cacheStatus: cacheStatus ?? this.cacheStatus,
      cacheSizeBytes: cacheSizeBytes ?? this.cacheSizeBytes,
      cacheUsage: cacheUsage ?? this.cacheUsage,
      videoCacheLimitBytes: videoCacheLimitBytes ?? this.videoCacheLimitBytes,
      videoCacheLimitAutomatic:
          videoCacheLimitAutomatic ?? this.videoCacheLimitAutomatic,
      deviceStorage: deviceStorage ?? this.deviceStorage,
      contentStatus: contentStatus ?? this.contentStatus,
      documentsUsage: documentsUsage ?? this.documentsUsage,
      freeUpStatus: freeUpStatus ?? this.freeUpStatus,
      freedBytes: freedBytes ?? this.freedBytes,
      recordingsStatus: recordingsStatus ?? this.recordingsStatus,
      trashStatus: trashStatus ?? this.trashStatus,
      trashUsage: trashUsage ?? this.trashUsage,
      libraryStatus: libraryStatus ?? this.libraryStatus,
      brokenClips: brokenClips ?? this.brokenClips,
      recoveryStatus: recoveryStatus ?? this.recoveryStatus,
      recoveryFootprintBytes:
          recoveryFootprintBytes ?? this.recoveryFootprintBytes,
      footprintStatus: footprintStatus ?? this.footprintStatus,
      footprint: footprint ?? this.footprint,
    );
  }

  @override
  List<Object?> get props => [
    cacheStatus,
    cacheSizeBytes,
    cacheUsage,
    videoCacheLimitBytes,
    videoCacheLimitAutomatic,
    deviceStorage,
    contentStatus,
    documentsUsage,
    freeUpStatus,
    freedBytes,
    recordingsStatus,
    trashStatus,
    trashUsage,
    libraryStatus,
    brokenClips,
    recoveryStatus,
    recoveryFootprintBytes,
    footprintStatus,
    footprint,
  ];
}
