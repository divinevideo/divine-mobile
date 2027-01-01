/// Why a downloaded catalog was not accepted.
enum EffectCatalogRejection {
  /// It is no catalog event, or its content cannot be read.
  malformed,

  /// It is signed with a key this build does not trust.
  untrustedKey,

  /// Its id or signature does not match what it holds.
  invalidSignature,

  /// Its revision is lower than that of the catalog on the device.
  olderRevision,
}

/// Thrown when a downloaded catalog is not accepted; the one on the device
/// stays.
class EffectCatalogRejectedException implements Exception {
  /// Creates the exception for [reason].
  const EffectCatalogRejectedException(this.reason);

  /// Why it was not accepted.
  final EffectCatalogRejection reason;

  @override
  String toString() => 'EffectCatalogRejectedException(${reason.name})';
}

/// Thrown when a file of the catalog cannot be downloaded: no network, an
/// error answer, or more than the file may hold.
class EffectCatalogDownloadException implements Exception {
  /// Creates the exception.
  const EffectCatalogDownloadException(this.message);

  /// What went wrong.
  final String message;

  @override
  String toString() => 'EffectCatalogDownloadException: $message';
}

/// Thrown when a downloaded color table is not the file its hash names, or no
/// table.
class LookTableRejectedException implements Exception {
  /// Creates the exception for the table [tableHash] names.
  const LookTableRejectedException(this.tableHash);

  /// The hash the table was asked for by.
  final String tableHash;

  @override
  String toString() => 'LookTableRejectedException($tableHash)';
}

/// Thrown when a downloaded shader text is not the file its hash names, or no
/// text at all.
class CatalogFileRejectedException implements Exception {
  /// Creates the exception for the file [hash] names.
  const CatalogFileRejectedException(this.hash);

  /// The hash the file was asked for by.
  final String hash;

  @override
  String toString() => 'CatalogFileRejectedException($hash)';
}
