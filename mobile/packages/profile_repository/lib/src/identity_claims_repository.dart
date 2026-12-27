// ABOUTME: IdentityClaimsRepository — composes VerifierClient with NIP-39
// ABOUTME: i tag parsing, a verified-claims cache (#3936) and the kind-10011
// ABOUTME: write path that links and unlinks accounts.

import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart' hide Filter;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event, Filter;
import 'package:profile_repository/src/confirmation_access.dart';
import 'package:profile_repository/src/identity_event_selection.dart';
import 'package:profile_repository/src/sign_in_lapse.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:verifier_client/verifier_client.dart';

/// Signs an event on behalf of the current user.
///
/// Returns null when the signer refuses or is unavailable. Mirrors the
/// `AuthService.createAndSignEvent` shape the app wires in.
///
/// [createdAt] overrides the signer's own clock. Replaceable kinds need it:
/// the event has to supersede the one it replaces, and a device that
/// publishes twice inside the same second would otherwise sign a tie that
/// NIP-01 can resolve against it.
typedef IdentityEventSigner =
    Future<Event?> Function({
      required int kind,
      required String content,
      required List<List<String>> tags,
      int? createdAt,
    });

/// Signs a NIP-98 HTTP auth event (kind 27235) with [content] and [tags]
/// without asking the user. Returns null when that can't be done without a
/// prompt. The kind is fixed by the wiring, not passed in, so this signer can
/// only ever sign HTTP auth.
typedef PassiveHttpAuthSigner =
    Future<Event?> Function({
      required String content,
      required List<List<String>> tags,
    });

/// The claims already on the identity event could not be read, so a write
/// would have replaced them with an incomplete set.
///
/// Recoverable and worth retrying: it means the relays did not answer, not
/// that anything is wrong with the claim being written.
class IdentityClaimReadException implements Exception {
  /// Creates an [IdentityClaimReadException].
  const IdentityClaimReadException(this.message);

  /// Human-readable description of the failure.
  final String message;

  @override
  String toString() => 'IdentityClaimReadException: $message';
}

/// The identity event could not be published to any relay.
class IdentityClaimPublishException implements Exception {
  /// Creates an [IdentityClaimPublishException].
  const IdentityClaimPublishException(this.message);

  /// Human-readable description of the failure.
  final String message;

  @override
  String toString() => 'IdentityClaimPublishException: $message';
}

/// The identity event was never signed: the signer declined or failed.
///
/// A kind of [IdentityClaimPublishException], so callers that only need to
/// know the write did not happen can keep catching that; callers that tell
/// the person what went wrong can tell this apart from no relay taking it.
class IdentityClaimNotSignedException extends IdentityClaimPublishException {
  /// Creates an [IdentityClaimNotSignedException].
  const IdentityClaimNotSignedException(super.message);

  @override
  String toString() => 'IdentityClaimNotSignedException: $message';
}

/// Every claim on a profile's identity event, with the verifier's verdict.
///
/// Unlike the rendering paths, this keeps unverified claims: the surface that
/// manages links has to show the one that stopped verifying.
class IdentityClaimStatus {
  /// Creates an [IdentityClaimStatus].
  const IdentityClaimStatus({
    required this.claims,
    required this.verifiedKeys,
    required this.verifierReachable,
    this.signInCodes = const {},
  });

  /// Every claim on the identity event, in tag order.
  final List<IdentityClaim> claims;

  /// Lowercased `platform:identity` keys the verifier confirmed.
  final Set<String> verifiedKeys;

  /// False when the verifier could not be reached, or could not check a claim
  /// that therefore shows without a verdict. A claim missing from
  /// [verifiedKeys] may then lack an answer rather than a positive verdict, so
  /// UI should say "could not check" rather than "not verified".
  final bool verifierReachable;

  /// The sign-in reason codes the verifier gave, under the same lowercased
  /// `platform:identity` key as [verifiedKeys].
  ///
  /// Holds only claims the verifier judged negative with a sign-in reason
  /// code. That is a conclusive answer about that one claim, so it holds even
  /// when [verifierReachable] is false because of another claim. A proof-post
  /// claim on a platform with sign-in can carry one too, so check the claim's
  /// proof before reading an entry as a lapsed sign-in link.
  final Map<String, SignInLapse> signInCodes;

  /// Whether [claim] carries a positive verdict.
  bool isVerified(IdentityClaim claim) => verifiedKeys.contains(
    '${claim.platform.toLowerCase()}:${claim.identity.toLowerCase()}',
  );
}

/// Verified claims read from the persistent snapshot cache.
class CachedVerifiedClaims {
  /// Creates a [CachedVerifiedClaims].
  const CachedVerifiedClaims({required this.claims, required this.isFresh});

  /// The subset of the profile's current claims that the snapshot has a
  /// positive verdict for (full-tuple match including proof).
  final List<IdentityClaim> claims;

  /// Whether the snapshot is within the verifier's 24h verified TTL
  /// (anchored on the verifier's own `checked_at`).
  final bool isFresh;
}

class _VerificationOutcome {
  const _VerificationOutcome({
    required this.verified,
    this.inconclusiveKeys = const {},
    this.confirmedNegativeKeys = const {},
    this.signInCodes = const {},
  });

  final List<IdentityClaim> verified;

  /// Lowercased `platform:identity` keys the verifier could not check right
  /// now.
  final Set<String> inconclusiveKeys;

  bool get inconclusive => inconclusiveKeys.isNotEmpty;

  /// Lowercased `platform:identity` keys the verifier explicitly judged
  /// negative with a conclusive result. Honored even inside an inconclusive
  /// batch, where they must still drop their claim.
  final Set<String> confirmedNegativeKeys;

  /// Why a sign-in stopped counting, for the confirmed negatives that say.
  final Map<String, SignInLapse> signInCodes;
}

class _PublishedIdentityTags {
  const _PublishedIdentityTags({
    required this.tags,
    required this.createdAt,
    required this.id,
  });

  final List<List<String>> tags;
  final int createdAt;
  final String id;
}

class _IdentityEventBase {
  const _IdentityEventBase({
    required this.tags,
    required this.content,
    this.source,
  });

  final List<List<String>> tags;
  final String content;

  /// Coordinates of the kind-10011 event these tags were read off.
  ///
  /// Null when the base is kind 0's claims, or empty: no relay holds an
  /// identity event for the write to supersede.
  final _IdentitySource? source;
}

/// Coordinates of the identity event a set of tags came from, ordered by
/// [compareIdentityEvents].
typedef _IdentitySource = ({int createdAt, String id});

/// Wall-clock seconds, the unit Nostr `created_at` is expressed in.
int _nowSeconds() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

/// What a Confirmation access check found, and whether the verifier was asked
/// at all: a signer that can't sign without prompting leaves nothing to send.
typedef _ConfirmationAnswer = ({
  ConfirmationAccess access,
  bool signinRequiresConfirmation,
  bool asked,
  String? pubkey,
});

/// Composes [VerifierClient] with NIP-39 `i` tag parsing off identity
/// events (kind 10011, with kind-0 tags as the legacy fallback) and a
/// persistent verified-claims cache.
class IdentityClaimsRepository {
  /// Creates an [IdentityClaimsRepository] backed by [verifierClient].
  ///
  /// [identityVerificationsDao] enables the persistent verdict cache;
  /// when null, [cachedVerifiedClaims] returns null and [resolveClaims]
  /// skips persistence on its verify path.
  ///
  /// [nostrClient] and [signEvent] enable the write path ([publishClaim] /
  /// [removeClaim]); without both, those methods throw [StateError]. Read-only
  /// consumers — every profile that only renders someone else's chips — keep
  /// constructing this without them. [identityEventsDao] lets a completed
  /// write refresh the local `i` tag cache so the new link renders without
  /// waiting on a relay reread.
  ///
  /// [signPassively] signs without asking the user, for checks that run on
  /// their own when a screen opens ([confirmationAccess]): it must never
  /// launch an external signer or a bunker prompt. Without it those checks
  /// answer as unknown, except that a check the user asked for can fall back
  /// to [signEvent].
  IdentityClaimsRepository({
    required VerifierClient verifierClient,
    IdentityVerificationsDao? identityVerificationsDao,
    NostrClient? nostrClient,
    IdentityEventSigner? signEvent,
    PassiveHttpAuthSigner? signPassively,
    IdentityEventsDao? identityEventsDao,
  }) : _verifierClient = verifierClient,
       _verificationsDao = identityVerificationsDao,
       _nostrClient = nostrClient,
       _signEvent = signEvent,
       _signPassively = signPassively,
       _identityEventsDao = identityEventsDao;

  /// Event kind carrying NIP-39 identity claims since the 2026-02 spec
  /// revision. Kind-0 `i` tags are the legacy source for profiles that
  /// predate it, and are carried forward on the first write.
  static const int identityEventKind = 10011;

  /// NIP-98 HTTP auth event kind, for the Confirmation access check when it
  /// may prompt.
  static const int _nip98EventKind = 27235;

  /// How long [confirmationAccess] waits for the passive signer. A local key
  /// signs at once; a remote signer that hangs would otherwise hold the
  /// shared check open, so it gives up as unknown, as the app's other
  /// passive NIP-98 signing does.
  static const Duration _passiveSignTimeout = Duration(seconds: 15);

  /// How long [confirmationAccess] reuses a definite answer, the same as the
  /// verifier reuses its own: a purchase made on another device shows on the
  /// next check after that. A stale "no" hides sign-in from someone who has
  /// paid, so it is kept for the shorter time; a stale "yes" only shows a
  /// sign-in the verifier still refuses at confirm.
  static const Duration _hasNotLifetime = Duration(seconds: 60);
  static const Duration _hasLifetime = Duration(minutes: 5);

  /// Client-side freshness window for verified verdicts, anchored on the
  /// verifier's `checked_at`. Mirrors the service's KV TTL for verified
  /// results (divine-identify-verification-service/src/utils/cache.ts:4).
  static const Duration verifiedTtl = Duration(hours: 24);

  final VerifierClient _verifierClient;
  final IdentityVerificationsDao? _verificationsDao;
  final NostrClient? _nostrClient;
  final IdentityEventSigner? _signEvent;
  final PassiveHttpAuthSigner? _signPassively;
  final IdentityEventsDao? _identityEventsDao;

  /// Tags this instance last published per pubkey.
  ///
  /// A relay confirms a write before it necessarily serves it back, so two
  /// links added in quick succession would each read a base that predates the
  /// other and publish it away. What this device published is the one thing
  /// it can be sure of, so it is merged over a read that has not caught up.
  final Map<String, _PublishedIdentityTags> _lastPublishedTags = {};

  /// Claim keys this instance last unlinked per pubkey.
  ///
  /// The mirror image of [_lastPublishedTags]: without it, merging a stale
  /// read back in would resurrect the claim that was just removed.
  final Map<String, Set<String>> _lastRemovedKeys = {};

  /// Every entry of the verifier's last `/platforms` answer, unsupported ones
  /// included. Null until one arrives; a failed read keeps the one before.
  List<VerifierPlatform>? _lastPlatforms;

  /// The `/platforms` read in flight, shared so the dashboard and a connect
  /// screen opened over it make one request between them, and the screen
  /// gets the newer answer rather than the one before it.
  Future<List<VerifierPlatform>>? _platformsInFlight;

  /// The last definite answer [confirmationAccess] got, reused until it is
  /// older than its lifetime or a refresh replaces it. It is dropped when the
  /// signed-in account changes (the repository is rebuilt); the server is the
  /// backstop.
  ConfirmationAccess? _lastConfirmationAccess;

  /// Whether the verifier's last `/auth/confirmation-access` answer reported
  /// `signin_requires: "confirmation"` for the signed-in account (either
  /// globally or via `CONFIRMATION_REQUIRED`).
  bool _signInRequiresConfirmation = false;

  /// When [_lastConfirmationAccess] was answered.
  DateTime? _lastConfirmationAccessAt;

  /// Per-pubkey Divine Confirmation status reported on `/verify` results,
  /// cached in memory only (never in the 24-hour SQLite verification snapshot)
  /// using 5 minutes for `true` and 60 seconds for `false` or `null` (so an
  /// older verifier or degraded confirmation lookup does not bypass the 24h
  /// verified-proof snapshot on every profile view).
  final Map<String, ({bool? confirmed, DateTime at})> _profileConfirmed = {};

  ({bool? confirmed, DateTime at})? _freshProfileConfirmedEntry(String pubkey) {
    final entry = _profileConfirmed[pubkey.toLowerCase()];
    if (entry == null) return null;
    final lifetime = entry.confirmed == true ? _hasLifetime : _hasNotLifetime;
    if (clock.now().difference(entry.at) >= lifetime) return null;
    return entry;
  }

  /// Whether [pubkey] was reported as holding Divine Confirmation on its most
  /// recent verified `/verify` response within the in-memory TTL, or null when
  /// unknown/expired.
  bool? profileConfirmed(String pubkey) =>
      _freshProfileConfirmedEntry(pubkey)?.confirmed;

  /// Drops any cached Confirmation checkmark status for [pubkey] so the next
  /// profile load fetches a fresh verdict (for example after buying
  /// Confirmation).
  void invalidateProfileConfirmed(String pubkey) {
    _profileConfirmed.remove(pubkey.toLowerCase());
  }

  /// Whether the verifier's latest `/auth/confirmation-access` response said
  /// linking by signing in requires Divine Confirmation for this account.
  bool get signInRequiresConfirmation => _signInRequiresConfirmation;

  /// The [confirmationAccess] check in flight, shared so screens asking at
  /// the same time sign and send one request between them.
  Future<_ConfirmationAnswer>? _confirmationAccessInFlight;

  /// The newest [confirmationAccess] check, kept after it finishes. A check a
  /// newer one overtook answers with this one, so its callers get the newest
  /// answer even when that answer is unknown and so was not remembered.
  Future<_ConfirmationAnswer>? _latestConfirmationAccess;

  /// Parses NIP-39 identity claims out of the given identity-event tag
  /// list (kind 10011, or kind 0 for pre-migration profiles).
  ///
  /// Filters to `['i', '<platform>:<identity>', '<proof>']` shape and the
  /// verifier's request contract, skips malformed entries, dedupes
  /// case-insensitively on `<platform>:<identity>` (preferring the first
  /// valid occurrence — matches verifier UI behaviour at
  /// `divine-identify-verification-service/src/index.ts:1784`), caps valid
  /// claims at [VerifierClient.maxBatchSize] (10) so a single batch suffices.
  static List<IdentityClaim> parseClaims(
    String pubkey,
    List<List<String>> tags,
  ) {
    final seen = <String>{};
    final claims = <IdentityClaim>[];
    for (final tag in tags) {
      if (tag.isEmpty || tag[0] != 'i') continue;
      if (tag.length < 3) continue;
      final claimKey = tag[1];
      final colon = claimKey.indexOf(':');
      if (colon <= 0 || colon == claimKey.length - 1) continue;
      final platform = claimKey.substring(0, colon);
      final identity = claimKey.substring(colon + 1);
      final claim = IdentityClaim(
        pubkey: pubkey,
        platform: platform,
        identity: identity,
        proof: tag[2],
      );
      if (!claim.isServerValid) continue;
      final dedupeKey = '$platform:$identity'.toLowerCase();
      if (!seen.add(dedupeKey)) continue;
      claims.add(claim);
      if (claims.length >= VerifierClient.maxBatchSize) break;
    }
    return claims;
  }

  /// Returns the persisted verified subset of the claims in [tags], with a
  /// freshness flag — without hitting the network.
  ///
  /// Matching is a full-tuple intersection: platform and identity compare
  /// case-insensitively, proof compares exactly. A rotated proof therefore
  /// misses the snapshot and re-verifies instead of serving a stale
  /// verdict; removed claims are filtered out by the intersection.
  ///
  /// Returns null when no snapshot exists for [pubkey], the stored row is
  /// corrupt, or no DAO is wired.
  Future<CachedVerifiedClaims?> cachedVerifiedClaims({
    required String pubkey,
    required List<List<String>> tags,
  }) async {
    final dao = _verificationsDao;
    if (dao == null) return null;
    final row = await dao.getVerification(pubkey);
    if (row == null) return null;
    final snapshot = _decodeSnapshot(row.verifiedClaimsJson);
    if (snapshot == null) return null;

    final claims = parseClaims(pubkey, tags);
    final verified = claims
        .where((c) => snapshot.contains(_tupleOf(c)))
        .toList();
    final isFresh = _nowSeconds() < row.checkedAtFloor + verifiedTtl.inSeconds;
    return CachedVerifiedClaims(claims: verified, isFresh: isFresh);
  }

  /// Resolves the claims to render for [pubkey] from the freshest claim
  /// source [freshTags], reusing the instant-path snapshot [cached] already
  /// read via [cachedVerifiedClaims].
  ///
  /// This owns the stale-while-revalidate decision (kept here, not in the
  /// blocs, per architecture.md's repository-owns-source-selection rule):
  /// when [cached] is fresh and already covers every current claim, the
  /// verifier is skipped and the parsed fresh claims are returned as-is.
  /// Otherwise the claims are re-verified against the service, which also
  /// refreshes the persistent snapshot. The source tags are parsed exactly
  /// once regardless of which branch is taken.
  ///
  /// [renderedClaims] is the caller's currently-rendered last-known-good claim
  /// set. A rate-limited or couldn't-check verifier outcome is inconclusive (no
  /// verdict on the proof), so it must not clear chips the user can already
  /// see: any rendered or snapshot-cached claim still present in [freshTags] is
  /// preserved, matched per `platform:identity` case-insensitively
  /// (proof-agnostic, so a proof rotation coinciding with an inconclusive
  /// answer keeps the chip). Only a per-claim confirmed negative verdict from a
  /// conclusive result, or the claim's removal from the source tags, drops a
  /// claim from the result.
  ///
  /// Throws [VerifierClientException] subtypes on the verify path — callers
  /// should catch and keep the last-known-good claims rather than clearing
  /// them.
  Future<List<IdentityClaim>> resolveClaims({
    required String pubkey,
    required List<List<String>> freshTags,
    required CachedVerifiedClaims? cached,
    List<IdentityClaim> renderedClaims = const [],
  }) async {
    final resolved = await _resolveClaims(
      pubkey: pubkey,
      freshTags: freshTags,
      cached: cached,
      renderedClaims: renderedClaims,
    );
    return resolved.claims;
  }

  /// [resolveClaims], also reporting whether a claim the verifier could not
  /// check is left out of the result, so it shows without a verdict, and why
  /// any sign-in it judged stopped counting.
  Future<
    ({
      List<IdentityClaim> claims,
      bool unchecked,
      Map<String, SignInLapse> signInCodes,
    })
  >
  _resolveClaims({
    required String pubkey,
    required List<List<String>> freshTags,
    required CachedVerifiedClaims? cached,
    required List<IdentityClaim> renderedClaims,
  }) async {
    final freshClaims = parseClaims(pubkey, freshTags);
    if (cached != null && cached.isFresh) {
      final verifiedSet = cached.claims.toSet();
      if (freshClaims.every(verifiedSet.contains)) {
        if (freshClaims.isEmpty) {
          _profileConfirmed[pubkey.toLowerCase()] = (
            confirmed: false,
            at: clock.now(),
          );
          return (
            claims: freshClaims,
            unchecked: false,
            signInCodes: const <String, SignInLapse>{},
          );
        }
        if (_freshProfileConfirmedEntry(pubkey) != null) {
          return (
            claims: freshClaims,
            unchecked: false,
            signInCodes: const <String, SignInLapse>{},
          );
        }
        // Snapshot proofs are fresh, but Confirmation status is not cached in
        // memory yet (e.g. cold launch or TTL expiry). Refresh from the
        // verifier's KV cache; if offline, keep the fresh snapshot claims.
        try {
          final outcome = await _verifyClaims(
            pubkey: pubkey,
            claims: freshClaims,
          );
          if (!outcome.inconclusive) {
            return (
              claims: outcome.verified,
              unchecked: false,
              signInCodes: outcome.signInCodes,
            );
          }
          final kept = _preserveKnownGoodClaims(
            freshClaims: freshClaims,
            knownGoodClaims: [...cached.claims, ...renderedClaims],
            outcome: outcome,
          );
          final keptKeys = {for (final claim in kept) _identityKeyOf(claim)};
          final unchecked = !keptKeys.containsAll(outcome.inconclusiveKeys);
          return (
            claims: kept,
            unchecked: unchecked,
            signInCodes: outcome.signInCodes,
          );
        } on VerifierClientException {
          return (
            claims: freshClaims,
            unchecked: false,
            signInCodes: const <String, SignInLapse>{},
          );
        }
      }
    }
    final outcome = await _verifyClaims(pubkey: pubkey, claims: freshClaims);
    if (!outcome.inconclusive) {
      return (
        claims: outcome.verified,
        unchecked: false,
        signInCodes: outcome.signInCodes,
      );
    }
    final kept = _preserveKnownGoodClaims(
      freshClaims: freshClaims,
      knownGoodClaims: [...?cached?.claims, ...renderedClaims],
      outcome: outcome,
    );
    final keptKeys = {for (final claim in kept) _identityKeyOf(claim)};
    final unchecked = !keptKeys.containsAll(outcome.inconclusiveKeys);
    // A sign-in code is a confirmed negative, so [kept] never holds its claim.
    return (
      claims: kept,
      unchecked: unchecked,
      signInCodes: outcome.signInCodes,
    );
  }

  /// Reads [pubkey]'s claims together with the verifier's verdict on each.
  ///
  /// A verifier that cannot be reached, or that could not check one of the
  /// claims right now, is not a failure here: the links are the user's own data
  /// and stay visible, flagged as unchecked through
  /// [IdentityClaimStatus.verifierReachable]. Only the relay read can throw.
  ///
  /// Throws [StateError] if the repository was built without write
  /// dependencies.
  Future<IdentityClaimStatus> claimsWithVerdicts(String pubkey) async {
    final tags = await _currentIdentityTags(pubkey);
    final claims = parseClaims(pubkey, tags);
    try {
      final resolved = await _resolveClaims(
        pubkey: pubkey,
        freshTags: tags,
        cached: await cachedVerifiedClaims(pubkey: pubkey, tags: tags),
        renderedClaims: const [],
      );
      return IdentityClaimStatus(
        claims: claims,
        verifiedKeys: {
          for (final claim in resolved.claims) _identityKeyOf(claim),
        },
        verifierReachable: !resolved.unchecked,
        signInCodes: resolved.signInCodes,
      );
    } on VerifierClientException {
      return IdentityClaimStatus(
        claims: claims,
        verifiedKeys: const {},
        verifierReachable: false,
      );
    }
  }

  /// Asks the verifier to check one claim, before it exists on any event.
  ///
  /// Deliberately does not touch the verdict snapshot: the claim is not on
  /// the identity event yet, and caching a verdict for a link that is never
  /// published would leave a snapshot entry nothing can ever match.
  ///
  /// Throws [VerifierClientException] subtypes.
  Future<VerificationResult> verifyClaim(IdentityClaim claim) {
    return _verifierClient.verifySingle(claim);
  }

  /// Lists the platforms the verifier currently accepts claims for.
  ///
  /// Platforms the service reports as unsupported are dropped: offering one
  /// leads to a link that can never verify. The whole answer is kept for
  /// [startingPlatform] and [platform].
  ///
  /// Throws [VerifierClientException] subtypes when the verifier can't be
  /// reached or answers with an error, and [FormatException] or [TypeError]
  /// when its answer can't be read.
  Future<List<VerifierPlatform>> supportedPlatforms() async {
    // Kept before the read stops counting as in flight, so nothing finds the
    // read finished with the older answer still kept.
    final platforms = await (_platformsInFlight ??= _verifierClient
        .fetchPlatforms()
        .then((platforms) => _lastPlatforms = platforms)
        .whenComplete(() => _platformsInFlight = null));
    return platforms.where((platform) => platform.supported).toList();
  }

  /// [key]'s entry for a screen to start from without waiting: the one in
  /// the last `/platforms` answer, or one that offers no sign-in until
  /// [platform] has heard from the verifier.
  ///
  /// While a refresh is in flight the last answer may be about to change, so
  /// the entry offers no sign-in then either: a sign-in started from it
  /// could outlive the verifier turning it off.
  VerifierPlatform startingPlatform(String key) =>
      (_platformsInFlight == null ? _lastKnownPlatform(key) : null) ??
      _unlisted(key, oauth: false);

  /// [key]'s entry, asking the verifier first when it hasn't answered yet,
  /// and waiting for a read already in flight so a refresh isn't read past.
  ///
  /// A platform the answer doesn't list offers no sign-in: the verifier has
  /// no such platform. When the verifier can't be asked, the last answer
  /// decides; with none, `oauth` is left unknown, so
  /// [VerifierPlatform.oauthPlatforms] decides, as it did before the verifier
  /// said. Any other error, such as an answer that can't be read, is thrown,
  /// and the screen keeps [startingPlatform]'s entry.
  Future<VerifierPlatform> platform(String key) async {
    if (_lastPlatforms == null || _platformsInFlight != null) {
      try {
        await supportedPlatforms();
      } on VerifierClientException catch (e) {
        // A failed refresh leaves the earlier answer, if any, to decide.
        final decides = _lastPlatforms == null
            ? 'the app list'
            : 'the last answer';
        Log.warning(
          'Verifier platforms unavailable, so $decides decides '
          'sign-in for $key: $e',
          name: 'IdentityClaimsRepository',
        );
        if (_lastPlatforms == null) return _unlisted(key, oauth: null);
      }
    }
    return _lastKnownPlatform(key) ?? _unlisted(key, oauth: false);
  }

  VerifierPlatform? _lastKnownPlatform(String key) {
    for (final platform in _lastPlatforms ?? const <VerifierPlatform>[]) {
      if (platform.key == key) return platform;
    }
    return null;
  }

  // Only the key and the sign-in flag matter to the screens that use these:
  // every label they show comes from the key.
  static VerifierPlatform _unlisted(String key, {required bool? oauth}) =>
      VerifierPlatform(key: key, label: key, supported: true, oauth: oauth);

  /// Starts [platform]'s sign-in so its owner can confirm it, and returns the
  /// provider page to open, or null when this deployment has no sign-in for it.
  ///
  /// See `VerifierClient.startSignIn`.
  Future<Uri?> startSignIn({
    required String platform,
    required String pubkey,
    required String returnUrl,
    required String startCheck,
    String? handle,
  }) {
    return _verifierClient.startSignIn(
      platform: platform,
      pubkey: pubkey,
      returnUrl: returnUrl,
      startCheck: startCheck,
      handle: handle,
    );
  }

  /// Asks the verifier to count a sign-in, with the identity event [signClaim]
  /// signed for it. Send the same [signed] again after a lost answer.
  ///
  /// See `VerifierClient.confirmSignIn`.
  Future<SignInConfirmation> confirmSignIn({
    required String code,
    required String startSecret,
    required SignedIdentityClaim signed,
  }) {
    return _verifierClient.confirmSignIn(
      code: code,
      startSecret: startSecret,
      event: signed.eventJson,
    );
  }

  /// Links [claim] by writing it into the signer's kind-10011 identity event,
  /// and returns the `i` tags the published event carries.
  ///
  /// Any existing claim for the same `platform:identity` is replaced — that
  /// is how a re-link with a fresh proof updates in place. Every other tag on
  /// the event is carried through untouched, including claims for platforms
  /// this app does not know about: the event is the user's, and a client that
  /// cannot render a tag has no business dropping it. A profile whose claims
  /// still live in kind-0 tags has them carried into this first kind-10011
  /// write, matching what the verifier's web UI does.
  ///
  /// [replacingIdentity] is the identity the claim was sent to the verifier
  /// under, when the verifier confirmed it under a different one. The claim
  /// for that identity on the same platform is replaced too, so linking an
  /// account again leaves one tag for it whichever form it was saved in.
  ///
  /// This publishes what it is told to. Confirming the claim with the
  /// verifier first is the caller's job — an unverified `i` tag is valid
  /// NIP-39 and simply renders unverified.
  ///
  /// Throws:
  ///
  /// * [StateError] if the repository was built without write dependencies.
  /// * [IdentityClaimReadException] if the claims already on the identity
  ///   event cannot be read, so writing would drop them.
  /// * [IdentityClaimNotSignedException], a kind of
  ///   [IdentityClaimPublishException], if the event cannot be signed.
  /// * [IdentityClaimPublishException] if no relay confirms it.
  Future<List<List<String>>> publishClaim(
    IdentityClaim claim, {
    String? replacingIdentity,
  }) async {
    return publishSignedClaim(
      await signClaim(claim, replacingIdentity: replacingIdentity),
    );
  }

  /// Builds and signs the identity event that links [claim], without
  /// publishing it. [confirmBinding] goes on the new claim's tag as a fourth
  /// value, for a sign-in the verifier confirms before it is published
  /// (#10119). [replacingIdentity] names another identity on the same
  /// platform whose tag the event drops in this claim's place: the form sent
  /// to the verifier, as for [publishClaim], or a sign-in link being renewed.
  ///
  /// With [replaceOnlySignIn], [replacingIdentity] is replaced only when every
  /// tag under it on the event is a sign-in link: renewing a sign-in must not
  /// drop a proof-post link it was pointed at. Otherwise the claim is added
  /// beside it, and [SignedIdentityClaim.replacedKey] is null.
  ///
  /// Throws:
  ///
  /// * [StateError] if the repository was built without write dependencies.
  /// * [IdentityClaimReadException] if the claims already on the identity
  ///   event cannot be read, so writing would drop them.
  /// * [IdentityClaimNotSignedException] if the event cannot be signed.
  Future<SignedIdentityClaim> signClaim(
    IdentityClaim claim, {
    String? confirmBinding,
    String? replacingIdentity,
    bool replaceOnlySignIn = false,
  }) async {
    final base = await _currentIdentityEventBase(claim.pubkey);
    final key = _identityKeyOf(claim);
    final namedKey = replacingIdentity == null
        ? null
        : _identityKeyOf(
            IdentityClaim(
              pubkey: claim.pubkey,
              platform: claim.platform,
              identity: replacingIdentity,
              proof: claim.proof,
            ),
          );
    final replacedKey =
        namedKey != null &&
            (!replaceOnlySignIn || _linksOnlyBySignIn(base.tags, namedKey))
        ? namedKey
        : null;
    final droppedKeys = {key, ?replacedKey};
    final tags = [
      for (final tag in base.tags)
        if (!droppedKeys.contains(_tagIdentityKeyOrNull(tag))) tag,
      [
        'i',
        '${claim.platform}:${claim.identity}',
        claim.proof,
        ?confirmBinding,
      ],
    ];
    final event = await _signIdentityEvent(
      claim.pubkey,
      content: base.content,
      after: base.source,
      tags: tags,
    );
    return SignedIdentityClaim._(
      pubkey: claim.pubkey,
      event: event,
      tags: tags,
      claimKey: key,
      replacedKey: replacedKey,
    );
  }

  // Whether [tags] link the account under [key] by signing in and by nothing
  // else: dropping the key drops every tag under it, a proof post included.
  static bool _linksOnlyBySignIn(List<List<String>> tags, String key) {
    final proofs = [
      for (final tag in tags)
        if (_tagIdentityKeyOrNull(tag) == key) tag[2],
    ];
    return proofs.isNotEmpty &&
        proofs.every((proof) => proof == IdentityClaim.oauthProof);
  }

  /// Publishes an identity event [signClaim] signed, and returns its `i` tags.
  ///
  /// Throws [IdentityClaimPublishException] if no relay confirms it.
  Future<List<List<String>>> publishSignedClaim(
    SignedIdentityClaim signed,
  ) async {
    final published = await _publishSignedIdentityEvent(
      signed.pubkey,
      signed.event,
      signed.tags,
    );
    // Linking again undoes an earlier unlink from this session, once a relay
    // has the event with it: a relink no relay took leaves the unlink standing.
    _lastRemovedKeys[signed.pubkey]?.remove(signed.claimKey);
    // Counted as removed only once a relay has the event without it.
    if (signed.replacedKey case final replacedKey?) {
      (_lastRemovedKeys[signed.pubkey] ??= <String>{}).add(replacedKey);
    }
    return published;
  }

  /// Unlinks the claim matching [claim]'s `platform:identity` and returns the
  /// `i` tags left on the event.
  ///
  /// Proof-agnostic, so a claim whose proof was rotated elsewhere is still
  /// removed. When the claim is not on the event, nothing is published and
  /// the current tags are returned unchanged — re-publishing an identical
  /// event would only churn relays.
  ///
  /// An OAuth-linked claim also asks the verifier to drop its sign-in record,
  /// so the link stops counting there too and re-linking asks the provider
  /// again. The list just published is the proof, so nothing else is signed.
  /// That call is best-effort: the tag is already gone, which is what the
  /// user asked for, and a verifier that refuses the revoke must not turn a
  /// completed unlink into an error.
  ///
  /// Throws the same exceptions as [publishClaim].
  Future<List<List<String>>> removeClaim(IdentityClaim claim) async {
    final base = await _currentIdentityEventBase(claim.pubkey);
    final key = _identityKeyOf(claim);
    final next = [
      for (final tag in base.tags)
        if (_tagIdentityKeyOrNull(tag) != key) tag,
    ];
    if (next.length == base.tags.length) return identityTagsOf(base.tags);
    final list = await _signIdentityEvent(
      claim.pubkey,
      content: base.content,
      after: base.source,
      tags: next,
    );
    final published = await _publishSignedIdentityEvent(
      claim.pubkey,
      list,
      next,
    );
    (_lastRemovedKeys[claim.pubkey] ??= <String>{}).add(key);
    await _revokeOAuthLink(claim, list);
    return published;
  }

  /// Drops the verifier's sign-in record for [claim], with [list], the
  /// published kind 10011 that no longer holds it, as the proof.
  ///
  /// No-op unless the claim was actually OAuth-linked. Never throws.
  Future<void> _revokeOAuthLink(IdentityClaim claim, Event list) async {
    if (claim.proof != IdentityClaim.oauthProof) return;
    if (!VerifierPlatform.oauthPlatforms.contains(claim.platform)) return;

    try {
      await _verifierClient.revokeOAuth(
        platform: claim.platform,
        identity: claim.identity,
        pubkey: claim.pubkey,
        list: list.toJson(),
      );
    } on Object catch (e) {
      Log.warning(
        'Verifier OAuth revoke failed for ${claim.platform}: $e',
        name: 'IdentityClaimsRepository',
      );
    }
  }

  /// Whether the signed-in user holds Divine Confirmation, as the verifier
  /// answers a NIP-98 request signed by this repository's signer.
  ///
  /// Remembers the last definite answer as long as the verifier does:
  /// [ConfirmationAccess.has] for five minutes, [ConfirmationAccess.hasNot]
  /// for 60 seconds. Shares a check already in flight, ahead of a remembered
  /// answer, so a call made during a refresh gets the refresh's answer.
  /// [refresh] asks again, for a re-check after a purchase or a refusal.
  /// An [ConfirmationAccess.unknown] answer is a blip, not a fact, so it is
  /// returned but not remembered: the next call asks again.
  /// The exception is a check that couldn't ask at all, because the signer
  /// can't sign without prompting: it says nothing against a
  /// [ConfirmationAccess.has] still remembered, such as one the user just
  /// approved a signature for, so that answer stands for the rest of its five
  /// minutes.
  /// Callers of a check a newer one overtook get the newest check's answer.
  ///
  /// Signs only through the passive signer, so it never prompts the user,
  /// unless [allowPrompt] is set. That is for a check the user asked for,
  /// such as tapping buy: a bunker or external signer can't sign without
  /// asking, so without it their answer is always unknown. The passive signer
  /// is still tried first, and the user is asked only when it declines, for as
  /// long as their signer waits. It always asks the verifier again, and keeps
  /// its own answer when a newer check comes back unknown or couldn't ask.
  ///
  /// Never throws: no signer, a declined signature, a passive signer that
  /// does not answer within 15 seconds, an unreachable verifier or one
  /// without the endpoint is [ConfirmationAccess.unknown], which callers
  /// treat like [ConfirmationAccess.has].
  Future<ConfirmationAccess> confirmationAccess({
    bool refresh = false,
    bool allowPrompt = false,
  }) {
    if (!refresh && !allowPrompt) {
      final inFlight = _confirmationAccessInFlight;
      if (inFlight != null) return inFlight.then((answer) => answer.access);
      final remembered = _rememberedConfirmationAccess;
      if (remembered != null) return Future.value(remembered);
    }
    late final Future<_ConfirmationAnswer> check;
    check = _askConfirmationAccess(allowPrompt: allowPrompt).then((answer) {
      final latest = _latestConfirmationAccess;
      if (latest != null && !identical(latest, check)) {
        // A newer check overtook this one, usually a refresh, or a plain
        // call made after a refresh finished unknown. This answer is older,
        // so its callers follow the newest check instead, whether it is
        // still running or already finished, and this answer is not
        // remembered.
        if (!allowPrompt) return latest;
        return latest.then((newer) {
          if (newer.asked && newer.access != ConfirmationAccess.unknown) {
            return newer;
          }
          // This answer stands, so it is the one to remember, unless a third
          // check has started since. A declined prompt is no answer.
          if (answer.access != ConfirmationAccess.unknown &&
              identical(latest, _latestConfirmationAccess)) {
            _rememberConfirmationAccess(
              answer.access,
              signinRequiresConfirmation: answer.signinRequiresConfirmation,
              pubkey: answer.pubkey,
            );
          }
          return answer;
        });
      }
      _confirmationAccessInFlight = null;
      if (!answer.asked &&
          !allowPrompt &&
          _rememberedConfirmationAccess == ConfirmationAccess.has) {
        return (
          access: ConfirmationAccess.has,
          signinRequiresConfirmation: _signInRequiresConfirmation,
          asked: false,
          pubkey: null,
        );
      }
      _rememberConfirmationAccess(
        answer.access,
        signinRequiresConfirmation: answer.asked
            ? answer.signinRequiresConfirmation
            : _signInRequiresConfirmation,
        pubkey: answer.pubkey,
      );
      return answer;
    });
    _confirmationAccessInFlight = _latestConfirmationAccess = check;
    return check.then((answer) => answer.access);
  }

  void _rememberConfirmationAccess(
    ConfirmationAccess access, {
    required bool signinRequiresConfirmation,
    String? pubkey,
  }) {
    _lastConfirmationAccess = access == ConfirmationAccess.unknown
        ? null
        : access;
    if (access != ConfirmationAccess.unknown) {
      _signInRequiresConfirmation = signinRequiresConfirmation;
    }
    _lastConfirmationAccessAt = clock.now();
    // Invalidate the cached profile checkmark status for this account whenever
    // a definite Confirmation access answer arrives (purchase, restore, or
    // lapse), so the profile header updates without waiting for TTL expiry.
    if (access != ConfirmationAccess.unknown) {
      final target = pubkey != null && pubkey.isNotEmpty
          ? pubkey
          : _nostrClient?.publicKey;
      if (target != null && target.isNotEmpty) {
        invalidateProfileConfirmed(target);
      }
    }
  }

  /// The last definite answer, while it may still be reused.
  ConfirmationAccess? get _rememberedConfirmationAccess {
    final last = _lastConfirmationAccess;
    final at = _lastConfirmationAccessAt;
    if (last == null || at == null) return null;
    final lifetime = last == ConfirmationAccess.has
        ? _hasLifetime
        : _hasNotLifetime;
    return clock.now().difference(at) < lifetime ? last : null;
  }

  Future<_ConfirmationAnswer> _askConfirmationAccess({
    required bool allowPrompt,
  }) async {
    final signPassively = _signPassively;
    final signWithPrompt = allowPrompt ? _signEvent : null;
    const notAsked = (
      access: ConfirmationAccess.unknown,
      signinRequiresConfirmation: false,
      asked: false,
      pubkey: null,
    );
    if (signPassively == null && signWithPrompt == null) return notAsked;
    var asked = false;
    try {
      final tags = [
        ['u', _verifierClient.confirmationAccessUrl],
        ['method', 'GET'],
      ];
      var event = await signPassively
          ?.call(content: '', tags: tags)
          .timeout(_passiveSignTimeout);
      // No timeout on a prompt: the user is reading it.
      event ??= await signWithPrompt?.call(
        kind: _nip98EventKind,
        content: '',
        tags: tags,
      );
      if (event == null) {
        Log.warning(
          'Confirmation access check skipped: the signer declined',
          name: 'IdentityClaimsRepository',
        );
        return notAsked;
      }
      asked = true;
      final status = await _verifierClient.fetchConfirmationAccessStatus(
        nip98Event: event.toJson(),
      );
      return (
        access: switch (status.hasAccess) {
          true => ConfirmationAccess.has,
          false => ConfirmationAccess.hasNot,
          null => ConfirmationAccess.unknown,
        },
        signinRequiresConfirmation:
            status.signinRequires == SigninRequirement.confirmation,
        asked: true,
        pubkey: event.pubkey,
      );
    } on VerifierApiException catch (e) {
      Log.warning(
        'Confirmation access check refused by the verifier: '
        'HTTP ${e.statusCode}',
        name: 'IdentityClaimsRepository',
      );
      return (
        access: ConfirmationAccess.unknown,
        signinRequiresConfirmation: false,
        asked: asked,
        pubkey: null,
      );
    } on Object catch (e) {
      // Only the type: a signer's message can name the account.
      Log.warning(
        'Confirmation access check failed: ${e.runtimeType}',
        name: 'IdentityClaimsRepository',
      );
      return (
        access: ConfirmationAccess.unknown,
        signinRequiresConfirmation: false,
        asked: asked,
        pubkey: null,
      );
    }
  }

  /// Reads the `i` tags currently on [pubkey]'s identity event, for display.
  ///
  /// Uncached on purpose. A read that not every relay answered is not taken as
  /// "no claims": a list that empties itself on a relay hiccup reads as "my
  /// links are gone", so an unsettled read that brought nothing back shows the
  /// last known good snapshot instead (#6154). Writes read through
  /// [_currentIdentityEventBase], which refuses rather than guesses.
  Future<List<List<String>>> _currentIdentityTags(String pubkey) async {
    final client = _writeDeps().client;
    // An OAuth link sends the app to the browser and back, and the relay pool
    // does not survive that round trip. Reconnect first, exactly as the
    // publish path already does before sending.
    if (client.connectedRelays.isEmpty) {
      await client.retryDisconnectedRelays();
    }
    final identityRead = await _newestEventOfKind(
      client,
      pubkey,
      identityEventKind,
    );
    final identityEvent = identityRead.event;
    if (identityEvent != null) {
      final base = await _identityEventBase(
        pubkey,
        identityEvent,
        forWrite: false,
      );
      return identityTagsOf(base.tags);
    }

    // An inconclusive kind-10011 read is not evidence that the profile has no
    // identity event, and the kind-0 fallback cannot tell the difference:
    // every profile has a kind-0, so it answers either way and would report
    // "no claims" for a profile whose claims simply did not arrive.
    //
    // ProfileRepository._fetchIdentityEvent answers the partial-read question
    // the other way for display, on purpose — see the note there.
    if (!identityRead.conclusive) {
      final cachedRow = await _cachedIdentityRow(pubkey);
      final cached = _decodeSnapshotRow(cachedRow, pubkey);
      // A kind-10011-sourced row counts even with no claims on it: that is
      // what unlinking the last claim leaves behind, and falling through to
      // kind-0 there would show the pre-migration claims the user removed.
      final mirrorsIdentityEvent = cachedRow?.sourceKind == identityEventKind;
      if (cached != null && (cached.isNotEmpty || mirrorsIdentityEvent)) {
        Log.warning(
          'Inconclusive kind-$identityEventKind read for '
          '${pubkeyForLogs(pubkey)}; serving the snapshot with '
          '${cached.length} claim tag(s) rather than the kind-0 fallback',
          name: 'IdentityClaimsRepository',
        );
        return identityTagsOf(cached);
      }
      Log.warning(
        'Inconclusive kind-$identityEventKind read for '
        '${pubkeyForLogs(pubkey)} and no snapshot to fall back on; '
        'continuing to kind-0, which cannot distinguish "no claims" from '
        '"claims did not arrive"',
        name: 'IdentityClaimsRepository',
      );
    }

    final legacyEvent = (await _newestEventOfKind(client, pubkey, 0)).event;
    if (legacyEvent != null) {
      final tags = _mergeWithLastPublished(
        pubkey,
        identityTagsOf(legacyEvent.tags),
      );
      Log.info(
        'No kind-$identityEventKind event for ${pubkeyForLogs(pubkey)}; kind-0 '
        'carries '
        '${tags.length} claim tag(s)',
        name: 'IdentityClaimsRepository',
      );
      return tags;
    }

    final cached = await _cachedIdentityTags(pubkey);
    Log.warning(
      'No identity event returned for ${pubkeyForLogs(pubkey)}; snapshot has '
      '${cached?.length ?? 0} claim tag(s)',
      name: 'IdentityClaimsRepository',
    );
    return identityTagsOf(cached ?? const []);
  }

  /// Reads the identity event a write replaces, with every relay answering.
  ///
  /// Kind 10011 is replaced whole, so a write built from a read that a relay
  /// did not answer deletes whatever only that relay holds, such as a link
  /// added on another device. [NostrClient.readCurrentVersion] counts every
  /// configured relay, a silent one and one that refused the connection alike,
  /// so a read it cannot finish is refused here rather than published over
  /// (#11248). A pre-migration profile keeps its claims on kind 0, and that
  /// seed is read the same way once every relay has said there is no identity
  /// event.
  Future<_IdentityEventBase> _currentIdentityEventBase(String pubkey) async {
    final client = _writeDeps().client;
    // Reconnect after the OAuth round trip, as the display read does, so the
    // first write after returning is not refused for a pool still waking up.
    if (client.connectedRelays.isEmpty) {
      await client.retryDisconnectedRelays();
    }
    // Even if the sweep left the shared pool disconnected, the strict read
    // can recover by asking the configured relays on fresh connections.
    final identity = await client.readCurrentVersion(
      kind: identityEventKind,
      pubkey: pubkey,
    );
    switch (identity) {
      case CurrentVersionFound(:final event):
        return _identityEventBase(pubkey, event, forWrite: true);
      case CurrentVersionFailed(noRelay: true):
        throw const IdentityClaimReadException(
          'No relay could be asked, so the current links cannot be read',
        );
      case CurrentVersionFailed():
        throw const IdentityClaimReadException(
          'A relay did not answer the identity event read, so a newer version '
          'only it holds would be replaced — refusing to publish',
        );
      case CurrentVersionAbsent():
        break;
    }
    final legacy = await client.readCurrentVersion(kind: 0, pubkey: pubkey);
    final legacyTags = switch (legacy) {
      CurrentVersionFound(:final event) => identityTagsOf(event.tags),
      CurrentVersionAbsent() => const <List<String>>[],
      CurrentVersionFailed() => throw const IdentityClaimReadException(
        'A relay did not answer the kind-0 read that seeds the identity event '
        '— refusing to publish without the claims it may carry',
      ),
    };
    final tags = _mergeWithLastPublished(pubkey, legacyTags);
    Log.info(
      'No kind-$identityEventKind event on any relay for '
      '${pubkeyForLogs(pubkey)}; kind-0 carries ${legacyTags.length} claim '
      'tag(s)',
      name: 'IdentityClaimsRepository',
    );
    await _refuseIfLocalEvidenceIsAhead(pubkey, tags);
    return _IdentityEventBase(tags: tags, content: '');
  }

  /// The base for [event], merged with what this device published and stamped
  /// with the coordinates the next write must supersede.
  ///
  /// A write refuses an [event] older than the one this device already
  /// mirrors, which [_refuseIfSnapshotIsNewer] explains.
  Future<_IdentityEventBase> _identityEventBase(
    String pubkey,
    Event event, {
    required bool forWrite,
  }) async {
    final tags = _mergeWithLastPublished(
      pubkey,
      event.tags,
      identityEventCreatedAt: event.createdAt,
      identityEventId: event.id,
    );
    // The merge drops its record once the relay catches up, so an entry that
    // survives it is strictly newer than what came back — and the merged tags
    // carry at least what it published, so stamping the snapshot with its
    // coordinates never claims more than the row holds.
    final pending = _lastPublishedTags[pubkey];
    final source = (
      createdAt: pending?.createdAt ?? event.createdAt,
      id: pending?.id ?? event.id,
    );
    Log.info(
      'Identity event for ${pubkeyForLogs(pubkey)} carries '
      '${identityTagsOf(tags).length} claim tag(s)',
      name: 'IdentityClaimsRepository',
    );
    if (forWrite) await _refuseIfSnapshotIsNewer(pubkey, source);
    await _cacheIdentityTags(pubkey, identityTagsOf(tags), source: source);
    return _IdentityEventBase(
      tags: tags,
      content: event.content,
      source: source,
    );
  }

  /// Refuses a write seeded from kind 0 when this device knows more claims.
  ///
  /// Reached only after every relay answered without an identity event. A
  /// device whose snapshot or verdict record holds claims the seed lacks is
  /// looking at relays that lost the identity event or never got it, and
  /// publishing would replace it with a set that predates those claims.
  ///
  /// A claim unlinked in this session is not evidence of a lagging read, so
  /// [_lastRemovedKeys] is excluded rather than counted as missing.
  Future<void> _refuseIfLocalEvidenceIsAhead(
    String pubkey,
    List<List<String>> tags,
  ) async {
    final present = {for (final tag in tags) _tagIdentityKey(tag)};
    final removed = _lastRemovedKeys[pubkey] ?? const <String>{};
    final snapshot = identityTagsOf(
      await _cachedIdentityTags(pubkey) ?? const [],
    );
    final missing = snapshot
        .map(_tagIdentityKey)
        .where((key) => !present.contains(key) && !removed.contains(key))
        .length;
    if (missing > 0) {
      throw IdentityClaimReadException(
        'No kind-$identityEventKind event came back and the kind-0 fallback '
        'is missing $missing claim(s) this device has already seen — '
        'refusing to publish over them',
      );
    }
    if (tags.isEmpty && await _hasVerdictSnapshot(pubkey)) {
      throw const IdentityClaimReadException(
        'No relay holds an identity event and kind 0 carries no claims, but '
        'verified claims are on record for this profile — refusing to publish '
        'over them',
      );
    }
  }

  /// Refuses a write whose kind-10011 read is an older revision than the one
  /// this device has already mirrored.
  ///
  /// Kind 10011 is replaceable, so the only thing that can legitimately drop a
  /// claim is a *newer* event: unlinking on another device replaces the event
  /// and moves `created_at` forward. An older event coming back is a relay
  /// that has not caught up — after an app restart, or on a session where
  /// [_lastPublishedTags] cannot vouch for the claim — and publishing on it
  /// would replace the current event with a set that predates what this
  /// device has already seen. That is the same silent unlink the empty-read
  /// and kind-0 branches refuse, reached through the branch that used to
  /// trust the read outright (#7081).
  ///
  /// Only a strictly older read is refused, so a remote unlink is never
  /// blocked: its event is newer and goes through on the first attempt. A
  /// snapshot written before the source columns existed has nothing to
  /// compare against and is skipped rather than guessed at; the next read
  /// stamps it.
  Future<void> _refuseIfSnapshotIsNewer(
    String pubkey,
    _IdentitySource source,
  ) async {
    final cached = await _cachedIdentitySource(pubkey);
    if (cached == null || !_isBehind(source, cached)) return;
    throw IdentityClaimReadException(
      'The kind-$identityEventKind event that came back (created_at '
      '${source.createdAt}) is an older revision than the one this device '
      'has already seen (created_at ${cached.createdAt}) — refusing to '
      'publish over it',
    );
  }

  /// Whether [source] is superseded by [other] under NIP-01 ordering.
  static bool _isBehind(_IdentitySource source, _IdentitySource other) =>
      compareIdentityEvents(
        createdAt: source.createdAt,
        id: source.id,
        otherCreatedAt: other.createdAt,
        otherId: other.id,
      ) <
      0;

  /// Whether the verdict snapshot has ever recorded a verified claim here.
  Future<bool> _hasVerdictSnapshot(String pubkey) async {
    final dao = _verificationsDao;
    if (dao == null) return false;
    try {
      final row = await dao.getVerification(pubkey);
      if (row == null) return false;
      return _decodeSnapshot(row.verifiedClaimsJson)?.isNotEmpty ?? false;
    } on Object catch (e) {
      Log.warning(
        'Verdict snapshot read failed for ${pubkeyForLogs(pubkey)}: $e',
        name: 'IdentityClaimsRepository',
      );
      return false;
    }
  }

  /// Last known `i` tags from the local snapshot, or null when there is none
  /// or it cannot be read.
  ///
  /// Any source kind counts: a kind-0 row still proves the profile had claims,
  /// which is all this is asked for.
  Future<List<List<String>>?> _cachedIdentityTags(String pubkey) async =>
      _decodeSnapshotRow(await _cachedIdentityRow(pubkey), pubkey);

  /// Decodes [row]'s `i` tags, or null when absent or unreadable.
  ///
  /// Split out so a caller that already needs the row (to check its source
  /// kind) does not read the same row from the DAO twice.
  List<List<String>>? _decodeSnapshotRow(IdentityEventRow? row, String pubkey) {
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.tagsJson) as List<dynamic>;
      return [
        for (final tag in decoded)
          (tag as List<dynamic>).map((value) => value as String).toList(),
      ];
    } on Object catch (e) {
      Log.warning(
        'Identity-tags snapshot is unreadable for ${pubkeyForLogs(pubkey)}: $e',
        name: 'IdentityClaimsRepository',
      );
      return null;
    }
  }

  /// Coordinates of the identity event the local snapshot was built from, or
  /// null when there is no row, it cannot be read, or it carries none —
  /// a kind-0 fallback row, or a row written before those columns existed.
  Future<_IdentitySource?> _cachedIdentitySource(String pubkey) async {
    final row = await _cachedIdentityRow(pubkey);
    final createdAt = row?.sourceCreatedAt;
    final id = row?.sourceEventId;
    if (createdAt == null || id == null) return null;
    return (createdAt: createdAt, id: id);
  }

  Future<IdentityEventRow?> _cachedIdentityRow(String pubkey) async {
    final dao = _identityEventsDao;
    if (dao == null) return null;
    try {
      return await dao.getEvent(pubkey);
    } on Object catch (e) {
      Log.warning(
        'Identity-tags snapshot read failed for ${pubkeyForLogs(pubkey)}: $e',
        name: 'IdentityClaimsRepository',
      );
      return null;
    }
  }

  /// Reads the newest event of [kind] for [pubkey], reporting whether the
  /// read was conclusive.
  ///
  /// `queryEventsDetailed` with `requireAllRelaysSettled`, not `queryEvents`:
  /// the latter drops `timedOut` and `noRelays`, so a fan-out that settled on
  /// whichever relay answered first returns `[]` and is indistinguishable from
  /// "this profile has no identity event". Divine's identity events live on
  /// `relay.divine.video`; a general-purpose relay in the pool answering
  /// `EOSE` with nothing would end the read before the one relay that holds
  /// the event ever replied, and the claims would vanish from the profile with
  /// no error and no log (#6154).
  Future<({Event? event, bool conclusive})> _newestEventOfKind(
    NostrClient client,
    String pubkey,
    int kind,
  ) async {
    final result = await client.queryEventsDetailed(
      [
        Filter(kinds: [kind], authors: [pubkey], limit: 5),
      ],
      useCache: false,
      requireAllRelaysSettled: true,
    );
    final event = newestIdentityEvent(
      result.events.where((e) => e.kind == kind).toList(),
    );
    return (event: event, conclusive: !result.timedOut && !result.noRelays);
  }

  /// Signs a kind-10011 event carrying [tags], without publishing it.
  ///
  /// [after] is the event this one replaces. Kind 10011 is replaceable, so the
  /// new event has to supersede it under NIP-01 ordering — and `created_at` is
  /// in whole seconds, so a second write inside the same second would
  /// otherwise sign a tie, which NIP-01 breaks by lowest id and therefore
  /// resolves against this event half the time. A relay that keeps the older
  /// one drops the write silently; a relay that keeps the newer one leaves
  /// the snapshot mirroring an event this device now reads as stale, which
  /// [_refuseIfSnapshotIsNewer] then refuses forever. Dating the event one
  /// second past what it replaces removes the tie instead of picking a side
  /// (#7081).
  Future<Event> _signIdentityEvent(
    String pubkey, {
    required List<List<String>> tags,
    required String content,
    required _IdentitySource? after,
  }) async {
    final deps = _writeDeps();
    // The base is the newest event that came back; when none did, the
    // snapshot still carries the newest coordinates this device has seen.
    final replaced = after ?? await _cachedIdentitySource(pubkey);
    final event = await deps.sign(
      kind: identityEventKind,
      content: content,
      tags: tags,
      createdAt: replaced == null
          ? null
          : max(_nowSeconds(), replaced.createdAt + 1),
    );
    if (event == null) {
      throw const IdentityClaimNotSignedException(
        'Could not sign the identity event',
      );
    }
    return event;
  }

  /// Publishes [event], which carries [tags], and mirrors its claims locally.
  Future<List<List<String>>> _publishSignedIdentityEvent(
    String pubkey,
    Event event,
    List<List<String>> tags,
  ) async {
    final outcome = await _writeDeps().client.publishEventAwaitOk(event);
    if (outcome.failed) {
      throw IdentityClaimPublishException(
        'No relay confirmed the identity event: ${outcome.summary}',
      );
    }

    final identityTags = identityTagsOf(tags);
    await _cacheIdentityTags(
      pubkey,
      identityTags,
      source: (createdAt: event.createdAt, id: event.id),
    );
    _lastPublishedTags[pubkey] = _PublishedIdentityTags(
      tags: identityTags,
      createdAt: event.createdAt,
      id: event.id,
    );
    return identityTags;
  }

  /// Adds back any claim this device published that [relayTags] does not carry
  /// yet, so a relay that has not caught up cannot make the next write drop it.
  List<List<String>> _mergeWithLastPublished(
    String pubkey,
    List<List<String>> relayTags, {
    int? identityEventCreatedAt,
    String? identityEventId,
  }) {
    final published = _lastPublishedTags[pubkey];
    if (published == null) return relayTags;
    if (_isAtLeastAsNewAsLastPublished(
      published,
      identityEventCreatedAt: identityEventCreatedAt,
      identityEventId: identityEventId,
    )) {
      _lastPublishedTags.remove(pubkey);
      _lastRemovedKeys.remove(pubkey);
      return relayTags;
    }

    final removed = _lastRemovedKeys[pubkey] ?? const <String>{};
    final kept = [
      for (final tag in relayTags)
        if (!removed.contains(_tagIdentityKeyOrNull(tag))) tag,
    ];
    final present = {
      for (final tag in identityTagsOf(kept)) _tagIdentityKey(tag),
    };
    final missing = [
      for (final tag in published.tags)
        if (!present.contains(_tagIdentityKey(tag))) tag,
    ];
    if (missing.isEmpty && kept.length == relayTags.length) return relayTags;

    Log.warning(
      'Relay read for ${pubkeyForLogs(pubkey)} lags this device: re-adding '
      '${missing.length} '
      'published claim(s), dropping ${relayTags.length - kept.length} removed',
      name: 'IdentityClaimsRepository',
    );
    return [...kept, ...missing];
  }

  static bool _isAtLeastAsNewAsLastPublished(
    _PublishedIdentityTags published, {
    required int? identityEventCreatedAt,
    required String? identityEventId,
  }) {
    if (identityEventCreatedAt == null || identityEventId == null) return false;
    return !_isBehind(
      (createdAt: identityEventCreatedAt, id: identityEventId),
      (createdAt: published.createdAt, id: published.id),
    );
  }

  /// Mirrors the published tags into the local identity cache so the new
  /// link renders immediately.
  ///
  /// Skipped when [source] is an older revision than the event the row
  /// already mirrors: the snapshot only ever moves forward, so a relay read
  /// that is behind cannot quietly erase the evidence
  /// [_refuseIfSnapshotIsNewer] checks the next write against.
  ///
  /// Best-effort otherwise: a storage failure must not turn a landed publish
  /// into a thrown one.
  Future<void> _cacheIdentityTags(
    String pubkey,
    List<List<String>> tags, {
    required _IdentitySource source,
  }) async {
    final cached = await _cachedIdentitySource(pubkey);
    if (cached != null && _isBehind(source, cached)) {
      Log.warning(
        'Identity snapshot for ${pubkeyForLogs(pubkey)} mirrors a newer event '
        '(created_at '
        '${cached.createdAt}) than the one just read (created_at '
        '${source.createdAt}); keeping the snapshot',
        name: 'IdentityClaimsRepository',
      );
      return;
    }
    try {
      await _identityEventsDao?.upsertEvent(
        pubkey: pubkey,
        tagsJson: jsonEncode(tags),
        sourceKind: identityEventKind,
        sourceCreatedAt: source.createdAt,
        sourceEventId: source.id,
      );
    } on Object catch (e) {
      Log.warning(
        'Identity-tags cache write after publish failed for '
        '${pubkeyForLogs(pubkey)}: $e',
        name: 'IdentityClaimsRepository',
      );
    }
  }

  ({NostrClient client, IdentityEventSigner sign}) _writeDeps() {
    final client = _nostrClient;
    final sign = _signEvent;
    if (client == null || sign == null) {
      throw StateError(
        'IdentityClaimsRepository was built without a NostrClient and signer, '
        'so it cannot write identity claims',
      );
    }
    return (client: client, sign: sign);
  }

  /// Normalized `platform:identity` key of a raw `i` tag.
  static String _tagIdentityKey(List<String> tag) => tag[1].toLowerCase();

  /// Normalized `platform:identity` key when [tag] is a raw `i` tag.
  static String? _tagIdentityKeyOrNull(List<String> tag) =>
      tag.length >= 3 && tag[0] == 'i' ? _tagIdentityKey(tag) : null;

  /// Asks the verifier to re-check [claims] and returns only the verified
  /// ones, preserving input order.
  ///
  /// On success the persistent snapshot for [pubkey] is updated: verified
  /// tuples are stored with the batch's minimum `checked_at`; a zero-verified
  /// response deletes the snapshot. Only positive verdicts are ever persisted —
  /// and when any result is inconclusive (see
  /// [VerificationResult.isInconclusive]) no new verdicts are written, so a
  /// rate-limit burst or a platform outage cannot overwrite real verdicts. The
  /// one exception: entries whose own result is a confirmed negative are
  /// pruned from the snapshot even in an inconclusive batch, so a negated
  /// claim cannot keep resurrecting from cache.
  ///
  /// Throws [VerifierClientException] subtypes.
  Future<_VerificationOutcome> _verifyClaims({
    required String pubkey,
    required List<IdentityClaim> claims,
  }) async {
    if (claims.isEmpty) {
      _profileConfirmed[pubkey.toLowerCase()] = (
        confirmed: false,
        at: clock.now(),
      );
      return const _VerificationOutcome(verified: []);
    }
    final results = await _verifierClient.verifyBatch(claims);
    final verifiedKeys = <String>{
      for (final r in results)
        if (r.verified)
          '${r.platform.toLowerCase()}:${r.identity.toLowerCase()}',
    };
    final inconclusiveKeys = <String>{
      for (final r in results)
        if (r.isInconclusive)
          '${r.platform.toLowerCase()}:${r.identity.toLowerCase()}',
    };
    final confirmedNegativeKeys = <String>{
      for (final r in results)
        if (!r.verified && !r.isInconclusive)
          '${r.platform.toLowerCase()}:${r.identity.toLowerCase()}',
    };
    final signInCodes = <String, SignInLapse>{
      for (final r in results)
        if (signInLapseFromCode(r.code) case final lapse? when !r.verified)
          '${r.platform.toLowerCase()}:${r.identity.toLowerCase()}': lapse,
    };
    final verified = claims
        .where((c) => verifiedKeys.contains(_identityKeyOf(c)))
        .toList();
    final confirmed = verified.isEmpty
        ? (inconclusiveKeys.isEmpty ? false : null)
        : results.any((r) => r.verified && r.confirmed == true)
        ? true
        : results.any((r) => r.verified && r.confirmed == false)
        ? false
        : null;
    if (confirmed != null || verified.isNotEmpty) {
      _profileConfirmed[pubkey.toLowerCase()] = (
        confirmed: confirmed,
        at: clock.now(),
      );
    }
    await _persistOutcome(
      pubkey: pubkey,
      results: results,
      verified: verified,
      inconclusive: inconclusiveKeys.isNotEmpty,
      confirmedNegativeKeys: confirmedNegativeKeys,
    );
    return _VerificationOutcome(
      verified: verified,
      inconclusiveKeys: inconclusiveKeys,
      confirmedNegativeKeys: confirmedNegativeKeys,
      signInCodes: signInCodes,
    );
  }

  /// Preservation for an inconclusive batch: a fresh claim survives when its
  /// own result verified it, or when it was known-good (snapshot or rendered)
  /// and its own result was not a confirmed negative. Matching is per
  /// `platform:identity`, case-insensitive and proof-agnostic — the verifier
  /// judges identities, not proof strings, so a rotated proof must not silently
  /// drop a chip while the verdict is inconclusive.
  List<IdentityClaim> _preserveKnownGoodClaims({
    required List<IdentityClaim> freshClaims,
    required List<IdentityClaim> knownGoodClaims,
    required _VerificationOutcome outcome,
  }) {
    final knownGoodKeys = {
      for (final claim in knownGoodClaims) _identityKeyOf(claim),
    };
    final verifiedKeys = {
      for (final claim in outcome.verified) _identityKeyOf(claim),
    };
    return [
      for (final claim in freshClaims)
        if (verifiedKeys.contains(_identityKeyOf(claim)) ||
            (knownGoodKeys.contains(_identityKeyOf(claim)) &&
                !outcome.confirmedNegativeKeys.contains(_identityKeyOf(claim))))
          claim,
    ];
  }

  Future<void> _persistOutcome({
    required String pubkey,
    required List<VerificationResult> results,
    required List<IdentityClaim> verified,
    required bool inconclusive,
    required Set<String> confirmedNegativeKeys,
  }) async {
    final dao = _verificationsDao;
    if (dao == null) return;

    if (inconclusive) {
      // An inconclusive batch persists no new verdicts, but any per-claim
      // confirmed negative inside it is conclusive — prune those tuples
      // so a negated claim cannot resurrect from the snapshot through
      // the instant path or the fresh-and-covering skip.
      await _pruneConfirmedNegatives(dao, pubkey, confirmedNegativeKeys);
      return;
    }

    if (verified.isEmpty) {
      await dao.deleteVerification(pubkey);
      return;
    }

    final checkedAtFloor = results
        .where((r) => r.verified)
        .map((r) => r.checkedAt)
        .reduce(min);
    await dao.upsertVerification(
      pubkey: pubkey,
      verifiedClaimsJson: jsonEncode([
        for (final c in verified)
          {'platform': c.platform, 'identity': c.identity, 'proof': c.proof},
      ]),
      checkedAtFloor: checkedAtFloor,
    );
  }

  /// Removes snapshot entries whose `platform:identity` key received a
  /// confirmed (conclusive) negative verdict. Rows that are missing or
  /// malformed are left alone — the read path already treats them as
  /// no-snapshot.
  Future<void> _pruneConfirmedNegatives(
    IdentityVerificationsDao dao,
    String pubkey,
    Set<String> confirmedNegativeKeys,
  ) async {
    if (confirmedNegativeKeys.isEmpty) return;
    final row = await dao.getVerification(pubkey);
    if (row == null) return;
    final List<Map<String, dynamic>> kept;
    try {
      final entries = (jsonDecode(row.verifiedClaimsJson) as List<dynamic>)
          .cast<Map<String, dynamic>>();
      kept = [
        for (final entry in entries)
          if (!confirmedNegativeKeys.contains(
            '${(entry['platform'] as String).toLowerCase()}'
            ':${(entry['identity'] as String).toLowerCase()}',
          ))
            entry,
      ];
      if (kept.length == entries.length) return;
    } on Object {
      return;
    }
    if (kept.isEmpty) {
      await dao.deleteVerification(pubkey);
    } else {
      await dao.upsertVerification(
        pubkey: pubkey,
        verifiedClaimsJson: jsonEncode(kept),
        checkedAtFloor: row.checkedAtFloor,
      );
    }
  }

  /// Normalized comparison tuple for snapshot matching.
  static (String, String, String) _tupleOf(IdentityClaim claim) =>
      (claim.platform.toLowerCase(), claim.identity.toLowerCase(), claim.proof);

  /// Normalized `platform:identity` key — the granularity the verifier
  /// judges at (proofs are evidence, not identity).
  static String _identityKeyOf(IdentityClaim claim) =>
      '${claim.platform.toLowerCase()}:${claim.identity.toLowerCase()}';

  /// Decodes a stored snapshot into comparison tuples; null when malformed
  /// or wrong-shaped.
  ///
  /// Catches [Object] (not just [Exception]): a valid-JSON-but-wrong-shape
  /// row throws a [TypeError] (an [Error]) on the casts, which must still
  /// uphold the null-when-malformed contract rather than escaping to a
  /// reportable crash.
  static Set<(String, String, String)>? _decodeSnapshot(String json) {
    try {
      final decoded = jsonDecode(json) as List<dynamic>;
      return {
        for (final entry in decoded.cast<Map<String, dynamic>>())
          (
            (entry['platform'] as String).toLowerCase(),
            (entry['identity'] as String).toLowerCase(),
            entry['proof'] as String,
          ),
      };
    } on Object {
      return null;
    }
  }
}

/// An identity event signed for a claim but not yet published, so it can be
/// confirmed with the verifier first and then published unchanged.
class SignedIdentityClaim {
  SignedIdentityClaim._({
    required this.pubkey,
    required this.event,
    required this.tags,
    required this.claimKey,
    this.replacedKey,
  });

  /// Whose identity event this is.
  final String pubkey;

  /// The signed event.
  final Event event;

  /// The tags it carries.
  final List<List<String>> tags;

  /// The `platform:identity` key of the claim it adds.
  final String claimKey;

  /// The key of another claim the event drops in this claim's place: the form
  /// sent to the verifier, or the renewed sign-in link. Null when none was
  /// named or, with `replaceOnlySignIn`, when no sign-in tag under it was
  /// dropped. Counted as removed once the event is published.
  final String? replacedKey;

  /// The event as the verifier receives it.
  Map<String, dynamic> get eventJson => event.toJson();
}
