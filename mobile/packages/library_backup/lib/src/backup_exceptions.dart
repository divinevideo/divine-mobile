// ABOUTME: Errors a library backup can fail with while it is read or written.
// ABOUTME: Each names what went wrong, so the app can tell the user why.

/// A backup that could not be read or written.
sealed class LibraryBackupException implements Exception {
  const LibraryBackupException(this.message);

  /// What went wrong, for logs. Never shown to the user.
  final String message;

  @override
  String toString() => 'LibraryBackupException: $message';
}

/// The file is not a library backup, or its cleartext header is malformed.
class NotALibraryBackupException extends LibraryBackupException {
  /// Creates the exception.
  const NotALibraryBackupException(super.message);
}

/// The file is a library backup in a format newer than this build reads.
class UnsupportedLibraryBackupException extends LibraryBackupException {
  /// Creates the exception for a file in format [version].
  const UnsupportedLibraryBackupException(this.version)
    : super('format $version is newer than this build reads');

  /// The format the file is written in.
  final int version;
}

/// The encrypted part of the backup failed authentication or ended early:
/// it was changed, cut off, or opened with the wrong key.
class CorruptedLibraryBackupException extends LibraryBackupException {
  /// Creates the exception.
  const CorruptedLibraryBackupException(super.message);
}

/// A file being written into the backup changed size while it was copied.
class BackupSourceChangedException extends LibraryBackupException {
  /// Creates the exception for the file at [path].
  const BackupSourceChangedException(this.path)
    : super('a file changed while it was copied');

  /// The archive path of the file.
  final String path;
}
