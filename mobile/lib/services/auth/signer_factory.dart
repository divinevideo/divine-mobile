// ABOUTME: Signer-core collaborator: builds the atomic NostrIdentity and owns
// ABOUTME: the createAndSignEvent dispatch. Extracted from AuthService (#4741).

import 'package:flutter/foundation.dart' show compute;
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:models/models.dart' show NIP71VideoKinds;
import 'package:nostr_client/nostr_client.dart' show Nip89ClientTag;
import 'package:nostr_key_manager/nostr_key_manager.dart'
    show SecureKeyContainer;
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/local_key_signer.dart';
import 'package:openvine/services/nip07_service.dart';
import 'package:openvine/services/nip07_signer_adapter.dart';
import 'package:openvine/utils/proofmode_publishing_helpers.dart';
import 'package:unified_logger/unified_logger.dart';

/// Crash-reporting port for the signer core.
///
/// Mirrors AuthService's private reporting funnel so the extracted core does
/// not read the `CrashReportingService.instance` process global. Wired as a
/// tear-off of that funnel in the app layer, which keeps the Crashlytics
/// `auth_source` custom key reading live state. Implementations MUST NOT
/// throw.
typedef AuthCrashReporter = void Function(
  Object error,
  StackTrace stackTrace, {
  required String reason,
  required String logMessage,
});

/// Isolate worker for [SignerFactory.createAndSignEvent]'s remote-signature
/// check.
///
/// Top-level so [compute] can pass it to a background isolate. A pure-Dart
/// Schnorr verification costs ~10ms of BigInt math, which drops frames when
/// it runs on the main isolate during the feed-scroll signing path.
bool _verifyEventSignature(Map<String, dynamic> eventJson) =>
    Event.fromJson(eventJson).isSigned;

/// Thrown when a signer returns an event whose author public key does not
/// match the active identity.
///
/// A signing-layer invariant violation: a signer must never produce an event
/// for a different account than the one that requested signing. Reported to
/// Crashlytics via [Reportable] (YES on the error-handling matrix), and the
/// caller fails the publish closed. Carries hex pubkeys only (no npub/nsec),
/// so it is safe for the [Reportable] sanitizer.
class EventSignerAccountMismatchException implements Exception {
  const EventSignerAccountMismatchException({
    required this.expectedPubkey,
    required this.actualPubkey,
  });

  /// The active identity's public key (hex) the event was created with.
  final String expectedPubkey;

  /// The public key (hex) the signer returned on the signed event.
  final String actualPubkey;

  @override
  String toString() =>
      'EventSignerAccountMismatchException: signer returned an event for '
      '$actualPubkey but the active identity is $expectedPubkey';
}

/// Which post-signing check an event returned by a signer failed.
enum SignedEventCheck {
  /// The Schnorr signature does not verify for the event's own pubkey.
  signature,

  /// The event id does not match the hash of its serialized fields.
  structure,
}

/// Thrown when a signer answers for the right account with an event that
/// fails post-signing validation.
///
/// A signing-layer invariant violation: the signer did produce an event, so a
/// signature that does not verify or an id that does not match its hash is a
/// broken signer rather than a network condition. Reported to Crashlytics via
/// [Reportable] (YES on the error-handling matrix), and the caller fails the
/// publish closed. Carries the event kind only, so it is safe for the
/// [Reportable] sanitizer.
class EventSignerInvalidEventException implements Exception {
  const EventSignerInvalidEventException({
    required this.check,
    required this.kind,
  });

  /// The validation the returned event failed.
  final SignedEventCheck check;

  /// The kind of the event that was being signed.
  final int kind;

  @override
  String toString() =>
      'EventSignerInvalidEventException: signer returned a kind $kind event '
      'that failed the ${check.name} check';
}

/// Builds the atomic signing identity and creates/signs Nostr events.
///
/// Extracted from `AuthService` (#4741) as a client-tier collaborator.
/// `AuthService` keeps ownership of all mutable session state (key container,
/// signer slots, auth source) and delegates here with per-call snapshots, so
/// this class never captures a stale signer reference (#3503 class of bug).
class SignerFactory {
  SignerFactory({
    AuthCrashReporter? crashReporter,
    Future<bool> Function(Map<String, dynamic> eventJson)? verifyOffMain,
  }) : _reportError = crashReporter,
       _verifyOffMain = verifyOffMain ?? _verifyEventSignatureOffMain;

  final AuthCrashReporter? _reportError;

  /// Runs the remote-signature check in a background isolate; injectable so
  /// tests can simulate isolate-spawn failure.
  final Future<bool> Function(Map<String, dynamic> eventJson) _verifyOffMain;

  static Future<bool> _verifyEventSignatureOffMain(
    Map<String, dynamic> eventJson,
  ) => compute(_verifyEventSignature, eventJson);

  /// Verifies [signedEvent]'s Schnorr signature off the main isolate,
  /// falling back to the inline check when the worker isolate cannot spawn
  /// (e.g. resource exhaustion) — a validly signed event must not be
  /// dropped because of a spawn failure (PR #5957 review).
  Future<bool> _verifyRemoteSignature(Event signedEvent) async {
    try {
      return await _verifyOffMain(signedEvent.toJson());
    } on Object {
      return signedEvent.isSigned;
    }
  }

  /// Builds a [NostrIdentity] from a per-call snapshot of the session's
  /// signer state.
  ///
  /// Must be called AFTER signer fields (keycast, bunker, amber) and the key
  /// container have been set for the session.
  ///
  /// [keycastSigner] is typed [KeycastRpc] (not the [NostrSigner] supertype)
  /// on purpose: `KeycastNostrIdentity.signCanonicalPayload` does a runtime
  /// `is KeycastRpc` check, so an adapter-wrapped signer would silently
  /// disable the sign_canonical RPC fallback.
  ///
  /// Throws [StateError] if no valid identity can be constructed — this
  /// indicates a programming error in the auth flow, not a user-facing
  /// condition. Set [allowPubkeyOnlyIdentity] only for the deliberate degraded
  /// Divine OAuth restore path, where the account pubkey is known but signing
  /// RPC is temporarily unavailable.
  NostrIdentity buildIdentity({
    required SecureKeyContainer? keyContainer,
    required AuthenticationSource authSource,
    AndroidNostrSigner? amberSigner,
    Nip07Service? nip07Service,
    NostrRemoteSigner? bunkerSigner,
    KeycastRpc? keycastSigner,
    bool allowPubkeyOnlyIdentity = false,
  }) {
    if (keyContainer == null) {
      throw StateError(
        '_buildIdentity called with no key container. '
        'Auth flow must set _currentKeyContainer before building identity.',
      );
    }

    final pubkey = keyContainer.publicKeyHex;

    // Priority: Amber > NIP-07 > Bunker > Keycast > Local
    if (amberSigner case final signer?) {
      return AmberNostrIdentity(pubkey: pubkey, amberSigner: signer);
    }
    if (nip07Service case final service?) {
      return Nip07NostrIdentity(
        pubkey: pubkey,
        nip07Signer: Nip07SignerAdapter(service),
      );
    }
    if (bunkerSigner case final signer?) {
      return BunkerNostrIdentity(pubkey: pubkey, remoteSigner: signer);
    }
    if (keycastSigner case final rpc?) {
      // When a matching local nsec exists, sign locally for speed.
      LocalKeySigner? localSigner;
      if (keyContainer.hasPrivateKey) {
        localSigner = LocalKeySigner(keyContainer);
      }
      return KeycastNostrIdentity(
        pubkey: pubkey,
        rpcSigner: rpc,
        localSigner: localSigner,
        invalidRpcFallbackReporter: _reportInvalidKeycastRpcFallbackSignature,
      );
    }
    // Local keys only — private key required.
    if (keyContainer.hasPrivateKey) {
      if (authSource == AuthenticationSource.divineOAuth) {
        Log.warning(
          '_buildIdentity: falling back to LocalNostrIdentity for '
          'divineOAuth source — OAuth session likely expired',
          name: 'SignerFactory',
          category: LogCategory.auth,
        );
      }
      return LocalNostrIdentity(keyContainer: keyContainer);
    }
    if (allowPubkeyOnlyIdentity &&
        authSource == AuthenticationSource.divineOAuth) {
      Log.warning(
        '_buildIdentity: using pubkey-only Divine OAuth identity with no '
        'signing capability. pubkey=${pubkeyForLogs(pubkey)}',
        name: 'SignerFactory',
        category: LogCategory.auth,
      );
      return PubkeyOnlyNostrIdentity(pubkey: pubkey);
    }
    throw StateError(
      '_buildIdentity: pub-key-only container with no remote signer. '
      'source=${authSource.name}, pubkey=$pubkey',
    );
  }

  /// Creates and signs a Nostr event via [identity].
  ///
  /// [authSource] is used for log/diagnostic strings only. The caller owns
  /// the authenticated/identity-present guard.
  ///
  /// Returns null without asking [identity] when [allowUserInteraction] is
  /// false and [NostrIdentity.canSignWithoutUserInteraction] is too.
  Future<Event?> createAndSignEvent({
    required NostrIdentity identity,
    required AuthenticationSource authSource,
    required int kind,
    required String content,
    List<List<String>>? tags,
    int? createdAt,
    bool allowUserInteraction = true,
  }) async {
    if (!allowUserInteraction && !identity.canSignWithoutUserInteraction) {
      Log.info(
        'Skipped passive signing of kind $kind: the current signer cannot '
        'sign silently (${authSource.name})',
        name: 'SignerFactory',
        category: LogCategory.auth,
      );
      return null;
    }

    try {
      // 1. Prepare event metadata and tags
      // CRITICAL: Divine relays require specific tags for storage
      //
      // Republished videos can still carry a legacy proof. Other kinds,
      // including notes from the apps bridge, own their tag semantics.
      final eventTags = NIP71VideoKinds.isAcceptableVideoKind(kind)
          ? withoutPgpProof(tags ?? [])
          : List<List<String>>.of(tags ?? []);

      // CRITICAL: Kind 0 events require an expiration tag appended before
      // signing (matching the pre-extraction tag construction order).
      if (kind == 0) {
        final expirationTimestamp =
            (DateTime.now().millisecondsSinceEpoch ~/ 1000) +
            (72 * 60 * 60); // 72 hours
        eventTags.add(['expiration', expirationTimestamp.toString()]);
      }

      if (!Nip89ClientTag.hasClientTag(eventTags) &&
          await Nip89ClientTag.wantsClientTag(kind)) {
        eventTags.add(Nip89ClientTag.tag);
      }

      // Create the unsigned event with the identity's pubkey — both the
      // pubkey and the signing key come from the same identity instance,
      // structurally preventing the PRIMARY-slot desync bug (#2233).
      final driftTolerance = NostrTimestamp.getDriftToleranceForKind(kind);
      final event = Event(
        identity.pubkey,
        kind,
        eventTags,
        content,
        createdAt:
            createdAt ?? NostrTimestamp.now(driftTolerance: driftTolerance),
      );

      // 2. Sign via the identity — delegates to the correct signer
      Log.info(
        'Signing kind $kind via ${identity.runtimeType} '
        '(authSource=${authSource.name}, '
        'eventPubkey=${pubkeyForLogs(event.pubkey)})',
        name: 'SignerFactory',
        category: LogCategory.auth,
      );
      final signedEvent = allowUserInteraction
          ? await identity.signEvent(event)
          : await identity.signEventWithoutUserInteraction(event);

      // 3. Post-Signing Validation
      if (signedEvent == null) {
        Log.error(
          'Signing failed: Signer returned null',
          name: 'SignerFactory',
        );
        return null;
      }

      // Guard against a signer returning an event bound to a different
      // account than the active identity (e.g. a remote signer whose
      // backend swapped the authorized key). isSigned/isValid only prove
      // the signature and id are self-consistent for the event's own
      // pubkey — not that it is the account we intended to sign as. Cheap
      // string compare; runs for every signer, local or remote. Throwing
      // (rather than returning null) keeps this off the frozen sentinel
      // ceiling and surfaces the invariant violation via Reportable in the
      // catch below. #5450.
      if (signedEvent.pubkey != identity.pubkey) {
        throw EventSignerAccountMismatchException(
          expectedPubkey: identity.pubkey,
          actualPubkey: signedEvent.pubkey,
        );
      }

      // Re-verifying a signature we just produced with our own in-process
      // key only exercises the crypto library and costs a full schnorr
      // verification per event (hot on the feed-scroll signing path). Skip
      // it for local signers; remote/external signers cross a trust
      // boundary, so their returned signature is still verified — in a
      // background isolate, because the pure-Dart verify blocked the main
      // isolate for ~10ms per signed event (on-device profiling). The cheap
      // structural check (isValid: id == hash) below always runs.
      //
      // Both failures throw for the same reason the account mismatch does:
      // the signer answered, so a bad event is its defect, and the catch
      // below is the one place that reports. Callers still get null, and
      // `ViewEventDropReason.signingFailed` relies on that report having
      // happened here (#9340).
      if (!identity.signsWithLocalKey &&
          !await _verifyRemoteSignature(signedEvent)) {
        Log.error(
          'Event signature validation FAILED! '
          'kind=$kind, eventPubkey=${pubkeyForLogs(signedEvent.pubkey)}, '
          'authSource=${authSource.name}, '
          'identityPubkey=${pubkeyForLogs(identity.pubkey)}',
          name: 'SignerFactory',
          category: LogCategory.auth,
        );
        throw EventSignerInvalidEventException(
          check: SignedEventCheck.signature,
          kind: kind,
        );
      }

      if (!signedEvent.isValid) {
        Log.error(
          'Event structure validation FAILED! '
          'Event ID does not match computed hash',
          name: 'SignerFactory',
          category: LogCategory.auth,
        );
        throw EventSignerInvalidEventException(
          check: SignedEventCheck.structure,
          kind: kind,
        );
      }

      Log.info(
        'Event signed and validated: ${signedEvent.id}',
        name: 'SignerFactory',
        category: LogCategory.auth,
      );

      return signedEvent;
    } catch (e, stackTrace) {
      Log.error(
        'Failed to create or sign event',
        name: 'SignerFactory',
        category: LogCategory.auth,
        error: e,
        stackTrace: stackTrace,
      );
      // Signing-layer invariants are reported here, once. Everything else is
      // an expected failure — a remote signer's RPC timeout, 5xx or dropped
      // connection, a declined NIP-55 prompt — and stays log-only (NO on the
      // Reportable matrix); the null result is the caller's whole signal
      // that it happened, and callers must not file it as a defect of their
      // own (#9340).
      final report = _invariantReport(e);
      if (report != null) {
        _reportError?.call(
          Reportable(e, context: 'createAndSignEvent'),
          stackTrace,
          reason: report.reason,
          logMessage: report.logMessage,
        );
      }
      return null;
    }
  }

  /// Crashlytics annotation for a signing-layer invariant violation, or null
  /// when [error] is an expected failure that is only logged.
  static ({String reason, String logMessage})? _invariantReport(Object error) =>
      switch (error) {
        EventSignerAccountMismatchException() => (
          reason: 'Signer returned an event for a different account',
          logMessage: 'Signer account mismatch during createAndSignEvent',
        ),
        EventSignerInvalidEventException(:final check) => (
          reason:
              'Signer returned an event that failed the ${check.name} check',
          logMessage:
              'Signer ${check.name} validation failed during '
              'createAndSignEvent',
        ),
        Error() => (
          reason: 'Unexpected signer invariant failure',
          logMessage:
              'Unexpected signer invariant failure during createAndSignEvent',
        ),
        _ => null,
      };

  void _reportInvalidKeycastRpcFallbackSignature(
    KeycastInvalidRpcFallbackSignatureException error,
    StackTrace stackTrace,
  ) {
    _reportError?.call(
      Reportable(error, context: 'createAndSignEvent'),
      stackTrace,
      reason: 'Keycast RPC fallback returned an invalid signature',
      logMessage:
          'Keycast RPC fallback signature validation failed during '
          'createAndSignEvent',
    );
  }
}
