// ABOUTME: Read-only view of [ProfileRepository] — the members that need
// ABOUTME: neither a signer nor a relay-ready client.

import 'package:models/models.dart';
import 'package:profile_repository/profile_repository.dart';

/// A fresh profile read, and whether an empty answer can be trusted.
///
/// `conclusive` is false when the read could not rule out a profile it never
/// saw: a relay stayed silent or refused the REQ, none was connected, the
/// read threw, the pubkey is blocked, or a raw read found the account
/// recorded as erased. An editor or settings read also reports false when a
/// newer profile than the one it returns is known. A null `profile` with
/// `conclusive` true means the account has confirmably published no Kind 0,
/// or, outside a raw read, that it is recorded as erased.
typedef FreshProfileRead = ({UserProfile? profile, bool conclusive});

/// The subset of [ProfileRepository] that reads profile data without ever
/// signing or publishing.
///
/// This exists to make a **security boundary compile-time enforceable**.
/// `profileRepositoryProvider` withholds the repository until the
/// signer-backed `NostrClient` has rebuilt for the active identity, which
/// prevents a publish from being signed by the wrong key (#1048). But that
/// same gate was also withholding purely local Drift reads, so the signed-in
/// user's own name and avatar were replaced by a generated placeholder for
/// the whole relay-connect window (#6423).
///
/// `profileReadRepositoryProvider` therefore hands over a [ProfileReader] as
/// soon as the identity is known. Because the type cannot express
/// `saveProfileEvent`, `claimUsername` or `drivePendingSave`, a consumer of
/// the loose provider cannot publish even by accident — the ungated phase
/// carries a pubkey but no client, so signing there is unsafe while Drift
/// reads are not.
///
/// Every member below is signer-free: each either reads Drift directly or
/// performs a network read without signing. Fresh profile reads may fall back
/// to relays, but none requires relay readiness.
///
/// **Do not widen this interface without re-checking that invariant.** The
/// write-intent members (`cacheProfile`, `deleteCachedProfile`,
/// `enqueuePendingSave`, `clearPendingSave`, `resetInterruptedPendingSave`,
/// `retryFailedPendingSave`)
/// are deliberately absent too — they do not sign, but a caller reaching for
/// them through the read handle is a design smell worth catching in review.
/// `mobile/scripts/check_profile_read_write_split.sh` guards the indirect
/// route a type cannot see.
abstract interface class ProfileReader {
  /// Reads the server-owned beta eligibility from the shared Funnelcake
  /// profile response. This unauthenticated read never signs or publishes.
  /// Reuses single/bulk profile hydration and coalesces concurrent lookups.
  ///
  /// Throws `FunnelcakeException` subtypes when the profile read fails.
  Future<bool> isOgDiviner(String pubkey);

  /// Pubkeys whose server-owned eligibility changed during profile hydration.
  /// Observes the session cache without signing, publishing or requesting data.
  Stream<String> get ogDivinerEligibilityChanges;

  /// Returns the cached profile from local storage (SQLite) only.
  ///
  /// Returns `null` if no cached profile exists for the given pubkey.
  Future<UserProfile?> getCachedProfile({required String pubkey});

  /// Returns the cached profiles for [pubkeys] in a single Drift query.
  ///
  /// The batch counterpart to [getCachedProfile]: same local-storage-only
  /// semantics — one `WHERE pubkey IN (...)` read, no relay, no REST — so it
  /// satisfies the signer-free, relay-optional invariant this interface
  /// guards. Pubkeys without a cached profile, or profiles filtered by the
  /// repository's block policy, are absent from the result, which is not
  /// order-aligned with [pubkeys].
  Future<List<UserProfile>> getCachedProfiles({required List<String> pubkeys});

  /// Watches the cached profile for [pubkey], emitting on every cache write.
  Stream<UserProfile?> watchProfile({required String pubkey});

  /// Watches the follower/following/video counts for [pubkey].
  ///
  /// Emits `null` if no stats exist, and an empty stream when no stats DAO
  /// was injected.
  Stream<ProfileStats?> watchProfileStats({required String pubkey});

  /// Returns fresh cached stats with a known lifetime loop total for [pubkey],
  /// or `null` when no such row is cached.
  ///
  /// This is a one-shot local read. Expired rows return `null` without being
  /// deleted. It touches no relay and no network, so it is signer-free and
  /// relay-optional like the other members here.
  Future<ProfileStats?> getCachedProfileStats({required String pubkey});

  /// Fetches the freshest profile for [pubkey] and caches it locally.
  ///
  /// Reads only — the relay query and the funnelcake REST fallback are both
  /// unauthenticated. A `null` result can mean either authoritative absence
  /// or an indeterminate relay/API result; use [isConfirmedMissing] to
  /// distinguish them.
  Future<UserProfile?> fetchFreshProfile({
    required String pubkey,
    bool requireRawKind0,
    List<Duration> rawKind0RetryDelays,
  });

  /// [fetchFreshProfile], also reporting whether a `null` profile is a
  /// confirmed absence or an indeterminate read.
  ///
  /// Use it where a missing profile and an unreadable one must be treated
  /// differently. A settings screen whose save is settings-only loads through
  /// [readProfileForSettingsSave] instead, which also reports the states that
  /// save waits in.
  ///
  /// A raw read of an account recorded as erased is indeterminate: the relays
  /// are not asked, so its miss proves nothing about the relay copy. A
  /// conclusive raw read also counts the last save this repository confirmed,
  /// which the relays may not serve yet.
  Future<FreshProfileRead> readFreshProfile({
    required String pubkey,
    bool requireRawKind0,
    List<Duration> rawKind0RetryDelays,
  });

  /// The profile an own-profile editor seeds its form from.
  ///
  /// Prefers the strict raw Kind 0 read over the local event cache. If a
  /// timestamped REST projection or cached raw profile is newer, use that
  /// profile with `conclusive` false. When the strict read does not find a
  /// profile, fall back to the display read so an editor can still open on
  /// a profile known to other sources; a profile found that way also comes
  /// back with `conclusive` false.
  Future<FreshProfileRead> readProfileForEditing({required String pubkey});

  /// The read a settings-only save seeds from, for a settings screen that
  /// must not offer a change its save would refuse.
  ///
  /// Like [readFreshProfile] with `requireRawKind0`, but it asks the relays
  /// again after an earlier confirmed miss and asks REST as well. `conclusive`
  /// is also false while a settings-only save would wait for the relays:
  /// - REST has a profile that no connected relay serves, or a newer
  ///   timestamped one,
  /// - REST fails or returns no profile, and one cached from it is newer,
  /// - the relay copy is older than the newest one seen this session, or
  /// - the relay copy has tags and is older than a cached profile, which never
  ///   keeps its tags.
  Future<FreshProfileRead> readProfileForSettingsSave({
    required String pubkey,
  });

  /// Reads the newest raw Kind 0 for [pubkey] straight from the relays: every
  /// connected relay, or [onlyRelayUrl] alone when it is given.
  ///
  /// Skips REST, the local cache and the session miss memos, and caches
  /// nothing. `conclusive` is true only when every asked relay answered in
  /// full, so a null `profile` then means none of them holds a Kind 0 for the
  /// account. An incomplete read still reports the newest Kind 0 it saw, with
  /// `conclusive` false: a sighting that a newer copy may supersede, which is
  /// enough to honour a flag the account set but never to seed a publish —
  /// [fetchFreshProfile] with `requireRawKind0` is the strict read for that.
  Future<FreshProfileRead> readRawProfileFromRelays({
    required String pubkey,
    String? onlyRelayUrl,
  });

  /// Reads raw Kind 0 metadata for display, returning the first valid relay
  /// result, including partial answers. Skips REST and session miss memos.
  /// Returns `null` on relay failure or absence. Cache failures and programming
  /// invariants propagate. Never use this to seed a publish:
  /// [fetchFreshProfile] with `requireRawKind0` is the strict read.
  Future<UserProfile?> fetchRawProfileForDisplay({required String pubkey});

  /// Whether the latest fetch positively established that [pubkey] has no
  /// published profile.
  ///
  /// Empty or failed relay queries are not authoritative absence. This is
  /// true only for sources that explicitly report a missing Kind 0 profile.
  bool isConfirmedMissing(String pubkey);

  /// Whether the account behind [pubkey] has requested NIP-62 deletion.
  bool isVanished(String pubkey);

  /// Resolves many profiles at once, preferring the Drift cache.
  ///
  /// Partial results are returned rather than throwing.
  /// Set [ignoreBlockFilter] only for a surface that manages blocked accounts.
  Future<Map<String, UserProfile>> fetchBatchProfiles({
    required List<String> pubkeys,
    bool ignoreBlockFilter,
  });

  /// Looks up the active Divine username owned by [pubkeyHex].
  ///
  /// This is a public, unauthenticated name-server read. It returns unknown
  /// rather than throwing when ownership cannot be determined.
  Future<DivineUsernameLookup> lookupUsernameByPubkey({
    required String pubkeyHex,
  });

  /// Returns the cached NIP-39 `i` tag list for [pubkey] from local storage.
  ///
  /// Does NOT hit the network. Returns `null` when nothing is cached.
  Future<List<List<String>>?> cachedIdentityTags(String pubkey);

  /// Fetches the freshest NIP-39 identity-claims source for [pubkey].
  ///
  /// Never throws — relay failures fall through the consult order.
  Future<List<List<String>>> freshIdentityTags({
    required String pubkey,
    required List<List<String>> kind0Tags,
  });
}
