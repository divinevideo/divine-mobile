// ABOUTME: Receives ephemeral typing signals for one open 1:1 chat: a
// ABOUTME: kind-21059 REQ open only while the chat is eligible, never stored.

import 'dart:math' as math;

import 'package:dm_repository/src/dm_clock.dart';
import 'package:dm_repository/src/dm_subscription_ids.dart';
import 'package:dm_repository/src/dm_typing_signals.dart';
import 'package:dm_repository/src/dm_wrap_lookup.dart';
import 'package:meta/meta.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

/// The signed-in account a typing read decrypts for, or `null` while no
/// account with a signer is attached.
typedef DmTypingSession = ({String owner, NostrSigner signer});

/// One open, eligible 1:1 chat; its owner and peer are lowercase hex.
typedef _TypingWindow = ({String ownerHex, String peer, NostrSigner signer});

/// Whether a 1:1 chat is open for typing, and the window when it is.
typedef _TypingGate = ({
  DmTypingEligibility eligibility,
  _TypingWindow? window,
});

/// Whether typing signals go to and come from a 1:1 chat now, and if not,
/// whether the chat itself is the reason.
enum DmTypingEligibility {
  /// The chat is open: the account shares typing, the app is in the
  /// foreground, and the chat passes its own rule.
  eligible,

  /// The chat's own rule refuses: the person is hidden from DMs or that is
  /// not known yet, the chat is a message request, or they are an official
  /// account.
  chatClosed,

  /// Something other than the chat refuses: no account with a signer, a note
  /// to self, the app not in the foreground, the account not sharing typing
  /// or restricted. It wins over [chatClosed], which may also hold, so it
  /// is never taken for the chat's own answer.
  unavailable,
}

const _TypingGate _unavailableGate = (
  eligibility: DmTypingEligibility.unavailable,
  window: null,
);

/// Opens the typing read for an open 1:1 chat and validates what it hears.
///
/// Each open chat opens at most [dmTypingDecryptBurst] wraps in a row, then
/// one more each [dmTypingDecryptRefill], and skips a wrap it already opened
/// in the last [dmTypingOpenedWrapMemory]. What a chat accepted and opened is
/// kept in memory for the signed-in account, so a signal is not shown again
/// when the chat is reopened.
///
/// Nothing here writes: typing wraps never reach the processed-wrap ledger,
/// the pending-wrap queue, message rows or notifications. The DM inbox REQ is
/// untouched; this read is a separate subscription with its own id.
class DmTypingReceiver {
  /// Creates a receiver from the repository's sources.
  ///
  /// [watchHasSent] answers whether the owner has sent in the chat with a
  /// peer; [watchAudience] emits the owner's blocks, mutes and follows, `null`
  /// while unknown; [inboxRelays] resolves the owner's own kind-10050 relays.
  DmTypingReceiver({
    required NostrClient nostrClient,
    required DmTypingPolicy policy,
    required Stream<DmTypingSession?> Function() watchSession,
    required Stream<bool> Function(String ownerHex, String peer) watchHasSent,
    required Stream<DmWrapAudience?> Function(String owner) watchAudience,
    required Future<List<String>?> Function() inboxRelays,
    required Future<GiftWrapPartVerifier?> Function() verifyPart,
    Stream<bool> Function()? watchActive,
    @visibleForTesting int Function() nowSeconds = _localNowSeconds,
  }) : _nostrClient = nostrClient,
       _policy = policy,
       _watchSession = watchSession,
       _watchHasSent = watchHasSent,
       _watchAudience = watchAudience,
       _inboxRelays = inboxRelays,
       _verifyPart = verifyPart,
       _watchActive = watchActive ?? _alwaysActive,
       _nowSeconds = nowSeconds;

  final NostrClient _nostrClient;
  final DmTypingPolicy _policy;
  final Stream<DmTypingSession?> Function() _watchSession;
  final Stream<bool> Function(String ownerHex, String peer) _watchHasSent;
  final Stream<DmWrapAudience?> Function(String owner) _watchAudience;
  final Future<List<String>?> Function() _inboxRelays;
  final Future<GiftWrapPartVerifier?> Function() _verifyPart;
  final Stream<bool> Function() _watchActive;

  /// The local clock in unix seconds, injectable so tests can move it.
  final int Function() _nowSeconds;

  static int _localNowSeconds() => DmClock.now().nowSeconds;

  static Stream<bool> _alwaysActive() => Stream<bool>.value(true);

  /// The account [_memories] belong to; they are dropped when it changes.
  String? _memoryOwner;

  /// What each chat's typing read remembers across listens, by peer.
  final Map<String, _TypingMemory> _memories = {};

  _TypingMemory _rememberedFor(_TypingWindow window) {
    if (_memoryOwner != window.ownerHex) {
      _memories.clear();
      _memoryOwner = window.ownerHex;
    }
    return _memories.putIfAbsent(window.peer, _TypingMemory.new);
  }

  /// Emits the rumor's `created_at` (unix seconds) of each typing signal
  /// accepted from [peerPubkey], capped at the local clock like stored
  /// messages. Emits `null` when the typing window closes (eligibility drops,
  /// the session changes, or the app is hidden/paused) to clear the indicator.
  ///
  /// The REQ is open only while the chat is eligible, active, and the stream is
  /// listened to; cancelling the subscription closes it. Policy answers are
  /// sampled when the conversation, the audience, activity, or the session
  /// changes.
  ///
  /// A read every relay refuses is not opened again until the chat or its
  /// eligibility changes; reconnects and AUTH replays are the relay pool's.
  Stream<int?> watch({required String peerPubkey}) {
    final peer = peerPubkey.toLowerCase();
    return Rx.defer(
      () => _watchSession()
          .switchMap((session) => _windows(session, peer))
          .distinct()
          .switchMap(
            (window) =>
                window == null ? Stream<int?>.value(null) : _signals(window),
          ),
    );
  }

  /// Whether the 1:1 chat with [peerPubkey] is one typing signals go to and
  /// come from now, and if not whether the chat itself is the reason: the
  /// rule [watch] opens its read on, so a sender and the reader agree. Emits
  /// again whenever that answer changes.
  Stream<DmTypingEligibility> watchEligibility({required String peerPubkey}) {
    final peer = peerPubkey.toLowerCase();
    return Rx.defer(
      () => _watchSession()
          .switchMap((session) => _gates(session, peer))
          .map((gate) => gate.eligibility)
          .distinct(),
    );
  }

  Stream<_TypingWindow?> _windows(DmTypingSession? session, String peer) =>
      _gates(session, peer).map((gate) => gate.window);

  Stream<_TypingGate> _gates(DmTypingSession? session, String peer) {
    if (session == null) return Stream.value(_unavailableGate);
    final ownerHex = session.owner.toLowerCase();
    if (ownerHex == peer) return Stream.value(_unavailableGate);
    return Rx.combineLatest3<bool, DmWrapAudience?, bool, _TypingGate>(
      _watchHasSent(ownerHex, peer),
      _watchAudience(session.owner),
      _watchActive(),
      (hasSent, audience, isActive) {
        final eligibility = _eligibility(
          ownerHex,
          peer,
          hasSent: hasSent,
          audience: audience,
          isActive: isActive,
        );
        return (
          eligibility: eligibility,
          window: eligibility == DmTypingEligibility.eligible
              ? (ownerHex: ownerHex, peer: peer, signer: session.signer)
              : null,
        );
      },
    );
  }

  DmTypingEligibility _eligibility(
    String ownerHex,
    String peer, {
    required bool hasSent,
    required DmWrapAudience? audience,
    required bool isActive,
  }) {
    // First, so a closed chat never makes one of these look like its answer.
    if (!isActive ||
        !_policy.sharesTyping(ownerHex) ||
        _policy.isRestricted()) {
      return DmTypingEligibility.unavailable;
    }
    // An unknown audience fails closed: a blocked peer must not get through.
    if (audience == null) return DmTypingEligibility.chatClosed;
    bool names(Set<String> keys) =>
        keys.any((key) => key.toLowerCase() == peer);
    if (names(audience.hidden)) return DmTypingEligibility.chatClosed;
    if (!hasSent && !names(audience.followed)) {
      return DmTypingEligibility.chatClosed;
    }
    return _policy.isOfficialAccount(peer)
        ? DmTypingEligibility.chatClosed
        : DmTypingEligibility.eligible;
  }

  Stream<int> _signals(_TypingWindow window) {
    // Each window works on its own copy, so two listeners of one chat both
    // see a signal, and writes what it learns back for the next window.
    final remembered = _rememberedFor(window);
    final memory = _TypingMemory.copyOf(remembered);
    final budget = _DecryptBudget(_nowSeconds());
    final nostr = Nostr(window.signer, [], _noRelay);
    return Stream.fromFuture(_inboxRelays())
        .asyncExpand(
          (relays) => _nostrClient.subscribe(
            [
              // No `since`: relays apply it to the wrap's created_at, which
              // NIP-59 lets a sender backdate. The rumor's own created_at is
              // checked once the wrap is open.
              nostr_filter.Filter(
                kinds: const [EventKind.ephemeralGiftWrap],
                p: [window.ownerHex],
              ),
            ],
            subscriptionId: dmTypingSubscriptionId(window.ownerHex),
            tempRelays: relays,
          ),
        )
        .where((event) => event.kind == EventKind.ephemeralGiftWrap)
        // One open in flight; wraps arriving meanwhile drop, as signals repeat.
        .exhaustMap((wrap) {
          final now = _nowSeconds();
          // A wrap already opened, or one over the budget, is not opened.
          if (memory.hasOpened(wrap.id, now) || !budget.take(now)) {
            return const Stream<int?>.empty();
          }
          memory.markOpened(wrap.id, now);
          remembered.markOpened(wrap.id, now);
          return Stream.fromFuture(
            _accept(nostr, window, wrap, lastAccepted: memory.lastAccepted),
          );
        })
        .whereType<int>()
        .doOnData((createdAt) {
          memory.accept(createdAt);
          remembered.accept(createdAt);
        })
        // Keep the original time for replay checks and compare with stored
        // messages on the same clock.
        .map((createdAt) => math.min(createdAt, _nowSeconds()))
        .handleError((Object error) {
          Log.warning(
            'Typing signal read for account '
            '${pubkeyForLogs(window.ownerHex)} failed (${error.runtimeType})',
            category: LogCategory.system,
          );
        });
  }

  Future<int?> _accept(
    Nostr nostr,
    _TypingWindow window,
    Event wrap, {
    required int? lastAccepted,
  }) async {
    final opened = await GiftWrapUtil.openGiftWrap(
      nostr,
      wrap,
      verifyPart: await _verifyPart(),
    );
    if (opened == null) return null;
    final rejection = rejectTypingRumor(
      rumorJson: opened.rumorJson,
      ownerPubkey: window.ownerHex,
      peerPubkey: window.peer,
      nowSeconds: _nowSeconds(),
      lastAcceptedAtSeconds: lastAccepted,
    );
    if (rejection != null) return null;
    return opened.rumorJson['created_at'] as int;
  }

  // coverage:ignore-start
  // Unreachable: opening a wrap only asks the signer, but Nostr needs a dialer.
  static Never _noRelay(String url) =>
      throw UnimplementedError('Relay not needed for decryption');
  // coverage:ignore-end
}

/// What a typing read remembers: the newest signal it accepted and the wraps
/// it opened in the last [dmTypingOpenedWrapMemory], so a repeat in that time
/// is not opened again.
final class _TypingMemory {
  _TypingMemory() : _openedAt = {};

  _TypingMemory.copyOf(_TypingMemory other)
    : lastAccepted = other.lastAccepted,
      _openedAt = Map.of(other._openedAt);

  /// The rumor `created_at` of the newest accepted signal.
  int? lastAccepted;

  /// Local unix seconds each wrap was opened at, keyed by lowercase wrap id.
  final Map<String, int> _openedAt;

  bool hasOpened(String wrapId, int nowSeconds) {
    _forgetLapsed(nowSeconds);
    return _openedAt.containsKey(wrapId.toLowerCase());
  }

  void markOpened(String wrapId, int nowSeconds) {
    _forgetLapsed(nowSeconds);
    _openedAt[wrapId.toLowerCase()] = nowSeconds;
  }

  void accept(int createdAt) {
    final last = lastAccepted;
    if (last == null || createdAt > last) lastAccepted = createdAt;
  }

  void _forgetLapsed(int nowSeconds) => _openedAt.removeWhere(
    (_, openedAt) => openedAt < nowSeconds - dmTypingOpenedWrapMemory.inSeconds,
  );
}

/// How many typing wraps one open window may still open: a burst of
/// [dmTypingDecryptBurst], then one more each [dmTypingDecryptRefill].
final class _DecryptBudget {
  _DecryptBudget(this._refilledAt);

  int _tokens = dmTypingDecryptBurst;

  /// Local unix seconds the tokens were last topped up to.
  int _refilledAt;

  /// Spends one open if any is left at [nowSeconds].
  bool take(int nowSeconds) {
    // A clock set back restarts the wait rather than stalling it.
    if (nowSeconds < _refilledAt) _refilledAt = nowSeconds;
    final interval = dmTypingDecryptRefill.inSeconds;
    final earned = (nowSeconds - _refilledAt) ~/ interval;
    if (earned > 0) {
      _tokens = math.min(dmTypingDecryptBurst, _tokens + earned);
      _refilledAt += earned * interval;
    }
    if (_tokens == 0) return false;
    _tokens--;
    return true;
  }
}
