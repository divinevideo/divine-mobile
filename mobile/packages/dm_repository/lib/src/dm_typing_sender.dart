// ABOUTME: Sends ephemeral typing signals for an open 1:1 chat (#11819): at
// ABOUTME: most one per person every 30 s, only to an allowlisted inbox relay.

import 'dart:async';

import 'package:dm_repository/src/dm_send_budget.dart';
import 'package:dm_repository/src/dm_typing_receiver.dart'
    show DmTypingEligibility;
import 'package:dm_repository/src/dm_typing_signals.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

/// What became of one request to send a typing signal.
enum DmTypingSendOutcome {
  /// The wrap went out to the person's allowlisted inbox relays.
  sent,

  /// A signal to this person started less than [dmTypingSendInterval] ago, or
  /// one is being sent now.
  throttled,

  /// Sending typing is switched off, or the account cannot sign right now.
  sendDisabled,

  /// The chat is not one typing goes to: no account is signed in with a
  /// signer, the app is not in the foreground, typing is not shared, the
  /// account is restricted, the chat is a message request, or the person is
  /// hidden from DMs (or that is not known yet), an official account or the
  /// account itself.
  ///
  /// When the chat's own rule says no, that is remembered for
  /// [dmTypingSendInterval], even if it changes meanwhile (follows still
  /// loading, the chat accepted); a message sent to the person clears it. The
  /// signer, foreground, sharing and restriction answers are never
  /// remembered, even when the chat's own rule says no at the same time.
  notEligible,

  /// The person's newest message in the chat does not list `typing`.
  ///
  /// Remembered for [dmTypingSendInterval], even if they start sharing
  /// meanwhile; a message sent to the person clears it.
  peerDoesNotShare,

  /// None of the person's inbox relays is on the allowlist, or their inbox
  /// is not advertised or could not be read.
  ///
  /// Remembered for [dmTypingSendInterval]; a message sent to the person
  /// clears that, but not the inbox lookup behind it, which is kept for
  /// [dmTypingInboxMemory], or [dmTypingSendInterval] when it could not be
  /// read, so the same answer can come back until the lookup expires.
  noQualifyingRelay,

  /// The newest message to the person that this device sent and their relay
  /// confirmed this session, or the last signal, is dated more than 59
  /// seconds ahead of this device: the signal after it would be more than
  /// [dmTypingMaxFutureSkew] ahead, which receivers refuse, and one dated
  /// earlier would never show.
  ownMessageInFuture,

  /// Nothing went out: the send policy or the person's DM hide state,
  /// checked before and after sealing, refused them, or no relay took the
  /// wrap.
  refused,

  /// The signer did not seal the signal.
  signerFailed,

  /// The signal was not sealed or written within [dmTypingMaxPublishDelay],
  /// by the clock or in elapsed time; a clock set back left it dated more
  /// than [dmTypingMaxFutureSkew] ahead; a message to the person started
  /// going out, the session changed, or sending stopped (switched off, typing
  /// no longer shared, or the account restricted) first; or its publish
  /// failed with an error.
  dropped,
}

/// A person's inbox as a typing signal reads it: the allowlisted relays
/// their kind-10050 names, and whether the lookup was inconclusive.
typedef DmTypingInbox = ({List<String>? relays, bool unreadable});

/// A refusal at the first check, and whether a later request is answered
/// from it: only the chat's own refusals are.
typedef _Refusal = ({DmTypingSendOutcome outcome, bool remembered});

/// A `notEligible` that is not about the chat's own rule, or that has no
/// reason at all: it is never remembered.
const _Refusal _unrememberedRefusal = (
  outcome: DmTypingSendOutcome.notEligible,
  remembered: false,
);

/// The account a typing signal goes out for: its owner, the session it was
/// read in, and its signer.
typedef DmTypingSendSession = ({
  String owner,
  int generation,
  NostrSigner signer,
});

/// Sends typing signals to the person in an open 1:1 chat.
///
/// Every gate is checked on each request, in this order:
///
/// 1. the switch;
/// 2. the session, and that the person is not the account itself;
/// 3. that the account shares typing and is not restricted, read before
///    anything is listened to;
/// 4. the 30-second slot, and no current signal to the person in flight;
/// 5. an answer remembered from step 6 within the last 30 seconds;
/// 6. the chat's eligibility (which reads the foreground, sharing and
///    restriction again as the chat is read), the person's marker and their
///    inbox;
/// 7. that the signal's date is at most [dmTypingMaxFutureSkew] ahead of
///    this device;
/// 8. holding the slot, the person's DM hide state, then the send policy;
/// 9. sealing, then the hide state again.
///
/// Step 6 can end `notEligible`, `peerDoesNotShare` or `noQualifyingRelay`,
/// which take no slot. That answer is remembered for
/// [dmTypingSendInterval], so a growing draft does not repeat the reads, and
/// a message sent to the person clears it. The cost is that an answer stays
/// even if it changes meanwhile. Only the chat's own rule is remembered for
/// `notEligible`: steps 1 to 3, and a foreground, sharing or restriction
/// answer read in step 6, are never remembered, so turning sharing on or
/// returning to the app takes effect at the next request.
///
/// An in-flight request stops when the chat loses eligibility, either person
/// stops sharing, the switch turns off, the account becomes restricted, the
/// session changes, the composer closes, a message to the person starts going
/// out, or [dmTypingMaxPublishDelay] runs out, in elapsed time as well as by
/// the clock, so a clock set back cannot stretch it. A signal is written only
/// while its date is at most [dmTypingMaxFutureSkew] ahead of the clock.
///
/// A signal goes only to the person's kind-10050 relays that are on the
/// allowlist, never to the relay pool. A signal is one kind-21059 wrap: no
/// copy for the account, no queue or ledger row and no alert. Neither the
/// sender nor the inbox lookup it makes logs a public key or a wrap id.
///
/// What it remembers (the 30-second slot, the last signal's date, the newest
/// message the account sent, the inbox lookup, a refusal that took no slot) is
/// per person and per session, and is dropped when the session changes.
class DmTypingSender {
  /// Creates a sender from the repository's sources.
  ///
  /// [isEnabled] must be false whenever the account cannot sign right now.
  /// [policy] is the one the typing read uses: whether the account shares
  /// typing and is restricted. [isCurrent] answers whether a
  /// [DmTypingSendSession] is still the repository's. [inboxRelays] reads
  /// the person's allowed inbox relays, logging nothing that names them.
  /// [isPermitted] applies the send policy. [isHidden] is the person's DM
  /// hide state, true while unknown.
  DmTypingSender({
    required NostrClient nostrClient,
    required bool Function() isEnabled,
    required DmTypingPolicy policy,
    required DmTypingSendSession? Function() session,
    required bool Function(DmTypingSendSession session) isCurrent,
    required Stream<DmTypingEligibility> Function(String peer) watchEligibility,
    required Stream<bool> Function(String peer) watchPeerSharesTyping,
    required Future<DmTypingInbox> Function(String peer) inboxRelays,
    required Future<bool> Function(String peer) isPermitted,
    required bool Function(String peer, String owner) isHidden,
    DateTime Function() now = DateTime.now,
    Duration Function()? monotonicClock,
  }) : _nostrClient = nostrClient,
       _isEnabled = isEnabled,
       _policy = policy,
       _session = session,
       _isCurrent = isCurrent,
       _watchEligibility = watchEligibility,
       _watchPeerSharesTyping = watchPeerSharesTyping,
       _inboxRelays = inboxRelays,
       _isPermitted = isPermitted,
       _isHidden = isHidden,
       _now = now,
       _monotonicClock = monotonicClock ?? _uptime();

  final NostrClient _nostrClient;
  final bool Function() _isEnabled;
  final DmTypingPolicy _policy;
  final DmTypingSendSession? Function() _session;
  final bool Function(DmTypingSendSession session) _isCurrent;
  final Stream<DmTypingEligibility> Function(String peer) _watchEligibility;
  final Stream<bool> Function(String peer) _watchPeerSharesTyping;
  final Future<DmTypingInbox> Function(String peer) _inboxRelays;
  final Future<bool> Function(String peer) _isPermitted;
  final bool Function(String peer, String owner) _isHidden;
  final DateTime Function() _now;
  final Duration Function() _monotonicClock;

  static Duration Function() _uptime() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  /// The session [_people] belongs to; it is cleared when that changes.
  ({String owner, int generation})? _scope;
  final Map<String, _PersonState> _people = {};

  _PersonState _stateFor(DmTypingSendSession session, String peer) {
    if (_scope != (owner: session.owner, generation: session.generation)) {
      _people.clear();
      _scope = (owner: session.owner, generation: session.generation);
    }
    return _people.putIfAbsent(peer, _PersonState.new);
  }

  /// Sends one typing signal to [peerPubkey] when every gate allows it.
  ///
  /// The 30-second slot is taken once the cheap gates pass, and kept whether
  /// the attempt ends [DmTypingSendOutcome.sent], `refused`, `signerFailed`
  /// or `dropped` until a message their relay accepts clears it, so a slow or
  /// failing signer is asked at most once per slot, and never for longer than
  /// the slot's [dmTypingMaxPublishDelay]. A successful write starts the
  /// interval again at the time it went out, unless their relay accepted a
  /// message to the person meanwhile, which frees it. That also frees the
  /// person for a new signal while the one it dropped is still unwinding.
  /// An attempt that ends `notEligible` from the chat's own rule,
  /// `peerDoesNotShare` or `noQualifyingRelay` takes no slot, but its answer
  /// is repeated for [dmTypingSendInterval] without reading the chat, the
  /// person's messages or their inbox again, until a message to the person
  /// clears it. A `notEligible` from the foreground, sharing or restriction
  /// is not repeated. An answer is not kept if a message to the person started
  /// going out during the checks, and a check that passes forgets an older
  /// answer unless a message to the person superseded that check.
  /// A refusing send policy, a failing signer or a failing publish is an
  /// outcome; an error reading the chat's eligibility or the person's stored
  /// messages propagates.
  Future<DmTypingSendOutcome> send(
    String peerPubkey, {
    bool Function()? canContinue,
  }) async {
    if (!_isEnabled()) return DmTypingSendOutcome.sendDisabled;
    if (canContinue?.call() == false) return DmTypingSendOutcome.dropped;
    final session = _session();
    final peer = peerPubkey.toLowerCase();
    if (session == null) return DmTypingSendOutcome.notEligible;
    final owner = session.owner.toLowerCase();
    // Read before any chat or audience stream is listened to: every growth
    // keystroke asks, and most accounts do not share typing.
    if (peer == owner || !_mayShare(owner)) {
      return DmTypingSendOutcome.notEligible;
    }
    final state = _stateFor(session, peer);
    final askedAt = _now();
    if (state.attempt != null || state.holdsSlot(askedAt)) {
      return DmTypingSendOutcome.throttled;
    }
    final remembered = state.rememberedOutcome(askedAt);
    if (remembered != null) return remembered;
    final attempt = state.attempt = Object();
    final epochBefore = state.messageEpoch;
    // Kept only if no message to the person started or went out meanwhile:
    // by then the answer may be stale, and the message cleared the old one.
    DmTypingSendOutcome remember(DmTypingSendOutcome outcome) {
      if (state.messageEpoch == epochBefore) {
        state.remembered = (outcome: outcome, at: _now());
      }
      return outcome;
    }

    final initialEligibility = Completer<_Refusal?>();
    var eligible = false;
    StreamSubscription<_Refusal?>? eligibility;
    try {
      eligibility =
          Rx.combineLatest2<DmTypingEligibility, bool, _Refusal?>(
            _watchEligibility(peer),
            _watchPeerSharesTyping(peer),
            (chat, peerShares) => switch (chat) {
              DmTypingEligibility.unavailable => _unrememberedRefusal,
              DmTypingEligibility.chatClosed => (
                outcome: DmTypingSendOutcome.notEligible,
                remembered: true,
              ),
              DmTypingEligibility.eligible when peerShares => null,
              DmTypingEligibility.eligible => (
                outcome: DmTypingSendOutcome.peerDoesNotShare,
                remembered: true,
              ),
            },
          ).listen(
            (refusal) {
              if (!initialEligibility.isCompleted) {
                eligible = refusal == null;
                initialEligibility.complete(refusal);
              } else if (refusal != null) {
                // A signal raised before the chat closed must not go out if it
                // becomes eligible again while this request is still in flight.
                eligible = false;
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              eligible = false;
              if (!initialEligibility.isCompleted) {
                initialEligibility.completeError(error, stackTrace);
              }
            },
            onDone: () {
              eligible = false;
              if (!initialEligibility.isCompleted) {
                initialEligibility.complete(_unrememberedRefusal);
              }
            },
          );
      final refusal = await initialEligibility.future;
      if (refusal != null) {
        return refusal.remembered ? remember(refusal.outcome) : refusal.outcome;
      }
      // An old refusal must not outlive a check that passed: a clock set back
      // would revive it. Not by a check a message superseded: it is about to
      // be dropped, and a newer attempt may have remembered its own refusal.
      if (identical(state.attempt, attempt) &&
          state.messageEpoch == epochBefore) {
        state.remembered = null;
      }
      bool isCurrent() =>
          eligible &&
          canContinue?.call() != false &&
          _isCurrent(session) &&
          state.messageEpoch == epochBefore &&
          _isEnabled() &&
          _mayShare(owner);
      final outcome = await _send(session, peer, state, attempt, isCurrent);
      return outcome == DmTypingSendOutcome.noQualifyingRelay
          ? remember(outcome)
          : outcome;
    } finally {
      eligible = false;
      // A message their relay accepted may have released this attempt already:
      // the one that replaced it keeps its own.
      if (identical(state.attempt, attempt)) state.attempt = null;
      await eligibility?.cancel();
    }
  }

  /// Whether [owner], in lower case as the receiver reads it, shares typing
  /// and is not restricted.
  bool _mayShare(String owner) =>
      _policy.sharesTyping(owner) && !_policy.isRestricted();

  /// Records that a message to [peerPubkey] starts going out, so a signal
  /// still being sent to them is dropped at its next check: raised before the
  /// message, it must not show them typing once the message is there.
  ///
  /// The 30-second slot stays held until [messageSent]: a signal written
  /// before the message reaches their relay, dated in the same second, would
  /// be cleared by it.
  void messageStarting(String peerPubkey) {
    final session = _session();
    if (session == null) return;
    _stateFor(session, peerPubkey.toLowerCase()).messageEpoch += 1;
  }

  /// Records that [peerPubkey]'s relay accepted the account's message to
  /// them, dated [createdAtSeconds]: the next keystroke may signal at once,
  /// and its signal is dated after that message, even while a signal still
  /// being sent is unwinding. That signal is dropped, as by [messageStarting].
  ///
  /// Call it when their relay answers, not after the account's own copy of
  /// the message is published, which a keystroke would otherwise wait for.
  void messageSent(String peerPubkey, int createdAtSeconds) {
    final session = _session();
    if (session == null) return;
    final state = _stateFor(session, peerPubkey.toLowerCase())
      ..slotTakenAt = null
      ..remembered = null
      ..attempt = null
      ..messageEpoch += 1;
    final newest = state.newestOwnMessageAt;
    if (newest == null || createdAtSeconds > newest) {
      state.newestOwnMessageAt = createdAtSeconds;
    }
  }

  Future<DmTypingSendOutcome> _send(
    DmTypingSendSession session,
    String peer,
    _PersonState state,
    Object attempt,
    bool Function() isCurrent,
  ) async {
    if (!isCurrent()) return DmTypingSendOutcome.dropped;
    final relays = await _qualifyingRelays(peer, state, attempt);
    if (relays.isEmpty) return DmTypingSendOutcome.noQualifyingRelay;

    final window = _PublishWindow(now: _now, monotonicClock: _monotonicClock);
    final startedAt = window.startedAt;
    bool live() => window.isOpen && isCurrent();
    if (!live()) return DmTypingSendOutcome.dropped;

    final nowSeconds = startedAt.millisecondsSinceEpoch ~/ 1000;
    final createdAt = dmTypingSignalCreatedAt(
      nowSeconds: nowSeconds,
      lastSentAtSeconds: state.lastSentAt,
      newestOwnMessageAtSeconds: state.newestOwnMessageAt,
    );
    if (createdAt > nowSeconds + dmTypingMaxFutureSkew.inSeconds) {
      return DmTypingSendOutcome.ownMessageInFuture;
    }
    // A clock set back mid-attempt can leave the date too far ahead.
    bool writable() =>
        live() &&
        createdAt <=
            _now().millisecondsSinceEpoch ~/ 1000 +
                dmTypingMaxFutureSkew.inSeconds;

    state.slotTakenAt = startedAt;
    // Checked before the send policy, which can ask the network, so a hidden
    // person costs neither it nor the signer, and again after sealing: a
    // block can land while the signer seals.
    if (_isHidden(peer, session.owner)) return DmTypingSendOutcome.refused;
    final permitted = await _permitted(peer);
    if (!live()) return DmTypingSendOutcome.dropped;
    if (!permitted) return DmTypingSendOutcome.refused;

    final Event? wrap;
    try {
      // The seal gets what is left of the signal's 30 s and no more.
      wrap = await _seal(
        session,
        peer,
        createdAt,
        nowSeconds,
        live,
      ).timeout(window.remaining);
    } on TimeoutException {
      return DmTypingSendOutcome.dropped;
    }
    if (wrap == null) {
      return live()
          ? DmTypingSendOutcome.signerFailed
          : DmTypingSendOutcome.dropped;
    }
    if (_isHidden(peer, session.owner)) return DmTypingSendOutcome.refused;
    if (!writable()) return DmTypingSendOutcome.dropped;

    final PublishResult result;
    try {
      result = await _nostrClient.publishEvent(
        wrap,
        targetRelays: relays,
        // A socket may become writable after sealing or after waiting for
        // the connection. Recheck the synchronous hide state at the write.
        canPublish: () => writable() && !_isHidden(peer, session.owner),
      );
    } on Object catch (error) {
      // The type only: an error from the relay layer can quote the frame.
      Log.warning(
        'Typing signal not published (${error.runtimeType})',
        category: LogCategory.system,
      );
      return DmTypingSendOutcome.dropped;
    }
    if (result is PublishSuccess) {
      // Spaced from the write, unless a message their relay accepted released
      // this attempt: its slot is then free, or a newer signal's.
      if (identical(state.attempt, attempt)) state.slotTakenAt = _now();
      // Only up: a signal confirmed late must not lower the date floor.
      final lastSentAt = state.lastSentAt;
      if (lastSentAt == null || createdAt > lastSentAt) {
        state.lastSentAt = createdAt;
      }
      return DmTypingSendOutcome.sent;
    }
    return writable()
        ? DmTypingSendOutcome.refused
        : DmTypingSendOutcome.dropped;
  }

  /// The person's inbox relays that are on the allowlist and that this build
  /// may dial. A relay this build refuses is left out here because
  /// `publishEvent` would otherwise send to the whole pool.
  ///
  /// The lookup is kept for [dmTypingInboxMemory], or for
  /// [dmTypingSendInterval] when it could not be read, so a passing failure
  /// costs one signal rather than ten minutes of them.
  Future<List<String>> _qualifyingRelays(
    String peer,
    _PersonState state,
    Object attempt,
  ) async {
    final askedAt = _now();
    var inbox = state.inbox;
    if (inbox == null ||
        askedAt.isBefore(inbox.at) ||
        askedAt.difference(inbox.at) >=
            (inbox.unreadable ? dmTypingSendInterval : dmTypingInboxMemory)) {
      final read = await _inboxRelays(peer);
      inbox = (relays: read.relays, unreadable: read.unreadable, at: askedAt);
      // A superseded attempt must not replace a newer attempt's lookup.
      if (identical(state.attempt, attempt)) state.inbox = inbox;
    }
    return [
      for (final relay in inbox.relays ?? const <String>[])
        if (_nostrClient.isRelayAllowed(relay)) relay,
    ];
  }

  Future<bool> _permitted(String peer) async {
    try {
      return await _isPermitted(peer);
    } on Object catch (error) {
      Log.warning(
        'Typing signal not sent: the send policy check failed '
        '(${error.runtimeType})',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Seals a typing rumor dated [createdAt] for [peer] in a kind-21059 wrap
  /// dated [nowSeconds], or `null` when the signer gives nothing back or
  /// [canContinue] turns false.
  Future<Event?> _seal(
    DmTypingSendSession session,
    String peer,
    int createdAt,
    int nowSeconds,
    bool Function() canContinue,
  ) async {
    try {
      final nostr = Nostr(session.signer, [], _noRelay);
      await nostr.refreshPublicKey().timeout(DmSendBudget.signerPubkeyRefresh);
      // The receiver takes a rumor only from the key that sealed it, so a
      // signer holding another account's key seals nothing.
      if (nostr.publicKey.toLowerCase() != session.owner.toLowerCase()) {
        return null;
      }
      final rumor = dmTypingRumor(
        ownerPubkey: nostr.publicKey,
        peerPubkey: peer,
        createdAt: createdAt,
      );
      return await GiftWrapUtil.getEphemeralGiftWrapEvent(
        nostr,
        rumor,
        peer,
        nowSeconds: nowSeconds,
        canContinue: canContinue,
      );
    } on Object catch (error) {
      // The type only: a signer's error can quote the keys it was given.
      Log.warning(
        'Typing signal not sealed (${error.runtimeType})',
        category: LogCategory.system,
      );
      return null;
    }
  }

  // coverage:ignore-start
  // Unreachable: sealing only asks the signer, but Nostr needs a dialer.
  static Never _noRelay(String url) =>
      throw UnimplementedError('Relay not needed to seal a typing signal');
  // coverage:ignore-end
}

/// The time a signal has to be sealed and written, from when it is dated.
///
/// It ends by the clock or by the monotonic clock, whichever comes first: a
/// clock set back cannot stretch it, and one set forward ends it early. A
/// stopwatch stops while the device sleeps, which the clock term covers.
final class _PublishWindow {
  _PublishWindow({
    required DateTime Function() now,
    required Duration Function() monotonicClock,
  }) : _now = now,
       _monotonicClock = monotonicClock,
       startedAt = now(),
       _startedElapsed = monotonicClock();

  final DateTime Function() _now;
  final Duration Function() _monotonicClock;
  final DateTime startedAt;
  final Duration _startedElapsed;

  /// How much of [dmTypingMaxPublishDelay] is left; negative once it is over.
  Duration get remaining {
    final byClock = startedAt.add(dmTypingMaxPublishDelay).difference(_now());
    final byElapsed =
        dmTypingMaxPublishDelay - (_monotonicClock() - _startedElapsed);
    return byClock < byElapsed ? byClock : byElapsed;
  }

  bool get isOpen => !remaining.isNegative;
}

/// What the sender remembers about one person in one session.
final class _PersonState {
  /// Local time the current 30-second slot was taken, or `null` when free.
  DateTime? slotTakenAt;

  /// The signal to this person that is being sent now, or `null`. Only the
  /// attempt that set it clears it, unless a message their relay accepted
  /// releases it first, so one that is still unwinding cannot free its
  /// successor's.
  Object? attempt;

  /// Moves on when a message to this person starts going out, and again when
  /// their relay accepts it; a signal raised in an earlier epoch is not sent.
  int messageEpoch = 0;

  /// The `created_at` of the last signal sent to this person.
  int? lastSentAt;

  /// The `created_at` of the newest message the account sent this person
  /// that their relay accepted this session.
  int? newestOwnMessageAt;

  /// The person's inbox as last looked up, and when.
  ({List<String>? relays, bool unreadable, DateTime at})? inbox;

  /// The last outcome that took no slot, and when it was given.
  ({DmTypingSendOutcome outcome, DateTime at})? remembered;

  /// Whether the slot is taken at [now]. A clock set back restarts the wait
  /// rather than stalling it until the clock catches up.
  bool holdsSlot(DateTime now) {
    var takenAt = slotTakenAt;
    if (takenAt == null) return false;
    if (now.isBefore(takenAt)) slotTakenAt = takenAt = now;
    return now.difference(takenAt) < dmTypingSendInterval;
  }

  /// The outcome given less than [dmTypingSendInterval] before [now], if any.
  /// A clock set back restarts the wait, as in [holdsSlot].
  DmTypingSendOutcome? rememberedOutcome(DateTime now) {
    final last = remembered;
    if (last == null) return null;
    var at = last.at;
    if (now.isBefore(at)) {
      at = now;
      remembered = (outcome: last.outcome, at: now);
    }
    return now.difference(at) < dmTypingSendInterval ? last.outcome : null;
  }
}
