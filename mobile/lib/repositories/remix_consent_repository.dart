// ABOUTME: Answers whether a creator lets others remix a video: its own marker
// ABOUTME: and the account-wide block in their raw kind 0. Doubt fails closed.

import 'dart:async';

import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show AudioReusePolicy;
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/utils/relay_url_utils.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart';

/// A creator's answer to "may others remix this?".
enum RemixConsent {
  /// Neither the video nor the creator's kind 0 blocks remixing. A creator
  /// with no kind 0 has not blocked anything.
  allowed,

  /// The video declines with `allow_video_reuse`, or the creator set
  /// [divineAllowVideoReuseKey] to `false`.
  blocked,

  /// The answer could not be read, so nobody knows. Callers must refuse the
  /// remix and offer a retry.
  unknown,
}

/// Asks the server for the current reuse decisions of `video`.
///
/// Throws an [Exception] when the server cannot decide.
typedef VideoReusePolicyReader = Future<AudioReusePolicy> Function(
  VideoEvent video,
);

/// Reads whether a creator lets others remix a video ([consentForVideo]) or
/// blocks remixing on their whole account ([consentFor]).
///
/// The account-wide block lives under [divineAllowVideoReuseKey] in the
/// creator's kind 0. Only a relay-fetched raw kind 0 carries custom keys — a
/// REST-built profile rebuilds `rawData` from typed fields alone — so the check
/// reads one straight from the relays, except for an author already confirmed
/// this session to have no kind 0, and never trusts a cached projection, which
/// would silently answer "allowed" for a blocked account.
///
/// Only Divine writes the key, and a save that writes it must be accepted by
/// the app's default relay. So the check asks every connected relay and the
/// default relay at once, and settles on whichever answers first in full: one
/// silent third-party relay — the common case for classic Vine authors with
/// no kind 0 — does not hold up the answer until it times out. Only a read
/// that asked the default relay may settle on "allowed": other relays can
/// hold an older kind 0 that predates the block.
class RemixConsentRepository {
  /// Creates a repository that reads kind 0 through [profileRepository],
  /// trusting [defaultRelayUrl]'s full answer on its own.
  ///
  /// [connectedRelayUrls] names the relays the viewer is connected to when a
  /// check starts; the read of every connected relay only counts as asking
  /// the default relay when it is among them.
  ///
  /// [readVideoReusePolicy] asks the server about one video at the moment it
  /// is used.
  ///
  /// Only signer-free reads are made, so a [ProfileReader] is enough.
  RemixConsentRepository({
    required ProfileReader profileRepository,
    required VideoReusePolicyReader readVideoReusePolicy,
    required String defaultRelayUrl,
    required Iterable<String> Function() connectedRelayUrls,
  }) : _profileRepository = profileRepository,
       _readVideoReusePolicy = readVideoReusePolicy,
       _defaultRelayUrl = defaultRelayUrl,
       _connectedRelayUrls = connectedRelayUrls;

  final ProfileReader _profileRepository;
  final VideoReusePolicyReader _readVideoReusePolicy;
  final String _defaultRelayUrl;
  final Iterable<String> Function() _connectedRelayUrls;

  /// Lowercase pubkeys of authors confirmed to have no kind 0 this session,
  /// so asking again for the same author makes no relay request.
  final Set<String> _confirmedWithoutKind0 = {};

  /// Whether the creator of [video] lets others use it as a clip: neither the
  /// video itself nor their account ([consentFor]) says no.
  ///
  /// A decline in the tags at hand blocks without asking anyone. Otherwise the
  /// server is asked for the video's current answer, because the tags at hand
  /// can be missing (compact REST lists leave them out, so an absent marker
  /// does not mean the creator never declined) or older than an edit that
  /// declined. When the server cannot answer, the tags decide if there are
  /// any, and the result is [RemixConsent.unknown] if there are none.
  ///
  /// The tag of a classic Vine is an import artefact and is ignored, so only
  /// the creator's account can block one.
  ///
  /// Throws the [Error] a read throws, as [consentFor] does.
  Future<RemixConsent> consentForVideo(VideoEvent video) async {
    if (!video.isOpenToRemix) return RemixConsent.blocked;
    if (video.isOriginalVine) return consentFor(video.pubkey);

    // Read side by side, so a tap waits for the slower answer, not for both.
    // Ignored until awaited below, since a declined video returns before that.
    final accountConsent = consentFor(video.pubkey)..ignore();
    final videoConsent = await _videoConsent(video);
    if (videoConsent != RemixConsent.allowed) return videoConsent;
    return accountConsent;
  }

  /// What [video] itself says, its creator's account aside.
  Future<RemixConsent> _videoConsent(VideoEvent video) async {
    try {
      final policy = await _readVideoReusePolicy(video);
      // The server also says "allowed" about a video it has never seen.
      final allowed = policy.videoFound ? policy.allowVideoReuse : null;
      if (allowed != null) {
        return allowed ? RemixConsent.allowed : RemixConsent.blocked;
      }
    } on Exception catch (e) {
      Log.warning(
        'Could not refresh whether ${video.id} may be remixed: $e',
        name: 'RemixConsentRepository',
        category: LogCategory.video,
      );
    }
    final hasTags =
        video.nostrEventTags.isNotEmpty ||
        video.videoReuseConsent == ReuseConsent.granted;
    return hasTags ? RemixConsent.allowed : RemixConsent.unknown;
  }

  /// Whether the author of [authorPubkey] allows others to remix their videos.
  ///
  /// Asks every connected relay and the default relay together and answers
  /// as soon as either read settles it:
  ///
  /// * a kind 0 of the author holding `false` blocks at once, even from a
  ///   read that did not finish or did not ask the default relay;
  /// * a finished read that asked the default relay and found no kind 0, or
  ///   one that does not block, allows. An author who never published a
  ///   kind 0 cannot have blocked anything; a miss that settles the answer is
  ///   remembered for the session, and forgotten again if a `false` from the
  ///   author turns up.
  ///
  /// Returns [RemixConsent.unknown] when both reads end without settling it:
  /// they timed out, refused, threw an [Exception], returned another
  /// account's profile, or only relays other than the default one answered.
  ///
  /// Throws whatever [Error] a read throws first while the answer is still
  /// open — a programming fault, such as a kind 0 that does not parse, which
  /// the caller reports rather than mistakes for a relay failure. An [Error]
  /// after the answer is settled is logged.
  Future<RemixConsent> consentFor(String authorPubkey) {
    final key = authorPubkey.toLowerCase();
    if (_confirmedWithoutKind0.contains(key)) {
      return Future.value(RemixConsent.allowed);
    }

    final decision = Completer<RemixConsent>();
    var unsettledReads = 2;

    void settle(RemixConsent consent) {
      if (!decision.isCompleted) decision.complete(consent);
    }

    void consider(
      FreshProfileRead? read, {
      required bool askedDefaultRelay,
    }) {
      unsettledReads--;
      final profile = read?.profile;
      final isAuthors =
          profile != null && pubkeysEqual(profile.pubkey, authorPubkey);
      final settlesAllow = askedDefaultRelay && read != null && read.conclusive;
      if (isAuthors && !profile.allowsVideoReuse) {
        _confirmedWithoutKind0.remove(key);
        settle(RemixConsent.blocked);
      } else if (settlesAllow && profile == null) {
        // Only a miss that settles the answer is remembered: one arriving
        // after a `false` must not turn later checks into an allow.
        if (!decision.isCompleted) _confirmedWithoutKind0.add(key);
        settle(RemixConsent.allowed);
      } else if (settlesAllow && isAuthors) {
        settle(RemixConsent.allowed);
      }
      if (unsettledReads == 0 && !decision.isCompleted) {
        Log.info(
          'No conclusive raw kind 0 for ${pubkeyForLogs(authorPubkey)}; '
          'remix consent unknown',
          name: 'RemixConsentRepository',
          category: LogCategory.relay,
        );
        settle(RemixConsent.unknown);
      }
    }

    void fail(Object error, StackTrace stackTrace) {
      unsettledReads--;
      if (!decision.isCompleted) {
        decision.completeError(error, stackTrace);
        return;
      }
      Log.error(
        'Remix consent read for ${pubkeyForLogs(authorPubkey)} failed after '
        'the answer was settled: $error',
        name: 'RemixConsentRepository',
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
    }

    final connectedToDefaultRelay = _connectedRelayUrls().any(
      (url) => relayUrlsEquivalent(url, _defaultRelayUrl),
    );
    unawaited(
      _read(
        authorPubkey,
        () => _profileRepository.readRawProfileFromRelays(pubkey: authorPubkey),
      ).then(
        (read) => consider(read, askedDefaultRelay: connectedToDefaultRelay),
        onError: fail,
      ),
    );
    unawaited(
      _read(
        authorPubkey,
        () => _profileRepository.readRawProfileFromRelays(
          pubkey: authorPubkey,
          onlyRelayUrl: _defaultRelayUrl,
        ),
      ).then(
        (read) => consider(read, askedDefaultRelay: true),
        onError: fail,
      ),
    );
    return decision.future;
  }

  /// Runs [read], answering `null` when it throws.
  Future<FreshProfileRead?> _read(
    String authorPubkey,
    Future<FreshProfileRead> Function() read,
  ) async {
    try {
      return await read();
    } on Exception catch (e) {
      Log.warning(
        'Remix consent read failed for ${pubkeyForLogs(authorPubkey)}: $e',
        name: 'RemixConsentRepository',
        category: LogCategory.relay,
      );
      return null;
    }
  }
}
