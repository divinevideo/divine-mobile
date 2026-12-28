// ABOUTME: VerifierPlatform model — one entry of the verifier's platform list.
// ABOUTME: Mirrors the PlatformInfo shape returned by GET /platforms.

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// What a person needs before a sign-in link counts on a platform.
///
/// Mirrors `PlatformInfo.signin_requires` in
/// `divine-identify-verification-service/src/types.ts`.
enum SigninRequirement {
  /// Divine Confirmation, while the verifier's gate is on.
  confirmation,
}

/// A platform the verifier can check identity claims against.
///
/// Mirrors `PlatformInfo` in
/// `divine-identify-verification-service/src/types.ts`, keyed by the
/// platform identifier used in NIP-39 `i` tags.
@immutable
class VerifierPlatform extends Equatable {
  /// Creates a [VerifierPlatform].
  const VerifierPlatform({
    required this.key,
    required this.label,
    required this.supported,
    this.oauth,
    this.signinExpiresAfterDays,
    this.signinRequires,
  });

  /// Parses one entry of the `platforms` map returned by `GET /platforms`.
  factory VerifierPlatform.fromJson(String key, Map<String, dynamic> json) {
    return VerifierPlatform(
      key: key,
      label: json['label'] as String? ?? key,
      supported: json['supported'] as bool? ?? false,
      // Anything but a bool is read as no answer, so a malformed value falls
      // back to [oauthPlatforms] rather than failing the whole list.
      oauth: switch (json['oauth']) {
        final bool value => value,
        _ => null,
      },
      // A count of days is a positive int; anything else is read as no
      // answer, so a malformed value hides the notice rather than showing a
      // wrong number.
      signinExpiresAfterDays: switch (json['signin_expires_after_days']) {
        final int value when value > 0 => value,
        _ => null,
      },
      // Anything but a requirement this app knows is read as none, so a newer
      // verifier's value does not fail the list.
      signinRequires: switch (json['signin_requires']) {
        'confirmation' => SigninRequirement.confirmation,
        _ => null,
      },
    );
  }

  /// Platform identifier as used in the `i` tag (e.g. `github`).
  final String key;

  /// Human-readable name for display (e.g. `Twitter / X`).
  final String label;

  /// Whether the verifier can currently check this platform.
  ///
  /// The service reports `false` when a platform's credentials are missing —
  /// Discord without its bot token, for example — so an unsupported platform
  /// must not be offered even though it appears in the response.
  final bool supported;

  /// Whether the verifier has this platform's sign-in turned on.
  ///
  /// Null when the verifier's answer does not say: platforms without a
  /// sign-in carry no `oauth` key, and nor does a verifier older than the
  /// flag.
  final bool? oauth;

  /// How many days a sign-in link lasts before it needs signing in again.
  ///
  /// Null when the verifier does not report one: platforms whose links last
  /// until unlinked, platforms without a sign-in, and a verifier older than
  /// the field.
  final int? signinExpiresAfterDays;

  /// What a person needs before a sign-in link counts here, while the
  /// verifier's Divine Confirmation gate is on.
  ///
  /// Null when the verifier does not report one: platforms without a sign-in,
  /// a gate that is off, and a verifier older than the field.
  final SigninRequirement? signinRequires;

  /// Whether this platform can be linked through an OAuth login instead of a
  /// proof post.
  ///
  /// Needs a platform the verifier accepts ([supported]), a flow the app can
  /// start ([oauthPlatforms]), and the verifier not having it turned off
  /// ([oauth]). When [oauth] is unknown, the first two decide, as they did
  /// before the verifier said.
  bool get supportsOAuth =>
      supported &&
      oauthPlatforms.contains(key) &&
      (oauth ?? key != 'instagram');

  /// Instagram only accepts confirmation through professional account sign-in.
  bool get supportsProofPost => key != 'instagram';

  /// Platforms the verifier exposes an OAuth flow for.
  ///
  /// Mirrors the switch in
  /// `divine-identify-verification-service/src/routes/auth.ts` — every other
  /// platform is proof-post only. Whether a deployment has one turned on is
  /// [oauth].
  static const oauthPlatforms = <String>{
    'twitter',
    'bluesky',
    'youtube',
    'tiktok',
    'instagram',
  };

  @override
  List<Object?> get props => [
    key,
    label,
    supported,
    oauth,
    signinExpiresAfterDays,
    signinRequires,
  ];
}
