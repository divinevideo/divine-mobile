// ABOUTME: State of backing up or restoring the clip library: which step is
// ABOUTME: running, how far it is, which clips stay out, and how it ended.

import 'package:equatable/equatable.dart';
import 'package:openvine/models/library_backup_contents.dart';

/// Which step of a backup or restore is running, or how it ended.
enum LibraryBackupStatus {
  /// Nothing is running.
  idle,

  /// Signing the app's own unsigned clips, checking every clip's content
  /// credentials, and collecting what goes into the backup.
  preparing,

  /// Some clips or drafts cannot go into the backup;
  /// [LibraryBackupState.leftOut] and [LibraryBackupState.leftOutDrafts]
  /// name them, and the user decides whether to back up the rest.
  reviewing,

  /// Writing the backup file.
  writing,

  /// The backup file was saved where the user chose.
  saved,

  /// Opening the backup to restore and checking whose it is.
  reading,

  /// Reading the backup's clips and drafts into the library.
  restoring,

  /// The restore finished; [LibraryBackupState.restoreResult] says how.
  restored,

  /// The backup or restore failed; [LibraryBackupState.failure] says why.
  failed,
}

/// Why a backup or restore failed.
enum LibraryBackupFailure {
  /// The library holds no clips or drafts.
  nothingToBackUp,

  /// The signer did not wrap or unwrap the backup's key.
  signer,

  /// The backup belongs to another account.
  wrongAccount,

  /// The file is not a library backup.
  notABackup,

  /// The backup was written by a newer version of the app.
  newerVersion,

  /// The backup was changed, cut short, or is damaged.
  damaged,

  /// The restore could not check the content credentials of the backup's
  /// videos, for example offline, and stopped.
  unchecked,

  /// A file could not be read or written, for example on a full disk.
  storage,

  /// Anything else.
  unknown,
}

/// State of the library backup screen.
class LibraryBackupState extends Equatable {
  /// Creates the state.
  const LibraryBackupState({
    this.status = LibraryBackupStatus.idle,
    this.failure,
    this.doneBytes = 0,
    this.totalBytes = 0,
    this.clipCount = 0,
    this.draftCount = 0,
    this.leftOut = const [],
    this.leftOutDrafts = const [],
    this.pendingContents,
    this.restoreResult,
  });

  /// The running step, or how it ended.
  final LibraryBackupStatus status;

  /// Why it failed, while [status] is [LibraryBackupStatus.failed].
  final LibraryBackupFailure? failure;

  /// Bytes of file content written or read so far.
  final int doneBytes;

  /// Bytes of file content in all, or 0 while unknown.
  final int totalBytes;

  /// Clips in the backup being written.
  final int clipCount;

  /// Drafts in the backup being written.
  final int draftCount;

  /// Clips the backup leaves out, and why.
  final List<LibraryBackupLeftOutClip> leftOut;

  /// Drafts the backup leaves out because of one of their clips, and why.
  final List<LibraryBackupLeftOutDraft> leftOutDrafts;

  /// What the backup will hold, while the user reviews [leftOut] and
  /// [leftOutDrafts].
  final LibraryBackupContents? pendingContents;

  /// What the restore brought back, once [status] is
  /// [LibraryBackupStatus.restored].
  final LibraryRestoreResult? restoreResult;

  /// Whether a backup or restore is running.
  bool get isBusy => const {
    LibraryBackupStatus.preparing,
    LibraryBackupStatus.writing,
    LibraryBackupStatus.reading,
    LibraryBackupStatus.restoring,
  }.contains(status);

  /// How far the running step is, from 0 to 1, or `null` while unknown.
  double? get progress =>
      totalBytes > 0 ? (doneBytes / totalBytes).clamp(0, 1).toDouble() : null;

  /// A copy with the given fields replaced.
  LibraryBackupState copyWith({
    LibraryBackupStatus? status,
    int? doneBytes,
    int? totalBytes,
    LibraryRestoreResult? restoreResult,
  }) => LibraryBackupState(
    status: status ?? this.status,
    failure: failure,
    doneBytes: doneBytes ?? this.doneBytes,
    totalBytes: totalBytes ?? this.totalBytes,
    clipCount: clipCount,
    draftCount: draftCount,
    leftOut: leftOut,
    leftOutDrafts: leftOutDrafts,
    pendingContents: pendingContents,
    restoreResult: restoreResult ?? this.restoreResult,
  );

  @override
  List<Object?> get props => [
    status,
    failure,
    doneBytes,
    totalBytes,
    clipCount,
    draftCount,
    leftOut,
    leftOutDrafts,
    pendingContents,
    restoreResult,
  ];
}
