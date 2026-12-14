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

/// Standard Cashu NUT-00 protocol error codes returned by mints.
abstract final class CashuMintErrorCode {
  /// Inputs (proofs) have already been spent at the mint.
  static const int proofsAlreadySpent = 11001;

  /// Inputs (proofs) are currently pending in an in-flight operation.
  static const int proofsPending = 11002;

  /// Outputs (`B_`) have already been signed by the mint.
  static const int outputsAlreadySigned = 11003;

  /// Outputs (`B_`) are currently pending in an in-flight operation.
  static const int outputsPending = 11004;

  /// Mint quote has already been issued.
  static const int quoteAlreadyIssued = 20002;

  /// Mint or melt quote is currently pending.
  static const int quotePending = 20005;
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

  /// Whether the mint explicitly refused this request with an HTTP 4xx
  /// response or a structured Cashu protocol error code.
  bool get isMintRefusal =>
      mintErrorCode != null ||
      (statusCode != null && statusCode! >= 400 && statusCode! < 500);

  /// Whether the mint reported a transient "pending" error code (`11002`,
  /// `11004`, or `20005`), meaning an earlier copy of the request may still be
  /// settling.
  bool get isPendingMintError =>
      mintErrorCode == CashuMintErrorCode.proofsPending ||
      mintErrorCode == CashuMintErrorCode.outputsPending ||
      mintErrorCode == CashuMintErrorCode.quotePending;

  /// Whether this error indicates the mint could not be reached (no HTTP
  /// response / timeout / 502 / 503 / 504), as opposed to a per-request mint
  /// error.
  bool get isUnreachable =>
      statusCode == null ||
      statusCode == 502 ||
      statusCode == 503 ||
      statusCode == 504;
}
