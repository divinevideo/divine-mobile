// ABOUTME: Exceptions thrown by the pure-Dart Cashu client.
// ABOUTME: Covers mint URL, keyset version, crypto, codec, and HTTP errors.

/// Base exception for all errors produced by `cashu_client`.
class CashuException implements Exception {
  /// Creates a [CashuException] with a human-readable [message].
  const CashuException(this.message, [this.cause]);

  /// Human-readable error description.
  final String message;

  /// Optional underlying error object.
  final Object? cause;

  @override
  String toString() => cause == null
      ? 'CashuException: $message'
      : 'CashuException: $message ($cause)';
}

/// Thrown when a mint URL violates the shared normalization rules.
class InvalidMintUrlException extends CashuException {
  /// Creates an [InvalidMintUrlException].
  const InvalidMintUrlException(super.message, [super.cause]);
}

/// Thrown when a keyset ID uses an unsupported version byte (only `00`/`01`
/// are supported in v1; `02` BLS12-381 keysets are refused).
class UnsupportedKeysetVersionException extends CashuException {
  /// Creates an [UnsupportedKeysetVersionException].
  const UnsupportedKeysetVersionException(super.message, [super.cause]);
}

/// Thrown when NUT-10/NUT-11 P2PK locking, parsing, or witness signing fails.
class CashuP2pkException extends CashuException {
  /// Creates a [CashuP2pkException].
  const CashuP2pkException(super.message, [super.cause]);
}

/// Thrown when NUT-12 DLEQ proof verification or construction fails.
class CashuDleqException extends CashuException {
  /// Creates a [CashuDleqException].
  const CashuDleqException(super.message, [super.cause]);
}

/// Thrown when encoding or decoding a `cashuB` (CBOR v4) or `cashuA` (v3)
/// token fails.
class CashuTokenCodecException extends CashuException {
  /// Creates a [CashuTokenCodecException].
  const CashuTokenCodecException(super.message, [super.cause]);
}

/// Thrown when a Cashu mint HTTP request fails or returns a mint error payload.
class CashuMintHttpException extends CashuException {
  /// Creates a [CashuMintHttpException].
  const CashuMintHttpException(
    String message, {
    this.statusCode,
    this.mintErrorCode,
    this.detail,
    Object? cause,
  }) : super(message, cause);

  /// HTTP response status code, if a response was received.
  final int? statusCode;

  /// Cashu protocol numeric error code (NUT-00), if returned by the mint.
  final int? mintErrorCode;

  /// Cashu protocol error detail string, if returned by the mint.
  final String? detail;
}
