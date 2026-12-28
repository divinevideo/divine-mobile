// ABOUTME: VerificationResult model — verifier API response per claim.

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Result of asking the verifier to re-check a single identity claim.
@immutable
class VerificationResult extends Equatable {
  /// Creates a [VerificationResult] from explicit fields.
  const VerificationResult({
    required this.platform,
    required this.identity,
    required this.verified,
    required this.checkedAt,
    required this.cached,
    this.confirmed,
    this.error,
    this.code,
    this.canonicalProof,
    this.canonicalIdentity,
  });

  /// Parses a [VerificationResult] from the verifier API JSON shape.
  factory VerificationResult.fromJson(Map<String, dynamic> json) {
    return VerificationResult(
      platform: json['platform'] as String,
      identity: json['identity'] as String,
      verified: json['verified'] as bool,
      checkedAt: json['checked_at'] as int,
      cached: json['cached'] as bool? ?? false,
      confirmed: json['confirmed'] is bool ? json['confirmed'] as bool : null,
      error: json['error'] as String?,
      code: json['code'] as String?,
      canonicalProof: _nonEmptyString(json['canonical_proof']),
      canonicalIdentity: _nonEmptyString(json['canonical_identity']),
    );
  }

  /// Platform identifier the result is for (e.g. `github`).
  final String platform;

  /// Platform-specific identity (handle, account ID).
  final String identity;

  /// Whether the verifier confirmed the claim.
  final bool verified;

  /// Whether this verified claim's owner currently holds Divine Confirmation
  /// (standalone or via Supporter).
  ///
  /// Null when [verified] is false, when Confirmation access could not be
  /// checked, or from deployments older than the field.
  final bool? confirmed;

  /// Unix epoch seconds when the verifier last checked the claim.
  final int checkedAt;

  /// True when the result was served from the verifier's KV cache.
  final bool cached;

  /// Free-form error string when [verified] is false. Not a stable key.
  final String? error;

  /// Stable machine-readable reason the claim isn't verified, when the verifier
  /// sends one. Most codes are rejections, but `temporarily_unavailable` means
  /// the claim couldn't be checked right now: no verdict either way (see
  /// [isInconclusive]).
  ///
  /// Unlike [error], this is safe to branch on: the service treats these as a
  /// fixed vocabulary. It is null for platforms that have not adopted codes and
  /// for any deployment older than them, so a caller must have a fallback —
  /// and must keep it for values a newer service invents.
  final String? code;

  /// Whether the verifier could not check the claim right now, so the result
  /// is no verdict on the proof either way.
  ///
  /// The verifier says so when the platform did not answer, the check itself
  /// failed, or its per-pubkey or per-platform limit was hit. Its per-IP limit
  /// answers HTTP 429 instead, which the client throws as a
  /// `VerifierApiException` rather than returning a result.
  bool get isInconclusive => !verified && code == _temporarilyUnavailableCode;

  /// The proof to publish instead of the one sent, when the verifier
  /// confirmed the claim and reduced the proof to a simpler stable form: a
  /// TikTok share or photo link becomes its post number, for example.
  ///
  /// Null when the proof sent was already in that form, on a rejection, and
  /// from deployments older than the field.
  final String? canonicalProof;

  /// The account to publish instead of the one sent, when the verifier
  /// confirmed the claim under a different account string. It may be the
  /// same account tidied (a Mastodon `@user@server` becomes `server/@user`)
  /// or found on a different host: a Mastodon server whose handles use one
  /// domain and whose website uses another is confirmed on the website's
  /// domain, and that domain is returned.
  ///
  /// Null when the account sent was already in that form, on a rejection,
  /// and from deployments older than the field.
  final String? canonicalIdentity;

  @override
  List<Object?> get props => [
    platform,
    identity,
    verified,
    confirmed,
    checkedAt,
    cached,
    error,
    code,
    canonicalProof,
    canonicalIdentity,
  ];
}

// Set in divine-identify-verification-service/src/routes/verify.ts.
const _temporarilyUnavailableCode = 'temporarily_unavailable';

// A clean value is optional extra, so a malformed one is ignored rather than
// failing the parse: in a batch that would fail every claim's result.
String? _nonEmptyString(Object? value) =>
    value is String && value.isNotEmpty ? value : null;
