// ABOUTME: Plain data passed between the library backup service, its cubit and
// ABOUTME: the isolate that writes or reads the archive.

import 'package:equatable/equatable.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';

/// Keys and values of the JSON records a library backup holds.
abstract final class LibraryBackupRecord {
  /// Every record names its kind under this key.
  static const String type = 'type';

  /// The first record: what the backup holds, for progress and the summary.
  static const String summaryType = 'summary';

  /// The account's clip categories.
  static const String categoriesType = 'categories';

  /// One library clip.
  static const String clipType = 'clip';

  /// One draft.
  static const String draftType = 'draft';

  /// A summary's clip count.
  static const String clipCount = 'clips';

  /// A summary's draft count.
  static const String draftCount = 'drafts';

  /// A summary's total bytes of file content.
  static const String totalBytes = 'bytes';

  /// The categories of a categories record.
  static const String categories = 'categories';

  /// A clip record's serialized clip.
  static const String clip = 'clip';

  /// A draft record's serialized draft.
  static const String draft = 'draft';

  /// The category a clip record was filed under, by its id in the backup.
  static const String categoryId = 'categoryId';

  /// When a clip record was archived, or absent while it is active.
  static const String archivedAt = 'archivedAt';

  /// The archive paths of the files a clip or draft record needs.
  static const String files = 'files';
}

/// One file a backup carries.
class LibraryBackupFile extends Equatable {
  /// Creates a file entry.
  const LibraryBackupFile({
    required this.archivePath,
    required this.localPath,
    required this.size,
  });

  /// Where the file lives below the documents directory, with `/` between
  /// segments. A restore writes it to the same place on the other device.
  final String archivePath;

  /// The file on this device.
  final String localPath;

  /// Its size when the backup was planned.
  final int size;

  @override
  List<Object?> get props => [archivePath, localPath, size];
}

/// Everything one backup will hold: its JSON records in order and the files
/// they need.
class LibraryBackupContents extends Equatable {
  /// Creates the contents.
  const LibraryBackupContents({
    required this.records,
    required this.files,
    required this.clipCount,
    required this.draftCount,
  });

  /// The JSON records, the summary first.
  final List<Map<String, Object?>> records;

  /// Every file the records need, each once.
  final List<LibraryBackupFile> files;

  /// Clips the backup holds.
  final int clipCount;

  /// Drafts the backup holds.
  final int draftCount;

  /// Bytes of file content the backup carries.
  int get totalBytes => files.fold(0, (sum, file) => sum + file.size);

  /// Whether there is anything to back up.
  bool get isEmpty => clipCount == 0 && draftCount == 0;

  @override
  List<Object?> get props => [records, files, clipCount, draftCount];
}

/// Why a library clip, or a draft because of one of its clips, stays out of
/// a backup.
///
/// A backup holds only clips that carry their content credentials (C2PA), so
/// that every clip it restores is still proven to be shot with Divine. A
/// draft goes in only when every clip in it does.
enum LibraryBackupLeftOutReason {
  /// Its video file is no longer on this device.
  missingFootage,

  /// The app's own clip whose credentials could not be added just now, for
  /// example offline. A later backup can include it.
  signingUnavailable,

  /// This build of the app cannot sign clips.
  signingUnsupported,

  /// A stop-motion clip, made from photos, which carry no credentials.
  stopMotion,

  /// It has no credentials and none can be added: footage the app did not
  /// record, or an edit whose history cannot be shown.
  noProof,

  /// It carries credentials that do not prove a Divine capture, for example
  /// because the file changed after it was signed.
  notVerified,
}

/// A library clip a backup leaves out, and why.
class LibraryBackupLeftOutClip extends Equatable {
  /// Creates the entry.
  const LibraryBackupLeftOutClip(this.clip, this.reason);

  /// The library clip.
  final DivineVideoClip clip;

  /// Why it stays out.
  final LibraryBackupLeftOutReason reason;

  @override
  List<Object?> get props => [clip, reason];
}

/// A draft a backup leaves out because of one of its clips, and why.
class LibraryBackupLeftOutDraft extends Equatable {
  /// Creates the entry.
  const LibraryBackupLeftOutDraft(this.draft, this.reason);

  /// The draft.
  final DivineVideoDraft draft;

  /// Why the first of its clips that cannot go in stays out.
  final LibraryBackupLeftOutReason reason;

  @override
  List<Object?> get props => [draft, reason];
}

/// What a backup of the library holds, and which clips and drafts it leaves
/// out.
///
/// Only [contents] goes to the isolate that writes the archive.
class LibraryBackupCollection extends Equatable {
  /// Creates the collection.
  const LibraryBackupCollection({
    required this.contents,
    this.leftOut = const [],
    this.leftOutDrafts = const [],
  });

  /// What the backup holds.
  final LibraryBackupContents contents;

  /// The clips it leaves out, in library order.
  final List<LibraryBackupLeftOutClip> leftOut;

  /// The drafts it leaves out, in the order the drafts are stored.
  final List<LibraryBackupLeftOutDraft> leftOutDrafts;

  /// Whether it leaves out any clip or draft.
  bool get leavesOutAny => leftOut.isNotEmpty || leftOutDrafts.isNotEmpty;

  @override
  List<Object?> get props => [contents, leftOut, leftOutDrafts];
}

/// What happened to one file of a backup that was read.
enum StagedFileState {
  /// Written to the staging directory, to be moved into place.
  added,

  /// An identical file is already in place, so the backup's copy is dropped.
  alreadyPresent,

  /// A different file is already in place. What needs it is not restored.
  conflicting,
}

/// A backup that was read and authenticated in full, with its new files in
/// the staging directory.
class StagedLibraryBackup extends Equatable {
  /// Creates the staged backup.
  const StagedLibraryBackup({
    required this.stagingPath,
    required this.records,
    required this.files,
  });

  /// The directory below the documents directory holding the added files
  /// under their archive paths.
  final String stagingPath;

  /// The JSON records, in stored order.
  final List<Map<String, dynamic>> records;

  /// Every file the backup carried, by archive path.
  final Map<String, StagedFileState> files;

  @override
  List<Object?> get props => [stagingPath, records, files];
}

/// What a restore brought back and what it left out.
class LibraryRestoreResult extends Equatable {
  /// Creates the result.
  const LibraryRestoreResult({
    this.restoredClips = 0,
    this.restoredDrafts = 0,
    this.alreadyPresent = 0,
    this.conflicting = 0,
    this.unreadable = 0,
    this.unproven = 0,
  });

  /// Clips added to the library.
  final int restoredClips;

  /// Drafts added.
  final int restoredDrafts;

  /// Clips and drafts left out because this device already has them.
  final int alreadyPresent;

  /// Clips and drafts left out because a file they need differs from one
  /// already here.
  final int conflicting;

  /// Clips and drafts left out because their record could not be read.
  final int unreadable;

  /// Clips and drafts left out because a video they need carries no valid
  /// content credentials. An honest backup holds none: they mean the file
  /// was changed after it was written.
  final int unproven;

  /// Clips and drafts left out for any reason.
  int get skipped => alreadyPresent + conflicting + unreadable + unproven;

  @override
  List<Object?> get props => [
    restoredClips,
    restoredDrafts,
    alreadyPresent,
    conflicting,
    unreadable,
    unproven,
  ];
}
